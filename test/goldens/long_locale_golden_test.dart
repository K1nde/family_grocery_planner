import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

import 'golden_font_loader.dart';

Widget buildGoldenApp({
  required Widget child,
  Locale locale = const Locale('ru'),
  double textScaleFactor = 1.3,
  double width = 360.0,
}) {
  return ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 700),
        textScaler: TextScaler.linear(textScaleFactor),
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Scaffold(
          backgroundColor: const Color(0xFFF7F7F5),
          body: Center(
            child: SizedBox(
              width: width,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadInterFont);

  testWidgets('Golden: ShoppingListCard with Russian locale and textScaleFactor 1.3',
      (tester) async {
    final testList = ShoppingList(
      id: 'golden_list_1',
      familyId: 'family_1',
      name: 'Большой список покупок на неделю для всей семьи',
      createdBy: 'user_1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      buildGoldenApp(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: RepaintBoundary(
            child: ShoppingListCard(
              list: testList,
              totalItems: 48,
              purchasedItems: 22,
              totalCost: 8450.75,
              authorAvatarIndices: const [0, 1, 2],
              onTap: () {},
              onEdit: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(ShoppingListCard),
      matchesGoldenFile('goldens/shopping_list_card_ru_scaled.png'),
    );
  });

  testWidgets('Golden: ShoppingItemTile with Russian locale and textScaleFactor 1.3',
      (tester) async {
    await tester.pumpWidget(
      buildGoldenApp(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: RepaintBoundary(
            child: ShoppingItemTile(
              name: 'Органический цельнозерновой безглютеновый хлеб',
              store: StoreType.other,
              storeName: 'АшанСити',
              quantity: 9999,
              status: ShoppingItemStatus.planned,
              tagName: 'Органика',
              tagColor: 0xFF4CAF50,
              estimatedPrice: 350.0,
              note: 'Проверить срок годности',
              addedBy: 'Александр',
              authorIcon: Icons.face_rounded,
              onTap: () {},
              onToggle: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(ShoppingItemTile),
      matchesGoldenFile('goldens/shopping_item_tile_ru_scaled.png'),
    );
  });

  testWidgets('Golden: ShoppingListFilterBar with Russian locale and textScaleFactor 1.3',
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
      buildGoldenApp(
        child: RepaintBoundary(
          child: ShoppingListFilterBar(
            items: sampleItems,
            allStores: const [],
            currentGrouping: GroupingMode.store,
            onGroupingChanged: (_) {},
            selectedStores: const {'walmart', 'kroger'},
            selectedTags: const {'dairy'},
            selectedAuthors: const {'user_1'},
            onStoresChanged: (_) {},
            onTagsChanged: (_) {},
            onAuthorsChanged: (_) {},
            onResetFilters: () {},
            totalListPrice: 4250.0,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(ShoppingListFilterBar),
      matchesGoldenFile('goldens/shopping_list_filter_bar_ru_scaled.png'),
    );
  });

  testWidgets('Golden: ShoppingListCard with Russian locale and textScaleFactor 2.0',
      (tester) async {
    final testList = ShoppingList(
      id: 'golden_list_2',
      familyId: 'family_1',
      name: 'Большой список покупок на неделю для всей семьи',
      createdBy: 'user_1',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      buildGoldenApp(
        textScaleFactor: 2.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: RepaintBoundary(
            child: ShoppingListCard(
              list: testList,
              totalItems: 48,
              purchasedItems: 22,
              totalCost: 8450.75,
              authorAvatarIndices: const [0, 1, 2],
              onTap: () {},
              onEdit: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(ShoppingListCard),
      matchesGoldenFile('goldens/shopping_list_card_ru_scale_2_0.png'),
    );
  });

  testWidgets('Golden: ShoppingItemTile with Russian locale and textScaleFactor 2.0',
      (tester) async {
    await tester.pumpWidget(
      buildGoldenApp(
        textScaleFactor: 2.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: RepaintBoundary(
            child: ShoppingItemTile(
              name: 'Органический цельнозерновой безглютеновый хлеб',
              store: StoreType.other,
              storeName: 'Гипермаркет АшанСити',
              quantity: 9999,
              status: ShoppingItemStatus.planned,
              tagName: 'Органические продукты',
              tagColor: 0xFF4CAF50,
              estimatedPrice: 350.0,
              note: 'Проверить срок годности',
              addedBy: 'Александр',
              authorIcon: Icons.face_rounded,
              onTap: () {},
              onToggle: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(ShoppingItemTile),
      matchesGoldenFile('goldens/shopping_item_tile_ru_scale_2_0.png'),
    );
  });

  testWidgets('Golden: ShoppingListFilterBar with Russian locale and textScaleFactor 2.0',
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
        updatedAt: DateTime(2026, 1, 1),
      ),
    ];

    await tester.pumpWidget(
      buildGoldenApp(
        textScaleFactor: 2.0,
        child: RepaintBoundary(
          child: ShoppingListFilterBar(
            items: sampleItems,
            allStores: const [],
            currentGrouping: GroupingMode.store,
            onGroupingChanged: (_) {},
            selectedStores: const {'walmart', 'kroger'},
            selectedTags: const {'dairy'},
            selectedAuthors: const {'user_1'},
            onStoresChanged: (_) {},
            onTagsChanged: (_) {},
            onAuthorsChanged: (_) {},
            onResetFilters: () {},
            totalListPrice: 4250.0,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(ShoppingListFilterBar),
      matchesGoldenFile('goldens/shopping_list_filter_bar_ru_scale_2_0.png'),
    );
  });
}
