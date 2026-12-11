import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';

void main() {
  group('ItemImageStorageService', () {
    test('buildStoragePath builds family-scoped path and rejects invalid ids', () {
      expect(
        ItemImageStorageService.buildStoragePath(
          'fam_123',
          timestampMs: 1700000000000,
          suffix: 'abc123',
        ),
        'families/fam_123/item_thumbnails/1700000000000_abc123.jpg',
      );

      expect(
        ItemImageStorageService.buildStoragePath(
          '../other',
          timestampMs: 1700000000000,
          suffix: 'abc123',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.buildStoragePath(
          'fam/sub',
          timestampMs: 1700000000000,
          suffix: 'abc123',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.buildStoragePath(
          'fam_123',
          timestampMs: 1700000000000,
          suffix: '!!!',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.buildStoragePath(
          '',
          timestampMs: 1700000000000,
          suffix: 'abc123',
        ),
        isNull,
      );
    });

    test('uploads downsized bytes with immutable cache-control and returns URL', () async {
      String? capturedPath;
      Uint8List? capturedBytes;
      String? capturedContentType;
      String? capturedCacheControl;

      final service = ItemImageStorageService(
        isStorageAvailable: () => true,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000123),
        idGenerator: () => 'deadbeef01',
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          capturedPath = storagePath;
          capturedBytes = bytes;
          capturedContentType = contentType;
          capturedCacheControl = cacheControl;
          return 'https://firebasestorage.googleapis.com/v0/b/test/o/thumb.jpg';
        },
      );

      final input = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final url = await service.uploadItemThumbnail(
        familyId: 'fam_42',
        bytes: input,
      );

      expect(
        url,
        'https://firebasestorage.googleapis.com/v0/b/test/o/thumb.jpg',
      );
      expect(
        capturedPath,
        'families/fam_42/item_thumbnails/1700000000123_deadbeef01.jpg',
      );
      expect(capturedBytes, input);
      expect(capturedContentType, 'image/jpeg');
      expect(
        capturedCacheControl,
        ItemImageStorageService.cacheControlHeader,
      );
    });

    test('rejects empty and oversized (>512 KB) payloads without uploading', () async {
      var called = false;
      final service = ItemImageStorageService(
        isStorageAvailable: () => true,
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          called = true;
          return 'https://example.com/should_not_upload.jpg';
        },
      );

      expect(
        await service.uploadItemThumbnail(
          familyId: 'fam_1',
          bytes: Uint8List(0),
        ),
        isNull,
      );
      expect(
        await service.uploadItemThumbnail(
          familyId: 'fam_1',
          bytes: Uint8List(ItemImageStorageService.maxUploadBytes + 1),
        ),
        isNull,
      );
      expect(called, isFalse);
    });

    test('returns null when Storage is unavailable or uploader throws', () async {
      final unavailableService = ItemImageStorageService(
        isStorageAvailable: () => false,
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          fail('uploader must not be called when Storage is unavailable');
        },
      );
      expect(
        await unavailableService.uploadItemThumbnail(
          familyId: 'fam_1',
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
        ),
        isNull,
      );

      final failingService = ItemImageStorageService(
        isStorageAvailable: () => true,
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          throw Exception('network error');
        },
      );
      expect(
        await failingService.uploadItemThumbnail(
          familyId: 'fam_1',
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
        ),
        isNull,
      );
    });

    test('buildProfileAvatarPath builds user-scoped path and rejects invalid ids', () {
      expect(
        ItemImageStorageService.buildProfileAvatarPath(
          'uid_abc',
          timestampMs: 1700000000000,
          suffix: 'av01',
        ),
        'users/uid_abc/profile_avatars/1700000000000_av01.jpg',
      );
      expect(
        ItemImageStorageService.buildProfileAvatarPath(
          '../evil',
          timestampMs: 1700000000000,
          suffix: 'av01',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.buildProfileAvatarPath(
          '',
          timestampMs: 1700000000000,
          suffix: 'av01',
        ),
        isNull,
      );
    });

    test('uploadProfileAvatar uploads valid bytes and enforces size/availability guards', () async {
      String? capturedPath;
      String? capturedContentType;
      final service = ItemImageStorageService(
        isStorageAvailable: () => true,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000456),
        idGenerator: () => 'face1234',
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          capturedPath = storagePath;
          capturedContentType = contentType;
          return 'https://firebasestorage.googleapis.com/v0/b/test/o/avatar.png';
        },
      );

      final url = await service.uploadProfileAvatar(
        userId: 'user_77',
        bytes: Uint8List.fromList(<int>[7, 8, 9]),
        contentType: 'image/png',
      );
      expect(
        url,
        'https://firebasestorage.googleapis.com/v0/b/test/o/avatar.png',
      );
      expect(
        capturedPath,
        'users/user_77/profile_avatars/1700000000456_face1234.jpg',
      );
      expect(capturedContentType, 'image/png');

      // Rejects oversized payloads and unavailable storage cleanly.
      expect(
        await service.uploadProfileAvatar(
          userId: 'user_77',
          bytes: Uint8List(ItemImageStorageService.maxUploadBytes + 1),
        ),
        isNull,
      );

      final offlineService = ItemImageStorageService(
        isStorageAvailable: () => false,
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async =>
            'https://example.com/nope.jpg',
      );
      expect(
        await offlineService.uploadProfileAvatar(
          userId: 'user_77',
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
        ),
        isNull,
      );
    });
  });
}
