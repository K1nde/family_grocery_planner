import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/data/items_repository.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';

class _SerializedTransactionFirestore extends FakeFirebaseFirestore {
  int transactionCount = 0;
  Future<void> _txTail = Future<void>.value();

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) {
    transactionCount++;
    final completer = Completer<T>();
    _txTail = _txTail.catchError((_) {}).then((_) async {
      try {
        final result = await super.runTransaction(
          transactionHandler,
          timeout: timeout,
          maxAttempts: maxAttempts,
        );
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Step 25 Transactional leaveFamily', () {
    test('concurrent leaveFamily calls use runTransaction and delete a 2-member family without resurrection', () async {
      final firestore = _SerializedTransactionFirestore();
      final repo = FamilyRepository(firestore: firestore);

      await firestore.collection('families').doc('fam_1').set({
        'name': 'Семья',
        'ownerId': 'owner_1',
        'inviteCode': 'INV123',
        'memberIds': ['owner_1', 'member_2'],
      });
      await firestore.collection('family_invites').doc('INV123').set({
        'familyId': 'fam_1',
        'ownerId': 'owner_1',
      });
      await firestore.collection('users').doc('owner_1').set({
        'email': 'o@example.com',
        'familyId': 'fam_1',
      });
      await firestore.collection('users').doc('member_2').set({
        'email': 'm@example.com',
        'familyId': 'fam_1',
      });

      await Future.wait([
        repo.leaveFamily(familyId: 'fam_1', userId: 'owner_1'),
        repo.leaveFamily(familyId: 'fam_1', userId: 'member_2'),
      ]);

      expect(firestore.transactionCount, 2);

      final famSnap = await firestore.collection('families').doc('fam_1').get();
      final inviteSnap =
          await firestore.collection('family_invites').doc('INV123').get();
      final ownerSnap =
          await firestore.collection('users').doc('owner_1').get();
      final memberSnap =
          await firestore.collection('users').doc('member_2').get();

      expect(famSnap.exists, isFalse);
      expect(inviteSnap.exists, isFalse);
      expect(ownerSnap.data()!['familyId'], isNull);
      expect(memberSnap.data()!['familyId'], isNull);
    });
  });

  group('Step 25 Chunked WriteBatch (>400 ops)', () {
    test('archiveAllCompletedLists and unarchiveLists chunk >400 lists without exceeding Firestore batch limit', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = ShoppingListsRepository(firestore: firestore);

      const totalLists = 450;
      final listIds = <String>[];
      for (var i = 0; i < totalLists; i++) {
        final id = 'list_$i';
        listIds.add(id);
        await firestore
            .collection('families')
            .doc('fam_1')
            .collection('lists')
            .doc(id)
            .set({
          'id': id,
          'familyId': 'fam_1',
          'name': 'List $i',
          'createdBy': 'u1',
          'isDone': true,
          'isArchived': false,
        });
      }

      await repo.archiveAllCompletedLists(familyId: 'fam_1', listIds: listIds);

      final archivedSnap = await firestore
          .collection('families')
          .doc('fam_1')
          .collection('lists')
          .where('isArchived', isEqualTo: true)
          .get();
      expect(archivedSnap.docs.length, totalLists);

      await repo.unarchiveLists(familyId: 'fam_1', listIds: listIds);

      final unarchivedSnap = await firestore
          .collection('families')
          .doc('fam_1')
          .collection('lists')
          .where('isArchived', isEqualTo: false)
          .get();
      expect(unarchivedSnap.docs.length, totalLists);
    });
  });

  group('Step 25 Firestore Priority Over Local Cache (Stores & Tags)', () {
    test('CustomStoresNotifier overwrites stale local cache with Firestore and does not resurrect deleted stores', () async {
      SharedPreferences.setMockInitialValues({
        'pref_custom_stores': ['StaleLocalStore', 'DeletedByPartner'],
        'pref_stores_seeded': true,
      });
      final firestore = FakeFirebaseFirestore();
      final familyController = StreamController<Family?>.broadcast();
      addTearDown(familyController.close);

      final container = ProviderContainer(
        overrides: [
          firestoreProvider.overrideWithValue(firestore),
          familySyncEnabledProvider.overrideWithValue(true),
          currentFamilyProvider.overrideWith((ref) => familyController.stream),
        ],
      );
      addTearDown(container.dispose);

      // Subscribe so AsyncValue updates propagate.
      final sub = container.listen(customStoresProvider, (_, _) {});
      addTearDown(sub.close);

      // Partner synced updated store list in Firestore.
      familyController.add(
        Family(
          id: 'fam_1',
          name: 'Семья',
          ownerId: 'u1',
          inviteCode: 'AAA111',
          memberIds: const ['u1', 'u2'],
          customStores: const ['ВкусВилл', 'Лента'],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 2),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(customStoresProvider), ['ВкусВилл', 'Лента']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('pref_custom_stores'), ['ВкусВилл', 'Лента']);

      // Partner later deletes all custom stores -> Firestore emits [].
      // Since defaults were already seeded, local stale cache must be cleared, not resurrected.
      familyController.add(
        Family(
          id: 'fam_1',
          name: 'Семья',
          ownerId: 'u1',
          inviteCode: 'AAA111',
          memberIds: const ['u1', 'u2'],
          customStores: const <String>[],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 3),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(customStoresProvider), isEmpty);
      expect(prefs.getStringList('pref_custom_stores'), isEmpty);
    });

    test('CustomTagsNotifier overwrites stale local cache with Firestore and does not resurrect deleted tags', () async {
      const staleTag = ItemTag(id: 'tag_1', name: 'Старый', colorValue: 0xFFD44C47);
      const deletedTag = ItemTag(id: 'tag_gone', name: 'Удалён', colorValue: 0xFF337EA9);
      SharedPreferences.setMockInitialValues({
        'pref_custom_tags': [staleTag.toJson(), deletedTag.toJson()],
        'pref_tags_seeded': true,
      });

      final firestore = FakeFirebaseFirestore();
      final familyController = StreamController<Family?>.broadcast();
      addTearDown(familyController.close);

      final container = ProviderContainer(
        overrides: [
          firestoreProvider.overrideWithValue(firestore),
          familySyncEnabledProvider.overrideWithValue(true),
          currentFamilyProvider.overrideWith((ref) => familyController.stream),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(customTagsProvider, (_, _) {});
      addTearDown(sub.close);

      const partnerTag = ItemTag(id: 'tag_1', name: 'Новый', colorValue: 0xFF448361);
      const addedTag = ItemTag(id: 'tag_2', name: 'Выпечка', colorValue: 0xFFCB912F);

      familyController.add(
        Family(
          id: 'fam_1',
          name: 'Семья',
          ownerId: 'u1',
          inviteCode: 'AAA111',
          memberIds: const ['u1', 'u2'],
          customTags: [partnerTag.toJson(), addedTag.toJson()],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 2),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final synced = container.read(customTagsProvider);
      expect(synced.length, 2);
      expect(synced[0].name, 'Новый');
      expect(synced[0].colorValue, 0xFF448361);
      expect(synced[1].name, 'Выпечка');

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('pref_custom_tags'),
        [partnerTag.toJson(), addedTag.toJson()],
      );

      // Partner clears all tags -> empty list respected, stale local cache wiped.
      familyController.add(
        Family(
          id: 'fam_1',
          name: 'Семья',
          ownerId: 'u1',
          inviteCode: 'AAA111',
          memberIds: const ['u1', 'u2'],
          customTags: const <String>[],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 3),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(customTagsProvider), isEmpty);
      expect(prefs.getStringList('pref_custom_tags'), isEmpty);
    });
  });

  group('Step 25 No healOrphanedCustomStores Corruption', () {
    test('renameItemsStore preserves unrelated historical stores and aliases only target store', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = ItemsRepository(firestore: firestore);

      final now = DateTime(2026, 1, 1);
      await repo.addItemsBatch([
        ShoppingItem(
          id: 'i_match',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Молоко',
          storeKey: 'OldStore',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'i_alias',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Хлеб',
          storeKey: 'LegacyAlias',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'i_costco',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Кофе',
          storeKey: 'Costco',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'i_target',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Чай',
          storeKey: 'Target',
          addedBy: 'u1',
          updatedAt: now,
        ),
      ]);

      await repo.renameItemsStore(
        familyId: 'fam_1',
        oldName: 'OldStore',
        newName: 'Магнит',
        aliases: const {'legacyalias'},
      );

      final col = firestore.collection('families').doc('fam_1').collection('items');
      expect((await col.doc('i_match').get()).data()!['storeKey'], 'Магнит');
      expect((await col.doc('i_alias').get()).data()!['storeKey'], 'Магнит');
      expect((await col.doc('i_costco').get()).data()!['storeKey'], 'Costco');
      expect((await col.doc('i_target').get()).data()!['storeKey'], 'Target');
    });

    test('resolveSyncedStoreKey does not rewrite unrelated historical store to sole custom store', () {
      final soleCustomStore = [AppStore.custom('Магнит')];
      expect(
        resolveSyncedStoreKey('Costco', const {}, soleCustomStore),
        'Costco',
      );
      expect(
        resolveSyncedStoreKey('costco', const {'costco': 'Target'}, soleCustomStore),
        'Target',
      );
    });
  });

  group('Step 25 Storage Thumbnail Cleanup on Item/List Delete', () {
    test('extractItemThumbnailStoragePath validates Firebase Storage URLs and rejects external/invalid paths', () {
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'https://firebasestorage.googleapis.com/v0/b/my-app.appspot.com/o/families%2Ffam_1%2Fitem_thumbnails%2F1700000_ab.jpg?alt=media&token=xyz',
          expectedFamilyId: 'fam_1',
        ),
        'families/fam_1/item_thumbnails/1700000_ab.jpg',
      );
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'https://my-app.firebasestorage.app/v0/b/my-app.firebasestorage.app/o/families%2Ffam_1%2Fitem_thumbnails%2F1700000_cd.jpg?alt=media',
          expectedFamilyId: 'fam_1',
        ),
        'families/fam_1/item_thumbnails/1700000_cd.jpg',
      );
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'gs://my-bucket/families/fam_1/item_thumbnails/thumb.jpg',
          expectedFamilyId: 'fam_1',
        ),
        'families/fam_1/item_thumbnails/thumb.jpg',
      );

      // Rejects wrong familyId, avatars, external product URLs, traversal, local paths
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'https://firebasestorage.googleapis.com/v0/b/my-app.appspot.com/o/families%2Ffam_2%2Fitem_thumbnails%2Fthumb.jpg?alt=media',
          expectedFamilyId: 'fam_1',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'https://firebasestorage.googleapis.com/v0/b/my-app.appspot.com/o/users%2Fu1%2Fprofile_avatars%2Fav.jpg?alt=media',
          expectedFamilyId: 'fam_1',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'https://images.openfoodfacts.org/images/products/123.jpg',
          expectedFamilyId: 'fam_1',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          '/tmp/local_photo.jpg',
          expectedFamilyId: 'fam_1',
        ),
        isNull,
      );
      expect(
        ItemImageStorageService.extractItemThumbnailStoragePath(
          'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2F..%2Fsecret.jpg',
          expectedFamilyId: 'fam_1',
        ),
        isNull,
      );
    });

    test('ItemsRepository.deleteItem cleans up Storage thumbnail without failing if deleter throws', () async {
      final deletedPaths = <String>[];
      var shouldThrow = false;
      final storageService = ItemImageStorageService(
        isStorageAvailable: () => true,
        deleter: ({required storagePath}) async {
          if (shouldThrow) throw Exception('storage error');
          deletedPaths.add(storagePath);
        },
      );
      final firestore = FakeFirebaseFirestore();
      final repo = ItemsRepository(
        firestore: firestore,
        imageStorageService: storageService,
      );

      final now = DateTime(2026, 1, 1);
      await repo.addItemsBatch([
        ShoppingItem(
          id: 'item_storage',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Сыр',
          storeKey: 'walmart',
          imageUrl:
              'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2Fpic1.jpg?alt=media',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'item_fetch_url',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Йогурт',
          storeKey: 'walmart',
          imageUrl:
              'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2Fpic2.jpg?alt=media',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'item_external',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Яблоки',
          storeKey: 'walmart',
          imageUrl: 'https://images.openfoodfacts.org/apples.jpg',
          addedBy: 'u1',
          updatedAt: now,
        ),
      ]);

      // 1) Explicit imageUrl triggers Storage cleanup.
      await repo.deleteItem(
        'item_storage',
        familyId: 'fam_1',
        imageUrl:
            'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2Fpic1.jpg?alt=media',
      );
      expect(deletedPaths, ['families/fam_1/item_thumbnails/pic1.jpg']);

      // 2) Omitted imageUrl reads doc before deleting and still cleans up Storage.
      await repo.deleteItem('item_fetch_url', familyId: 'fam_1');
      expect(deletedPaths, [
        'families/fam_1/item_thumbnails/pic1.jpg',
        'families/fam_1/item_thumbnails/pic2.jpg',
      ]);

      // 3) External URL does not call deleter.
      await repo.deleteItem('item_external', familyId: 'fam_1');
      expect(deletedPaths.length, 2);

      // 4) Deleter error does not prevent Firestore deletion.
      shouldThrow = true;
      await repo.addItemsBatch([
        ShoppingItem(
          id: 'item_err',
          listId: 'l1',
          familyId: 'fam_1',
          name: 'Масло',
          storeKey: 'walmart',
          imageUrl:
              'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2Fpic3.jpg?alt=media',
          addedBy: 'u1',
          updatedAt: now,
        ),
      ]);
      await repo.deleteItem('item_err', familyId: 'fam_1');
      final errDoc = await firestore
          .collection('families')
          .doc('fam_1')
          .collection('items')
          .doc('item_err')
          .get();
      expect(errDoc.exists, isFalse);
    });

    test('ItemsRepository.deleteItemsByListId removes all list items and cleans up their Storage thumbnails', () async {
      final deletedPaths = <String>[];
      final storageService = ItemImageStorageService(
        isStorageAvailable: () => true,
        deleter: ({required storagePath}) async {
          deletedPaths.add(storagePath);
        },
      );
      final firestore = FakeFirebaseFirestore();
      final repo = ItemsRepository(
        firestore: firestore,
        imageStorageService: storageService,
      );

      final now = DateTime(2026, 1, 1);
      await repo.addItemsBatch([
        ShoppingItem(
          id: 'a1',
          listId: 'list_del',
          familyId: 'fam_1',
          name: 'Item 1',
          storeKey: 'walmart',
          imageUrl:
              'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2Fa1.jpg?alt=media',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'a2',
          listId: 'list_del',
          familyId: 'fam_1',
          name: 'Item 2',
          storeKey: 'walmart',
          imageUrl: 'https://images.openfoodfacts.org/ext.jpg',
          addedBy: 'u1',
          updatedAt: now,
        ),
        ShoppingItem(
          id: 'b1',
          listId: 'list_keep',
          familyId: 'fam_1',
          name: 'Item 3',
          storeKey: 'walmart',
          imageUrl:
              'https://firebasestorage.googleapis.com/v0/b/b/o/families%2Ffam_1%2Fitem_thumbnails%2Fb1.jpg?alt=media',
          addedBy: 'u1',
          updatedAt: now,
        ),
      ]);

      await repo.deleteItemsByListId(familyId: 'fam_1', listId: 'list_del');

      final remaining = await firestore
          .collection('families')
          .doc('fam_1')
          .collection('items')
          .get();
      expect(remaining.docs.map((d) => d.id).toList(), ['b1']);
      expect(deletedPaths, ['families/fam_1/item_thumbnails/a1.jpg']);
    });
  });
}
