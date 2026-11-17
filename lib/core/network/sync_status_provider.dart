import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/family/presentation/providers/family_providers.dart';

/// Состояние синхронизации локальных изменений с облаком Firestore.
enum SyncStatus {
  /// Всё синхронизировано, сеть доступна.
  synced,

  /// Локальные изменения в процессе отправки на сервер.
  syncing,

  /// Сеть недоступна; изменения сохранены локально на устройстве.
  offline,
}

/// Агрегированные метаданные снапшотов Firestore по коллекциям семьи.
class FirestoreSyncMeta {
  final bool hasPendingWrites;
  final bool isFromCache;

  const FirestoreSyncMeta({
    this.hasPendingWrites = false,
    this.isFromCache = false,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FirestoreSyncMeta &&
            other.hasPendingWrites == hasPendingWrites &&
            other.isFromCache == isFromCache);
  }

  @override
  int get hashCode => Object.hash(hasPendingWrites, isFromCache);
}

bool get _isFlutterTest =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

/// Стрим метаданных синхронизации коллекций `lists` и `items` текущей семьи.
final firestoreSyncMetaStreamProvider =
    StreamProvider.autoDispose<FirestoreSyncMeta>((ref) {
  final familyId = ref.watch(currentFamilyIdProvider);
  if (familyId == null || familyId.isEmpty) {
    return Stream.value(const FirestoreSyncMeta());
  }

  final controller = StreamController<FirestoreSyncMeta>.broadcast();
  var listsPending = false;
  var listsFromCache = false;
  var itemsPending = false;
  var itemsFromCache = false;

  void emit() {
    if (!controller.isClosed) {
      controller.add(
        FirestoreSyncMeta(
          hasPendingWrites: listsPending || itemsPending,
          isFromCache: listsFromCache || itemsFromCache,
        ),
      );
    }
  }

  final familyRef =
      FirebaseFirestore.instance.collection('families').doc(familyId);

  final listsSub = familyRef
      .collection('lists')
      .snapshots(includeMetadataChanges: true)
      .listen(
    (snap) {
      listsPending = snap.metadata.hasPendingWrites;
      listsFromCache = snap.metadata.isFromCache;
      emit();
    },
    onError: (_) {
      // Игнорируем транзиентные ошибки потока метаданных.
    },
  );

  final itemsSub = familyRef
      .collection('items')
      .snapshots(includeMetadataChanges: true)
      .listen(
    (snap) {
      itemsPending = snap.metadata.hasPendingWrites;
      itemsFromCache = snap.metadata.isFromCache;
      emit();
    },
    onError: (_) {
      // Игнорируем транзиентные ошибки потока метаданных.
    },
  );

  ref.onDispose(() {
    listsSub.cancel();
    itemsSub.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Управляет отображаемым статусом синхронизации (`SyncStatus`) с антидребезгом
/// быстрых онлайн-записей и проверкой доступности сети при работе из кэша.
class SyncStatusNotifier extends Notifier<SyncStatus> {
  static const Duration _writeDebounceDuration = Duration(milliseconds: 450);
  static const Duration _recoveryCheckInterval = Duration(seconds: 5);
  static const Duration _lookupTimeout = Duration(seconds: 2);

  Timer? _debounceTimer;
  Timer? _recoveryTimer;
  FirestoreSyncMeta _latestMeta = const FirestoreSyncMeta();
  bool _disposed = false;
  int _evaluationVersion = 0;

  @override
  SyncStatus build() {
    _disposed = false;
    _debounceTimer?.cancel();
    _recoveryTimer?.cancel();
    _debounceTimer = null;
    _recoveryTimer = null;

    ref.onDispose(() {
      _disposed = true;
      _debounceTimer?.cancel();
      _recoveryTimer?.cancel();
      _debounceTimer = null;
      _recoveryTimer = null;
    });

    ref.listen<AsyncValue<FirestoreSyncMeta>>(
      firestoreSyncMetaStreamProvider,
      (previous, next) {
        next.whenData(_onMetaChanged);
      },
    );

    final initialMeta = ref.read(firestoreSyncMetaStreamProvider).value;
    if (initialMeta != null) {
      Future.microtask(() {
        if (!_disposed) {
          _onMetaChanged(initialMeta);
        }
      });
    }

    return SyncStatus.synced;
  }

  void _onMetaChanged(FirestoreSyncMeta meta) {
    if (_disposed) return;
    _latestMeta = meta;
    _debounceTimer?.cancel();
    _debounceTimer = null;

    // 1. Все данные подтверждены сервером и нет ожидающих записей.
    if (!meta.isFromCache && !meta.hasPendingWrites) {
      _evaluationVersion++;
      _setState(SyncStatus.synced);
      return;
    }

    // 2. Есть локальные несинхронизированные записи — ждём 450мс, чтобы
    // не мигать плашкой на мгновенных онлайн-изменениях.
    if (meta.hasPendingWrites) {
      if (_isFlutterTest) return;
      _debounceTimer = Timer(_writeDebounceDuration, () {
        if (_disposed || !_latestMeta.hasPendingWrites) return;
        _evaluateWithReachability();
      });
      return;
    }

    // 3. Данные пришли из кэша без ожидающих записей (возможен офлайн).
    if (meta.isFromCache) {
      _evaluateWithReachability();
    }
  }

  Future<void> _evaluateWithReachability() async {
    if (_disposed || _isFlutterTest) return;
    final version = ++_evaluationVersion;
    final metaSnapshot = _latestMeta;

    final isReachable = await _checkReachability();
    if (_disposed || version != _evaluationVersion) return;

    if (!metaSnapshot.isFromCache && !metaSnapshot.hasPendingWrites) {
      _setState(SyncStatus.synced);
      return;
    }

    if (!isReachable) {
      _setState(SyncStatus.offline);
    } else if (metaSnapshot.hasPendingWrites) {
      _setState(SyncStatus.syncing);
    } else {
      _setState(SyncStatus.synced);
    }
  }

  void _setState(SyncStatus next) {
    if (_disposed) return;
    if (state != next) {
      state = next;
    }
    _syncRecoveryTimer();
  }

  void _syncRecoveryTimer() {
    if (_disposed || _isFlutterTest) return;

    if (state == SyncStatus.synced) {
      _recoveryTimer?.cancel();
      _recoveryTimer = null;
      return;
    }

    if (_recoveryTimer != null) return;
    _recoveryTimer = Timer.periodic(_recoveryCheckInterval, (_) {
      if (_disposed || state == SyncStatus.synced) {
        _recoveryTimer?.cancel();
        _recoveryTimer = null;
        return;
      }
      _evaluateWithReachability();
    });
  }

  Future<bool> _checkReachability() async {
    if (kIsWeb || _isFlutterTest) return true;
    try {
      final result = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(_lookupTimeout);
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

/// Провайдер текущего статуса сети и синхронизации.
final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncStatus>(
  SyncStatusNotifier.new,
);
