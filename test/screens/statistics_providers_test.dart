import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';

void main() {
  final now = DateTime(2026, 6, 15, 12, 0);

  ShoppingItem buildItem({
    required String id,
    String listId = 'list_1',
    String name = 'Товар',
    int quantity = 1,
    double? price = 10.0,
    String storeKey = 'walmart',
    String? tagId,
    String? tagName,
    int? tagColor,
    bool isDone = true,
    required DateTime updatedAt,
  }) {
    return ShoppingItem(
      id: id,
      familyId: 'fam_1',
      listId: listId,
      name: name,
      quantity: quantity,
      storeKey: storeKey,
      estimatedPrice: price,
      tagId: tagId,
      tagName: tagName,
      tagColor: tagColor,
      isDone: isDone,
      addedBy: 'user_1',
      updatedAt: updatedAt,
    );
  }

  group('computeStatisticsSummary Tests', () {
    final stores = [
      const AppStore(id: 'walmart', name: 'Walmart', colorValue: 0xFF337EA9),
      const AppStore(id: 'kroger', name: 'Kroger', colorValue: 0xFF9065B0),
    ];

    final tags = [
      const ItemTag(id: 'tag_food', name: 'Еда', colorValue: 0xFF448361),
    ];

    test('фильтрует по периодам thisMonth, lastMonth, last7Days и allTime', () {
      final items = [
        buildItem(id: 'cur_week', price: 20, updatedAt: DateTime(2026, 6, 14)),
        buildItem(id: 'cur_early', price: 10, updatedAt: DateTime(2026, 6, 1)),
        buildItem(id: 'prev_month', price: 40, updatedAt: DateTime(2026, 5, 20)),
        buildItem(id: 'old', price: 100, updatedAt: DateTime(2026, 1, 10)),
      ];

      final thisMonth = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.thisMonth,
        now: now,
      );
      expect(thisMonth.purchasedItems.map((i) => i.id), ['cur_week', 'cur_early']);
      expect(thisMonth.totalSpent, 30.0);

      final lastMonth = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.lastMonth,
        now: now,
      );
      expect(lastMonth.purchasedItems.map((i) => i.id), ['prev_month']);
      expect(lastMonth.totalSpent, 40.0);

      final last7Days = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.last7Days,
        now: now,
      );
      expect(last7Days.purchasedItems.map((i) => i.id), ['cur_week']);
      expect(last7Days.totalSpent, 20.0);

      final allTime = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.allTime,
        now: now,
      );
      expect(allTime.purchasedItems.length, 4);
      expect(allTime.totalSpent, 170.0);
    });

    test('считает KPI (totalSpent, totalPlanned, avgPrice) и фильтрует по selectedListId', () {
      final items = [
        buildItem(id: '1', listId: 'list_a', quantity: 2, price: 5.0, isDone: true, updatedAt: now),
        buildItem(id: '2', listId: 'list_a', quantity: 1, price: 20.0, isDone: true, updatedAt: now),
        buildItem(id: '3', listId: 'list_a', quantity: 3, price: 4.0, isDone: false, updatedAt: now),
        buildItem(id: '4', listId: 'list_b', quantity: 1, price: 99.0, isDone: true, updatedAt: now),
      ];

      final summary = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: 'list_a',
        period: StatsPeriod.thisMonth,
        now: now,
      );

      expect(summary.totalSpent, 30.0); // 2*5 + 1*20
      expect(summary.totalPlanned, 12.0); // 3*4
      expect(summary.avgPrice, 15.0); // 30 / 2
      expect(summary.purchasedItems.length, 2);
      expect(summary.pendingItems.length, 1);
    });

    test('агрегирует storeBreakdowns и tagBreakdowns с нормализацией и фоллбэками', () {
      final items = [
        buildItem(
          id: '1',
          price: 50,
          storeKey: 'Walmart',
          tagId: 'tag_food',
          updatedAt: now,
        ),
        buildItem(
          id: '2',
          price: 20,
          storeKey: 'другой',
          tagId: 'deleted_tag',
          tagName: 'Быт',
          tagColor: 0xFF9065B0,
          updatedAt: now,
        ),
        buildItem(
          id: '3',
          price: 30,
          storeKey: '',
          tagId: null,
          updatedAt: now,
        ),
      ];

      final summary = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.thisMonth,
        now: now,
      );

      expect(summary.totalSpent, 100.0);

      // Магазины отсортированы по убыванию суммы: Walmart (50), '' (30), other (20)
      expect(summary.storeBreakdowns.length, 3);
      expect(summary.storeBreakdowns[0].id, 'walmart');
      expect(summary.storeBreakdowns[0].percentage, closeTo(0.5, 1e-6));
      expect(summary.storeBreakdowns[1].isNoStore, isTrue);
      expect(summary.storeBreakdowns[1].amount, 30.0);
      expect(summary.storeBreakdowns[2].isOther, isTrue);
      expect(summary.storeBreakdowns[2].amount, 20.0);

      // Теги отсортированы по убыванию суммы: tag_food (50), untagged (30), deleted_tag (20)
      expect(summary.tagBreakdowns.length, 3);
      expect(summary.tagBreakdowns[0].id, 'tag_food');
      expect(summary.tagBreakdowns[1].isUntagged, isTrue);
      expect(summary.tagBreakdowns[2].id, 'deleted_tag');
      expect(summary.tagBreakdowns[2].customName, 'Быт');
      expect(summary.combinedTagsMap['deleted_tag']?.name, 'Быт');
    });

    test('avgPrice divides totalSpent only by purchased items with estimatedPrice > 0',
        () {
      final items = [
        buildItem(id: 'priced_1', quantity: 2, price: 15.0, updatedAt: now), // 30
        buildItem(id: 'priced_2', quantity: 1, price: 10.0, updatedAt: now), // 10
        buildItem(id: 'null_price', quantity: 3, price: null, updatedAt: now),
        buildItem(id: 'zero_price', quantity: 1, price: 0.0, updatedAt: now),
      ];

      final summary = computeStatisticsSummary(
        allItems: items,
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.thisMonth,
        now: now,
      );

      expect(summary.totalSpent, 40.0);
      expect(summary.pricedPurchasedCount, 2);
      expect(summary.avgPrice, 20.0);

      final unpricedOnly = computeStatisticsSummary(
        allItems: [
          buildItem(id: 'u1', price: null, updatedAt: now),
          buildItem(id: 'u2', price: 0.0, updatedAt: now),
        ],
        allStores: stores,
        storeRenames: const {},
        allTags: tags,
        selectedListId: null,
        period: StatsPeriod.thisMonth,
        now: now,
      );
      expect(unpricedOnly.pricedPurchasedCount, 0);
      expect(unpricedOnly.avgPrice, 0.0);
    });

    test(
      'statisticsSummaryProvider auto-disposes when closed and cancels familyPendingItemsStreamProvider listener',
      () async {
        var streamCanceled = false;
        late StreamController<List<ShoppingItem>> itemsController;
        itemsController = StreamController<List<ShoppingItem>>(
          onCancel: () {
            streamCanceled = true;
          },
        );
        addTearDown(() async {
          if (!itemsController.isClosed) {
            await itemsController.close();
          }
        });

        final container = ProviderContainer(
          overrides: [
            familyPendingItemsStreamProvider('fam_1')
                .overrideWith((ref) => itemsController.stream),
            allStoresProvider.overrideWithValue(const <AppStore>[]),
            storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
            customTagsProvider.overrideWith(_StubTagsNotifier.new),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(
          statisticsSummaryProvider((
            familyId: 'fam_1',
            selectedListId: null,
            period: StatsPeriod.thisMonth,
          )),
          (_, _) {},
          fireImmediately: true,
        );

        itemsController.add(const <ShoppingItem>[]);
        await Future<void>.delayed(Duration.zero);
        expect(streamCanceled, isFalse);

        sub.close();
        await Future<void>.delayed(Duration.zero);
        expect(streamCanceled, isTrue);
      },
    );
  });
}

class _StubTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

class _StubStoreRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}
