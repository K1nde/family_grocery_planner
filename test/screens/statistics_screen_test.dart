import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_breakdown_section.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_budget_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_family_contribution.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_insights_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_kpi_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_pro_teaser_card.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_purchase_history.dart';

void main() {
  group('NotionKpiCard Tests', () {
    testWidgets('renders label, value, and badge', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NotionKpiCard(
              label: 'ПОТРАЧЕНО',
              value: '\$145.50',
              badgeText: '12 куплено',
              badgeIcon: Icons.check_circle_outline_rounded,
            ),
          ),
        ),
      );

      expect(find.text('ПОТРАЧЕНО'), findsOneWidget);
      expect(find.text('\$145.50'), findsOneWidget);
      expect(find.text('12 куплено'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    });
  });

  group('NotionBreakdownSection Tests', () {
    testWidgets('renders title and distribution items', (tester) async {
      final items = [
        const NotionBreakdownItem(
          id: 'walmart',
          name: 'Walmart',
          amount: 85.0,
          percentage: 0.65,
          color: Colors.blue,
          subtitle: '6 куплено',
        ),
        const NotionBreakdownItem(
          id: 'costco',
          name: 'Costco',
          amount: 45.0,
          percentage: 0.35,
          color: Colors.red,
          subtitle: '2 куплено',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotionBreakdownSection(
              title: 'Магазины',
              items: items,
            ),
          ),
        ),
      );

      expect(find.text('Магазины'), findsOneWidget);
      expect(find.text('Walmart'), findsOneWidget);
      expect(find.text('Costco'), findsOneWidget);
      expect(find.text('\$85'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('\$45'), findsOneWidget);
      expect(find.text('35%'), findsOneWidget);
    });
  });

  group('NotionPurchaseHistory Tests', () {
    testWidgets('renders empty state when no purchased items', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('ru'),
          home: Scaffold(
            body: NotionPurchaseHistory(
              purchasedItems: [],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('История покупок пуста'), findsOneWidget);
    });

    testWidgets('renders grouped days and expands items on tap', (tester) async {
      final now = DateTime.now();
      final items = <ShoppingItem>[
        ShoppingItem(
          id: '1',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Молоко 3.2%',
          quantity: 2,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 3.5,
          isDone: true,
          updatedAt: now,
        ),
        ShoppingItem(
          id: '2',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Хлеб тостовый',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 2.0,
          isDone: true,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionPurchaseHistory(
              purchasedItems: items,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Today header is visible
      expect(find.text('Сегодня'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // The first day is expanded by default
      expect(find.text('Молоко 3.2%'), findsOneWidget);
      expect(find.text('Хлеб тостовый'), findsOneWidget);
      expect(find.text('2 шт.'), findsOneWidget);

      // Tapping on header collapses it
      await tester.tap(find.text('Сегодня'));
      await tester.pumpAndSettle();

      expect(find.text('Молоко 3.2%'), findsNothing);
      expect(find.text('Хлеб тостовый'), findsNothing);
    });

    testWidgets('renders correct color markers for tagged and untagged items',
        (tester) async {
      final now = DateTime.now();
      const customTag = ItemTag(
        id: 'tag_dairy',
        name: 'Молочка',
        colorValue: 0xFF2196F3, // Blue
      );

      final items = <ShoppingItem>[
        ShoppingItem(
          id: '1',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Молоко',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 3.5,
          isDone: true,
          tagId: 'tag_dairy',
          updatedAt: now,
        ),
        ShoppingItem(
          id: '2',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Спички',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 1.0,
          isDone: true,
          // untagged
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionPurchaseHistory(
              purchasedItems: items,
              tagsMap: const {'tag_dairy': customTag},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find tag marker container (rendered only for tagged item)
      final containerFinders = find.byType(Container);
      final dotContainers = tester.widgetList<Container>(containerFinders).where((c) {
        final dec = c.decoration;
        return dec is BoxDecoration &&
            dec.shape == BoxShape.circle &&
            c.constraints?.maxWidth == 6.0;
      }).toList();

      expect(dotContainers.length, 1);

      final dairyDotDec = dotContainers[0].decoration as BoxDecoration;
      // Tagged item dot must match the tag color (Blue)
      expect(dairyDotDec.color, const Color(0xFF2196F3));
    });
  });

  group('NotionBudgetCard Tests', () {
    testWidgets('renders prompt to set budget when no budget set', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionBudgetCard(
              monthlyBudget: null,
              totalSpent: 120.0,
              onEditBudget: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Семейный бюджет'), findsOneWidget);
      expect(find.text('Задать'), findsOneWidget);
      await tester.tap(find.text('Задать'));
      expect(tapped, isTrue);
    });

    testWidgets('renders progress, spent of budget, and pacing when budget is set',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionBudgetCard(
              monthlyBudget: 500.0,
              totalSpent: 145.5,
              onEditBudget: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Потрачено \$145.50 из \$500'), findsOneWidget);
      expect(find.text('29%'), findsOneWidget);
      expect(find.text('Осталось \$354.50'), findsOneWidget);
    });

    testWidgets('renders exceeded wording and over budget status when spent exceeds budget',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionBudgetCard(
              monthlyBudget: 100.0,
              totalSpent: 145.5,
              onEditBudget: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Потрачено \$145.50 при лимите \$100'), findsOneWidget);
      expect(find.text('145%'), findsOneWidget);
      expect(find.text('Превышение на \$45.50'), findsOneWidget);
    });

    test('computeProjectedMonthlySpend calculates period-specific projections', () {
      final fixedNow = DateTime(2026, 6, 3); // 30 days in June, day 3
      expect(
        computeProjectedMonthlySpend(
          totalSpent: 30,
          period: StatsPeriod.thisMonth,
          now: fixedNow,
        ),
        closeTo(300.0, 1e-6),
      );
      expect(
        computeProjectedMonthlySpend(
          totalSpent: 70,
          period: StatsPeriod.last7Days,
          now: fixedNow,
        ),
        closeTo(300.0, 1e-6),
      );
      expect(
        computeProjectedMonthlySpend(
          totalSpent: 70,
          period: StatsPeriod.lastMonth,
          now: fixedNow,
        ),
        isNull,
      );
      expect(
        computeProjectedMonthlySpend(
          totalSpent: 70,
          period: StatsPeriod.allTime,
          now: fixedNow,
        ),
        isNull,
      );
    });

    testWidgets(
      'NotionBudgetCard uses 7-day pacing for last7Days and hides pacing banner for lastMonth/allTime',
      (tester) async {
        final fixedNow = DateTime(2026, 6, 3);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: NotionBudgetCard(
                monthlyBudget: 500.0,
                totalSpent: 70.0,
                period: StatsPeriod.last7Days,
                now: fixedNow,
                onEditBudget: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 70 / 7 * 30 = $300 (< $500, в рамках бюджета — НЕ $700 от 70 / 3 * 30)
        expect(find.byIcon(Icons.insights_rounded), findsOneWidget);
        expect(find.textContaining('\$300'), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);

        for (final nonPacingPeriod in const [
          StatsPeriod.lastMonth,
          StatsPeriod.allTime,
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: Scaffold(
                body: NotionBudgetCard(
                  monthlyBudget: 500.0,
                  totalSpent: 70.0,
                  period: nonPacingPeriod,
                  now: fixedNow,
                  onEditBudget: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byIcon(Icons.insights_rounded), findsNothing);
          expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
        }
      },
    );
  });

  group('NotionInsightsCard Tests', () {
    testWidgets('renders top purchases, planned items, and tips', (tester) async {
      final now = DateTime.now();
      final purchased = [
        ShoppingItem(
          id: '1',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Стейк Рибай',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 24.0,
          isDone: true,
          updatedAt: now,
        ),
        ShoppingItem(
          id: '2',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Оливковое масло',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 16.0,
          isDone: true,
          updatedAt: now,
        ),
      ];
      final pending = [
        ShoppingItem(
          id: '3',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Чай зеленый',
          quantity: 2,
          storeKey: 'walmart',
          addedBy: 'Alex',
          estimatedPrice: 4.0,
          isDone: false,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionInsightsCard(
              purchasedItems: purchased,
              pendingItems: pending,
              avgPrice: 20.0,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('ИНСАЙТЫ И НАБЛЮДЕНИЯ'), findsOneWidget);
      expect(
        find.textContaining('Стейк Рибай (\$24)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('В планах еще 1 позиция на сумму \$8'),
        findsOneWidget,
      );
      expect(
        find.text('Средняя стоимость купленной позиции: \$20'),
        findsOneWidget,
      );
    });
  });

  group('NotionFamilyContribution Tests', () {
    testWidgets('renders contribution per family member', (tester) async {
      final now = DateTime.now();
      final purchased = [
        ShoppingItem(
          id: '1',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Сыр',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'alex@example.com',
          estimatedPrice: 10.0,
          isDone: true,
          updatedAt: now,
        ),
        ShoppingItem(
          id: '2',
          familyId: 'fam_1',
          listId: 'list_1',
          name: 'Хлеб',
          quantity: 1,
          storeKey: 'walmart',
          addedBy: 'maria@example.com',
          estimatedPrice: 5.0,
          isDone: true,
          updatedAt: now,
        ),
      ];

      final members = [
        {
          'email': 'alex@example.com',
          'displayName': 'Алексей',
        },
        {
          'email': 'maria@example.com',
          'displayName': 'Мария',
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ru'),
          home: Scaffold(
            body: NotionFamilyContribution(
              purchasedItems: purchased,
              familyMembers: members,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('ВКЛАД УЧАСТНИКОВ СЕМЬИ'), findsOneWidget);
      expect(find.text('Алексей'), findsOneWidget);
      expect(find.text('Мария'), findsOneWidget);
      expect(find.text('\$10'), findsOneWidget);
      expect(find.text('\$5'), findsOneWidget);
    });
  });

  group('NotionProTeaserCard Tests', () {
    testWidgets('renders teaser and opens modal dialog on tap', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('ru'),
          home: Scaffold(
            body: NotionProTeaserCard(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Family Grocery Intelligence'), findsOneWidget);
      expect(find.text('Возможности Pro'), findsOneWidget);

      await tester.tap(find.text('Возможности Pro'));
      await tester.pumpAndSettle();

      // Modal dialog opened
      expect(find.text('Возможности подписки Pro'), findsOneWidget);
      expect(find.text('Закрыть'), findsOneWidget);

      await tester.tap(find.text('Закрыть'));
      await tester.pumpAndSettle();

      expect(find.text('Возможности подписки Pro'), findsNothing);
    });
  });
}
