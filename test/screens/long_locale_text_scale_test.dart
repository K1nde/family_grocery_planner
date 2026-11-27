import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:family_grocery_planner/core/localization/app_localizations_ext.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/utils/invite_link_parser.dart';
import 'package:family_grocery_planner/features/family/presentation/screens/invite_screen.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/chips/store_badge.dart';
import 'package:family_grocery_planner/ui/components/feedback/app_snackbar.dart';
import 'package:family_grocery_planner/ui/components/feedback/sync_status_banner.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_properties_card.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_filter_popover.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_sliver_app_bar.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/theme/app_scroll_physics.dart';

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

  testWidgets('ShoppingItemTile keeps 4 property slots aligned on one line with and without store/tag',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShoppingItemTile(
                name: 'Молоко',
                store: StoreType.walmart,
                storeName: 'Walmart',
                quantity: 2,
                status: ShoppingItemStatus.planned,
                tagName: 'Молочное',
                tagColor: 0xFF4CAF50,
                addedBy: 'Александр',
                authorIcon: Icons.face_rounded,
                isFirst: true,
                onTap: () {},
                onToggle: () {},
              ),
              ShoppingItemTile(
                name: 'Хлеб',
                store: StoreType.other,
                quantity: 1,
                status: ShoppingItemStatus.planned,
                isLast: true,
                onTap: () {},
                onToggle: () {},
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'ShoppingItemTile 4-column property row must not overflow at 1.3 text scale');

    expect(find.text('Walmart'), findsOneWidget);
    expect(find.text('Молочное'), findsOneWidget);
    expect(find.text('2 шт.'), findsOneWidget);
    expect(find.byTooltip('Александр'), findsOneWidget);

    expect(find.text('Без магазина'), findsNothing);
    expect(find.text('Без тега'), findsNothing);
    expect(find.text('—'), findsNothing);
    expect(find.byType(StoreOffIcon), findsOneWidget);
    expect(find.byIcon(Icons.label_off_outlined), findsOneWidget);
    expect(find.text('1 шт.'), findsOneWidget);
    expect(find.byTooltip('Член семьи'), findsOneWidget);

    final tiles = find.byType(ShoppingItemTile);
    expect(tiles, findsNWidgets(2));

    final tile1Store = tester.getRect(
      find.descendant(of: tiles.at(0), matching: find.text('Walmart')).first,
    );
    final tile1StoreSlot = tester.getRect(
      find.ancestor(of: find.text('Walmart'), matching: find.byType(Container)).first,
    );
    final tile1TagSlot = tester.getRect(
      find.ancestor(of: find.text('Молочное'), matching: find.byType(Container)).first,
    );
    final tile1QtySlot = tester.getRect(
      find.ancestor(of: find.text('2 шт.'), matching: find.byType(Container)).first,
    );
    final tile1AuthorSlot = tester.getRect(find.byTooltip('Александр'));
    expect(tile1AuthorSlot.size, const Size(24, 24));

    final tile2StoreSlot = tester.getRect(
      find
          .ancestor(
            of: find.byType(StoreOffIcon),
            matching: find.byType(Container),
          )
          .first,
    );
    final tile2TagSlot = tester.getRect(
      find
          .ancestor(
            of: find.byIcon(Icons.label_off_outlined),
            matching: find.byType(Container),
          )
          .first,
    );
    final tile2QtySlot = tester.getRect(
      find.ancestor(of: find.text('1 шт.'), matching: find.byType(Container)).first,
    );
    final tile2AuthorSlot = tester.getRect(find.byTooltip('Член семьи'));
    expect(tile2AuthorSlot.size, const Size(24, 24));

    // Single horizontal row: strictly left-to-right on the same Y band
    expect(tile1Store.top, greaterThanOrEqualTo(tile1StoreSlot.top));
    expect(tile1StoreSlot.right, lessThan(tile1TagSlot.left));
    expect(tile1TagSlot.right, lessThan(tile1QtySlot.left));
    expect(tile1QtySlot.right, lessThan(tile1AuthorSlot.left));

    expect((tile1StoreSlot.center.dy - tile1TagSlot.center.dy).abs(), lessThan(2.0));
    expect((tile1TagSlot.center.dy - tile1QtySlot.center.dy).abs(), lessThan(2.0));
    expect((tile1QtySlot.center.dy - tile1AuthorSlot.center.dy).abs(), lessThan(2.0));

    expect(tile2StoreSlot.right, lessThan(tile2TagSlot.left));
    expect(tile2TagSlot.right, lessThan(tile2QtySlot.left));
    expect(tile2QtySlot.right, lessThan(tile2AuthorSlot.left));

    expect((tile2StoreSlot.center.dy - tile2TagSlot.center.dy).abs(), lessThan(2.0));
    expect((tile2TagSlot.center.dy - tile2QtySlot.center.dy).abs(), lessThan(2.0));
    expect((tile2QtySlot.center.dy - tile2AuthorSlot.center.dy).abs(), lessThan(2.0));

    // Identical X coordinates and widths across both cards
    expect(tile1StoreSlot.left, closeTo(tile2StoreSlot.left, 0.5));
    expect(tile1StoreSlot.width, closeTo(tile2StoreSlot.width, 0.5));
    expect(tile1TagSlot.left, closeTo(tile2TagSlot.left, 0.5));
    expect(tile1TagSlot.width, closeTo(tile2TagSlot.width, 0.5));
    expect(tile1QtySlot.left, closeTo(tile2QtySlot.left, 0.5));
    expect(tile1QtySlot.width, closeTo(tile2QtySlot.width, 0.5));
    expect(tile1AuthorSlot.left, closeTo(tile2AuthorSlot.left, 0.5));
    expect(tile1AuthorSlot.width, closeTo(tile2AuthorSlot.width, 0.5));
  });

  testWidgets('ShoppingItemTile renders 4-digit quantity and 8-char store/tag cleanly',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 1.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: ShoppingItemTile(
            name: 'Вода бутилированная',
            store: StoreType.other,
            storeName: 'АшанСити',
            quantity: 9999,
            status: ShoppingItemStatus.planned,
            tagName: 'Органика',
            tagColor: 0xFF4CAF50,
            addedBy: 'Александр',
            authorIcon: Icons.face_rounded,
            isFirst: true,
            isLast: true,
            onTap: () {},
            onToggle: () {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('АшанСити'), findsOneWidget);
    expect(find.text('Органика'), findsOneWidget);
    expect(find.text('9999 шт.'), findsOneWidget);

    final storeSlot = tester.getRect(
      find.ancestor(of: find.text('АшанСити'), matching: find.byType(Container)).first,
    );
    final qtySlot = tester.getRect(
      find.ancestor(of: find.text('9999 шт.'), matching: find.byType(Container)).first,
    );
    expect(qtySlot.width, closeTo(storeSlot.width, 0.5));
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

  testWidgets('NotionUndoToast renders long Russian message and undo action without overflow at textScaleFactor 1.3',
      (tester) async {
    var undoTriggered = false;

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showAppSnackBar(
                context,
                'Список удален: Очень длинное название семейного списка продуктов на выходные',
                actionLabel: context.l10n.undoAction,
                onPressed: () {
                  undoTriggered = true;
                },
              );
            },
            child: const Text('Trigger'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(tester.takeException(), isNull,
        reason: 'NotionUndoToast must not throw overflow at 1.3 text scale');
    expect(find.text('Отменить'), findsOneWidget);

    final progressFinder = find.byKey(const ValueKey('undo_toast_progress_bar'));
    expect(progressFinder, findsOneWidget);
    final initialFactor =
        tester.widget<FractionallySizedBox>(progressFinder).widthFactor!;

    await tester.pump(const Duration(milliseconds: 1500));
    final updatedFactor =
        tester.widget<FractionallySizedBox>(progressFinder).widthFactor!;
    expect(updatedFactor, lessThan(initialFactor));

    await tester.tap(find.text('Отменить'));
    await tester.pumpAndSettle();

    expect(undoTriggered, isTrue);
    expect(find.text('Отменить'), findsNothing);
  });

  testWidgets(
      'SyncStatusBanner renders offline and syncing states in Russian without overflow at textScaleFactor 1.3',
      (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SyncStatusBanner(statusOverride: SyncStatus.offline),
            SyncStatusBanner(statusOverride: SyncStatus.syncing),
            SyncStatusBanner(statusOverride: SyncStatus.synced),
          ],
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(tester.takeException(), isNull,
        reason: 'SyncStatusBanner must not throw overflow at 1.3 text scale');
    expect(find.text('Нет сети · изменения сохранены'), findsOneWidget);
    expect(find.text('Синхронизация изменений…'), findsOneWidget);
  });

  test('InviteLinkParser extracts 6-char invite codes from URIs and share messages', () {
    expect(
      InviteLinkParser.extractInviteCode(Uri.parse('sambag://join?code=k4t9lz')),
      equals('K4T9LZ'),
    );
    expect(
      InviteLinkParser.extractInviteCode(Uri.parse('sambag://join/Ab12Cd')),
      equals('AB12CD'),
    );
    expect(
      InviteLinkParser.extractInviteCode(Uri.parse('/join/Xy98Zw')),
      equals('XY98ZW'),
    );
    expect(
      InviteLinkParser.extractFromRaw(
        'Присоединяйтесь к нашей семье!\nОткройте ссылку: sambag://join?code=q7w8e9\nИли введите код: Q7W8E9',
      ),
      equals('Q7W8E9'),
    );
    expect(InviteLinkParser.extractFromRaw('m3n4p5'), equals('M3N4P5'));
    expect(InviteLinkParser.extractFromRaw('https://example.com'), isNull);
  });

  testWidgets(
      'InviteScreen with QR code and Share CTA renders in Russian without overflow at textScaleFactor 1.3',
      (tester) async {
    final family = Family(
      id: 'fam_qr',
      name: 'Очень большая дружная семья Константинопольских на выходных',
      ownerId: 'user_1',
      memberIds: const ['user_1'],
      inviteCode: 'K4T9LZ',
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360,
        child: InviteScreen(family: family),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'InviteScreen must not throw overflow at 1.3 text scale');
    expect(find.text('Пригласить в семью'), findsOneWidget);
    expect(find.text('K4T9LZ'), findsOneWidget);
    expect(find.text('Поделиться ссылкой'), findsOneWidget);
  });

  testWidgets(
      'Renaming a tag and store automatically updates SwipeableShoppingItemTile and NotionFilterPopover',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(customStoresProvider.notifier).addStore('СтарыйМ');
    await container.read(customTagsProvider.notifier).addTag('СтарыйТ', 0xFF337EA9);
    final createdTag = container
        .read(customTagsProvider)
        .firstWhere((t) => t.name == 'СтарыйТ');
    final initialStores = container.read(allStoresProvider);

    final syncedItem = ShoppingItem(
      id: 'item_sync_1',
      listId: 'list_1',
      familyId: 'family_1',
      name: 'Творог зерненый',
      storeKey: 'СтарыйМ',
      tagId: createdTag.id,
      tagName: 'СтарыйТ',
      tagColor: 0xFF337EA9,
      quantity: 2,
      addedBy: 'Александр',
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            textScaler: TextScaler.linear(1.0),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwipeableShoppingItemTile(
                    item: syncedItem,
                    onToggle: () {},
                    onDelete: () {},
                    onTap: () {},
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 360,
                    child: NotionFilterPopover(
                      items: [syncedItem],
                      allStores: initialStores,
                      maxHeight: 360,
                      selectedStores: const {'старыйм'},
                      selectedTags: {createdTag.id},
                      onStoresChanged: (_) {},
                      onTagsChanged: (_) {},
                      onAuthorsChanged: (_) {},
                      onResetAll: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('СтарыйМ'), findsNWidgets(2));
    expect(find.text('СтарыйТ'), findsNWidgets(2));
    expect(find.text('НовыйМаг'), findsNothing);
    expect(find.text('НовыйТег'), findsNothing);

    await container
        .read(customTagsProvider.notifier)
        .updateTag(createdTag.copyWith(name: 'НовыйТег', colorValue: 0xFF448361));
    await container.read(customStoresProvider.notifier).renameStore(
          oldName: 'СтарыйМ',
          newName: 'НовыйМаг',
        );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('НовыйМаг'), findsNWidgets(2));
    expect(find.text('НовыйТег'), findsNWidgets(2));
    expect(find.text('СтарыйМ'), findsNothing);
    expect(find.text('СтарыйТ'), findsNothing);
  });

  testWidgets(
      'Multi-step store rename persists across fresh ProviderContainer and updates StoreBadge, SwipeableShoppingItemTile, and NotionFilterPopover',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final initialContainer = ProviderContainer();
    await initialContainer.read(customStoresProvider.notifier).addStore('Маг1');
    await initialContainer.read(customStoresProvider.notifier).renameStore(
          oldName: 'Маг1',
          newName: 'Маг2',
        );
    await initialContainer.read(customStoresProvider.notifier).renameStore(
          oldName: 'Маг2',
          newName: 'Маг3',
        );
    initialContainer.dispose();

    // Новый ProviderContainer имитирует перезапуск приложения (in-memory стейт пуст)
    final restartedContainer = ProviderContainer();
    addTearDown(restartedContainer.dispose);
    restartedContainer.read(customStoresProvider);
    restartedContainer.read(storeRenamesProvider);
    await tester.pump(const Duration(milliseconds: 50));

    final itemWithOriginalStore = ShoppingItem(
      id: 'item_restart_1',
      listId: 'list_1',
      familyId: 'family_1',
      name: 'Сыр твёрдый',
      storeKey: 'Маг1',
      quantity: 1,
      addedBy: 'Александр',
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: restartedContainer,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            textScaler: TextScaler.linear(1.0),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StoreBadge(
                    store: StoreType.other,
                    storeName: 'Маг1',
                  ),
                  SwipeableShoppingItemTile(
                    item: itemWithOriginalStore,
                    onToggle: () {},
                    onDelete: () {},
                    onTap: () {},
                  ),
                  SizedBox(
                    height: 300,
                    child: NotionFilterPopover(
                      items: [itemWithOriginalStore],
                      allStores: restartedContainer.read(allStoresProvider),
                      maxHeight: 300,
                      selectedStores: const {'маг1'},
                      onStoresChanged: (_) {},
                      onTagsChanged: (_) {},
                      onAuthorsChanged: (_) {},
                      onResetAll: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Маг3'), findsNWidgets(3));
    expect(find.text('Маг1'), findsNothing);
    expect(find.text('Маг2'), findsNothing);
  });

  testWidgets(
      'Single custom store heals orphaned custom storeKey when renames history is empty',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'pref_custom_stores': ['МагНовый'],
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final orphanedItem = ShoppingItem(
      id: 'item_orphan_1',
      listId: 'list_1',
      familyId: 'family_1',
      name: 'Масло сливочное',
      storeKey: 'МагСтарый',
      quantity: 1,
      addedBy: 'Александр',
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 812),
            textScaler: TextScaler.linear(1.0),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StoreBadge(
                    store: StoreType.other,
                    storeName: 'МагСтарый',
                  ),
                  SwipeableShoppingItemTile(
                    item: orphanedItem,
                    onToggle: () {},
                    onDelete: () {},
                    onTap: () {},
                  ),
                  SizedBox(
                    height: 300,
                    child: NotionFilterPopover(
                      items: [orphanedItem],
                      allStores: container.read(allStoresProvider),
                      maxHeight: 300,
                      onStoresChanged: (_) {},
                      onTagsChanged: (_) {},
                      onAuthorsChanged: (_) {},
                      onResetAll: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('МагНовый'), findsNWidgets(3));
    expect(find.text('МагСтарый'), findsNothing);
  });

  testWidgets(
      'ItemFormPropertiesCard store and tag option grids keep identical chip positions and sizes across selections',
      (tester) async {
    final tag1 = ItemTag(
      id: 'tag_dairy',
      name: 'Молочное',
      colorValue: ItemTag.presetColorValues[0],
    );
    final tag2 = ItemTag(
      id: 'tag_veg',
      name: 'Овощи',
      colorValue: ItemTag.presetColorValues[1],
    );
    final tag3 = ItemTag(
      id: 'tag_long',
      name: 'Органика',
      colorValue: ItemTag.presetColorValues[2],
    );

    SharedPreferences.setMockInitialValues({
      'pref_custom_stores': ['Walmart', 'Kroger', 'Магнит', 'АшанСити'],
      'pref_custom_tags': [tag1.toJson(), tag2.toJson(), tag3.toJson()],
    });

    final controller = ItemFormController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 1.3,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) =>
                ItemFormPropertiesCard(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // 1. Store options grid: open, measure rects, select Walmart, reopen, compare
    await tester.tap(find.byIcon(Icons.storefront_outlined).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final storeKeys = [
      const ValueKey('store_option_none'),
      const ValueKey('store_option_Walmart'),
      const ValueKey('store_option_Kroger'),
      const ValueKey('store_option_Магнит'),
      const ValueKey('store_option_АшанСити'),
    ];
    final initialStoreRects = {
      for (final key in storeKeys) key: tester.getRect(find.byKey(key)),
    };

    // Equal height across all store cells and aligned 3-column grid geometry
    for (final rect in initialStoreRects.values) {
      expect(rect.height, closeTo(36.0, 0.01));
    }
    expect(
      initialStoreRects[const ValueKey('store_option_none')]!.top,
      equals(initialStoreRects[const ValueKey('store_option_Walmart')]!.top),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_Walmart')]!.top,
      equals(initialStoreRects[const ValueKey('store_option_Kroger')]!.top),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_none')]!.width,
      closeTo(
        initialStoreRects[const ValueKey('store_option_Walmart')]!.width,
        0.5,
      ),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_Walmart')]!.width,
      closeTo(
        initialStoreRects[const ValueKey('store_option_Kroger')]!.width,
        0.5,
      ),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_Магнит')]!.top,
      greaterThan(initialStoreRects[const ValueKey('store_option_none')]!.top),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_Магнит')]!.top,
      equals(initialStoreRects[const ValueKey('store_option_АшанСити')]!.top),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_Магнит')]!.left,
      closeTo(
        initialStoreRects[const ValueKey('store_option_none')]!.left,
        0.5,
      ),
    );
    expect(
      initialStoreRects[const ValueKey('store_option_АшанСити')]!.left,
      closeTo(
        initialStoreRects[const ValueKey('store_option_Walmart')]!.left,
        0.5,
      ),
    );

    await tester.tap(find.byKey(const ValueKey('store_option_Walmart')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Reopen Store selector with Walmart selected
    await tester.tap(find.byIcon(Icons.storefront_outlined).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final key in storeKeys) {
      expect(
        tester.getRect(find.byKey(key)),
        equals(initialStoreRects[key]),
        reason: 'Store option $key must not shift position or size on selection',
      );
    }

    // Select custom store, reopen, and verify rects again
    await tester.tap(find.byKey(const ValueKey('store_option_АшанСити')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.storefront_outlined).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final key in storeKeys) {
      expect(
        tester.getRect(find.byKey(key)),
        equals(initialStoreRects[key]),
        reason:
            'Store option $key must keep identical rect after custom store selection',
      );
    }

    // 2. Tag options grid: open, measure rects, select tag1, reopen, compare
    await tester.tap(find.byIcon(Icons.label_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final tagKeys = [
      const ValueKey('tag_option_none'),
      const ValueKey('tag_option_tag_dairy'),
      const ValueKey('tag_option_tag_veg'),
      const ValueKey('tag_option_tag_long'),
    ];
    final initialTagRects = {
      for (final key in tagKeys) key: tester.getRect(find.byKey(key)),
    };

    for (final rect in initialTagRects.values) {
      expect(rect.height, closeTo(36.0, 0.01));
    }
    expect(
      initialTagRects[const ValueKey('tag_option_none')]!.top,
      equals(initialTagRects[const ValueKey('tag_option_tag_dairy')]!.top),
    );
    expect(
      initialTagRects[const ValueKey('tag_option_tag_dairy')]!.top,
      equals(initialTagRects[const ValueKey('tag_option_tag_veg')]!.top),
    );
    expect(
      initialTagRects[const ValueKey('tag_option_none')]!.width,
      closeTo(
        initialTagRects[const ValueKey('tag_option_tag_dairy')]!.width,
        0.5,
      ),
    );
    expect(
      initialTagRects[const ValueKey('tag_option_tag_dairy')]!.width,
      closeTo(
        initialTagRects[const ValueKey('tag_option_tag_veg')]!.width,
        0.5,
      ),
    );
    expect(
      initialTagRects[const ValueKey('tag_option_tag_long')]!.top,
      greaterThan(initialTagRects[const ValueKey('tag_option_none')]!.top),
    );
    expect(
      initialTagRects[const ValueKey('tag_option_tag_long')]!.left,
      closeTo(initialTagRects[const ValueKey('tag_option_none')]!.left, 0.5),
    );
    expect(
      initialTagRects[const ValueKey('tag_option_tag_long')]!.width,
      closeTo(initialTagRects[const ValueKey('tag_option_none')]!.width, 0.5),
    );

    await tester.tap(find.byKey(const ValueKey('tag_option_tag_dairy')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Reopen Tag selector with Молочное selected
    await tester.tap(find.byIcon(Icons.label_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final key in tagKeys) {
      expect(
        tester.getRect(find.byKey(key)),
        equals(initialTagRects[key]),
        reason: 'Tag option $key must not shift position or size on selection',
      );
    }

    // Select Органика, reopen, and verify rects again
    await tester.tap(find.byKey(const ValueKey('tag_option_tag_long')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.label_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final key in tagKeys) {
      expect(
        tester.getRect(find.byKey(key)),
        equals(initialTagRects[key]),
        reason:
            'Tag option $key must keep identical rect after another tag selection',
      );
    }
  });

  testWidgets(
      'AppScrollBehavior renders and paints right-side RawScrollbar even with stacked vertical ScrollViews and skips horizontal scrollables',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 667),
          ),
          child: MaterialApp(
            scrollBehavior: const AppScrollBehavior(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  // Фоновая вкладка, как ShoppingListsOverviewScreen в Stack
                  IgnorePointer(
                    child: CustomScrollView(
                      key: const ValueKey('background_scroll_view'),
                      slivers: [
                        SliverList.builder(
                          itemCount: 15,
                          itemBuilder: (context, index) => SizedBox(
                            height: 60,
                            child: Text('Список $index'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Передний список товаров поверх, как SingleShoppingListScreen
                  ColoredBox(
                    color: Colors.white,
                    child: CustomScrollView(
                      key: const ValueKey('foreground_scroll_view'),
                      slivers: [
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 40,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: List.generate(
                                  10,
                                  (i) => SizedBox(
                                    width: 100,
                                    child: Text('Chip $i'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SliverList.builder(
                          itemCount: 25,
                          itemBuilder: (context, index) {
                            return ShoppingItemTile(
                              name: 'Товар $index',
                              store: StoreType.walmart,
                              storeName: 'Walmart',
                              quantity: 1,
                              status: ShoppingItemStatus.planned,
                              isFirst: index == 0,
                              isLast: index == 24,
                              onTap: () {},
                              onToggle: () {},
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final foregroundFinder = find.byKey(const ValueKey('foreground_scroll_view'));
    final foregroundScrollbarFinder = find.descendant(
      of: foregroundFinder,
      matching: find.byType(RawScrollbar),
    );
    expect(find.byType(RawScrollbar), findsNWidgets(2));
    expect(foregroundScrollbarFinder, findsOneWidget);

    final scrollbar = tester.widget<RawScrollbar>(foregroundScrollbarFinder);
    expect(scrollbar.thickness, 4.0);
    expect(scrollbar.interactive, isFalse);
    expect(scrollbar.minOverscrollLength, 8.0);
    expect(scrollbar.radius, const Radius.circular(999));

    final customPaintFinder = find.descendant(
      of: foregroundScrollbarFinder,
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.foregroundPainter is ScrollbarPainter,
      ),
    );
    expect(customPaintFinder, findsOneWidget);

    // Прокручиваем передний список товаров вниз и проверяем, что ползунок реально рисуется
    await tester.drag(foregroundFinder, const Offset(0, -300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.takeException(), isNull);

    final customPaint = tester.widget<CustomPaint>(customPaintFinder);
    final painter = customPaint.foregroundPainter! as ScrollbarPainter;
    expect(painter.fadeoutOpacityAnimation.value, greaterThan(0.0));
    expect(customPaintFinder, paints..rrect());

    // Верхний оверскролл (граница списка) также проходит без ошибок
    await tester.drag(foregroundFinder, const Offset(0, 450));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Main content widgets handle long Russian strings at textScaleFactor 2.0 without overflow on 360px width',
      (tester) async {
    final testList = ShoppingList(
      id: 'list_scale_2',
      familyId: 'family_123',
      name:
          'Огромный список покупок к новогоднему семейному праздничному ужину на 20 человек',
      createdBy: 'user_1',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    // 1. ShoppingListCard + ShoppingItemTile + ShoppingListFilterBar
    final sampleItems = <ShoppingItem>[
      ShoppingItem(
        id: '1',
        listId: 'list_scale_2',
        familyId: 'family_123',
        name: 'Молоко',
        storeKey: 'walmart',
        quantity: 2,
        estimatedPrice: 3.50,
        addedBy: 'user_1',
        updatedAt: DateTime(2026, 1, 1),
      ),
    ];

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 2.0,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShoppingListCard(
                list: testList,
                totalItems: 88,
                purchasedItems: 42,
                totalCost: 14890.50,
                authorAvatarIndices: const [0, 1, 2],
                onTap: () {},
                onEdit: () {},
              ),
              const SizedBox(height: 8),
              ShoppingItemTile(
                name:
                    'Органический цельнозерновой безглютеновый хлеб из пророщенных зерен ржи с кунжутом',
                store: StoreType.other,
                storeName: 'Гипермаркет Ашан Сити ТЦ Капитолий',
                quantity: 125,
                status: ShoppingItemStatus.planned,
                tagName: 'Специальное диетическое и органическое питание',
                tagColor: 0xFF2196F3,
                estimatedPrice: 9999.99,
                note:
                    'Обязательно проверить дату изготовления на заднем торце упаковки',
                addedBy: 'Константин Константинопольский',
                authorIcon: Icons.face_rounded,
                onTap: () {},
                onToggle: () {},
              ),
              const SizedBox(height: 8),
              ShoppingListFilterBar(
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
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'Cards and filter bar must not overflow at textScaleFactor 2.0',
    );

    // 2. GroupHeaderDelegate + ShoppingListSliverAppBar
    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 2.0,
        child: CustomScrollView(
          slivers: [
            ShoppingListSliverAppBar(
              shoppingList: testList,
              onNavigateBack: () {},
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: GroupHeaderDelegate(
                title:
                    'Очень длинное название категории или магазина продуктов',
                dotColor: const Color(0xFF4CAF50),
                itemCount: 128,
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason:
          'ShoppingListSliverAppBar and GroupHeaderDelegate must not overflow at textScaleFactor 2.0',
    );

    // 3. SmartActionDock
    final controller = TextEditingController(
      text: 'Длинное наименование товара на русском языке',
    );
    final focusNode = FocusNode();
    addTearDown(() {
      controller.dispose();
      focusNode.dispose();
    });

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 2.0,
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
    expect(
      tester.takeException(),
      isNull,
      reason: 'SmartActionDock must not overflow at textScaleFactor 2.0',
    );

    // 4. SyncStatusBanner
    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 2.0,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SyncStatusBanner(statusOverride: SyncStatus.offline),
            SyncStatusBanner(statusOverride: SyncStatus.syncing),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester.takeException(),
      isNull,
      reason: 'SyncStatusBanner must not overflow at textScaleFactor 2.0',
    );

    // 5. InviteScreen
    final family = Family(
      id: 'fam_qr_2',
      name: 'Очень большая дружная семья Константинопольских на выходных',
      ownerId: 'user_1',
      memberIds: const ['user_1'],
      inviteCode: 'K4T9LZ',
      createdAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      buildTestApp(
        screenWidth: 360.0,
        textScaleFactor: 2.0,
        child: InviteScreen(family: family),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'InviteScreen must not overflow at textScaleFactor 2.0',
    );
  });
}
