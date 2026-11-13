import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/core/localization/app_localizations_ext.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_sliver_app_bar.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';

Widget buildTestApp({
  required Widget child,
  Locale locale = const Locale('ru'),
  double textScaleFactor = 1.3,
  double screenWidth = 375.0,
}) {
  return ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(
        size: Size(screenWidth, 812),
        textScaler: TextScaler.linear(textScaleFactor),
      ),
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: screenWidth,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('ShoppingListCard handles long Russian strings with textScaleFactor 1.3',
      (tester) async {
    final testList = ShoppingList(
      id: 'list_long',
      familyId: 'family_123',
      name: 'Огромный список покупок к новогоднему семейному праздничному ужину на 20 человек',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      buildTestApp(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: ShoppingListCard(
            list: testList,
            totalItems: 88,
            purchasedItems: 42,
            totalCost: 14890.50,
            authorAvatarIndices: const [0, 1, 2],
            onTap: () {},
            onEdit: () {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'ShoppingListCard must not throw overflow errors with long Russian labels at 1.3 text scale');
  });

  testWidgets('ShoppingItemTile handles long Russian names, notes, store, tag, and author with textScaleFactor 1.3',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: ShoppingItemTile(
            name: 'Органический цельнозерновой безглютеновый хлеб из пророщенных зерен ржи с кунжутом',
            store: StoreType.other,
            storeName: 'Гипермаркет Ашан Сити ТЦ Капитолий',
            quantity: 125,
            status: ShoppingItemStatus.planned,
            tagName: 'Специальное диетическое и органическое питание',
            tagColor: 0xFF2196F3,
            estimatedPrice: 9999.99,
            note: 'Обязательно проверить дату изготовления на заднем торце упаковки',
            addedBy: 'Константин Константинопольский',
            authorIcon: Icons.face_rounded,
            onTap: () {},
            onToggle: () {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'ShoppingItemTile must not throw overflow errors with long Russian content at 1.3 text scale');
  });

  testWidgets('BottomNavigationBar renders Russian tabs without overflow at textScaleFactor 1.3',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        child: Builder(
          builder: (context) {
            final bottomInset = MediaQuery.of(context).viewPadding.bottom;
            final safeBottom = bottomInset > 0 ? 12.0 : 6.0;

            return Container(
              color: Colors.white,
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1.0,
                child: Padding(
                  padding: EdgeInsets.only(top: 4, bottom: safeBottom),
                  child: SizedBox(
                    height: 38,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.checklist_rounded, size: 19),
                              const SizedBox(height: 1),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    context.l10n.tabList,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10.0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.bar_chart_rounded, size: 19),
                              const SizedBox(height: 1),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    context.l10n.tabStats,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10.0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.person_rounded, size: 19),
                              const SizedBox(height: 1),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    context.l10n.tabProfile,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10.0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'Bottom nav bar must not throw overflow at 1.3 text scale');

    final containerSize = tester.getSize(find.byType(Container).first);
    expect(containerSize.height, lessThan(70.0),
        reason: 'Bottom nav bar height must be compact and not expand to full screen');
  });

  testWidgets('ShoppingListFilterBar handles Russian grouping, filter pills, and price at textScaleFactor 1.3',
      (tester) async {
    final sampleItems = <ShoppingItem>[
      ShoppingItem(
        id: '1',
        listId: 'list_1',
        familyId: 'family_1',
        name: 'Молоко',
        storeKey: 'walmart',
        quantity: 2,
        estimatedPrice: 3.50,
        addedBy: 'user_1',
        updatedAt: DateTime.now(),
      ),
    ];

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: ShoppingListFilterBar(
          items: sampleItems,
          allStores: const [],
          currentGrouping: GroupingMode.store,
          onGroupingChanged: (_) {},
          selectedStores: const {'walmart', 'kroger', 'custom_store_1'},
          selectedTags: const {'dairy', 'bakery'},
          selectedAuthors: const {'user_1', 'user_2'},
          onStoresChanged: (_) {},
          onTagsChanged: (_) {},
          onAuthorsChanged: (_) {},
          onResetFilters: () {},
          totalListPrice: 12450.99,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'ShoppingListFilterBar must not throw overflow at 1.3 text scale');
  });

  testWidgets('ShoppingListSliverAppBar handles long Russian title without overflow at textScaleFactor 1.3',
      (tester) async {
    final longNamedList = ShoppingList(
      id: 'list_123',
      familyId: 'family_123',
      name: 'Огромный список покупок к новогоднему семейному праздничному ужину на 20 человек',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: CustomScrollView(
          slivers: [
            ShoppingListSliverAppBar(
              shoppingList: longNamedList,
              onNavigateBack: () {},
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'ShoppingListSliverAppBar must not throw overflow at 1.3 text scale');
  });

  testWidgets('SmartActionDock handles long Russian tags, store names, and input at textScaleFactor 1.3',
      (tester) async {
    final controller = TextEditingController(text: 'Длинное наименование товара на русском языке');
    final focusNode = FocusNode();

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SmartActionDock(
              controller: controller,
              focusNode: focusNode,
              hasInlineText: true,
              isInlineAddFocused: true,
              quickQuantity: 15,
              quickStoreName: 'Гипермаркет Ашан Сити ТЦ Капитолий',
              quickTag: const ItemTag(
                id: 'tag_1',
                name: 'Специальное диетическое питание',
                colorValue: 0xFF4CAF50,
              ),
              onQuantityChanged: (_) {},
              onStoreChanged: (_) {},
              onTagChanged: (_) {},
              onResetAll: () {},
              onQuickAdd: (_) {},
              onOpenFullForm: () {},
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'SmartActionDock must not throw overflow at 1.3 text scale');
  });

  testWidgets('SwipeableShoppingListCard handles swiping and Russian action labels at textScaleFactor 1.3',
      (tester) async {
    final list = ShoppingList(
      id: 'list_swipe',
      familyId: 'family_1',
      name: 'Список покупок с очень длинным названием для проверки свайпа',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: SwipeableShoppingListCard(
          list: list,
          totalItems: 10,
          purchasedItems: 5,
          totalCost: 150.0,
          authorAvatarIndices: const [1],
          isDone: false,
          onToggle: () {},
          onDelete: () {},
          onTap: () {},
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Swipe right to reveal "Куплено"
    await tester.drag(find.byType(SwipeableShoppingListCard), const Offset(100, 0));
    await tester.pump();

    expect(tester.takeException(), isNull,
        reason: 'SwipeableShoppingListCard right swipe must not overflow at 1.3 text scale');

    // Swipe left to reveal "Удалить"
    await tester.drag(find.byType(SwipeableShoppingListCard), const Offset(-200, 0));
    await tester.pump();

    expect(tester.takeException(), isNull,
        reason: 'SwipeableShoppingListCard left swipe must not overflow at 1.3 text scale');
  });

  testWidgets('SwipeableShoppingItemTile handles swiping and Russian action labels at textScaleFactor 1.3',
      (tester) async {
    final item = ShoppingItem(
      id: 'item_swipe',
      listId: 'list_1',
      familyId: 'family_1',
      name: 'Органический шоколадный десерт с фундуком и карамелью',
      storeKey: 'walmart',
      quantity: 3,
      estimatedPrice: 12.99,
      addedBy: 'Константин',
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: SwipeableShoppingItemTile(
          item: item,
          onToggle: () {},
          onDelete: () {},
          onTap: () {},
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Swipe right
    await tester.drag(find.byType(SwipeableShoppingItemTile), const Offset(100, 0));
    await tester.pump();

    expect(tester.takeException(), isNull,
        reason: 'SwipeableShoppingItemTile right swipe must not overflow at 1.3 text scale');

    // Swipe left
    await tester.drag(find.byType(SwipeableShoppingItemTile), const Offset(-200, 0));
    await tester.pump();

    expect(tester.takeException(), isNull,
        reason: 'SwipeableShoppingItemTile left swipe must not overflow at 1.3 text scale');
  });
}
