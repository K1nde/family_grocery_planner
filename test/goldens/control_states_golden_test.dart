import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/fields/app_text_field.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';
import 'package:family_grocery_planner/ui/theme/app_control_states.dart';
import 'package:family_grocery_planner/ui/theme/app_text_styles.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _buildStatesGoldenCanvas({
  required Key canvasKey,
  required Widget child,
  double canvasHeight = 900.0,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: Size(390, canvasHeight),
      textScaler: const TextScaler.linear(1.0),
    ),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              key: canvasKey,
              child: Container(
                width: 390,
                color: AppColors.background,
                padding: const EdgeInsets.all(16),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _stateLabel(String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: AppTextStyles.labelSmall.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Golden: AppButton primary & obsidian state matrix',
      (WidgetTester tester) async {
    const canvasKey = ValueKey('button_states_matrix_canvas');

    final primaryHovered = WidgetStatesController({WidgetState.hovered});
    final primaryFocused = WidgetStatesController({WidgetState.focused});
    final primaryPressed = WidgetStatesController({WidgetState.pressed});
    final obsidianHovered = WidgetStatesController({WidgetState.hovered});
    final obsidianFocused = WidgetStatesController({WidgetState.focused});
    final obsidianPressed = WidgetStatesController({WidgetState.pressed});

    addTearDown(() {
      primaryHovered.dispose();
      primaryFocused.dispose();
      primaryPressed.dispose();
      obsidianHovered.dispose();
      obsidianFocused.dispose();
      obsidianPressed.dispose();
    });

    Widget buildPair({
      required String stateTitle,
      VoidCallback? onPressed,
      WidgetStatesController? primaryCtrl,
      WidgetStatesController? obsidianCtrl,
      bool hasError = false,
      bool isLoading = false,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stateLabel(stateTitle),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Войти',
                    variant: AppButtonVariant.primary,
                    size: AppButtonSize.medium,
                    expand: true,
                    statesController: primaryCtrl,
                    hasError: hasError,
                    isLoading: isLoading,
                    onPressed: onPressed,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Далее',
                    variant: AppButtonVariant.obsidian,
                    size: AppButtonSize.medium,
                    expand: true,
                    statesController: obsidianCtrl,
                    hasError: hasError,
                    isLoading: isLoading,
                    onPressed: onPressed,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(
      _buildStatesGoldenCanvas(
        canvasKey: canvasKey,
        canvasHeight: 720,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildPair(stateTitle: 'Обычное', onPressed: () {}),
            buildPair(
              stateTitle: 'Наведение',
              onPressed: () {},
              primaryCtrl: primaryHovered,
              obsidianCtrl: obsidianHovered,
            ),
            buildPair(
              stateTitle: 'Фокус',
              onPressed: () {},
              primaryCtrl: primaryFocused,
              obsidianCtrl: obsidianFocused,
            ),
            buildPair(
              stateTitle: 'Нажатие',
              onPressed: () {},
              primaryCtrl: primaryPressed,
              obsidianCtrl: obsidianPressed,
            ),
            buildPair(stateTitle: 'Отключено', onPressed: null),
            buildPair(stateTitle: 'Ошибка', onPressed: () {}, hasError: true),
            buildPair(
              stateTitle: 'Загрузка',
              onPressed: () {},
              isLoading: true,
            ),
          ],
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(canvasKey),
      matchesGoldenFile('goldens/app_button_states_matrix.png'),
    );
  });

  testWidgets('Golden: AppButton secondary, destructive, and text variants states',
      (WidgetTester tester) async {
    const canvasKey = ValueKey('button_variants_states_canvas');

    final secondaryPressed = WidgetStatesController({WidgetState.pressed});
    final destructivePressed = WidgetStatesController({WidgetState.pressed});
    final textPressed = WidgetStatesController({WidgetState.pressed});

    addTearDown(() {
      secondaryPressed.dispose();
      destructivePressed.dispose();
      textPressed.dispose();
    });

    Widget buildVariantSection(
      String title,
      AppButtonVariant variant,
      WidgetStatesController pressedCtrl,
    ) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stateLabel(title),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Обычное',
                    variant: variant,
                    size: AppButtonSize.small,
                    expand: true,
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'Нажатие',
                    variant: variant,
                    size: AppButtonSize.small,
                    expand: true,
                    statesController: pressedCtrl,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Отключено',
                    variant: variant,
                    size: AppButtonSize.small,
                    expand: true,
                    onPressed: null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'Ошибка',
                    variant: variant,
                    size: AppButtonSize.small,
                    expand: true,
                    hasError: true,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(
      _buildStatesGoldenCanvas(
        canvasKey: canvasKey,
        canvasHeight: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildVariantSection(
              'Secondary',
              AppButtonVariant.secondary,
              secondaryPressed,
            ),
            buildVariantSection(
              'Destructive',
              AppButtonVariant.destructive,
              destructivePressed,
            ),
            buildVariantSection(
              'Text',
              AppButtonVariant.text,
              textPressed,
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(canvasKey),
      matchesGoldenFile('goldens/app_button_variants_states.png'),
    );
  });

  testWidgets('Golden: AppTextField underline interactive states',
      (WidgetTester tester) async {
    const canvasKey = ValueKey('text_field_underline_states_canvas');

    await tester.pumpWidget(
      _buildStatesGoldenCanvas(
        canvasKey: canvasKey,
        canvasHeight: 680,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stateLabel('Обычное'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              hintText: 'Введите email',
              prefixIcon: Icons.mail_outline_rounded,
            ),
            const SizedBox(height: 14),
            _stateLabel('Заполненное'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              initialValue: 'family@example.com',
              prefixIcon: Icons.mail_outline_rounded,
            ),
            const SizedBox(height: 14),
            _stateLabel('Наведение'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              hintText: 'Введите email',
              prefixIcon: Icons.mail_outline_rounded,
              previewState: AppControlState.hovered,
            ),
            const SizedBox(height: 14),
            _stateLabel('Фокус'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              initialValue: 'family@example.com',
              prefixIcon: Icons.mail_outline_rounded,
              previewState: AppControlState.focused,
            ),
            const SizedBox(height: 14),
            _stateLabel('Отключено'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              initialValue: 'family@example.com',
              prefixIcon: Icons.mail_outline_rounded,
              enabled: false,
            ),
            const SizedBox(height: 14),
            _stateLabel('Ошибка'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              initialValue: 'неверный-адрес',
              prefixIcon: Icons.mail_outline_rounded,
              errorText: 'Введите корректный email адрес',
            ),
            const SizedBox(height: 14),
            _stateLabel('Фокус + Ошибка'),
            const AppTextField(
              variant: AppTextFieldVariant.underline,
              initialValue: 'неверный-адрес',
              prefixIcon: Icons.mail_outline_rounded,
              errorText: 'Введите корректный email адрес',
              previewState: AppControlState.focused,
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(canvasKey),
      matchesGoldenFile('goldens/app_text_field_underline_states.png'),
    );
  });

  testWidgets('Golden: AppTextField title interactive states',
      (WidgetTester tester) async {
    const canvasKey = ValueKey('text_field_title_states_canvas');

    await tester.pumpWidget(
      _buildStatesGoldenCanvas(
        canvasKey: canvasKey,
        canvasHeight: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stateLabel('Обычное'),
            const AppTextField(
              variant: AppTextFieldVariant.title,
              hintText: 'Название списка покупок',
            ),
            const SizedBox(height: 16),
            _stateLabel('Фокус'),
            const AppTextField(
              variant: AppTextFieldVariant.title,
              initialValue: 'Покупки на выходные',
              previewState: AppControlState.focused,
            ),
            const SizedBox(height: 16),
            _stateLabel('Отключено'),
            const AppTextField(
              variant: AppTextFieldVariant.title,
              initialValue: 'Архивный список',
              enabled: false,
            ),
            const SizedBox(height: 16),
            _stateLabel('Ошибка'),
            const AppTextField(
              variant: AppTextFieldVariant.title,
              hintText: 'Название списка покупок',
              errorText: 'Введите название списка',
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byKey(canvasKey),
      matchesGoldenFile('goldens/app_text_field_title_states.png'),
    );
  });
}
