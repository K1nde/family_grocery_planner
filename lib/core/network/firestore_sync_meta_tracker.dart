import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

typedef SyncMetaSnapshot = ({bool hasPendingWrites, bool isFromCache});

/// Отслеживает метаданные (`hasPendingWrites`, `isFromCache`) для каждого
/// активного Firestore-стрима отдельно.
///
/// При отмене или завершении любого стрима (например, закрытии экрана с
/// `autoDispose`-провайдером) его метаданные сразу удаляются, чтобы
/// закрытый стрим не удерживал баннер «Синхронизация изменений…».
class FirestoreSyncMetaTracker {
  final StreamController<SyncMetaSnapshot> _controller =
      StreamController<SyncMetaSnapshot>.broadcast();
  final Map<int, SyncMetaSnapshot> _activeStreams = <int, SyncMetaSnapshot>{};

  int _nextStreamId = 0;
  int _pendingWriteEpoch = 0;
  SyncMetaSnapshot _current = (hasPendingWrites: false, isFromCache: false);

  SyncMetaSnapshot get current => _current;
  Stream<SyncMetaSnapshot> get stream => _controller.stream;
  int get pendingWriteEpoch => _pendingWriteEpoch;

  /// Оборачивает `snapshots(includeMetadataChanges: true)` и отслеживает
  /// состояние конкретного подписчика вплоть до `onCancel` / `onDone` / `onError`.
  Stream<QuerySnapshot<Map<String, dynamic>>> track(
    Stream<QuerySnapshot<Map<String, dynamic>>> source,
  ) {
    return Stream<QuerySnapshot<Map<String, dynamic>>>.multi((multi) {
      final streamId = _nextStreamId++;
      var cleanedUp = false;

      void cleanup() {
        if (cleanedUp) return;
        cleanedUp = true;
        if (_activeStreams.remove(streamId) != null) {
          _recomputeAndEmit();
        }
      }

      final sub = source.listen(
        (snapshot) {
          if (snapshot.metadata.hasPendingWrites) {
            _pendingWriteEpoch++;
          }
          _activeStreams[streamId] = (
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
            isFromCache: snapshot.metadata.isFromCache,
          );
          _recomputeAndEmit();
          multi.add(snapshot);
        },
        onError: (Object error, StackTrace stackTrace) {
          cleanup();
          multi.addError(error, stackTrace);
        },
        onDone: () {
          cleanup();
          multi.close();
        },
      );

      multi.onPause = sub.pause;
      multi.onResume = sub.resume;
      multi.onCancel = () {
        cleanup();
        return sub.cancel();
      };
    });
  }

  /// Сбрасывает флаг `hasPendingWrites` у всех активных стримов после
  /// подтверждения `FirebaseFirestore.waitForPendingWrites()`, сохраняя `isFromCache`.
  void clearPendingWrites() {
    if (_activeStreams.isEmpty) return;
    var changed = false;
    for (final entry in _activeStreams.entries.toList(growable: false)) {
      if (entry.value.hasPendingWrites) {
        _activeStreams[entry.key] = (
          hasPendingWrites: false,
          isFromCache: entry.value.isFromCache,
        );
        changed = true;
      }
    }
    if (changed) {
      _recomputeAndEmit();
    }
  }

  void _recomputeAndEmit() {
    var hasPending = false;
    var fromCache = false;
    for (final meta in _activeStreams.values) {
      if (meta.hasPendingWrites) hasPending = true;
      if (meta.isFromCache) fromCache = true;
    }
    final next = (hasPendingWrites: hasPending, isFromCache: fromCache);
    if (next != _current) {
      _current = next;
      if (!_controller.isClosed) {
        _controller.add(next);
      }
    }
  }

  void dispose() {
    _activeStreams.clear();
    unawaited(_controller.close());
  }
}
