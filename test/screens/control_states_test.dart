import 'dart:ui' show Tristate;

import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/fields/app_text_field.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';
import 'package:family_grocery_planner/ui/theme/app_control_states.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _wrapTestApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('ru'),
    home: Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppControlStates unit resolution', () {
    test('enforces loading > disabled > error > pressed > hovered > focused > normal priority',
        () {
      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{
            WidgetState.disabled,
            WidgetState.error,
            WidgetState.pressed,
            WidgetState.hovered,
            WidgetState.focused,
          },
          isLoading: true,
          hasError: true,
        ),
        AppControlState.loading,
      );

      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{
            WidgetState.disabled,
            WidgetState.error,
            WidgetState.pressed,
          },
          hasError: true,
        ),
        AppControlState.disabled,
      );

      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{WidgetState.pressed, WidgetState.hovered},
          hasError: true,
        ),
        AppControlState.error,
      );

      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{WidgetState.error, WidgetState.focused},
        ),
        AppControlState.error,
      );

      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{
            WidgetState.pressed,
            WidgetState.hovered,
            WidgetState.focused,
          },
        ),
        AppControlState.pressed,
      );

      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{WidgetState.hovered, WidgetState.focused},
        ),
        AppControlState.hovered,
      );

      expect(
        AppControlStates.resolveControlState(
          const <WidgetState>{WidgetState.focused},
        ),
        AppControlState.focused,
      );

      expect(
        AppControlStates.resolveControlState(const <WidgetState>{}),
        AppControlState.normal,
      );
    });
  });

  group('AppButton unified interactive states', () {
    testWidgets(
      'resolves normal, hovered, pressed, focused, disabled, error, and loading styles across all 5 variants',
      (WidgetTester tester) async {
        for (final variant in AppButtonVariant.values) {
          await tester.pumpWidget(
            _wrapTestApp(
              AppButton(
                label: 'Действие',
                variant: variant,
                onPressed: () {},
              ),
            ),
          );

          final style = variant == AppButtonVariant.text
              ? tester.widget<TextButton>(find.byType(TextButton)).style!
              : tester.widget<FilledButton>(find.byType(FilledButton)).style!;

          final expectedNormalBg = switch (variant) {
            AppButtonVariant.primary => AppColors.primary,
            AppButtonVariant.obsidian => AppColors.textPrimary,
            AppButtonVariant.secondary => AppColors.secondaryContainer,
            AppButtonVariant.destructive => AppColors.error,
            AppButtonVariant.text => Colors.transparent,
          };
          final expectedHoveredBg = switch (variant) {
            AppButtonVariant.primary => AppColors.primaryHovered,
            AppButtonVariant.obsidian => AppColors.obsidianHovered,
            AppButtonVariant.secondary => AppColors.secondaryHovered,
            AppButtonVariant.destructive => AppColors.destructiveHovered,
            AppButtonVariant.text => AppColors.textButtonHovered,
          };
          final expectedPressedBg = switch (variant) {
            AppButtonVariant.primary => AppColors.primaryPressed,
            AppButtonVariant.obsidian => AppColors.obsidianPressed,
            AppButtonVariant.secondary => AppColors.secondaryPressed,
            AppButtonVariant.destructive => AppColors.destructivePressed,
            AppButtonVariant.text => AppColors.textButtonPressed,
          };

          expect(
            style.backgroundColor?.resolve(const <WidgetState>{}),
            expectedNormalBg,
          );
          expect(
            style.backgroundColor?.resolve(const <WidgetState>{WidgetState.hovered}),
            expectedHoveredBg,
          );
          expect(
            style.backgroundColor?.resolve(const <WidgetState>{WidgetState.pressed}),
            expectedPressedBg,
          );
          expect(
            style.side?.resolve(const <WidgetState>{WidgetState.focused}),
            BorderSide(
              color: variant == AppButtonVariant.obsidian
                  ? AppColors.primary
                  : AppColors.textPrimary,
              width: 1.5,
            ),
          );
          expect(
            style.backgroundColor?.resolve(const <WidgetState>{WidgetState.disabled}),
            variant == AppButtonVariant.text
                ? Colors.transparent
                : AppColors.disabledBackground,
          );
          expect(
            style.foregroundColor?.resolve(const <WidgetState>{WidgetState.disabled}),
            AppColors.disabledForeground,
          );
          expect(
            style.side?.resolve(const <WidgetState>{WidgetState.disabled}),
            variant == AppButtonVariant.text
                ? BorderSide.none
                : const BorderSide(color: AppColors.disabledBorder, width: 1.0),
          );
          expect(
            style.backgroundColor?.resolve(const <WidgetState>{WidgetState.error}),
            variant == AppButtonVariant.text
                ? Colors.transparent
                : AppColors.errorContainer,
          );
          expect(
            style.backgroundColor?.resolve(
              const <WidgetState>{WidgetState.error, WidgetState.pressed},
            ),
            AppColors.errorPressed,
          );
          expect(
            style.foregroundColor?.resolve(const <WidgetState>{WidgetState.error}),
            variant == AppButtonVariant.text
                ? AppColors.error
                : AppColors.onErrorContainer,
          );
          expect(
            style.side?.resolve(const <WidgetState>{WidgetState.error}),
            const BorderSide(color: AppColors.error, width: 1.0),
          );
        }
      },
    );

    testWidgets(
      'live pointer press updates WidgetState.pressed on controller and triggers callback on release',
      (WidgetTester tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          _wrapTestApp(
            AppButton(
              label: 'Сохранить',
              onPressed: () => tapped++,
            ),
          ),
        );

        final filled = tester.widget<FilledButton>(find.byType(FilledButton));
        final controller = filled.statesController!;
        expect(controller.value.contains(WidgetState.pressed), isFalse);

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(AppButton)),
        );
        await tester.pump();
        expect(controller.value.contains(WidgetState.pressed), isTrue);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(controller.value.contains(WidgetState.pressed), isFalse);
        expect(tapped, 1);
      },
    );

    testWidgets(
      'live mouse hover updates WidgetState.hovered on controller',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            AppButton(
              label: 'Сохранить',
              onPressed: () {},
            ),
          ),
        );

        final filled = tester.widget<FilledButton>(find.byType(FilledButton));
        final controller = filled.statesController!;
        expect(controller.value.contains(WidgetState.hovered), isFalse);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await tester.pump();

        await mouse.moveTo(tester.getCenter(find.byType(AppButton)));
        await tester.pump();
        expect(controller.value.contains(WidgetState.hovered), isTrue);

        await mouse.moveTo(const Offset(1, 1));
        await tester.pump();
        expect(controller.value.contains(WidgetState.hovered), isFalse);
      },
    );

    testWidgets(
      'disabled state applies disabled colors, border, Semantics(enabled: false), and blocks taps',
      (WidgetTester tester) async {
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            _wrapTestApp(
              const AppButton(
                label: 'Удалить',
                onPressed: null,
              ),
            ),
          );

          final filled = tester.widget<FilledButton>(find.byType(FilledButton));
          final style = filled.style!;
          expect(
            style.backgroundColor?.resolve(filled.statesController!.value),
            AppColors.disabledBackground,
          );
          expect(
            style.foregroundColor?.resolve(filled.statesController!.value),
            AppColors.disabledForeground,
          );
          expect(
            style.side?.resolve(filled.statesController!.value),
            const BorderSide(color: AppColors.disabledBorder, width: 1.0),
          );

          final semantics = tester.getSemantics(find.byType(AppButton));
          final data = semantics.getSemanticsData();
          expect(data.flagsCollection.isButton, isTrue);
          expect(data.flagsCollection.isEnabled, Tristate.isFalse);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'hasError renders errorContainer, onErrorContainer, error border, and error icon',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            AppButton(
              label: 'Повторить',
              hasError: true,
              onPressed: () {},
            ),
          ),
        );

        expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);

        final filled = tester.widget<FilledButton>(find.byType(FilledButton));
        final style = filled.style!;
        final states = filled.statesController!.value;
        expect(states.contains(WidgetState.error), isTrue);
        expect(style.backgroundColor?.resolve(states), AppColors.errorContainer);
        expect(style.foregroundColor?.resolve(states), AppColors.onErrorContainer);
        expect(
          style.side?.resolve(states),
          const BorderSide(color: AppColors.error, width: 1.0),
        );
      },
    );

    testWidgets(
      'isLoading keeps active variant background (not disabled grey), shows spinner, and ignores taps',
      (WidgetTester tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          _wrapTestApp(
            AppButton(
              label: 'Отправка',
              isLoading: true,
              variant: AppButtonVariant.obsidian,
              onPressed: () => tapped++,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        final filled = tester.widget<FilledButton>(find.byType(FilledButton));
        final style = filled.style!;
        expect(
          style.backgroundColor?.resolve(filled.statesController!.value),
          AppColors.textPrimary.withValues(alpha: 0.88),
        );
        expect(
          style.foregroundColor?.resolve(filled.statesController!.value),
          AppColors.surface,
        );

        await tester.tap(find.byType(AppButton));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tapped, 0);
      },
    );
  });

  group('AppTextField unified interactive states', () {
    testWidgets(
      'FocusNode transitions both underline and title variants to focused state',
      (WidgetTester tester) async {
        final underlineFocus = FocusNode();
        final titleFocus = FocusNode();
        addTearDown(underlineFocus.dispose);
        addTearDown(titleFocus.dispose);

        await tester.pumpWidget(
          _wrapTestApp(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  key: const ValueKey('underline_field'),
                  focusNode: underlineFocus,
                  variant: AppTextFieldVariant.underline,
                  hintText: 'Email',
                  prefixIcon: Icons.mail_outline_rounded,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  key: const ValueKey('title_field'),
                  focusNode: titleFocus,
                  variant: AppTextFieldVariant.title,
                  hintText: 'Название списка',
                ),
              ],
            ),
          ),
        );

        underlineFocus.requestFocus();
        await tester.pump();

        final underlineDecorator = tester.widget<InputDecorator>(
          find.descendant(
            of: find.byKey(const ValueKey('underline_field')),
            matching: find.byType(InputDecorator),
          ),
        );
        expect(underlineDecorator.isFocused, isTrue);
        expect(
          underlineDecorator.decoration.focusedBorder,
          const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.textPrimary, width: 1.4),
          ),
        );

        titleFocus.requestFocus();
        await tester.pump();

        final titleDecorator = tester.widget<InputDecorator>(
          find.descendant(
            of: find.byKey(const ValueKey('title_field')),
            matching: find.byType(InputDecorator),
          ),
        );
        expect(titleDecorator.isFocused, isTrue);
        expect(
          titleDecorator.decoration.focusedBorder,
          const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.outline, width: 1.2),
          ),
        );
      },
    );

    testWidgets(
      'disabled AppTextField applies disabledText and disabledBorder and blocks input',
      (WidgetTester tester) async {
        final controller = TextEditingController(text: 'user@example.com');
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTestApp(
            AppTextField(
              controller: controller,
              enabled: false,
              hintText: 'Email',
              prefixIcon: Icons.mail_outline_rounded,
            ),
          ),
        );

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.enabled, isFalse);
        expect(textField.style?.color, AppColors.disabledText);
        expect(
          textField.decoration?.disabledBorder,
          const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.disabledBorder, width: 1.0),
          ),
        );

        await tester.enterText(find.byType(TextField), 'changed@example.com');
        await tester.pump();
        expect(controller.text, 'user@example.com');
      },
    );

    testWidgets(
      'errorText and Form validation render AppColors.error border and error message for underline and title',
      (WidgetTester tester) async {
        final formKey = GlobalKey<FormState>();

        await tester.pumpWidget(
          _wrapTestApp(
            Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    key: const ValueKey('error_underline'),
                    variant: AppTextFieldVariant.underline,
                    hintText: 'Email',
                    validator: (_) => 'Некорректный email',
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    key: const ValueKey('error_title'),
                    variant: AppTextFieldVariant.title,
                    hintText: 'Название списка',
                    errorText: 'Введите название списка',
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Введите название списка'), findsOneWidget);

        expect(formKey.currentState!.validate(), isFalse);
        await tester.pump();

        expect(find.text('Некорректный email'), findsOneWidget);

        for (final keyName in const ['error_underline', 'error_title']) {
          final tf = tester.widget<TextField>(
            find.descendant(
              of: find.byKey(ValueKey(keyName)),
              matching: find.byType(TextField),
            ),
          );
          expect(
            tf.decoration?.errorBorder,
            const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.error, width: 1.2),
            ),
          );
          expect(
            tf.decoration?.focusedErrorBorder,
            const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.error, width: 1.6),
            ),
          );
        }
      },
    );
  });
}
