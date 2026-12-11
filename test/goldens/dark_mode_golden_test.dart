import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/fields/app_text_field.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/list_zone_header.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_font_loader.dart';

class _StubCurrencyNotifier extends CurrencyNotifier {
  @override
  AppCurrency build() => AppCurrency.rub;
}

Widget _buildDarkGoldenCanvas({
  required Key canvasKey,
  required Widget child,
  double canvasHeight = 760.0,
}) {
  final bgColor = AppTheme.dark.scaffoldBackgroundColor;
  return ProviderScope(
    overrides: [
      currencyProvider.overrideWith(() => _StubCurrencyNotifier()),
    ],
    child: MediaQuery(
      data: MediaQueryData(
        size: Size(390, canvasHeight),
        textScaler: const TextScaler.linear(1.0),
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: Scaffold(
          backgroundColor: bgColor,
          body: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                key: canvasKey,
                child: Container(
                  width: 390,
                  color: bgColor,
                  padding: const EdgeInsets.all(16),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadInterFont);

  testWidgets('Golden: Dark Mode AppButton & AppTextField matrix',
      (WidgetTester tester) async {
    const canvasKey = ValueKey('dark_mode_controls_canvas');
    final emptyCtrl = TextEditingController();
    final filledCtrl = TextEditingController(text: 'Молоко фермерское');
    addTearDown(() {
      emptyCtrl.dispose();
      filledCtrl.dispose();
    });

    await tester.pumpWidget(
      _buildDarkGoldenCanvas(
        canvasKey: canvasKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              label: 'Войти',
              variant: AppButtonVariant.primary,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Создать список',
              variant: AppButtonVariant.obsidian,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Дублировать список',
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Удалить',
              variant: AppButtonVariant.destructive,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: emptyCtrl,
              hintText: 'Например, хлеб',
              helperText: 'Название товара',
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: filledCtrl,
              hintText: 'Продукт',
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(canvasKey),
      matchesGoldenFile('goldens/dark_mode_controls.png'),
    );
  });

  testWidgets('Golden: Dark Mode ShoppingList zone header and item tiles',
      (WidgetTester tester) async {
    const canvasKey = ValueKey('dark_mode_shopping_components_canvas');

    await tester.pumpWidget(
      _buildDarkGoldenCanvas(
        canvasKey: canvasKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ListZoneHeader(
              title: 'К покупке',
              count: 1,
              total: 360,
              isPurchasedZone: false,
            ),
            ShoppingItemTile(
              name: 'Авокадо Хасс',
              store: StoreType.walmart,
              storeName: 'Walmart',
              storeNameAlreadySynced: true,
              quantity: 2,
              status: ShoppingItemStatus.planned,
              estimatedPrice: 180,
              note: 'Спелые',
              addedBy: 'Алексей',
              authorAvatarIndex: 0,
              isFirst: true,
              isLast: true,
              onToggle: () {},
              onTap: () {},
            ),
            const SizedBox(height: 8),
            ListZoneHeader(
              title: 'Куплено',
              count: 1,
              total: 95,
              isPurchasedZone: true,
              onClearPurchased: () {},
            ),
            ShoppingItemTile(
              name: 'Хлеб зерновой',
              store: StoreType.kroger,
              storeName: 'Kroger',
              storeNameAlreadySynced: true,
              quantity: 1,
              status: ShoppingItemStatus.purchased,
              estimatedPrice: 95,
              addedBy: 'Мария',
              authorAvatarIndex: 1,
              isFirst: true,
              isLast: true,
              onToggle: () {},
              onTap: () {},
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(canvasKey),
      matchesGoldenFile('goldens/dark_mode_shopping_components.png'),
    );
  });
}
