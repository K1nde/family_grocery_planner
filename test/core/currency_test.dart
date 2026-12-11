import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/utils/string_utils.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_breakdown_section.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_edit_budget_dialog.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_family_contribution.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_insights_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_purchase_history.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppCurrency catalog and resolution', () {
    test('contains 8 popular currencies and resolves case-insensitively', () {
      expect(AppCurrency.values, hasLength(8));
      expect(
        AppCurrency.values.map((c) => c.code),
        ['USD', 'EUR', 'RUB', 'GBP', 'CNY', 'JPY', 'CHF', 'CAD'],
      );
      expect(AppCurrency.fromCode('rub'), AppCurrency.rub);
      expect(AppCurrency.fromCode(' Eur '), AppCurrency.eur);
      expect(AppCurrency.fromCode('UNKNOWN'), AppCurrency.usd);
      expect(AppCurrency.fromCode(null), AppCurrency.usd);
    });
  });

  group('Currency formatting across all 8 currencies', () {
    test('formats smart and exact amounts according to currency rules', () {
      // USD
      expect(formatCurrencySmart(0), r'$0');
      expect(formatCurrencySmart(12.5), r'$12.50');
      expect(formatCurrencySmart(1500), r'$1,500');
      expect(formatCurrencySmart(2500000), r'$2.50M');
      expect(formatCurrencyExact(12.5), r'$12.50');

      // EUR & GBP & CNY & CAD
      expect(
        formatCurrencySmart(42.5, currency: AppCurrency.eur),
        '€42.50',
      );
      expect(
        formatCurrencySmart(42.5, currency: AppCurrency.gbp),
        '£42.50',
      );
      expect(
        formatCurrencySmart(42.5, currency: AppCurrency.cny),
        '¥42.50',
      );
      expect(
        formatCurrencySmart(42.5, currency: AppCurrency.cad),
        r'C$42.50',
      );

      // RUB: symbol on the right with separating space
      expect(
        formatCurrencySmart(0, currency: AppCurrency.rub),
        '0 ₽',
      );
      expect(
        formatCurrencySmart(12.5, currency: AppCurrency.rub),
        '12.50 ₽',
      );
      expect(
        formatCurrencySmart(1500, currency: AppCurrency.rub),
        '1,500 ₽',
      );
      expect(
        formatCurrencySmart(150000, currency: AppCurrency.rub),
        '150k ₽',
      );
      expect(
        formatCurrencyExact(1250, currency: AppCurrency.rub),
        '1,250.00 ₽',
      );

      // JPY: 0 decimal digits
      expect(
        formatCurrencySmart(1250, currency: AppCurrency.jpy),
        '¥1,250',
      );
      expect(
        formatCurrencyExact(1250.4, currency: AppCurrency.jpy),
        '¥1,250',
      );

      // CHF: code with space before number
      expect(
        formatCurrencySmart(42.5, currency: AppCurrency.chf),
        'CHF 42.50',
      );

      // Negative and invalid inputs
      expect(
        formatCurrencySmart(-15.5, currency: AppCurrency.rub),
        '-15.50 ₽',
      );
      expect(
        formatCurrencySmart(double.nan, currency: AppCurrency.rub),
        '0 ₽',
      );
      expect(
        formatCurrencyExact(double.infinity, currency: AppCurrency.jpy),
        '¥0',
      );
    });
  });

  group('currencyProvider persistence', () {
    test('persists selected currency and restores it on next container', () async {
      final container1 = ProviderContainer();
      addTearDown(container1.dispose);

      expect(container1.read(currencyProvider), AppCurrency.usd);
      await container1.read(currencyProvider.notifier).setCurrency(AppCurrency.rub);
      expect(container1.read(currencyProvider), AppCurrency.rub);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(currencyPrefKey), 'RUB');

      final container2 = ProviderContainer();
      addTearDown(container2.dispose);
      expect(container2.read(currencyProvider), AppCurrency.usd);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(container2.read(currencyProvider), AppCurrency.rub);
    });
  });

  group('AppCurrencyScope UI propagation', () {
    testWidgets('propagates RUB to ShoppingListCard, NotionBreakdownSection, and NotionEditBudgetDialog',
        (tester) async {
      final testList = ShoppingList(
        id: 'list_1',
        familyId: 'fam_1',
        name: 'Продукты',
        createdBy: 'u1',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      await tester.pumpWidget(
        AppCurrencyScope(
          currency: AppCurrency.rub,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: Column(
                children: [
                  ShoppingListCard(
                    list: testList,
                    totalItems: 3,
                    purchasedItems: 1,
                    totalCost: 1250,
                    authorAvatarIndices: const [0],
                  ),
                  const NotionBreakdownSection(
                    title: 'Магазины',
                    items: [
                      NotionBreakdownItem(
                        id: 'magnit',
                        name: 'Магнит',
                        amount: 850,
                        percentage: 1.0,
                        color: Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1,250 ₽'), findsOneWidget);
      expect(find.text('850 ₽'), findsOneWidget);

      await tester.pumpWidget(
        AppCurrencyScope(
          currency: AppCurrency.rub,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: NotionEditBudgetDialog(
              initialBudget: 30000,
              onSave: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('15,000 ₽'), findsOneWidget);
      expect(find.text('30,000 ₽'), findsOneWidget);
      expect(find.text('50,000 ₽'), findsOneWidget);
      expect(find.text('100k ₽'), findsOneWidget);
    });
  });

  group('Family-level currency synchronization', () {
    test('currencyProvider reads family.currency and syncs setCurrency to Firestore so members converge',
        () async {
      final fakeFirestore = FakeFirebaseFirestore();
      final repo = FamilyRepository(firestore: fakeFirestore);
      final createdFamily = await repo.createFamily(
        'Наша семья',
        'owner_1',
        currency: 'USD',
      );
      await fakeFirestore
          .collection('families')
          .doc(createdFamily.id)
          .update({'memberIds': ['owner_1', 'member_2']});

      final containerMemberA = ProviderContainer(
        overrides: [
          familyCurrencyRepositoryProvider.overrideWithValue(repo),
          familyCurrencyFamilyProvider.overrideWith((ref) => createdFamily),
        ],
      );
      addTearDown(containerMemberA.dispose);

      expect(containerMemberA.read(currencyProvider), AppCurrency.usd);

      // Member A switches family currency to RUB.
      await containerMemberA
          .read(currencyProvider.notifier)
          .setCurrency(AppCurrency.rub);
      expect(containerMemberA.read(currencyProvider), AppCurrency.rub);

      final docSnap = await fakeFirestore
          .collection('families')
          .doc(createdFamily.id)
          .get();
      expect(docSnap.data()!['currency'], 'RUB');

      // Member B loads the synced Family from Firestore with a conflicting local cache.
      SharedPreferences.setMockInitialValues({currencyPrefKey: 'USD'});
      final syncedFamily = Family.fromMap(docSnap.id, docSnap.data()!);
      final containerMemberB = ProviderContainer(
        overrides: [
          familyCurrencyRepositoryProvider.overrideWithValue(repo),
          familyCurrencyFamilyProvider.overrideWith((ref) => syncedFamily),
        ],
      );
      addTearDown(containerMemberB.dispose);

      expect(containerMemberB.read(currencyProvider), AppCurrency.rub);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      // Stale local SharedPreferences cache must NOT overwrite the family currency.
      expect(containerMemberB.read(currencyProvider), AppCurrency.rub);
    });
  });

  group('UI widgets follow active family AppCurrencyScope regardless of item.currency', () {
    testWidgets(
      'ShoppingItemTile, SwipeableShoppingItemTile, ShoppingListCard, NotionPurchaseHistory, NotionInsightsCard, NotionBreakdownSection, and NotionFamilyContribution display active family currency uniformly',
      (tester) async {
        final now = DateTime(2026, 11, 24, 12, 0);
        final itemPreviouslyUsd = ShoppingItem(
          id: 'item_usd',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Сыр',
          storeKey: 'other',
          quantity: 1,
          estimatedPrice: 800.0,
          currency: 'USD',
          isDone: true,
          addedBy: 'Мария',
          updatedAt: now,
        );
        final itemPreviouslyEur = ShoppingItem(
          id: 'item_eur',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Оливковое масло',
          storeKey: 'walmart',
          quantity: 1,
          estimatedPrice: 35.0,
          currency: 'EUR',
          isDone: true,
          addedBy: 'Иван',
          updatedAt: now,
        );
        final plannedItem = ShoppingItem(
          id: 'item_planned',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Шоколад',
          storeKey: 'other',
          quantity: 1,
          estimatedPrice: 120.0,
          currency: 'USD',
          isDone: false,
          addedBy: 'Мария',
          updatedAt: now,
        );
        final testList = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Общий список',
          createdBy: 'u1',
          createdAt: now,
          updatedAt: now,
        );

        // Family switched display currency to RUB: all numbers must show ₽ with no dual currency (+).
        await tester.pumpWidget(
          ProviderScope(
            child: AppCurrencyScope(
              currency: AppCurrency.rub,
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('ru'),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        ShoppingItemTile(
                          name: 'Товар',
                          store: StoreType.other,
                          quantity: 1,
                          estimatedPrice: 500,
                          status: ShoppingItemStatus.planned,
                        ),
                        SwipeableShoppingItemTile(
                          item: itemPreviouslyEur,
                          onToggle: () {},
                          onDelete: () {},
                          onTap: () {},
                        ),
                        ShoppingListCard(
                          list: testList,
                          totalItems: 2,
                          purchasedItems: 1,
                          totalCost: 835,
                          authorAvatarIndices: const [0],
                        ),
                        const NotionBreakdownSection(
                          title: 'Магазины',
                          items: [
                            NotionBreakdownItem(
                              id: 'other',
                              name: 'Другой',
                              amount: 835,
                              percentage: 1.0,
                              color: Colors.blue,
                            ),
                          ],
                        ),
                        NotionFamilyContribution(
                          purchasedItems: [itemPreviouslyUsd, itemPreviouslyEur],
                        ),
                        NotionInsightsCard(
                          purchasedItems: [itemPreviouslyUsd],
                          pendingItems: [plannedItem],
                          avgPrice: 800,
                        ),
                        NotionPurchaseHistory(
                          purchasedItems: [itemPreviouslyUsd, itemPreviouslyEur],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('500 ₽'), findsOneWidget);
        expect(find.text('35 ₽'), findsWidgets);
        expect(find.text('835 ₽'), findsWidgets);
        expect(find.text('800 ₽'), findsWidgets);
        expect(find.textContaining('Сыр (800 ₽)'), findsOneWidget);
        expect(find.textContaining('120 ₽'), findsOneWidget);
        // No old item currencies or dual '+' formatting anywhere:
        expect(find.textContaining(r'$'), findsNothing);
        expect(find.textContaining('€'), findsNothing);
        expect(find.textContaining(' + '), findsNothing);
      },
    );
  });
}
