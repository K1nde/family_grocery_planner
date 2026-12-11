import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/data/items_repository.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/providers/shopping_list_providers.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';

ShoppingItem _makeItem({
  required String id,
  String familyId = 'fam_1',
  String listId = 'list_1',
  String name = 'Milk',
  int quantity = 1,
  double? price = 3.5,
  bool isDone = false,
  String addedBy = 'uid_alice',
  int? avatarIndex = 2,
  DateTime? updatedAt,
}) {
  return ShoppingItem(
    id: id,
    familyId: familyId,
    listId: listId,
    name: name,
    quantity: quantity,
    storeKey: 'walmart',
    estimatedPrice: price,
    isDone: isDone,
    addedBy: addedBy,
    authorAvatarIndex: avatarIndex,
    updatedAt: updatedAt ?? DateTime(2026, 12, 5, 10),
  );
}

void main() {
  group('Step 22 Transactions Ledger & Denormalized List Counters', () {
    test(
      'toggleDone creates transaction snapshot on false->true and removes it on true->false without duplicates',
      () async {
        final firestore = FakeFirebaseFirestore();
        final repo = ItemsRepository(firestore: firestore);
        addTearDown(repo.dispose);

        final item = _makeItem(
          id: 'item_1',
          name: 'Whole Milk',
          quantity: 2,
          price: 4.0,
        );
        await repo.addItem(item);

        // 1. Mark as done -> item isDone == true AND transactions/item_1 created.
        await repo.toggleDone(item);

        final itemSnap = await firestore
            .collection('families')
            .doc('fam_1')
            .collection('items')
            .doc('item_1')
            .get();
        expect(itemSnap.data()?['isDone'], isTrue);

        final txRef = firestore
            .collection('families')
            .doc('fam_1')
            .collection('transactions')
            .doc('item_1');
        final txSnap = await txRef.get();
        expect(txSnap.exists, isTrue);
        expect(txSnap.data()?['name'], 'Whole Milk');
        expect(txSnap.data()?['quantity'], 2);
        expect(txSnap.data()?['estimatedPrice'], 4.0);
        expect(txSnap.data()?['addedBy'], 'uid_alice');
        expect(txSnap.data()?['purchasedAt'], isNotNull);

        // 2. Unmark done -> transaction is deleted cleanly.
        await repo.toggleDone(item.copyWith(isDone: true));
        final txAfterUnmark = await txRef.get();
        expect(txAfterUnmark.exists, isFalse);

        // 3. Re-mark done -> single doc (idempotent by item.id), no duplicate spend.
        await repo.toggleDone(item);
        final allTx = await firestore
            .collection('families')
            .doc('fam_1')
            .collection('transactions')
            .get();
        expect(allTx.docs.length, 1);
      },
    );

    test(
      'updateItem updates mutable transaction fields while preserving original purchasedAt date',
      () async {
        final firestore = FakeFirebaseFirestore();
        final repo = ItemsRepository(firestore: firestore);
        addTearDown(repo.dispose);

        final originalPurchaseDate = Timestamp.fromDate(DateTime(2026, 10, 15));
        await firestore
            .collection('families')
            .doc('fam_1')
            .collection('items')
            .doc('item_edit')
            .set({
          'id': 'item_edit',
          'familyId': 'fam_1',
          'listId': 'list_1',
          'name': 'Bread',
          'quantity': 1,
          'storeKey': 'walmart',
          'estimatedPrice': 2.0,
          'currency': 'USD',
          'isDone': true,
          'addedBy': 'uid_alice',
          'createdAt': originalPurchaseDate,
          'updatedAt': originalPurchaseDate,
        });
        await firestore
            .collection('families')
            .doc('fam_1')
            .collection('transactions')
            .doc('item_edit')
            .set({
          'id': 'item_edit',
          'itemId': 'item_edit',
          'familyId': 'fam_1',
          'listId': 'list_1',
          'name': 'Bread',
          'quantity': 1,
          'storeKey': 'walmart',
          'estimatedPrice': 2.0,
          'currency': 'USD',
          'addedBy': 'uid_alice',
          'purchasedAt': originalPurchaseDate,
          'createdAt': originalPurchaseDate,
          'updatedAt': originalPurchaseDate,
        });

        await repo.updateItem(
          _makeItem(
            id: 'item_edit',
            name: 'Sourdough Bread',
            quantity: 2,
            price: 4.5,
            isDone: true,
          ),
        );

        final txSnap = await firestore
            .collection('families')
            .doc('fam_1')
            .collection('transactions')
            .doc('item_edit')
            .get();
        expect(txSnap.data()?['name'], 'Sourdough Bread');
        expect(txSnap.data()?['quantity'], 2);
        expect(txSnap.data()?['estimatedPrice'], 4.5);
        expect(txSnap.data()?['purchasedAt'], originalPurchaseDate);
        expect(txSnap.data()?['createdAt'], originalPurchaseDate);
      },
    );

    test(
      'deleteList removes list and items but preserves transactions ledger history',
      () async {
        final firestore = FakeFirebaseFirestore();
        final itemsRepo = ItemsRepository(firestore: firestore);
        final listsRepo = ShoppingListsRepository(
          firestore: firestore,
          itemsRepository: itemsRepo,
        );
        addTearDown(() {
          itemsRepo.dispose();
          listsRepo.dispose();
        });

        final listId = await listsRepo.createList(
          familyId: 'fam_1',
          name: 'Weekend',
          userId: 'uid_alice',
        );
        final item = _makeItem(
          id: 'item_tx_keep',
          listId: listId,
          name: 'Coffee',
          quantity: 1,
          price: 9.0,
        );
        await itemsRepo.addItem(item);
        await itemsRepo.toggleDone(item);

        await listsRepo.deleteList(familyId: 'fam_1', listId: listId);

        final listDoc = await firestore
            .collection('families')
            .doc('fam_1')
            .collection('lists')
            .doc(listId)
            .get();
        expect(listDoc.exists, isFalse);

        final itemsAfter = await firestore
            .collection('families')
            .doc('fam_1')
            .collection('items')
            .where('listId', isEqualTo: listId)
            .get();
        expect(itemsAfter.docs, isEmpty);

        final txItems = await itemsRepo.streamTransactionItems('fam_1').first;
        expect(txItems.map((e) => e.id), ['item_tx_keep']);
        expect(txItems.first.estimatedTotal, 9.0);
      },
    );

    test(
      'streamItemsByFamilyId and streamTransactionItems (allTime) exceed 200 items while date-filtered queries scope strictly to period',
      () async {
        final firestore = FakeFirebaseFirestore();
        final repo = ItemsRepository(firestore: firestore);
        addTearDown(repo.dispose);

        final batchItems = <ShoppingItem>[
          for (var i = 0; i < 230; i++)
            _makeItem(
              id: 'bulk_$i',
              name: 'Item $i',
              updatedAt: DateTime(2026, 12, 5),
            ),
        ];
        await repo.addItemsBatch(batchItems);

        final streamedAll = await repo.streamItemsByFamilyId('fam_1').first;
        expect(streamedAll.length, 230);

        final txCol = firestore
            .collection('families')
            .doc('fam_1')
            .collection('transactions');
        // Seed 230 transactions across November and December.
        final b = firestore.batch();
        for (var i = 0; i < 230; i++) {
          final dt = i < 180
              ? DateTime(2026, 12, 2, 12)
              : DateTime(2026, 11, 10, 12);
          final ts = Timestamp.fromDate(dt);
          b.set(txCol.doc('tx_$i'), {
            'id': 'tx_$i',
            'itemId': 'tx_$i',
            'familyId': 'fam_1',
            'listId': 'list_1',
            'name': 'Tx $i',
            'quantity': 1,
            'estimatedPrice': 1.0,
            'addedBy': 'uid_alice',
            'purchasedAt': ts,
            'createdAt': ts,
          });
        }
        await b.commit();

        final allTimeTx = await repo.streamTransactionItems('fam_1').first;
        expect(allTimeTx.length, 230);

        final decOnlyTx = await repo
            .streamTransactionItems(
              'fam_1',
              startAt: DateTime(2026, 12, 1),
            )
            .first;
        expect(decOnlyTx.length, 180);

        final novOnlyTx = await repo
            .streamTransactionItems(
              'fam_1',
              startAt: DateTime(2026, 11, 1),
              endBefore: DateTime(2026, 12, 1),
            )
            .first;
        expect(novOnlyTx.length, 50);
      },
    );

    test(
      'shoppingListsOverviewProvider skips familyAllItemsStreamProvider when all lists have stored summary counters',
      () async {
        final firestore = FakeFirebaseFirestore();
        final itemsRepo = ItemsRepository(firestore: firestore);
        final listsRepo = ShoppingListsRepository(
          firestore: firestore,
          itemsRepository: itemsRepo,
        );
        addTearDown(() {
          itemsRepo.dispose();
          listsRepo.dispose();
        });

        final listId = await listsRepo.createList(
          familyId: 'fam_1',
          name: 'Groceries',
          userId: 'uid_alice',
        );
        await itemsRepo.addItemsBatch([
          _makeItem(
            id: 'a1',
            listId: listId,
            quantity: 2,
            price: 5.0,
            isDone: false,
            avatarIndex: 3,
          ),
          _makeItem(
            id: 'a2',
            listId: listId,
            quantity: 1,
            price: 10.0,
            isDone: true,
            avatarIndex: 7,
          ),
        ]);

        var familyAllItemsSubscribed = false;
        final container = ProviderContainer(
          overrides: [
            firestoreProvider.overrideWithValue(firestore),
            familyAllItemsStreamProvider('fam_1').overrideWith((ref) {
              familyAllItemsSubscribed = true;
              return Stream.value(const <ShoppingItem>[]);
            }),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            familyMembersStreamProvider.overrideWith(
              (ref) => Stream.value(const <Map<String, dynamic>>[]),
            ),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(
          shoppingListsOverviewProvider('fam_1'),
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(sub.close);

        await Future<void>.delayed(const Duration(milliseconds: 20));

        final overview = sub.read().requireValue;
        final summary = overview.summariesByListId[listId]!;
        expect(familyAllItemsSubscribed, isFalse);
        expect(summary.totalItems, 2);
        expect(summary.purchasedItems, 1);
        expect(summary.totalCost, 20.0);
        expect(summary.authorAvatarIndices, [3, 7]);
      },
    );

    test(
      'computeStatisticsSummary prefers transaction purchasedAt over edited item updatedAt and preserves legacy items + addedBy',
      () {
        final legacyPurchased = _makeItem(
          id: 'legacy_1',
          name: 'Legacy Tea',
          quantity: 1,
          price: 15.0,
          isDone: true,
          addedBy: 'uid_bob',
          updatedAt: DateTime(2026, 12, 3),
        );
        // Item edited in December, but transaction snapshot keeps original November purchasedAt.
        final editedInDecItem = _makeItem(
          id: 'tx_backed_1',
          name: 'Coffee Beans',
          quantity: 1,
          price: 20.0,
          isDone: true,
          addedBy: 'uid_alice',
          updatedAt: DateTime(2026, 12, 4),
        );
        final txSnapshotInNov = _makeItem(
          id: 'tx_backed_1',
          name: 'Coffee Beans',
          quantity: 1,
          price: 20.0,
          isDone: true,
          addedBy: 'uid_alice',
          updatedAt: DateTime(2026, 11, 18),
        );
        // Pending item in December (never counted as purchased).
        final pendingItem = _makeItem(
          id: 'pending_1',
          name: 'Apples',
          quantity: 2,
          price: 3.0,
          isDone: false,
          addedBy: 'uid_alice',
          updatedAt: DateTime(2026, 12, 5),
        );

        final now = DateTime(2026, 12, 5);
        final decSummary = computeStatisticsSummary(
          allItems: [legacyPurchased, pendingItem],
          transactions: [txSnapshotInNov],
          allStores: const <AppStore>[],
          storeRenames: const <String, String>{},
          allTags: const <ItemTag>[],
          selectedListId: null,
          period: StatsPeriod.thisMonth,
          now: now,
        );
        // tx_backed_1 belongs to November via transaction snapshot, so December shows legacyPurchased (15.0).
        expect(decSummary.totalSpent, 15.0);
        expect(decSummary.totalPlanned, 6.0);
        expect(decSummary.purchasedItems.map((i) => i.id), ['legacy_1']);
        expect(decSummary.purchasedItems.first.addedBy, 'uid_bob');

        // Deduplication by id when both items and transactions contain same id in same month.
        final txSameMonth = _makeItem(
          id: 'tx_backed_1',
          name: 'Coffee Beans',
          quantity: 1,
          price: 25.0,
          isDone: true,
          addedBy: 'uid_alice',
          updatedAt: DateTime(2026, 12, 2),
        );
        final dedupSummary = computeStatisticsSummary(
          allItems: [editedInDecItem, legacyPurchased],
          transactions: [txSameMonth],
          allStores: const <AppStore>[],
          storeRenames: const <String, String>{},
          allTags: const <ItemTag>[],
          selectedListId: null,
          period: StatsPeriod.thisMonth,
          now: now,
        );
        expect(dedupSummary.purchasedItems.length, 2);
        expect(dedupSummary.totalSpent, 40.0);
      },
    );
  });
}
