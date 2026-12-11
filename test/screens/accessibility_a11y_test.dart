import 'dart:math' as math;
import 'dart:ui' show CheckedState;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/recipes/models/parsed_recipe.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/app_top_bar.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/buttons/social_auth_button.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/dialogs/confirm_dialog.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_voice_section.dart';
import 'package:family_grocery_planner/ui/screens/settings/store_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/group_header_delegate.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/recipe_import_section.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/shopping_list_filter_bar.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_breakdown_section.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_kpi_card.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

double _linearizeSrgb(double channel) {
  return channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  return 0.2126 * _linearizeSrgb(color.r) +
      0.7152 * _linearizeSrgb(color.g) +
      0.0722 * _linearizeSrgb(color.b);
}

double _wcagContrastRatio(Color fg, Color bg) {
  final l1 = _relativeLuminance(fg);
  final l2 = _relativeLuminance(bg);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

Widget _wrapApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Accessibility Semantics for cards, filters, and statistics', () {
    testWidgets('ShoppingItemTile and ShoppingListCard expose semantic labels and checked states',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final testList = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Продукты на неделю',
          createdBy: 'u1',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          _wrapApp(
            Column(
              children: [
                ShoppingItemTile(
                  name: 'Молоко',
                  store: StoreType.walmart,
                  storeName: 'Walmart',
                  quantity: 2,
                  status: ShoppingItemStatus.purchased,
                  tagName: 'Молочка',
                  estimatedPrice: 3.50,
                  note: '3.2%',
                  addedBy: 'Иван',
                  authorIcon: Icons.person,
                  onTap: () {},
                ),
                ShoppingListCard(
                  list: testList,
                  totalItems: 5,
                  purchasedItems: 2,
                  totalCost: 25.0,
                  authorAvatarIndices: const [0],
                  isDone: false,
                  onTap: () {},
                  onEdit: () {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final itemSemantics = tester.getSemantics(find.byType(ShoppingItemTile));
        final itemData = itemSemantics.getSemanticsData();
        expect(itemData.label, contains('Молоко'));
        expect(itemData.label, contains('Walmart'));
        expect(itemData.label, contains('Молочка'));
        expect(itemData.flagsCollection.isButton, isTrue);
        expect(itemData.flagsCollection.isChecked, CheckedState.isTrue);

        final listFinder = find.bySemanticsLabel(
          RegExp(r'Продукты на неделю, 2 из 5 куплено, \$25'),
        );
        expect(listFinder, findsOneWidget);
        final listData = tester.getSemantics(listFinder).getSemanticsData();
        expect(listData.flagsCollection.isButton, isTrue);
        expect(listData.flagsCollection.isChecked, CheckedState.isFalse);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('ShoppingListFilterBar pills expose semantic labels',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final sampleItems = [
          ShoppingItem(
            id: '1',
            listId: 'l1',
            familyId: 'f1',
            name: 'Яблоки',
            quantity: 1,
            storeKey: 'walmart',
            addedBy: 'u1',
            updatedAt: DateTime(2026, 1, 1),
          ),
        ];

        await tester.pumpWidget(
          _wrapApp(
            ShoppingListFilterBar(
              items: sampleItems,
              allStores: const [],
              currentGrouping: GroupingMode.tag,
              onGroupingChanged: (_) {},
              selectedStores: const {'walmart'},
              selectedTags: const {},
              selectedAuthors: const {},
              onStoresChanged: (_) {},
              onTagsChanged: (_) {},
              onAuthorsChanged: (_) {},
              onResetFilters: () {},
              totalListPrice: 120.0,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel('По тегам'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Фильтры: 1'), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp(r'Примерный итог: \$120')),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('NotionKpiCard and NotionBreakdownSection expose semantic labels',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrapApp(
            const Column(
              children: [
                NotionKpiCard(
                  label: 'ПОТРАЧЕНО',
                  value: r'$145.50',
                  badgeText: '12 куплено',
                ),
                NotionBreakdownSection(
                  title: 'Магазины',
                  items: [
                    NotionBreakdownItem(
                      id: 'walmart',
                      name: 'Walmart',
                      amount: 85.0,
                      percentage: 0.65,
                      color: Colors.blue,
                      subtitle: '6 куплено',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel('ПОТРАЧЕНО: \$145.50, 12 куплено'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Walmart: \$85, 65%, 6 куплено'),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });
  });

  group('Touch targets >= 44x44 and RecipeImportSection semantics', () {
    testWidgets(
        'RecipeImportSection exposes checked states and 44x44 stepper/delete targets',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final inputController = TextEditingController(text: 'Молоко 1 л');
        final titleController = TextEditingController(text: 'Завтрак');
        final customController = TextEditingController();
        addTearDown(() {
          inputController.dispose();
          titleController.dispose();
          customController.dispose();
        });

        const ingredients = [
          RecipeIngredient(
            id: '1',
            name: 'Яйца',
            quantity: 3,
            selected: true,
          ),
          RecipeIngredient(
            id: '2',
            name: 'Молоко',
            quantity: 1,
            note: '500 мл',
            selected: false,
          ),
        ];

        await tester.pumpWidget(
          _wrapApp(
            SingleChildScrollView(
              child: RecipeImportSection(
                inputController: inputController,
                titleController: titleController,
                customIngredientController: customController,
                selectedIcon: 'bread',
                iconAnchorKey: GlobalKey(),
                parsedRecipe: const ParsedRecipe(
                  title: 'Завтрак',
                  suggestedIcon: 'bread',
                  ingredients: ingredients,
                  source: RecipeParseSource.local,
                ),
                ingredients: ingredients,
                isParsing: false,
                errorMessage: null,
                titleError: null,
                hasInputText: true,
                onInputChanged: (_) {},
                onTitleChanged: (_) {},
                onPaste: () {},
                onClear: () {},
                onExtract: () {},
                onPickIcon: () {},
                onToggleSelectAll: () {},
                onToggleIngredient: (_) {},
                onStepQuantity: (_, _) {},
                onRemoveIngredient: (_) {},
                onAddCustomIngredient: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final eggsSemantics = tester
            .getSemantics(find.bySemanticsLabel('Яйца, 3 шт.'))
            .getSemanticsData();
        expect(eggsSemantics.flagsCollection.isButton, isTrue);
        expect(eggsSemantics.flagsCollection.isChecked, CheckedState.isTrue);

        final milkSemantics = tester
            .getSemantics(find.bySemanticsLabel('Молоко, 500 мл, 1 шт.'))
            .getSemanticsData();
        expect(milkSemantics.flagsCollection.isButton, isTrue);
        expect(milkSemantics.flagsCollection.isChecked, CheckedState.isFalse);

        final decSize = tester.getSize(
          find
              .ancestor(
                of: find.byIcon(Icons.remove_rounded).first,
                matching: find.byType(InkResponse),
              )
              .first,
        );
        expect(decSize.width, greaterThanOrEqualTo(44));
        expect(decSize.height, greaterThanOrEqualTo(44));

        final incSize = tester.getSize(
          find
              .ancestor(
                of: find.byIcon(Icons.add_rounded).first,
                matching: find.byType(InkResponse),
              )
              .first,
        );
        expect(incSize.width, greaterThanOrEqualTo(44));
        expect(incSize.height, greaterThanOrEqualTo(44));

        final removeButtons = find.bySemanticsLabel('Удалить');
        expect(removeButtons, findsNWidgets(2));
        final removeSize = tester.getSize(removeButtons.first);
        expect(removeSize.width, greaterThanOrEqualTo(44));
        expect(removeSize.height, greaterThanOrEqualTo(44));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'AuthScreen, ItemFormVoiceSection, and StoreFormScreen buttons meet 44x44 touch target',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final visibilitySize =
          tester.getSize(find.byTooltip('Показать пароль'));
      expect(visibilitySize.width, greaterThanOrEqualTo(44));
      expect(visibilitySize.height, greaterThanOrEqualTo(44));

      final forgotSize =
          tester.getSize(find.widgetWithText(TextButton, 'Забыли пароль?'));
      expect(forgotSize.width, greaterThanOrEqualTo(44));
      expect(forgotSize.height, greaterThanOrEqualTo(44));

      final controller = ItemFormController();
      addTearDown(controller.dispose);
      controller.voiceTextController.text = 'Молоко 2 л';

      await tester.pumpWidget(
        _wrapApp(
          ItemFormVoiceSection(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      final voiceClearSize =
          tester.getSize(find.widgetWithText(TextButton, 'Сбросить'));
      expect(voiceClearSize.width, greaterThanOrEqualTo(44));
      expect(voiceClearSize.height, greaterThanOrEqualTo(44));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('ru'),
            home: StoreFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final photoButtonFinder = find.ancestor(
        of: find.byIcon(Icons.photo_library_outlined),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      final photoSize = tester.getSize(photoButtonFinder.first);
      expect(photoSize.width, greaterThanOrEqualTo(44));
      expect(photoSize.height, greaterThanOrEqualTo(44));
    });
  });

  group('WCAG AA text contrast (>= 4.5:1)', () {
    test(
        'AppColors.textTertiary and textSecondary meet WCAG AA 4.5:1 on all light surfaces',
        () {
      const surfaces = <String, Color>{
        'surface (#FFFFFF)': AppColors.surface,
        'fafafa (#FAFAFA)': Color(0xFFFAFAFA),
        'background (#F8F8F6)': AppColors.background,
        'warmGrey (#F7F6F3)': Color(0xFFF7F6F3),
        'counterPill (#F1F1EF)': Color(0xFFF1F1EF),
        'surfaceVariant (#F1F3F2)': AppColors.surfaceVariant,
        'segmentBackground (#EAECEF)': AppColors.segmentBackground,
      };

      for (final entry in surfaces.entries) {
        expect(
          _wcagContrastRatio(AppColors.textTertiary, entry.value),
          greaterThanOrEqualTo(4.5),
          reason: 'textTertiary contrast on ${entry.key} must be >= 4.5:1',
        );
        expect(
          _wcagContrastRatio(AppColors.textSecondary, entry.value),
          greaterThanOrEqualTo(4.5),
          reason: 'textSecondary contrast on ${entry.key} must be >= 4.5:1',
        );
      }
    });

    test(
        'AppTheme.light and AppTheme.dark register AppThemeColors ThemeExtension with valid WCAG AA dark text contrast',
        () {
      final lightExt = AppTheme.light.extension<AppThemeColors>();
      expect(lightExt, isNotNull);
      expect(lightExt!.notionWarmGreyBg, AppColors.notionWarmGreyBg);
      expect(lightExt.notionGreen, AppColors.notionGreen);

      final darkTheme = AppTheme.dark;
      expect(darkTheme.brightness, Brightness.dark);
      final darkExt = darkTheme.extension<AppThemeColors>();
      expect(darkExt, isNotNull);
      expect(darkExt, equals(AppThemeColors.dark));

      final copied = lightExt.copyWith(notionGreen: AppColors.notionBlue);
      expect(copied.notionGreen, AppColors.notionBlue);
      expect(copied.notionWarmGreyBg, lightExt.notionWarmGreyBg);

      final lerped = lightExt.lerp(darkExt, 0.5);
      expect(lerped.background, Color.lerp(lightExt.background, darkExt!.background, 0.5));
      expect(lerped.textPrimary, Color.lerp(lightExt.textPrimary, darkExt.textPrimary, 0.5));

      final darkSurfaces = <String, Color>{
        'dark background (#191919)': darkExt.background,
        'dark surface (#202020)': darkExt.surface,
      };

      for (final entry in darkSurfaces.entries) {
        expect(
          _wcagContrastRatio(darkExt.textPrimary, entry.value),
          greaterThanOrEqualTo(4.5),
          reason: 'dark textPrimary contrast on ${entry.key} must be >= 4.5:1',
        );
        expect(
          _wcagContrastRatio(darkExt.textSecondary, entry.value),
          greaterThanOrEqualTo(4.5),
          reason: 'dark textSecondary contrast on ${entry.key} must be >= 4.5:1',
        );
        expect(
          _wcagContrastRatio(darkExt.textTertiary, entry.value),
          greaterThanOrEqualTo(4.5),
          reason: 'dark textTertiary contrast on ${entry.key} must be >= 4.5:1',
        );
      }
    });

    test('All 10 light Notion pastel pairs meet WCAG AA (>= 4.5:1) and checkbox borders meet 3:1', () {
      const pairs = <String, ({Color fg, Color bg})>{
        'notionWarmGrey': (fg: AppColors.notionWarmGrey, bg: AppColors.notionWarmGreyBg),
        'notionGreen': (fg: AppColors.notionGreen, bg: AppColors.notionGreenBg),
        'notionBlue': (fg: AppColors.notionBlue, bg: AppColors.notionBlueBg),
        'notionPurple': (fg: AppColors.notionPurple, bg: AppColors.notionPurpleBg),
        'notionYellow': (fg: AppColors.notionYellow, bg: AppColors.notionYellowBg),
        'notionRed': (fg: AppColors.notionRed, bg: AppColors.notionRedBg),
        'notionPink': (fg: AppColors.notionPink, bg: AppColors.notionPinkBg),
        'notionBrown': (fg: AppColors.notionBrown, bg: AppColors.notionBrownBg),
        'notionTeal': (fg: AppColors.notionTeal, bg: AppColors.notionTealBg),
        'notionOrange': (fg: AppColors.notionOrange, bg: AppColors.notionOrangeBg),
      };

      for (final entry in pairs.entries) {
        expect(
          _wcagContrastRatio(entry.value.fg, entry.value.bg),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on paired background must be >= 4.5:1',
        );
        expect(
          _wcagContrastRatio(entry.value.fg, AppColors.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} on white surface must be >= 4.5:1',
        );
      }

      expect(
        _wcagContrastRatio(AppColors.textTertiary, AppColors.surface),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _wcagContrastRatio(AppColors.textTertiary, AppColors.background),
        greaterThanOrEqualTo(3.0),
      );
    });

    testWidgets('Key interactive controls meet androidTapTargetGuideline & labeledTapTargetGuideline', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrapApp(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTopBar(title: 'Список', onBack: () {}),
                const SizedBox(height: 12),
                AppButton(label: 'Сохранить', onPressed: () {}),
                const SizedBox(height: 12),
                SocialAuthButton(
                  icon: Icons.g_mobiledata,
                  label: 'Google',
                  onTap: () {},
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (ctx) => AppButton(
                    label: 'Диалог',
                    onPressed: () {
                      showAppConfirmDialog(
                        ctx,
                        title: 'Удалить',
                        message: 'Точно?',
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        await tester.tap(find.widgetWithText(AppButton, 'Диалог'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });
  });
}
