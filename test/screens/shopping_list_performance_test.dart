import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/chips/store_badge.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/providers/shopping_list_providers.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_lists_overview_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';

class _PerfTagsNotifier extends CustomTagsNotifier {
  _PerfTagsNotifier(this.initial);
  final List<ItemTag> initial;

  @override
  List<ItemTag> build() => initial;
}

class _PerfStoreRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

void main() {
  const familyId = 'fam_perf';
  const listId = 'list_perf_250';
  const listKey = (familyId: familyId, listId: listId);

  const stores = [
    AppStore(id: 'walmart', name: 'Walmart', colorValue: 0xFF337EA9),
    AppStore(id: 'kroger', name: 'Kroger', colorValue: 0xFF9065B0),
    AppStore(id: 'vkusvill', name: 'ВкусВилл', colorValue: 0xFF448361),
  ];

  const tags = [
    ItemTag(id: 't_dairy', name: 'Молочное', colorValue: 0xFF337EA9),
    ItemTag(id: 't_produce', name: 'Овощи', colorValue: 0xFF448361),
    ItemTag(id: 't_bakery', name: 'Выпечка', colorValue: 0xFFD9730D),
  ];

  List<ShoppingItem> generateItems({int count = 250, int listBuckets = 1}) {
    final storeKeys = ['walmart', 'kroger', 'ВкусВилл', ''];
    final authors = ['Аня', 'Борис', 'Мария'];
    final now = DateTime(2026, 7, 1, 12, 0);

    return List<ShoppingItem>.generate(count, (i) {
      final tag = (i % 4 == 3) ? null : tags[i % tags.length];
      final targetListId =
          listBuckets == 1 ? listId : 'list_${(i % listBuckets) + 1}';
      return ShoppingItem(
        id: 'item_$i',
        listId: targetListId,
        familyId: familyId,
        name: 'Товар ${i.toString().padLeft(3, '0')}',
        quantity: (i % 3) + 1,
        storeKey: storeKeys[i % storeKeys.length],
        estimatedPrice: 10.0 + (i % 20),
        tagId: tag?.id,
        tagName: tag?.name,
        tagColor: tag?.colorValue,
        isDone: i >= 180,
        addedBy: authors[i % authors.length],
        authorAvatarIndex: i % 8,
        updatedAt: now.subtract(Duration(minutes: i)),
      );
    });
  }

  group('250+ Item Shopping List Performance Tests', () {
    test('computeShoppingListViewState обрабатывает 250 позиций по всем режимам группировки',
        () {
      final rawItems = generateItems(count: 250);
      final tagsMap = {for (final t in tags) t.id: t};
      final synced = syncShoppingItemsMetadata(
        items: rawItems,
        tagsMap: tagsMap,
        storeRenames: const {},
        allStores: stores,
      );

      final sw = Stopwatch()..start();
      final noneState = computeShoppingListViewState(
        syncedItems: synced,
        filter: const ShoppingListViewFilter(grouping: GroupingMode.none),
        allStores: stores,
        storeRenames: const {},
        tagsMap: tagsMap,
      );
      final tagState = computeShoppingListViewState(
        syncedItems: synced,
        filter: const ShoppingListViewFilter(grouping: GroupingMode.tag),
        allStores: stores,
        storeRenames: const {},
        tagsMap: tagsMap,
      );
      final storeState = computeShoppingListViewState(
        syncedItems: synced,
        filter: const ShoppingListViewFilter(grouping: GroupingMode.store),
        allStores: stores,
        storeRenames: const {},
        tagsMap: tagsMap,
      );
      sw.stop();

      expect(noneState.visibleItems.length, 250);
      expect(noneState.pendingItems.length, 180);
      expect(noneState.purchasedItems.length, 70);
      expect(noneState.pendingGroups, isEmpty);

      expect(tagState.pendingGroups.length, 4); // 3 тега + без тега
      expect(
        tagState.pendingGroups.fold<int>(0, (sum, g) => sum + g.items.length),
        180,
      );

      expect(storeState.pendingGroups.length, 4); // 3 магазина + без магазина
      expect(
        storeState.pendingGroups.fold<int>(0, (sum, g) => sum + g.items.length),
        180,
      );
      expect(tagState.pendingTotal, closeTo(noneState.pendingTotal, 1e-6));
      expect(storeState.pendingTotal, closeTo(noneState.pendingTotal, 1e-6));

      // Три прогона (none + tag + store) по 250 позициям должны выполняться за миллисекунды
      expect(sw.elapsedMilliseconds, lessThan(250));
    });

    testWidgets(
        'SingleShoppingListScreen плавно скроллит 250 позиций, кэширует суммы/группы и не пересчитывает их при вводе в SmartActionDock',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final items = generateItems(count: 250);
      final list = ShoppingList(
        id: listId,
        familyId: familyId,
        name: 'Большой список (250)',
        createdBy: 'uid_1',
        createdAt: DateTime(2026, 7, 1),
        updatedAt: DateTime(2026, 7, 1),
      );

      final container = ProviderContainer(
        overrides: [
          itemsByListStreamProvider(listKey)
              .overrideWith((ref) => Stream.value(items)),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          familyMembersStreamProvider.overrideWith(
            (ref) => Stream.value(const <Map<String, dynamic>>[]),
          ),
          firestoreSyncMetaStreamProvider
              .overrideWith((ref) => Stream.value(const FirestoreSyncMeta())),
          customTagsProvider.overrideWith(() => _PerfTagsNotifier(tags)),
          allStoresProvider.overrideWithValue(stores),
          storeRenamesProvider.overrideWith(_PerfStoreRenamesNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: SingleShoppingListScreen(shoppingList: list),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('list_more_actions_button')), findsNothing);
      expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SmartActionDock),
          matching: find.byIcon(Icons.mic_none_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SmartActionDock),
          matching: find.byIcon(Icons.qr_code_scanner_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SmartActionDock),
          matching: find.byIcon(Icons.open_in_full_rounded),
        ),
        findsOneWidget,
      );
      expect(find.text('(180)'), findsOneWidget);
      // Секция «Куплено (70)» находится ниже 180 позиций и строится лениво при скролле
      expect(find.text('(70)'), findsNothing);
      expect(find.byType(SwipeableShoppingItemTile), findsWidgets);

      final initialState =
          container.read(shoppingListViewStateProvider(listKey)).value;
      expect(initialState, isNotNull);
      expect(initialState!.pendingItems.length, 180);
      expect(initialState.purchasedItems.length, 70);

      var recomputeNotifications = 0;
      container.listen(
        shoppingListViewStateProvider(listKey),
        (_, _) => recomputeNotifications++,
      );

      // Ввод в док и изменение быстрого количества НЕ должны триггерить перерасчёт провайдера списка
      await tester.tap(
        find.descendant(
          of: find.byType(SmartActionDock),
          matching: find.byType(TextField),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byType(SmartActionDock),
          matching: find.byType(TextField),
        ),
        'Сыр творожный',
      );
      await tester.pumpAndSettle();

      final dockAddBtn = find.descendant(
        of: find.byType(SmartActionDock),
        matching: find.byWidgetPredicate(
          (w) => w is Icon && w.icon == Icons.add_rounded && w.size == 15,
        ),
      );
      await tester.tap(dockAddBtn);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SmartActionDock),
          matching: find.text('2 шт.'),
        ),
        findsOneWidget,
      );
      expect(recomputeNotifications, 0);
      expect(
        identical(
          container.read(shoppingListViewStateProvider(listKey)).value,
          initialState,
        ),
        isTrue,
      );

      // Убираем фокус с дока, чтобы проверить прокрутку и группировки на 250 позициях
      await tester.tapAt(const Offset(200, 120));
      await tester.pumpAndSettle();

      // Прокручиваем длинный список вниз и обратно к началу
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -1400),
        2500,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 2000),
        4000,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Переключаем группировку по тегам и по магазинам
      container
          .read(shoppingListViewFilterProvider(listKey).notifier)
          .setGrouping(GroupingMode.tag);
      await tester.pumpAndSettle();
      expect(find.text('Выпечка'), findsWidgets);
      expect(
        container
            .read(shoppingListViewStateProvider(listKey))
            .value
            ?.pendingGroups
            .length,
        4,
      );
      expect(tester.takeException(), isNull);

      container
          .read(shoppingListViewFilterProvider(listKey).notifier)
          .setGrouping(GroupingMode.store);
      await tester.pumpAndSettle();
      expect(find.text('Kroger'), findsWidgets);
      expect(
        container
            .read(shoppingListViewStateProvider(listKey))
            .value
            ?.pendingGroups
            .length,
        4,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'ShoppingListsOverviewScreen кэширует агрегаты по 12 спискам (250 товаров) и плавно скроллится',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final items = generateItems(count: 250, listBuckets: 10);
      final now = DateTime(2026, 7, 1);
      final lists = [
        for (var i = 1; i <= 10; i++)
          ShoppingList(
            id: 'list_$i',
            familyId: familyId,
            name: 'Список №$i',
            createdBy: 'uid_1',
            createdAt: now,
            updatedAt: now.subtract(Duration(hours: i)),
          ),
        ShoppingList(
          id: 'arch_1',
          familyId: familyId,
          name: 'Архивный 1',
          createdBy: 'uid_1',
          isArchived: true,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          currentFamilyIdProvider.overrideWithValue(familyId),
          shoppingListsStreamProvider(familyId)
              .overrideWith((ref) => Stream.value(lists)),
          familyAllItemsStreamProvider(familyId)
              .overrideWith((ref) => Stream.value(items)),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          familyMembersStreamProvider.overrideWith(
            (ref) => Stream.value(const <Map<String, dynamic>>[]),
          ),
          firestoreSyncMetaStreamProvider
              .overrideWith((ref) => Stream.value(const FirestoreSyncMeta())),
          customTagsProvider.overrideWith(() => _PerfTagsNotifier(tags)),
          allStoresProvider.overrideWithValue(stores),
          storeRenamesProvider.overrideWith(_PerfStoreRenamesNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: ShoppingListsOverviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SwipeableShoppingListCard), findsWidgets);

      final overview = container.read(shoppingListsOverviewProvider(familyId)).value;
      expect(overview, isNotNull);
      expect(overview!.activeLists.length, 10);
      expect(overview.archivedLists.length, 1);
      expect(
        overview.summariesByListId.values.fold<int>(
          0,
          (sum, s) => sum + s.totalItems,
        ),
        250,
      );

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -800),
        1800,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'StoreBadge skips Opacity saveLayer when muted and skips provider watch when storeNameAlreadySynced is true',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        final container = ProviderContainer(
          overrides: [
            allStoresProvider.overrideWithValue(const <AppStore>[
              AppStore(id: 'renamed', name: 'NewStore'),
            ]),
            storeRenamesProvider.overrideWith(_PerfStoreRenamesNotifier.new),
          ],
        );
        addTearDown(container.dispose);
        container
            .read(storeRenamesProvider.notifier)
            .recordRename('OldStore', 'NewStore');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: Scaffold(
                body: Column(
                  children: [
                    StoreBadge(
                      store: StoreType.other,
                      storeName: 'OldStore',
                      muted: true,
                      storeNameAlreadySynced: true,
                    ),
                    StoreBadge(
                      store: StoreType.other,
                      storeName: 'OldStore',
                      muted: true,
                      storeNameAlreadySynced: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Opacity), findsNothing);
        expect(find.text('OldStore'), findsOneWidget);
        expect(find.text('NewStore'), findsOneWidget);

        final syncedDoneItem = ShoppingItem(
          id: 'done_1',
          listId: listId,
          familyId: familyId,
          name: 'Кефир',
          storeKey: 'Walmart',
          quantity: 1,
          isDone: true,
          addedBy: 'Аня',
          updatedAt: DateTime(2026, 7, 1, 12, 0),
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: Scaffold(
                body: SwipeableShoppingItemTile(
                  item: syncedDoneItem,
                  metadataAlreadySynced: true,
                  onToggle: () {},
                  onDelete: () {},
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Opacity), findsNothing);
        final tile = tester.widget<ShoppingItemTile>(
          find.byType(ShoppingItemTile),
        );
        expect(tile.storeNameAlreadySynced, isTrue);
        final badge = tester.widget<StoreBadge>(find.byType(StoreBadge));
        expect(badge.storeNameAlreadySynced, isTrue);
      },
    );
  });
}
