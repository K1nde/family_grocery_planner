import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/smart_action_dock.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';

class _TestStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart', 'Kroger'];
}

class _TestTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(
          id: 'preset_urgent',
          name: 'Срочно',
          colorValue: 0xFFD44C47,
        ),
        ItemTag(
          id: 'preset_dairy',
          name: 'Молочка',
          colorValue: 0xFF337EA9,
        ),
      ];
}

void main() {
  Widget buildTestDock({
    required TextEditingController controller,
    required FocusNode focusNode,
    Locale locale = const Locale('ru'),
    String? quickStoreName,
    ItemTag? quickTag,
  }) {
    return ProviderScope(
      overrides: [
        customStoresProvider.overrideWith(_TestStoresNotifier.new),
        customTagsProvider.overrideWith(_TestTagsNotifier.new),
      ],
      child: MediaQuery(
        data: const MediaQueryData(size: Size(375, 812)),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          home: Scaffold(
            body: Stack(
              children: [
                const SizedBox.expand(),
                SmartActionDock(
                  controller: controller,
                  focusNode: focusNode,
                  hasInlineText: false,
                  isInlineAddFocused: true,
                  quickQuantity: 1,
                  quickStoreName: quickStoreName,
                  quickTag: quickTag,
                  onQuantityChanged: (_) {},
                  onStoreChanged: (_) {},
                  onTagChanged: (_) {},
                  onQuickAdd: (_) {},
                  onOpenFullForm: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  group('SmartActionDock quick-add popovers', () {
    testWidgets(
      'store popover shows one-word header aligned with rows and highlights Без магазина with checkmark when none selected',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          buildTestDock(controller: controller, focusNode: focusNode),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Магазин'));
        await tester.pumpAndSettle();

        // Шапка с одним словом «Магазин» (в чипе + в поповере) и без кнопки «Сбросить»
        final storeTexts = find.text('Магазин');
        expect(storeTexts, findsNWidgets(2));
        expect(find.text('Сбросить'), findsNothing);

        // «Без магазина» подсвечено зелёным с галочкой
        final noStoreText = tester.widget<Text>(find.text('Без магазина'));
        expect(noStoreText.style?.color, AppColors.primary);
        expect(noStoreText.style?.fontWeight, FontWeight.w600);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);

        // Заголовок в шапке поповера выровнен по левому краю с «Без магазина» и добавленными магазинами
        final headerLeftX = tester.getTopLeft(storeTexts.last).dx;
        final noStoreLeftX = tester.getTopLeft(find.text('Без магазина')).dx;
        final walmartLeftX = tester.getTopLeft(find.text('Walmart')).dx;

        expect(headerLeftX, closeTo(noStoreLeftX, 0.5));
        expect(headerLeftX, closeTo(walmartLeftX, 0.5));
      },
    );

    testWidgets(
      'store popover shows reset button and checks selected store when one is chosen',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          buildTestDock(
            controller: controller,
            focusNode: focusNode,
            quickStoreName: 'Walmart',
          ),
        );
        await tester.pumpAndSettle();

        // В чипе отображается 'Walmart'; открываем поповер
        await tester.tap(find.text('Walmart'));
        await tester.pumpAndSettle();

        expect(find.text('Магазин'), findsOneWidget);
        expect(find.text('Сбросить'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);

        final noStoreText = tester.widget<Text>(find.text('Без магазина'));
        expect(noStoreText.style?.color, AppColors.textPrimary);
        expect(noStoreText.style?.fontWeight, FontWeight.w400);

        final walmartPopoverText =
            tester.widget<Text>(find.text('Walmart').last);
        expect(walmartPopoverText.style?.color, AppColors.primary);
        expect(walmartPopoverText.style?.fontWeight, FontWeight.w600);
      },
    );

    testWidgets(
      'tag popover shows one-word header aligned with rows and highlights Без тега with checkmark when none selected',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          buildTestDock(controller: controller, focusNode: focusNode),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Тег'));
        await tester.pumpAndSettle();

        // Шапка с одним словом «Тег» (без «Выберите тег») и без кнопки «Сбросить»
        final tagTexts = find.text('Тег');
        expect(tagTexts, findsNWidgets(2));
        expect(find.text('Выберите тег'), findsNothing);
        expect(find.text('Сбросить'), findsNothing);

        // «Без тега» подсвечено зелёным с галочкой
        final noTagText = tester.widget<Text>(find.text('Без тега'));
        expect(noTagText.style?.color, AppColors.primary);
        expect(noTagText.style?.fontWeight, FontWeight.w600);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);

        // Заголовок в шапке выровнен по левому краю с «Без тега» и пилюлей тега
        final headerLeftX = tester.getTopLeft(tagTexts.last).dx;
        final noTagLeftX = tester.getTopLeft(find.text('Без тега')).dx;
        final tagPillLeftX = tester
            .getTopLeft(find.byKey(const ValueKey('tag_picker_pill_Срочно')))
            .dx;

        expect(headerLeftX, closeTo(noTagLeftX, 0.5));
        expect(headerLeftX, closeTo(tagPillLeftX, 0.5));
      },
    );

    testWidgets(
      'tag popover shows reset button and checks selected tag when one is chosen',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          buildTestDock(
            controller: controller,
            focusNode: focusNode,
            quickTag: const ItemTag(
              id: 'preset_urgent',
              name: 'Срочно',
              colorValue: 0xFFD44C47,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Срочно'));
        await tester.pumpAndSettle();

        expect(find.text('Тег'), findsOneWidget);
        expect(find.text('Сбросить'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);

        final noTagText = tester.widget<Text>(find.text('Без тега'));
        expect(noTagText.style?.color, AppColors.textPrimary);
        expect(noTagText.style?.fontWeight, FontWeight.w400);
      },
    );

    testWidgets(
      'English locale uses single-word Store and Tag headers',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          buildTestDock(
            controller: controller,
            focusNode: focusNode,
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Store'));
        await tester.pumpAndSettle();
        expect(find.text('Store'), findsNWidgets(2));
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tag'));
        await tester.pumpAndSettle();
        expect(find.text('Tag'), findsNWidgets(2));
        expect(find.text('Select Tag'), findsNothing);
      },
    );

    testWidgets(
      'enforces maxLength 200 on inline quick-add TextField without rendering counter text',
      (tester) async {
        final controller = TextEditingController();
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          buildTestDock(
            controller: controller,
            focusNode: focusNode,
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.maxLength, 200);

        final longInput = 'x' * 250;
        await tester.enterText(find.byType(TextField), longInput);
        await tester.pump();

        expect(controller.text.length, 200);
        expect(find.text('200/200'), findsNothing);
      },
    );
  });
}
