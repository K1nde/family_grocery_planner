import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsController Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('сохранение и переключение параметров уведомлений', () async {
      final controller = SettingsController();

      expect(controller.notifyItemAdded, isTrue);
      expect(controller.notifyItemDeleted, isTrue);

      controller.setNotifyItemAdded(false);
      expect(controller.notifyItemAdded, isFalse);

      controller.setNotifyItemDeleted(false);
      expect(controller.notifyItemDeleted, isFalse);

      controller.setNotifyItemEdited(false);
      expect(controller.notifyItemEdited, isFalse);

      controller.setNotifyItemStatusChanged(false);
      expect(controller.notifyItemStatusChanged, isFalse);

      controller.setNotifyUserJoinedFamily(false);
      expect(controller.notifyUserJoinedFamily, isFalse);

      controller.dispose();
    });

    test('выбор пресета аватара', () async {
      final controller = SettingsController();

      expect(controller.selectedPresetAvatar, 0);

      await controller.selectPresetAvatar(3);
      expect(controller.selectedPresetAvatar, 3);
      expect(controller.customAvatarFile, isNull);

      controller.dispose();
    });

    test('buildSortedMembersList корректно упорядочивает создателя семьи на первое место', () {
      final controller = SettingsController();

      final family = Family(
        id: 'fam_123',
        name: 'Кузнецовы',
        ownerId: 'user_owner',
        memberIds: ['user_member_1', 'user_owner', 'user_member_2'],
        inviteCode: 'TEST12',
        createdAt: DateTime.now(),
      );

      final rawMembers = [
        {
          'uid': 'user_member_1',
          'email': 'member1@example.com',
          'displayName': 'Анна',
          'avatarIndex': 1,
        },
        {
          'uid': 'user_owner',
          'email': 'owner@example.com',
          'displayName': 'Иван (Создатель)',
          'avatarIndex': 2,
        },
      ];

      final sorted = controller.buildSortedMembersList(
        rawMembers: rawMembers,
        family: family,
        currentUserProfile: null,
        currentAvatarIndex: 0,
      );

      expect(sorted.length, 3); // 2 из raw + 1 missing member из family.memberIds
      expect(sorted[0]['uid'], 'user_owner');
      expect(sorted[0]['displayName'], 'Иван (Создатель)');

      controller.dispose();
    });

    test(
      'pickImageFromGallery uploads photo to Storage, persists users/{uid}.photoUrl, and survives restart',
      () async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('users').doc('user_1').set({
          'uid': 'user_1',
          'email': 'u1@example.com',
          'avatarIndex': 2,
        });

        final bytes = Uint8List.fromList(<int>[10, 20, 30, 40]);
        const uploadedPhotoUrl =
            'https://firebasestorage.googleapis.com/v0/b/app/o/users%2Fuser_1%2Favatar.png';

        String? uploadedPath;
        String? uploadedContentType;
        final storageService = ItemImageStorageService(
          isStorageAvailable: () => true,
          clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000999),
          idGenerator: () => 'av99',
          uploader: ({
            required storagePath,
            required bytes,
            required contentType,
            required cacheControl,
          }) async {
            uploadedPath = storagePath;
            uploadedContentType = contentType;
            return uploadedPhotoUrl;
          },
        );

        final controller = SettingsController(
          firestore: firestore,
          imageStorageService: storageService,
          imagePicker: ({
            required maxWidth,
            required maxHeight,
            required imageQuality,
          }) async {
            expect(maxWidth, ItemImageStorageService.avatarMaxDimension);
            expect(maxHeight, ItemImageStorageService.avatarMaxDimension);
            expect(imageQuality, ItemImageStorageService.avatarQuality);
            return XFile.fromData(
              bytes,
              name: 'avatar.png',
              path: 'avatar.png',
            );
          },
        );

        String? reportedError;
        await controller.pickImageFromGallery(
          userId: 'user_1',
          errorText: 'Upload failed',
          onError: (msg) => reportedError = msg,
        );

        expect(reportedError, isNull);
        expect(controller.isUploadingAvatar, isFalse);
        expect(controller.customAvatarUrl, uploadedPhotoUrl);
        expect(
          uploadedPath,
          'users/user_1/profile_avatars/1700000000999_av99.jpg',
        );
        expect(uploadedContentType, 'image/png');

        final userSnap =
            await firestore.collection('users').doc('user_1').get();
        expect(userSnap.data()?['photoUrl'], uploadedPhotoUrl);

        // Fresh controller simulates app restart loading profile photoUrl from Firestore.
        final reloaded = SettingsController(firestore: firestore);
        reloaded.initProfileAvatar(
          userSnap.data()?['avatarIndex'] as int?,
          photoUrl: userSnap.data()?['photoUrl'] as String?,
        );
        expect(reloaded.customAvatarUrl, uploadedPhotoUrl);
        expect(reloaded.selectedPresetAvatar, 2);

        // Selecting a preset avatar clears customAvatarUrl and clears photoUrl in Firestore.
        await reloaded.selectPresetAvatar(5, userId: 'user_1');
        expect(reloaded.customAvatarUrl, isNull);
        expect(reloaded.selectedPresetAvatar, 5);
        final clearedSnap =
            await firestore.collection('users').doc('user_1').get();
        expect(clearedSnap.data()?['avatarIndex'], 5);
        expect(clearedSnap.data()?['photoUrl'], isNull);

        controller.dispose();
        reloaded.dispose();
      },
    );

    test(
      'pickImageFromGallery rolls back optimistic avatar and triggers onError when upload fails',
      () async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('users').doc('user_2').set({
          'uid': 'user_2',
          'email': 'u2@example.com',
          'avatarIndex': 1,
          'photoUrl': 'https://example.com/existing.jpg',
        });

        final failingStorage = ItemImageStorageService(
          isStorageAvailable: () => false,
        );

        final controller = SettingsController(
          firestore: firestore,
          imageStorageService: failingStorage,
          imagePicker: ({
            required maxWidth,
            required maxHeight,
            required imageQuality,
          }) async =>
              XFile.fromData(
            Uint8List.fromList(<int>[1, 2, 3]),
            name: 'photo.jpg',
            path: 'photo.jpg',
          ),
        );
        controller.initProfileAvatar(
          1,
          photoUrl: 'https://example.com/existing.jpg',
        );

        String? reportedError;
        await controller.pickImageFromGallery(
          userId: 'user_2',
          errorText: 'Upload failed',
          onError: (msg) => reportedError = msg,
        );

        expect(reportedError, 'Upload failed');
        expect(controller.isUploadingAvatar, isFalse);
        expect(controller.customAvatarFile, isNull);
        expect(controller.customAvatarUrl, 'https://example.com/existing.jpg');

        controller.dispose();
      },
    );
  });

  group('FamilyRepository.leaveFamily Tests', () {
    test('creator leaving with remaining members transfers ownerId', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FamilyRepository(firestore: firestore);

      await firestore.collection('families').doc('fam_1').set({
        'name': 'Семья',
        'ownerId': 'owner_1',
        'inviteCode': 'ABC123',
        'memberIds': ['owner_1', 'member_2', 'member_3'],
        'shoppingListId': 'fam_1',
      });
      await firestore.collection('users').doc('owner_1').set({
        'email': 'owner@example.com',
        'familyId': 'fam_1',
      });

      await repo.leaveFamily(familyId: 'fam_1', userId: 'owner_1');

      final famSnap = await firestore.collection('families').doc('fam_1').get();
      expect(famSnap.exists, isTrue);
      expect(famSnap.data()!['ownerId'], equals('member_2'));
      expect(famSnap.data()!['memberIds'], equals(['member_2', 'member_3']));

      final userSnap = await firestore.collection('users').doc('owner_1').get();
      expect(userSnap.data()!['familyId'], isNull);
    });

    test('creator leaving when alone deletes the family document', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FamilyRepository(firestore: firestore);

      await firestore.collection('families').doc('fam_solo').set({
        'name': 'Одиночная',
        'ownerId': 'owner_solo',
        'inviteCode': 'SOLO12',
        'memberIds': ['owner_solo'],
        'shoppingListId': 'fam_solo',
      });
      await firestore.collection('users').doc('owner_solo').set({
        'email': 'solo@example.com',
        'familyId': 'fam_solo',
      });

      await repo.leaveFamily(familyId: 'fam_solo', userId: 'owner_solo');

      final famSnap =
          await firestore.collection('families').doc('fam_solo').get();
      expect(famSnap.exists, isFalse);

      final userSnap =
          await firestore.collection('users').doc('owner_solo').get();
      expect(userSnap.data()!['familyId'], isNull);
    });

    test('regular member leaving removes uid and keeps ownerId unchanged',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FamilyRepository(firestore: firestore);

      await firestore.collection('families').doc('fam_2').set({
        'name': 'Общая',
        'ownerId': 'owner_1',
        'inviteCode': 'XYZ789',
        'memberIds': ['owner_1', 'member_2'],
        'shoppingListId': 'fam_2',
      });
      await firestore.collection('users').doc('member_2').set({
        'email': 'm2@example.com',
        'familyId': 'fam_2',
      });

      await repo.leaveFamily(familyId: 'fam_2', userId: 'member_2');

      final famSnap = await firestore.collection('families').doc('fam_2').get();
      expect(famSnap.exists, isTrue);
      expect(famSnap.data()!['ownerId'], equals('owner_1'));
      expect(famSnap.data()!['memberIds'], equals(['owner_1']));

      final userSnap =
          await firestore.collection('users').doc('member_2').get();
      expect(userSnap.data()!['familyId'], isNull);
    });
  });
}
