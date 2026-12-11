import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/notification_settings_sheet.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_dialogs.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';
import 'package:family_grocery_planner/ui/screens/statistics/statistics_screen.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_budget_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_family_contribution.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_pro_teaser_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_purchase_history.dart';

class _TestStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart', 'Kroger'];
}

class _TestTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(
          id: 'preset_dairy',
          name: 'Молочные продукты',
          colorValue: 0xFF337EA9,
        ),
      ];
}

void expectNoOverflow(WidgetTester tester) {
  final err = tester.takeException();
  if (err is FlutterError) {
    fail(err.toStringDeep());
  }
  expect(err, isNull);
}

void main() {
  const compactSize = Size(320, 568);

  Widget wrapCompactRu2x({
    required Widget child,
    List<dynamic> overrides = const [],
  }) {
    return ProviderScope(
      overrides: overrides.cast(),
      child: AppCurrencyScope(
        currency: AppCurrency.rub,
        child: MediaQuery(
          data: const MediaQueryData(
            size: compactSize,
            textScaler: TextScaler.linear(2.0),
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: child,
          ),
        ),
      ),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('320dp + textScaler 2.0 RU overflow & clipping regression', () {
    testWidgets(
      'StatisticsScreen, cards, and NotionProModal fit cleanly on 320x568 at 2.0x',
      (tester) async {
        tester.view.physicalSize = compactSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final now = DateTime(2026, 6, 15, 12, 0);
        final sampleItems = <ShoppingItem>[
          ShoppingItem(
            id: '1',
            familyId: 'fam_1',
            listId: 'list_1',
            name: 'Молоко фермерское отборное',
            quantity: 2,
            storeKey: 'walmart',
            estimatedPrice: 145.5,
            isDone: true,
            addedBy: 'uid_alex',
            updatedAt: now,
          ),
          ShoppingItem(
            id: '2',
            familyId: 'fam_1',
            listId: 'list_1',
            name: 'Хлеб ржаной цельнозерновой',
            quantity: 1,
            storeKey: 'kroger',
            estimatedPrice: 89.0,
            isDone: true,
            addedBy: 'uid_maria',
            updatedAt: now,
          ),
        ];

        final summary = StatisticsSummary(
          purchasedItems: sampleItems,
          pendingItems: const [],
          totalSpent: 380.0,
          totalPlanned: 0.0,
          avgPrice: 117.25,
          pricedPurchasedCount: 2,
          storeBreakdowns: const [
            StoreBreakdownEntry(
              id: 'walmart',
              color: Color(0xFF337EA9),
              iconBackgroundColor: Color(0xFFE7F3F8),
              amount: 291.0,
              percentage: 0.77,
              count: 1,
            ),
          ],
          tagBreakdowns: const [],
          combinedTagsMap: const {},
        );

        final lists = <ShoppingList>[
          ShoppingList(
            id: 'list_1',
            familyId: 'fam_1',
            name: 'Еженедельные продукты для большой семьи',
            createdBy: 'uid_alex',
            createdAt: now,
            updatedAt: now,
          ),
        ];

        final family = Family(
          id: 'fam_1',
          name: 'Семья Петровых',
          inviteCode: 'ABC123',
          ownerId: 'uid_alex',
          memberIds: const ['uid_alex', 'uid_maria'],
          monthlyBudget: 500.0,
          createdAt: now,
        );

        await tester.pumpWidget(
          wrapCompactRu2x(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              statisticsSummaryProvider
                  .overrideWith((ref, query) => AsyncValue.data(summary)),
              shoppingListsStreamProvider
                  .overrideWith((ref, familyId) => Stream.value(lists)),
              allStoresProvider.overrideWithValue(const <AppStore>[]),
              currentFamilyProvider.overrideWith((ref) => Stream.value(family)),
              familyMembersStreamProvider.overrideWith(
                (ref) => Stream.value(const [
                  {
                    'uid': 'uid_alex',
                    'displayName': 'Константин Константинопольский',
                    'avatarIndex': 0,
                  },
                  {
                    'uid': 'uid_maria',
                    'displayName': 'Александра',
                    'avatarIndex': 1,
                  },
                ]),
              ),
            ],
            child: const StatisticsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expectNoOverflow(tester);
        expect(find.byType(NotionBudgetCard), findsOneWidget);

        // Scroll down to NotionFamilyContribution, NotionPurchaseHistory (and expand), then NotionProTeaserCard
        final scrollableFinder = find.byType(Scrollable);
        await tester.scrollUntilVisible(
          find.byType(NotionFamilyContribution),
          300,
          scrollable: scrollableFinder,
        );
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        await tester.scrollUntilVisible(
          find.byType(NotionPurchaseHistory),
          300,
          scrollable: scrollableFinder,
        );
        await tester.pumpAndSettle();
        final dayGroupHeader = find
            .descendant(
              of: find.byType(NotionPurchaseHistory),
              matching: find.byType(InkWell),
            )
            .first;
        await tester.ensureVisible(dayGroupHeader);
        await tester.pumpAndSettle();
        await tester.tap(dayGroupHeader);
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        await tester.scrollUntilVisible(
          find.byType(NotionProTeaserCard),
          300,
          scrollable: scrollableFinder,
        );
        await tester.pumpAndSettle();
        expectNoOverflow(tester);

        expect(find.byType(NotionProTeaserCard), findsOneWidget);
        final ctaFinder = find.descendant(
          of: find.byType(NotionProTeaserCard),
          matching: find.byType(InkWell),
        );
        await tester.ensureVisible(ctaFinder);
        await tester.pumpAndSettle();
        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        expectNoOverflow(tester);
      },
    );

    testWidgets(
      'NotificationSettingsScreen scrolls and fits cleanly on 320x568 at 2.0x',
      (tester) async {
        tester.view.physicalSize = compactSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = SettingsController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrapCompactRu2x(
            child: NotificationSettingsScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expectNoOverflow(tester);

        // Verify the bottom toggle is reachable via scroll (not blocked by NeverScrollableScrollPhysics)
        final lastTileText = find.text('Добавление пользователя в семью');
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(lastTileText);
        await tester.pumpAndSettle();

        expect(lastTileText, findsOneWidget);
        expectNoOverflow(tester);
      },
    );

    testWidgets(
      'ShoppingListFilterBar stacks without clipping or overflow on 320x568 at 2.0x',
      (tester) async {
        tester.view.physicalSize = compactSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final now = DateTime(2026, 6, 15);
        await tester.pumpWidget(
          wrapCompactRu2x(
            child: Scaffold(
              body: ShoppingListFilterBar(
                items: [
                  ShoppingItem(
                    id: '1',
                    listId: 'list_1',
                    familyId: 'fam_1',
                    name: 'Молоко',
                    storeKey: 'walmart',
                    quantity: 2,
                    estimatedPrice: 3.5,
                    addedBy: 'uid_1',
                    updatedAt: now,
                  ),
                ],
                allStores: const [],
                currentGrouping: GroupingMode.store,
                onGroupingChanged: (_) {},
                selectedStores: const {'walmart', 'kroger'},
                selectedTags: const {'dairy'},
                selectedAuthors: const {'uid_1'},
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

        expectNoOverflow(tester);

        // Neither the grouping pill nor the filter pill is clipped horizontally
        final groupingRect = tester.getRect(find.text('По магазинам'));
        final filterRect = tester.getRect(find.text('Фильтры: 4'));
        expect(groupingRect.right, lessThanOrEqualTo(320.0));
        expect(filterRect.right, lessThanOrEqualTo(320.0));
      },
    );

    testWidgets(
      'SmartActionDock attribute chips do not clip or overflow on 320x568 at 2.0x',
      (tester) async {
        tester.view.physicalSize = compactSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = TextEditingController(text: 'Молоко');
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          wrapCompactRu2x(
            overrides: [
              customStoresProvider.overrideWith(_TestStoresNotifier.new),
              customTagsProvider.overrideWith(_TestTagsNotifier.new),
            ],
            child: Scaffold(
              body: Stack(
                children: [
                  const SizedBox.expand(),
                  SmartActionDock(
                    controller: controller,
                    focusNode: focusNode,
                    hasInlineText: true,
                    isInlineAddFocused: true,
                    quickQuantity: 3,
                    quickStoreName: 'Гипермаркет Ашан',
                    quickTag: const ItemTag(
                      id: 'preset_dairy',
                      name: 'Молочные продукты',
                      colorValue: 0xFF337EA9,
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
          ),
        );
        await tester.pumpAndSettle();

        expectNoOverflow(tester);
        expect(find.text('3 шт.'), findsOneWidget);
        expect(find.text('Сбросить всё'), findsOneWidget);
      },
    );

    testWidgets(
      'showSettingsInfoDialog scrolls and fits cleanly on 320x568 at 2.0x',
      (tester) async {
        tester.view.physicalSize = compactSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        late BuildContext hostContext;
        await tester.pumpWidget(
          wrapCompactRu2x(
            child: Scaffold(
              body: Builder(
                builder: (ctx) {
                  hostContext = ctx;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        showSettingsInfoDialog(
          hostContext,
          title: 'Политика конфиденциальности и правила использования',
          message: List.filled(
            12,
            'Подробное описание обработки данных и правил использования семейного планировщика покупок.',
          ).join('\n\n'),
        );
        await tester.pumpAndSettle();
        expectNoOverflow(tester);
      },
    );
  });
}
