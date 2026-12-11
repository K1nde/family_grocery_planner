import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/family/presentation/providers/family_providers.dart';
import '../../features/items/providers/items_providers.dart';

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

typedef SyncReachabilityProbe = Future<bool> Function();

/// Опциональный probe доступности сети для юнит-тестов [SyncStatusNotifier].
@visibleForTesting
final syncReachabilityProbeProvider = Provider<SyncReachabilityProbe?>(
  (ref) => null,
);

typedef SyncPendingWritesWaiter = Future<void> Function();

/// Позволяет активировать recovery-таймер в среде `flutter_test`.
@visibleForTesting
final syncStatusTestTimerEnabledProvider = Provider<bool>((ref) => false);

/// Опциональный хук `FirebaseFirestore.waitForPendingWrites()` для
/// подтверждения завершения локальных записей (переопределяется в тестах).
@visibleForTesting
final syncWaitForPendingWritesProvider =
    Provider<SyncPendingWritesWaiter?>((ref) {
  if (_isFlutterTest || Firebase.apps.isEmpty) return null;
  final firestore = ref.watch(firestoreProvider);
  return firestore.waitForPendingWrites;
});

/// Стрим метаданных синхронизации коллекций `lists` и `items` текущей семьи
/// без открытия дублирующих подписок Firestore.
final firestoreSyncMetaStreamProvider =
    StreamProvider.autoDispose<FirestoreSyncMeta>((ref) {
  final familyId = ref.watch(currentFamilyIdProvider);
  if (familyId == null || familyId.isEmpty) {
    return Stream.value(const FirestoreSyncMeta());
  }

  final listsRepo = ref.watch(shoppingListsRepositoryProvider);
  final itemsRepo = ref.watch(itemsRepositoryProvider);

  final controller = StreamController<FirestoreSyncMeta>.broadcast();
  var listsMeta = listsRepo.currentSyncMeta;
  var itemsMeta = itemsRepo.currentSyncMeta;

  void emit() {
    if (!controller.isClosed) {
      controller.add(
        FirestoreSyncMeta(
          hasPendingWrites:
              listsMeta.hasPendingWrites || itemsMeta.hasPendingWrites,
          isFromCache: listsMeta.isFromCache || itemsMeta.isFromCache,
        ),
      );
    }
  }

  final listsSub = listsRepo.syncMetaStream.listen((meta) {
    listsMeta = meta;
    emit();
  });
  final itemsSub = itemsRepo.syncMetaStream.listen((meta) {
    itemsMeta = meta;
    emit();
  });

  scheduleMicrotask(emit);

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
  static const Duration _writeDebounceDuration = Duration(milliseconds: 1000);
  static const Duration _recoveryCheckInterval = Duration(seconds: 5);
  static const Duration _lookupTimeout = Duration(seconds: 2);
  static const int _maxPendingWriteRewaits = 5;

  Timer? _debounceTimer;
  Timer? _recoveryTimer;
  FirestoreSyncMeta _latestMeta = const FirestoreSyncMeta();
  bool _disposed = false;
  bool _isAppInForeground = true;
  int _evaluationVersion = 0;
  int _pendingWritesVersion = 0;
  bool _isWaitingForPendingWrites = false;

  @visibleForTesting
  bool get isRecoveryTimerActive => _recoveryTimer != null;

  @visibleForTesting
  bool get isAppInForeground => _isAppInForeground;

  @visibleForTesting
  void debugHandleMetaChanged(FirestoreSyncMeta meta) => _onMetaChanged(meta);

  bool get _allowTimers =>
      !_isFlutterTest || ref.read(syncStatusTestTimerEnabledProvider);

  /// Приостанавливает фоновый DNS-поллинг, когда приложение уходит в фон,
  /// и возобновляет проверку при возврате на передний план.
  void handleAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      _isAppInForeground = true;
      if (_disposed) return;
      if (state != SyncStatus.synced) {
        _evaluateWithReachability();
        _syncRecoveryTimer();
      }
      return;
    }

    _isAppInForeground = false;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
  }

  @override
  SyncStatus build() {
    _disposed = false;
    _isAppInForeground = true;
    _evaluationVersion = 0;
    _pendingWritesVersion = 0;
    _isWaitingForPendingWrites = false;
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
      _pendingWritesVersion++;
      _isWaitingForPendingWrites = false;
      _setState(SyncStatus.synced);
      return;
    }

    // 2. Есть локальные несинхронизированные записи — ждём 1000мс, чтобы
    // не мигать плашкой на быстрых онлайн-изменениях; если уже в syncing,
    // сразу переподписываемся на завершение новой пачки записей.
    if (meta.hasPendingWrites) {
      _pendingWritesVersion++;
      _isWaitingForPendingWrites = false;
      if (!_allowTimers) return;
      if (state == SyncStatus.syncing) {
        unawaited(_watchPendingWritesCompletion());
        return;
      }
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
    if (_disposed || !_allowTimers) return;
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
      unawaited(_watchPendingWritesCompletion());
    } else {
      _setState(SyncStatus.synced);
    }
  }

  int _readPendingWriteEpoch() {
    var epoch = 0;
    try {
      epoch += ref.read(itemsRepositoryProvider).pendingWriteEpoch;
    } catch (_) {}
    try {
      epoch += ref.read(shoppingListsRepositoryProvider).pendingWriteEpoch;
    } catch (_) {}
    return epoch;
  }

  void _clearRepositoryPendingWrites() {
    try {
      ref.read(itemsRepositoryProvider).clearPendingWritesSyncMeta();
    } catch (_) {}
    try {
      ref.read(shoppingListsRepositoryProvider).clearPendingWritesSyncMeta();
    } catch (_) {}
  }

  Future<void> _watchPendingWritesCompletion() async {
    if (_disposed || !_allowTimers || _isWaitingForPendingWrites) return;
    final waiter = ref.read(syncWaitForPendingWritesProvider);
    if (waiter == null) return;

    final watchVersion = _pendingWritesVersion;
    _isWaitingForPendingWrites = true;

    for (var attempt = 0; attempt < _maxPendingWriteRewaits; attempt++) {
      final epochBefore = _readPendingWriteEpoch();
      try {
        await waiter();
      } catch (_) {
        if (!_disposed && watchVersion == _pendingWritesVersion) {
          _isWaitingForPendingWrites = false;
        }
        return;
      }
      if (_disposed || watchVersion != _pendingWritesVersion) return;
      final epochAfter = _readPendingWriteEpoch();
      if (epochAfter == epochBefore) break;
    }

    _isWaitingForPendingWrites = false;
    _clearRepositoryPendingWrites();
    _latestMeta = FirestoreSyncMeta(
      hasPendingWrites: false,
      isFromCache: _latestMeta.isFromCache,
    );
    if (!_latestMeta.isFromCache) {
      _evaluationVersion++;
      _setState(SyncStatus.synced);
    } else {
      unawaited(_evaluateWithReachability());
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
    if (_disposed || !_allowTimers) return;

    if (!_isAppInForeground || state == SyncStatus.synced) {
      _recoveryTimer?.cancel();
      _recoveryTimer = null;
      return;
    }

    if (_recoveryTimer != null) return;
    _recoveryTimer = Timer.periodic(_recoveryCheckInterval, (_) {
      if (_disposed || !_isAppInForeground || state == SyncStatus.synced) {
        _recoveryTimer?.cancel();
        _recoveryTimer = null;
        return;
      }
      _evaluateWithReachability();
    });
  }

  Future<bool> _checkReachability() async {
    final customProbe = ref.read(syncReachabilityProbeProvider);
    if (customProbe != null) {
      try {
        return await customProbe().timeout(_lookupTimeout);
      } catch (_) {
        return false;
      }
    }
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
