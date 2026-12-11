import 'dart:math' as math;
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/logging/app_logger.dart';

/// Uploads compressed item thumbnail bytes and returns a public download URL.
typedef ItemThumbnailUploader = Future<String> Function({
  required String storagePath,
  required Uint8List bytes,
  required String contentType,
  required String cacheControl,
});

/// Deletes an uploaded item thumbnail object from Storage by [storagePath].
typedef ItemThumbnailDeleter = Future<void> Function({
  required String storagePath,
});

/// Handles uploading and cleaning up downsized item photo thumbnails in
/// Firebase Storage so all family members receive persistent, cacheable HTTPS
/// thumbnails without leaking orphaned Storage objects.
class ItemImageStorageService {
  ItemImageStorageService({
    ItemThumbnailUploader? uploader,
    ItemThumbnailDeleter? deleter,
    bool Function()? isStorageAvailable,
    DateTime Function()? clock,
    String Function()? idGenerator,
  })  : _uploader = uploader ?? _defaultUploader,
        _deleter = deleter ?? _defaultDeleter,
        _isStorageAvailable = isStorageAvailable ?? _defaultIsStorageAvailable,
        _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator ?? _defaultIdGenerator;

  static const double thumbnailMaxDimension = 320;
  static const int thumbnailQuality = 78;
  static const double avatarMaxDimension = 512;
  static const int avatarQuality = 80;
  static const int maxUploadBytes = 512 * 1024;
  static const String cacheControlHeader = 'public, max-age=2592000, immutable';

  static final math.Random _random = math.Random.secure();
  static final RegExp _suffixSanitizeRegex = RegExp(r'[^A-Za-z0-9_-]');
  static final RegExp _itemThumbnailPathRegex = RegExp(
    r'^families/([^/]+)/item_thumbnails/([^/]+)$',
  );
  static final RegExp _storeIconPathRegex = RegExp(
    r'^families/([^/]+)/store_icons/([^/]+)$',
  );
  static final RegExp _profileAvatarPathRegex = RegExp(
    r'^users/([^/]+)/profile_avatars/([^/]+)$',
  );

  final ItemThumbnailUploader _uploader;
  final ItemThumbnailDeleter _deleter;
  final bool Function() _isStorageAvailable;
  final DateTime Function() _clock;
  final String Function() _idGenerator;

  bool get isAvailable => _isStorageAvailable();

  static bool _defaultIsStorageAvailable() {
    if (Firebase.apps.isEmpty) {
      return false;
    }
    try {
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  static String _defaultIdGenerator() {
    final high = _random.nextInt(0x1000000).toRadixString(16).padLeft(6, '0');
    final low = _random.nextInt(0x1000000).toRadixString(16).padLeft(6, '0');
    return '$high$low';
  }

  static Future<String> _defaultUploader({
    required String storagePath,
    required Uint8List bytes,
    required String contentType,
    required String cacheControl,
  }) async {
    final ref = FirebaseStorage.instance.ref(storagePath);
    await ref.putData(
      bytes,
      SettableMetadata(
        contentType: contentType,
        cacheControl: cacheControl,
      ),
    );
    return ref.getDownloadURL();
  }

  static Future<void> _defaultDeleter({
    required String storagePath,
  }) async {
    await FirebaseStorage.instance.ref(storagePath).delete();
  }

  static String? _decodeFirebaseStoragePath(String? imageUrl) {
    final trimmed = imageUrl?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    String? decodedPath;
    if (uri.scheme == 'gs') {
      decodedPath = uri.path.startsWith('/') ? uri.path.substring(1) : uri.path;
    } else if (uri.scheme == 'https' &&
        (uri.host == 'firebasestorage.googleapis.com' ||
            uri.host.endsWith('.firebasestorage.app'))) {
      final oIndex = uri.pathSegments.indexOf('o');
      if (oIndex != -1 && oIndex + 1 < uri.pathSegments.length) {
        final rawObject = uri.pathSegments.sublist(oIndex + 1).join('/');
        try {
          decodedPath = Uri.decodeComponent(rawObject);
        } catch (_) {
          return null;
        }
      }
    } else {
      return null;
    }

    if (decodedPath == null ||
        decodedPath.isEmpty ||
        decodedPath.contains('..') ||
        decodedPath.contains('\\')) {
      return null;
    }
    return decodedPath;
  }

  static String? _extractMatchedStoragePath(
    String? imageUrl, {
    required RegExp pattern,
    String? expectedScopeId,
  }) {
    final decodedPath = _decodeFirebaseStoragePath(imageUrl);
    if (decodedPath == null) return null;

    final match = pattern.firstMatch(decodedPath);
    if (match == null) return null;

    final scopeId = match.group(1)!;
    final fileName = match.group(2)!;
    if (fileName.isEmpty || fileName.contains('..')) return null;

    if (expectedScopeId != null && expectedScopeId.isNotEmpty) {
      if (scopeId != expectedScopeId.trim()) {
        return null;
      }
    }
    return decodedPath;
  }

  /// Extracts a Storage object path (`families/<familyId>/item_thumbnails/<file>`)
  /// from a Firebase Storage download URL or `gs://` URI, returning `null` for
  /// external URLs, local paths, avatars, or mismatched [expectedFamilyId].
  static String? extractItemThumbnailStoragePath(
    String? imageUrl, {
    String? expectedFamilyId,
  }) {
    return _extractMatchedStoragePath(
      imageUrl,
      pattern: _itemThumbnailPathRegex,
      expectedScopeId: expectedFamilyId,
    );
  }

  /// Extracts a Storage object path (`families/<familyId>/store_icons/<file>`)
  /// from a Firebase Storage download URL or `gs://` URI.
  static String? extractStoreIconStoragePath(
    String? imageUrl, {
    String? expectedFamilyId,
  }) {
    return _extractMatchedStoragePath(
      imageUrl,
      pattern: _storeIconPathRegex,
      expectedScopeId: expectedFamilyId,
    );
  }

  /// Extracts a Storage object path (`users/<userId>/profile_avatars/<file>`)
  /// from a Firebase Storage download URL or `gs://` URI.
  static String? extractProfileAvatarStoragePath(
    String? imageUrl, {
    String? expectedUserId,
  }) {
    return _extractMatchedStoragePath(
      imageUrl,
      pattern: _profileAvatarPathRegex,
      expectedScopeId: expectedUserId,
    );
  }

  static String? _validateIdAndSuffix(String rawId, String suffix) {
    final cleanId = rawId.trim();
    if (cleanId.isEmpty ||
        cleanId.length > 128 ||
        cleanId.contains('..') ||
        cleanId.contains('/') ||
        cleanId.contains('\\')) {
      return null;
    }
    final cleanSuffix = suffix.trim().replaceAll(_suffixSanitizeRegex, '');
    if (cleanSuffix.isEmpty || cleanSuffix.length > 32) {
      return null;
    }
    return cleanId;
  }

  /// Validates [familyId] and [suffix] and builds a Storage object path under
  /// `families/<familyId>/item_thumbnails/`.
  static String? buildStoragePath(
    String familyId, {
    required int timestampMs,
    required String suffix,
  }) {
    final cleanFamilyId = _validateIdAndSuffix(familyId, suffix);
    if (cleanFamilyId == null) return null;
    final cleanSuffix = suffix.trim().replaceAll(_suffixSanitizeRegex, '');
    return 'families/$cleanFamilyId/item_thumbnails/${timestampMs}_$cleanSuffix.jpg';
  }

  /// Validates [familyId] and [suffix] and builds a Storage object path under
  /// `families/<familyId>/store_icons/`.
  static String? buildStoreIconPath(
    String familyId, {
    required int timestampMs,
    required String suffix,
  }) {
    final cleanFamilyId = _validateIdAndSuffix(familyId, suffix);
    if (cleanFamilyId == null) return null;
    final cleanSuffix = suffix.trim().replaceAll(_suffixSanitizeRegex, '');
    return 'families/$cleanFamilyId/store_icons/${timestampMs}_$cleanSuffix.jpg';
  }

  /// Validates [userId] and [suffix] and builds a Storage object path under
  /// `users/<userId>/profile_avatars/`.
  static String? buildProfileAvatarPath(
    String userId, {
    required int timestampMs,
    required String suffix,
  }) {
    final cleanUserId = _validateIdAndSuffix(userId, suffix);
    if (cleanUserId == null) return null;
    final cleanSuffix = suffix.trim().replaceAll(_suffixSanitizeRegex, '');
    return 'users/$cleanUserId/profile_avatars/${timestampMs}_$cleanSuffix.jpg';
  }

  Future<String?> _uploadBytes({
    required String? storagePath,
    required Uint8List bytes,
    required String contentType,
    required String failureContext,
  }) async {
    if (!_isStorageAvailable() ||
        bytes.isEmpty ||
        bytes.lengthInBytes > maxUploadBytes ||
        storagePath == null) {
      return null;
    }

    try {
      final url = await _uploader(
        storagePath: storagePath,
        bytes: bytes,
        contentType: contentType,
        cacheControl: cacheControlHeader,
      );
      final trimmed = url.trim();
      return trimmed.isEmpty ? null : trimmed;
    } catch (e) {
      AppLogger.warning(
        failureContext,
        tag: 'ItemImageStorage',
        error: e,
      );
      return null;
    }
  }

  /// Uploads thumbnail bytes for [familyId] and returns its HTTPS download URL,
  /// or `null` if Storage is unavailable, validation fails, or upload errors.
  Future<String?> uploadItemThumbnail({
    required String familyId,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) {
    final storagePath = buildStoragePath(
      familyId,
      timestampMs: _clock().millisecondsSinceEpoch,
      suffix: _idGenerator(),
    );
    return _uploadBytes(
      storagePath: storagePath,
      bytes: bytes,
      contentType: contentType,
      failureContext: 'Failed to upload item thumbnail',
    );
  }

  /// Uploads store icon bytes for [familyId] and returns its HTTPS download URL.
  Future<String?> uploadStoreIcon({
    required String familyId,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) {
    final storagePath = buildStoreIconPath(
      familyId,
      timestampMs: _clock().millisecondsSinceEpoch,
      suffix: _idGenerator(),
    );
    return _uploadBytes(
      storagePath: storagePath,
      bytes: bytes,
      contentType: contentType,
      failureContext: 'Failed to upload store icon',
    );
  }

  /// Uploads profile avatar bytes for [userId] and returns its HTTPS download URL,
  /// or `null` if Storage is unavailable, validation fails, or upload errors.
  Future<String?> uploadProfileAvatar({
    required String userId,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) {
    final storagePath = buildProfileAvatarPath(
      userId,
      timestampMs: _clock().millisecondsSinceEpoch,
      suffix: _idGenerator(),
    );
    return _uploadBytes(
      storagePath: storagePath,
      bytes: bytes,
      contentType: contentType,
      failureContext: 'Failed to upload profile avatar',
    );
  }

  Future<bool> _deleteByStoragePath(
    String? storagePath,
    String failureContext,
  ) async {
    if (storagePath == null || !_isStorageAvailable()) {
      return false;
    }

    try {
      await _deleter(storagePath: storagePath);
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') {
        return false;
      }
      AppLogger.warning(
        failureContext,
        tag: 'ItemImageStorage',
        error: e,
      );
      return false;
    } catch (e) {
      AppLogger.warning(
        failureContext,
        tag: 'ItemImageStorage',
        error: e,
      );
      return false;
    }
  }

  /// Deletes an uploaded family item thumbnail identified by [imageUrl] from
  /// Storage. External URLs, local paths, wrong-family paths, and already
  /// deleted objects are safely ignored so Firestore deletion never blocks.
  Future<bool> deleteItemThumbnailByUrl(
    String? imageUrl, {
    String? expectedFamilyId,
  }) {
    return _deleteByStoragePath(
      extractItemThumbnailStoragePath(
        imageUrl,
        expectedFamilyId: expectedFamilyId,
      ),
      'Failed to delete item thumbnail from Storage',
    );
  }

  /// Deletes a family custom store icon identified by [imageUrl] from Storage.
  Future<bool> deleteStoreIconByUrl(
    String? imageUrl, {
    String? expectedFamilyId,
  }) {
    return _deleteByStoragePath(
      extractStoreIconStoragePath(
        imageUrl,
        expectedFamilyId: expectedFamilyId,
      ),
      'Failed to delete store icon from Storage',
    );
  }

  /// Deletes a user profile avatar identified by [imageUrl] from Storage.
  Future<bool> deleteProfileAvatarByUrl(
    String? imageUrl, {
    String? expectedUserId,
  }) {
    return _deleteByStoragePath(
      extractProfileAvatarStoragePath(
        imageUrl,
        expectedUserId: expectedUserId,
      ),
      'Failed to delete profile avatar from Storage',
    );
  }
}
