import 'package:cloud_firestore/cloud_firestore.dart';

import '../logging/app_logger.dart';

/// Minimum cache threshold permitted by Cloud Firestore SDK (1 MB).
const int kFirestoreMinCacheSizeBytes = 1024 * 1024;

/// Explicit LRU cache threshold for offline Firestore persistence (50 MB).
const int kFirestoreCacheSizeBytes = 50 * 1024 * 1024;

/// Builds explicit offline persistence [Settings] for Cloud Firestore.
Settings buildFirestoreSettings({
  bool persistenceEnabled = true,
  int cacheSizeBytes = kFirestoreCacheSizeBytes,
}) {
  final effectiveCacheSize = cacheSizeBytes == Settings.CACHE_SIZE_UNLIMITED
      ? Settings.CACHE_SIZE_UNLIMITED
      : (cacheSizeBytes < kFirestoreMinCacheSizeBytes
          ? kFirestoreMinCacheSizeBytes
          : cacheSizeBytes);
  return Settings(
    persistenceEnabled: persistenceEnabled,
    cacheSizeBytes: effectiveCacheSize,
  );
}

/// Configures Cloud Firestore offline persistence and cache limits safely.
///
/// Must be called after `Firebase.initializeApp(...)` and before any Firestore
/// query. Returns `true` when settings are applied, or `false` on error.
bool configureFirestore({
  FirebaseFirestore? firestore,
  Settings? settings,
}) {
  try {
    final instance = firestore ?? FirebaseFirestore.instance;
    instance.settings = settings ?? buildFirestoreSettings();
    return true;
  } catch (e) {
    AppLogger.warning(
      'Failed to apply Firestore settings',
      tag: 'FirestoreConfig',
      error: e,
    );
    return false;
  }
}
