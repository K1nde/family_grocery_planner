import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_section_cards.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/list_zone_header.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/notion_edit_list_dialog.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_sliver_app_bar.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubCurrencyNotifier extends CurrencyNotifier {
  @override
  AppCurrency build() => AppCurrency.usd;
}

Widget _wrapA11yHost(Widget child) {
  return ProviderScope(
    overrides: [
      currencyProvider.overrideWith(() => _StubCurrencyNotifier()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: child,
    ),
  );
}

void main() {
  testWidgets(
      'ShoppingListSliverAppBar & ListZoneHeader satisfy androidTapTargetGuideline (48x48)',
      (WidgetTester tester) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      final list = ShoppingList(
        id: 'list-1',
        familyId: 'fam-1',
        name: 'Groceries',
        emoji: 'cart',
        createdBy: 'uid-1',
        isDone: false,
        createdAt: DateTime(2026, 12, 7),
        updatedAt: DateTime(2026, 12, 7),
      );

      await tester.pumpWidget(
        _wrapA11yHost(
          Scaffold(
            body: CustomScrollView(
              slivers: [
                ShoppingListSliverAppBar(
                  shoppingList: list,
                  onNavigateBack: () {},
                  showSearchAction: true,
                  onToggleSearch: () {},
                  onExportChecklist: () {},
                  onDuplicateList: () {},
                  onScanReceipt: () {},
                ),
                SliverToBoxAdapter(
                  child: ListZoneHeader(
                    title: 'Purchased',
                    count: 2,
                    total: 12.50,
                    isPurchasedZone: true,
                    onClearPurchased: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('SettingsSupportCard & AppButton medium/large satisfy tap target guidelines',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    final controller = SettingsController();
    addTearDown(controller.dispose);
    final semanticsHandle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapA11yHost(
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  SettingsSupportCard(controller: controller),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Continue',
                    variant: AppButtonVariant.primary,
                    size: AppButtonSize.large,
                    expand: true,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('NotionEditListDialog action tiles meet 48dp minimum height',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrapA11yHost(
        NotionEditListDialog(
          initialName: 'Weekly',
          initialIcon: 'cart',
          onDuplicate: () {},
          onArchive: () {},
          onDelete: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Duplicate list', 'Archive list', 'Delete List']) {
      final tileFinder = find.ancestor(
        of: find.text(label),
        matching: find.byType(InkWell),
      );
      expect(tileFinder, findsOneWidget);
      expect(
        tester.getSize(tileFinder).height,
        greaterThanOrEqualTo(48.0),
      );
    }
  });
}
