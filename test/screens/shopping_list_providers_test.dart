import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/utils/author_resolver.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/providers/shopping_list_providers.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';

class _StubTagsNotifier extends CustomTagsNotifier {
  _StubTagsNotifier(this.initial);
  final List<ItemTag> initial;

  @override
  List<ItemTag> build() => initial;
}

class _StubStoreRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

void main() {
  final now = DateTime(2026, 7, 1, 12, 0);

  ShoppingItem buildItem({
    required String id,
    String listId = 'list_1',
    String familyId = 'fam_1',
    required String name,
    int quantity = 1,
    double? price = 10.0,
    String storeKey = 'walmart',
    String? tagId,
    String? tagName,
    int? tagColor,
    bool isDone = false,
    String addedBy = 'user_1',
    int? authorAvatarIndex,
  }) {
    return ShoppingItem(
      id: id,
      listId: listId,
      familyId: familyId,
      name: name,
      quantity: quantity,
      storeKey: storeKey,
      estimatedPrice: price,
      tagId: tagId,
      tagName: tagName,
      tagColor: tagColor,
      isDone: isDone,
      addedBy: addedBy,
      authorAvatarIndex: authorAvatarIndex,
      updatedAt: now,
    );
  }

  ShoppingList buildList({
    required String id,
    String familyId = 'fam_1',
    String name = 'Список',
    bool isDone = false,
    bool isArchived = false,
    DateTime? updatedAt,
  }) {
    final ts = updatedAt ?? now;
    return ShoppingList(
      id: id,
      familyId: familyId,
      name: name,
      createdBy: 'uid_1',
      isDone: isDone,
      isArchived: isArchived,
      createdAt: now,
      updatedAt: ts,
    );
  }

  group('AuthorAvatarLookup Tests', () {
    test('полностью повторяет приоритеты resolveItemAuthorAvatarIndex', () {
      const currentUser = UserProfile(
        uid: 'uid_cur',
        email: 'cur@example.com',
        displayName: 'Аня',
        avatarIndex: 4,
      );
      final members = [
        {
          'uid': 'uid_m1',
          'email': 'boris@example.com',
          'displayName': 'Борис',
          'avatarIndex': 7,
        },
        {
          'uid': 'uid_m2',
          'email': 'maria@example.com',
          'displayName': '',
          'avatarIndex': 9,
        },
      ];
      final lookup = AuthorAvatarLookup(
        currentUser: currentUser,
        familyMembers: members,
      );

      final items = [
        buildItem(id: '1', name: 'A', addedBy: 'Аня', authorAvatarIndex: 1),
        buildItem(
          id: '2',
          name: 'B',
          addedBy: 'cur@example.com',
          authorAvatarIndex: 2,
        ),
        buildItem(id: '3', name: 'C', addedBy: 'uid_cur', authorAvatarIndex: 3),
        buildItem(id: '4', name: 'D', addedBy: 'User', authorAvatarIndex: 5),
        buildItem(id: '5', name: 'E', addedBy: 'Борис', authorAvatarIndex: 1),
        buildItem(
          id: '6',
          name: 'F',
          addedBy: 'maria',
          authorAvatarIndex: 2,
        ),
        buildItem(
          id: '7',
          name: 'G',
          addedBy: 'Неизвестный',
          authorAvatarIndex: 11,
        ),
        buildItem(
          id: '8',
          name: 'H',
          addedBy: 'Неизвестный',
          authorAvatarIndex: null,
        ),
      ];

      for (final item in items) {
        expect(
          lookup.resolve(item),
          resolveItemAuthorAvatarIndex(
            item: item,
            currentUser: currentUser,
            familyMembers: members,
          ),
        );
      }
    });
  });

  group('ShoppingListViewFilter & Notifier Tests', () {
    test('поддерживает структурное равенство множеств и переключения фильтра', () {
      const key = (familyId: 'fam_1', listId: 'list_1');
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const f1 = ShoppingListViewFilter(
        grouping: GroupingMode.tag,
        selectedStoreKeys: {'walmart', 'kroger'},
      );
      const f2 = ShoppingListViewFilter(
        grouping: GroupingMode.tag,
        selectedStoreKeys: {'kroger', 'walmart'},
      );
      expect(f1, equals(f2));
      expect(f1.hashCode, equals(f2.hashCode));
      expect(f1.hasActiveFilters, isTrue);

      final notifier =
          container.read(shoppingListViewFilterProvider(key).notifier);
      notifier.setGrouping(GroupingMode.store);
      notifier.setSelectedStores({'walmart'});
      notifier.setSelectedAuthors({'Аня'});
      notifier.setSelectedTagIds({'tag_1'});
      notifier.addPendingDelete('item_99');

      var state = container.read(shoppingListViewFilterProvider(key));
      expect(state.grouping, GroupingMode.store);
      expect(state.selectedStoreKeys, {'walmart'});
      expect(state.selectedAuthors, {'Аня'});
      expect(state.selectedTagIds, {'tag_1'});
      expect(state.pendingDeleteItemIds, {'item_99'});

      notifier.resetFilters();
      state = container.read(shoppingListViewFilterProvider(key));
      expect(state.hasActiveFilters, isFalse);
      expect(state.grouping, GroupingMode.store);
      expect(state.pendingDeleteItemIds, {'item_99'});

      notifier.removePendingDelete('item_99');
      state = container.read(shoppingListViewFilterProvider(key));
      expect(state.pendingDeleteItemIds, isEmpty);
    });
  });

  group('syncShoppingItemsMetadata Tests', () {
    test('обновляет теги/магазины и переиспользует неизменённые объекты', () {
      const tagsMap = {
        't1': ItemTag(id: 't1', name: 'Молочка', colorValue: 0xFF337EA9),
      };
      const storeRenames = {'oldstore': 'НовыйМаг'};
      const allStores = [
        AppStore(id: 'new_id', name: 'НовыйМаг', colorValue: 0xFF448361),
      ];

      final unchanged = buildItem(
        id: '1',
        name: 'Яблоки',
        storeKey: 'Walmart',
      );
      final stale = buildItem(
        id: '2',
        name: 'Сыр',
        storeKey: 'oldStore',
        tagId: 't1',
        tagName: 'Старое',
        tagColor: 0xFF000000,
      );

      final synced = syncShoppingItemsMetadata(
        items: [unchanged, stale],
        tagsMap: tagsMap,
        storeRenames: storeRenames,
        allStores: allStores,
      );

      expect(identical(synced[0], unchanged), isTrue);
      expect(synced[1].storeKey, 'НовыйМаг');
      expect(synced[1].tagName, 'Молочка');
      expect(synced[1].tagColor, 0xFF337EA9);
    });
  });

  group('computeShoppingListViewState Tests', () {
    const stores = [
      AppStore(id: 'walmart', name: 'Walmart'),
      AppStore(id: 'vkusvill', name: 'ВкусВилл'),
    ];
    const tagsMap = {
      't_a': ItemTag(id: 't_a', name: 'Молочное', colorValue: 0xFF337EA9),
      't_b': ItemTag(id: 't_b', name: 'Овощи', colorValue: 0xFF448361),
    };

    test('считает суммы, фильтрует, сортирует и группирует по тегам и магазинам',
        () {
      final items = [
        buildItem(
          id: 'p1',
          name: 'Яблоко',
          quantity: 2,
          price: 15.0,
          storeKey: 'Walmart',
          tagId: 't_b',
          addedBy: 'Аня',
          isDone: false,
        ),
        buildItem(
          id: 'p2',
          name: 'Банан',
          quantity: 1,
          price: 10.0,
          storeKey: '',
          tagId: null,
          addedBy: 'Борис',
          isDone: false,
        ),
        buildItem(
          id: 'p3',
          name: 'Кефир',
          quantity: 3,
          price: 20.0,
          storeKey: 'vkusvill',
          tagId: 't_a',
          addedBy: 'Аня',
          isDone: false,
        ),
        buildItem(
          id: 'd1',
          name: 'Арбуз',
          quantity: 1,
          price: 50.0,
          storeKey: 'Walmart',
          addedBy: 'Аня',
          isDone: true,
        ),
        buildItem(
          id: 'del',
          name: 'Удалённый товар',
          price: 1000.0,
          isDone: false,
        ),
      ];

      final tagGrouped = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(
          grouping: GroupingMode.tag,
          pendingDeleteItemIds: {'del'},
        ),
        allStores: stores,
        storeRenames: const {},
        tagsMap: tagsMap,
      );

      expect(tagGrouped.allActiveItems.length, 4);
      expect(tagGrouped.pendingItems.map((i) => i.name), ['Банан', 'Кефир', 'Яблоко']);
      expect(tagGrouped.purchasedItems.map((i) => i.name), ['Арбуз']);
      expect(tagGrouped.pendingTotal, 2 * 15.0 + 10.0 + 3 * 20.0);
      expect(tagGrouped.purchasedTotal, 50.0);
      expect(tagGrouped.totalListPrice, 150.0);
      expect(tagGrouped.unfilteredPendingCount, 3);
      expect(tagGrouped.unfilteredPurchasedCount, 1);

      expect(tagGrouped.pendingGroups.map((g) => g.kind), [
        ShoppingItemGroupKind.tag,
        ShoppingItemGroupKind.tag,
        ShoppingItemGroupKind.untagged,
      ]);
      expect(tagGrouped.pendingGroups[0].title, 'Молочное');
      expect(tagGrouped.pendingGroups[1].title, 'Овощи');
      expect(tagGrouped.pendingGroups[2].title, isNull);

      final storeGrouped = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(
          grouping: GroupingMode.store,
          pendingDeleteItemIds: {'del'},
        ),
        allStores: stores,
        storeRenames: const {},
        tagsMap: tagsMap,
      );
      expect(storeGrouped.pendingGroups.map((g) => g.kind), [
        ShoppingItemGroupKind.store,
        ShoppingItemGroupKind.store,
        ShoppingItemGroupKind.noStore,
      ]);
      expect(storeGrouped.pendingGroups[0].title, 'Walmart');
      expect(storeGrouped.pendingGroups[1].title, 'ВкусВилл');
      expect(storeGrouped.pendingGroups[2].title, isNull);

      final filtered = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(
          selectedStoreKeys: {'__no_store__'},
          pendingDeleteItemIds: {'del'},
        ),
        allStores: stores,
        storeRenames: const {},
        tagsMap: tagsMap,
      );
      expect(filtered.isFiltered, isTrue);
      expect(filtered.pendingItems.map((i) => i.id), ['p2']);
      expect(filtered.purchasedItems, isEmpty);
      expect(filtered.pendingTotal, 10.0);
      expect(filtered.unfilteredPendingCount, 3);
    });
  });

  group('computeShoppingListsOverview Tests', () {
    test('делит списки на active, purchased, archived и агрегирует суммы/аватары',
        () {
      final lists = [
        buildList(id: 'l_active', name: 'Активный'),
        buildList(id: 'l_done_items', name: 'Куплен по товарам'),
        buildList(
          id: 'l_arch_old',
          name: 'Старый архив',
          isArchived: true,
          updatedAt: DateTime(2026, 6, 1),
        ),
        buildList(
          id: 'l_arch_new',
          name: 'Новый архив',
          isArchived: true,
          updatedAt: DateTime(2026, 7, 10),
        ),
        buildList(id: 'l_deleted', name: 'В корзине'),
      ];

      final allItems = [
        buildItem(
          id: 'i1',
          listId: 'l_active',
          name: 'Хлеб',
          quantity: 2,
          price: 5.0,
          isDone: false,
          addedBy: 'Аня',
          authorAvatarIndex: 3,
        ),
        buildItem(
          id: 'i2',
          listId: 'l_active',
          name: 'Сок',
          quantity: 1,
          price: 12.0,
          isDone: true,
          addedBy: 'Борис',
          authorAvatarIndex: 7,
        ),
        buildItem(
          id: 'i3',
          listId: 'l_done_items',
          name: 'Чай',
          quantity: 1,
          price: 25.0,
          isDone: true,
          addedBy: 'Аня',
          authorAvatarIndex: 3,
        ),
      ];

      final overview = computeShoppingListsOverview(
        lists: lists,
        allItems: allItems,
        avatarLookup: AuthorAvatarLookup(
          currentUser: null,
          familyMembers: const [],
        ),
        pendingDeleteListIds: const {'l_deleted'},
      );

      expect(overview.activeLists.map((l) => l.id), ['l_active']);
      expect(overview.purchasedLists.map((l) => l.id), ['l_done_items']);
      expect(
        overview.archivedLists.map((l) => l.id),
        ['l_arch_new', 'l_arch_old'],
      );

      final activeSummary = overview.summariesByListId['l_active']!;
      expect(activeSummary.totalItems, 2);
      expect(activeSummary.purchasedItems, 1);
      expect(activeSummary.totalCost, 22.0);
      expect(activeSummary.isDone, isFalse);
      expect(activeSummary.authorAvatarIndices, [3, 7]);
    });
  });

  group('Riverpod Memoization & .select() Tests', () {
    test(
        'пересчитывает состояние только при реальном изменении зависимостей и изолирует currencyProvider',
        () async {
      SharedPreferences.setMockInitialValues({});
      const listKey = (familyId: 'fam_1', listId: 'list_1');

      final items = [
        buildItem(id: '1', name: 'Молоко', quantity: 2, price: 4.5, tagId: 't1'),
        buildItem(id: '2', name: 'Хлеб', quantity: 1, price: 2.0),
      ];
      final lists = [buildList(id: 'list_1', name: 'Продукты')];

      final container = ProviderContainer(
        overrides: [
          currentFamilyIdProvider.overrideWithValue('fam_1'),
          itemsByListStreamProvider(listKey)
              .overrideWith((ref) => Stream.value(items)),
          shoppingListsStreamProvider('fam_1')
              .overrideWith((ref) => Stream.value(lists)),
          familyAllItemsStreamProvider('fam_1')
              .overrideWith((ref) => Stream.value(items)),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          familyMembersStreamProvider.overrideWith(
            (ref) => Stream.value(const <Map<String, dynamic>>[]),
          ),
          firestoreSyncMetaStreamProvider
              .overrideWith((ref) => Stream.value(const FirestoreSyncMeta())),
          customTagsProvider.overrideWith(
            () => _StubTagsNotifier(const [
              ItemTag(id: 't1', name: 'Еда', colorValue: 0xFF337EA9),
            ]),
          ),
          allStoresProvider.overrideWithValue(const <AppStore>[]),
          storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      // Удерживаем autoDispose-провайдеры активными на время теста
      final sub1 = container.listen(
        itemsByListStreamProvider(listKey),
        (_, _) {},
      );
      final sub2 = container.listen(
        shoppingListsStreamProvider('fam_1'),
        (_, _) {},
      );
      final sub3 = container.listen(
        familyAllItemsStreamProvider('fam_1'),
        (_, _) {},
      );
      final overviewSub = container.listen(
        shoppingListsOverviewProvider('fam_1'),
        (_, _) {},
      );
      addTearDown(sub1.close);
      addTearDown(sub2.close);
      addTearDown(sub3.close);
      addTearDown(overviewSub.close);

      // Прогреваем StreamProvider'ы
      await container.read(itemsByListStreamProvider(listKey).future);
      await container.read(shoppingListsStreamProvider('fam_1').future);
      await container.read(familyAllItemsStreamProvider('fam_1').future);

      final state1 = container.read(shoppingListViewStateProvider(listKey)).value;
      final state2 = container.read(shoppingListViewStateProvider(listKey)).value;
      expect(state1, isNotNull);
      expect(identical(state1, state2), isTrue);

      final syncedBefore =
          container.read(shoppingListSyncedItemsProvider(listKey)).value;
      final overviewBefore =
          container.read(shoppingListsOverviewProvider('fam_1')).value;

      var fullViewChanges = 0;
      var totalSelectChanges = 0;
      container.listen(
        shoppingListViewStateProvider(listKey),
        (_, _) => fullViewChanges++,
      );
      container.listen(
        shoppingListViewStateProvider(listKey)
            .select((a) => a.value?.pendingTotal),
        (_, _) => totalSelectChanges++,
      );

      // Смена валюты не инвалидирует производные провайдеры списка и обзора
      await container.read(currencyProvider.notifier).setCurrency(AppCurrency.rub);
      expect(
        identical(
          container.read(shoppingListViewStateProvider(listKey)).value,
          state1,
        ),
        isTrue,
      );
      expect(
        identical(
          container.read(shoppingListsOverviewProvider('fam_1')).value,
          overviewBefore,
        ),
        isTrue,
      );
      expect(fullViewChanges, 0);
      expect(totalSelectChanges, 0);

      // Смена группировки пересчитывает группы, но НЕ трогает syncedItems и pendingTotal
      container
          .read(shoppingListViewFilterProvider(listKey).notifier)
          .setGrouping(GroupingMode.tag);

      final syncedAfter =
          container.read(shoppingListSyncedItemsProvider(listKey)).value;
      final stateAfterGrouping =
          container.read(shoppingListViewStateProvider(listKey)).value;

      expect(identical(syncedAfter, syncedBefore), isTrue);
      expect(stateAfterGrouping?.grouping, GroupingMode.tag);
      expect(stateAfterGrouping?.pendingGroups.length, 2);
      expect(fullViewChanges, 1);
      expect(totalSelectChanges, 0);
    });
  });
}
