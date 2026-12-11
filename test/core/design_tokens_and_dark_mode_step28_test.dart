import 'dart:io';
import 'dart:math' as math;

import 'package:family_grocery_planner/core/theme/theme_mode_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/cards/shopping_list_card.dart';
import 'package:family_grocery_planner/ui/components/fields/app_text_field.dart';
import 'package:family_grocery_planner/ui/components/states/empty_state.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_section_cards.dart';
import 'package:family_grocery_planner/ui/theme/app_avatars.dart';
import 'package:family_grocery_planner/ui/theme/app_radius.dart';
import 'package:family_grocery_planner/ui/theme/app_spacing.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color foreground, Color background) {
  final l1 = foreground.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Step 28: Design Tokens (4px Grid, Radii & Contrast)', () {
    test('AppSpacing follows strict 4px grid', () {
      const values = <double>[
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
        AppSpacing.screenPadding,
      ];

      expect(AppSpacing.xs, 4);
      expect(AppSpacing.sm, 8);
      expect(AppSpacing.md, 12);
      expect(AppSpacing.lg, 16);
      expect(AppSpacing.xl, 24);
      expect(AppSpacing.xxl, 32);
      expect(AppSpacing.screenPadding, 20);

      for (final value in values) {
        expect(value % 4, 0, reason: 'Spacing $value must be divisible by 4');
      }
    });

    test('AppRadius matches Notion bounds (non-pill radii <= 14px)', () {
      expect(AppRadius.checkbox, 4);
      expect(AppRadius.xs, 6);
      expect(AppRadius.small, 8);
      expect(AppRadius.button, 10);
      expect(AppRadius.medium, 12);
      expect(AppRadius.large, 14);
      expect(AppRadius.extraLarge, 14);
      expect(AppRadius.pill, 999);

      const boundedRadii = <double>[
        AppRadius.checkbox,
        AppRadius.xs,
        AppRadius.small,
        AppRadius.button,
        AppRadius.medium,
        AppRadius.large,
        AppRadius.extraLarge,
      ];

      for (final radius in boundedRadii) {
        expect(
          radius,
          lessThanOrEqualTo(14),
          reason: 'Radius $radius exceeds Notion 14px limit',
        );
      }
    });

    test('AppThemeColors.light & dark satisfy WCAG AA (>= 4.5:1) contrast', () {
      for (final entry in <String, AppThemeColors>{
        'light': AppThemeColors.light,
        'dark': AppThemeColors.dark,
      }.entries) {
        final name = entry.key;
        final palette = entry.value;

        expect(
          _contrastRatio(palette.textPrimary, palette.background),
          greaterThanOrEqualTo(4.5),
          reason: '$name textPrimary vs background',
        );
        expect(
          _contrastRatio(palette.textPrimary, palette.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$name textPrimary vs surface',
        );
        expect(
          _contrastRatio(palette.textSecondary, palette.background),
          greaterThanOrEqualTo(4.5),
          reason: '$name textSecondary vs background',
        );
        expect(
          _contrastRatio(palette.textSecondary, palette.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$name textSecondary vs surface',
        );
        // Obsidian CTA uses palette.surface as foreground on palette.textPrimary.
        expect(
          _contrastRatio(palette.surface, palette.textPrimary),
          greaterThanOrEqualTo(4.5),
          reason: '$name Obsidian CTA foreground (surface) vs textPrimary',
        );
      }

      expect(AppThemeColors.light.isDark, isFalse);
      expect(AppThemeColors.dark.isDark, isTrue);
    });
  });

  group('Step 28: ThemeModeNotifier Persistence', () {
    test('defaults to system and persists light/dark/system in SharedPreferences',
        () async {
      final container1 = ProviderContainer();
      addTearDown(container1.dispose);

      expect(container1.read(themeModeProvider), ThemeMode.system);

      await container1.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      expect(container1.read(themeModeProvider), ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(themeModePrefKey), 'dark');

      // Reloads persisted 'dark' on a fresh ProviderContainer.
      final container2 = ProviderContainer();
      addTearDown(container2.dispose);
      container2.read(themeModeProvider);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(container2.read(themeModeProvider), ThemeMode.dark);

      await container2.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light);
      expect(prefs.getString(themeModePrefKey), 'light');

      final container3 = ProviderContainer();
      addTearDown(container3.dispose);
      container3.read(themeModeProvider);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(container3.read(themeModeProvider), ThemeMode.light);

      await container3.read(themeModeProvider.notifier).setThemeMode(ThemeMode.system);
      expect(prefs.getString(themeModePrefKey), 'system');
    });
  });

  group('Step 28: Dark Mode Component Rendering & Theme Switching', () {
    testWidgets('renders core components in AppTheme.dark without errors',
        (tester) async {
      late AppThemeColors capturedColors;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                capturedColors = AppThemeColors.of(context);
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppButton(
                        label: 'Primary',
                        variant: AppButtonVariant.primary,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Secondary',
                        variant: AppButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Destructive',
                        variant: AppButtonVariant.destructive,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Ghost',
                        variant: AppButtonVariant.text,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Obsidian',
                        variant: AppButtonVariant.obsidian,
                        onPressed: () {},
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const AppTextField(
                        hintText: 'Title',
                        variant: AppTextFieldVariant.title,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const EmptyState(
                        icon: Icons.shopping_bag_outlined,
                        title: 'Nothing here yet',
                        message: 'Add an item to get started',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Center(
                        child: CelebrationMascot(
                          assetPath: MascotAssets.allDone,
                          fallbackIcon: Icons.check_circle_outline,
                          height: 120,
                          width: 120,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      // Advance CelebrationMascot animation so confetti painter runs in dark mode.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 500));

      expect(capturedColors.isDark, isTrue);
      expect(tester.takeException(), isNull);
      expect(find.text('Primary'), findsOneWidget);
      expect(find.text('Obsidian'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);
    });

    testWidgets(
      'SettingsPreferencesCard switches themeMode via ThemePickerSheet (system -> dark -> light)',
      (tester) async {
        final controller = SettingsController();
        bool? observedDark;

        await tester.pumpWidget(
          ProviderScope(
            child: Consumer(
              builder: (context, ref, _) {
                final themeMode = ref.watch(themeModeProvider);
                return MaterialApp(
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: themeMode,
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('ru'),
                  home: Scaffold(
                    body: Builder(
                      builder: (ctx) {
                        observedDark = AppThemeColors.of(ctx).isDark;
                        return SingleChildScrollView(
                          child: SettingsPreferencesCard(controller: controller),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        final l10n = AppLocalizations.of(
          tester.element(find.byType(SettingsPreferencesCard)),
        );

        expect(find.text(l10n.themeSettingTitle), findsOneWidget);
        expect(find.text(l10n.themeModeSystem), findsOneWidget);

        // Open Theme picker popover and switch to Dark.
        await tester.tap(find.text(l10n.themeSettingTitle));
        await tester.pumpAndSettle();

        expect(find.text(l10n.themeModeDark), findsOneWidget);
        expect(find.text(l10n.themeModeLight), findsOneWidget);

        await tester.tap(find.text(l10n.themeModeDark));
        await tester.pumpAndSettle();

        expect(observedDark, isTrue);
        expect(find.text(l10n.themeModeDark), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(themeModePrefKey), 'dark');

        // Switch back to Light via picker.
        await tester.tap(find.text(l10n.themeSettingTitle));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.themeModeLight));
        await tester.pumpAndSettle();

        expect(observedDark, isFalse);
        expect(prefs.getString(themeModePrefKey), 'light');
      },
    );
  });

  group('Dark Mode Avatars, Mascot & Icon Adaptation', () {
    test(
      'AppAvatars.presetBackgroundsDark stay warm light pastels with >= 7.0:1 portraitInk contrast',
      () {
        for (int i = 0; i < AppAvatars.presetBackgroundsDark.length; i++) {
          final bg = AppAvatars.presetBackgroundsDark[i];
          expect(
            bg.computeLuminance(),
            greaterThan(0.55),
            reason: 'Dark avatar bg #$i must stay soft pastel for portrait ink',
          );
          expect(
            _contrastRatio(AppAvatars.portraitInk, bg),
            greaterThanOrEqualTo(7.0),
            reason: 'Dark avatar bg #$i must provide >= 7:1 contrast with portraitInk',
          );
        }
      },
    );

    test(
      'AppThemeColors.adaptIconColor preserves hue while keeping Light Mode unchanged',
      () {
        const sampleLightBlue = Color(0xFF337EA9);
        const sampleLightBg = Color(0xFFE7F3F8);

        expect(AppThemeColors.light.adaptIconColor(sampleLightBlue), sampleLightBlue);
        expect(
          AppThemeColors.light.adaptIconBackground(sampleLightBg, sampleLightBlue),
          sampleLightBg,
        );
        expect(AppThemeColors.light.adaptIconBorder(sampleLightBlue), isNull);

        final adaptedFg = AppThemeColors.dark.adaptIconColor(sampleLightBlue);
        final inputHue = HSLColor.fromColor(sampleLightBlue).hue;
        final outputHsl = HSLColor.fromColor(adaptedFg);
        expect(outputHsl.hue, closeTo(inputHue, 2.5));
        expect(outputHsl.lightness, greaterThanOrEqualTo(0.58));
        expect(outputHsl.lightness, lessThanOrEqualTo(0.68));
        expect(outputHsl.saturation, lessThanOrEqualTo(0.58));

        final adaptedBg = AppThemeColors.dark.adaptIconBackground(
          sampleLightBg,
          sampleLightBlue,
        );
        expect(adaptedBg.computeLuminance(), lessThan(0.05));
        expect(AppThemeColors.dark.adaptIconBorder(sampleLightBlue), isNotNull);
      },
    );

    testWidgets(
      'AppAvatarGlyph in AppTheme.dark uses natural portraitInk (no white inversion)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Container(
                color: AppAvatars.getAvatarBackgroundColor(
                  0,
                  brightness: Brightness.dark,
                ),
                child: const AppAvatarGlyph(
                  avatarIndex: 0,
                  size: 40,
                ),
              ),
            ),
          ),
        );

        final img = tester.widget<Image>(find.byType(Image));
        expect(img.color, AppAvatars.portraitInk);
        expect(img.colorBlendMode, BlendMode.srcIn);
      },
    );

    test(
      'Every MascotAssets entry maps to an existing _dark.webp cutout asset on disk',
      () {
        expect(MascotAssets.all, hasLength(13));
        for (final lightPath in MascotAssets.all) {
          expect(lightPath, endsWith('.webp'));
          expect(
            File(lightPath).existsSync(),
            isTrue,
            reason: 'Light mascot file does not exist on disk: $lightPath',
          );
          final darkPath = MascotAssets.darkAssetFor(lightPath);
          expect(
            darkPath,
            isNotNull,
            reason: 'Missing dark variant mapping for $lightPath',
          );
          expect(darkPath, endsWith('_dark.webp'));
          expect(
            File(darkPath!).existsSync(),
            isTrue,
            reason: 'Dark mascot file does not exist on disk: $darkPath',
          );
        }
      },
    );

    testWidgets(
      'MascotIllustration in AppTheme.dark uses dedicated _dark silhouette asset without ColorFiltered or circle medallion',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(
              body: Center(
                child: MascotIllustration(
                  assetPath: MascotAssets.emptyBag,
                  height: 160,
                  width: 160,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(ColorFiltered), findsNothing);
        final img = tester.widget<Image>(find.byType(Image));
        final provider = img.image;
        final unwrapped =
            provider is ResizeImage ? provider.imageProvider : provider;
        expect(
          (unwrapped as AssetImage).assetName,
          MascotAssets.darkAssetFor(MascotAssets.emptyBag),
        );
        expect(img.color, isNull);
        expect(img.colorBlendMode, isNull);

        final containers = tester.widgetList<Container>(find.byType(Container));
        final hasCircleBackdrop = containers.any((c) {
          final dec = c.decoration;
          return dec is BoxDecoration && dec.shape == BoxShape.circle;
        });
        expect(hasCircleBackdrop, isFalse);
      },
    );

    testWidgets(
      'ShoppingListCard renders author avatars as rounded squares matching item tile',
      (tester) async {
        final list = ShoppingList(
          id: 'list_avatar_shape',
          familyId: 'family_1',
          name: 'Weekend groceries',
          createdBy: 'user_1',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: ShoppingListCard(
                list: list,
                totalItems: 3,
                purchasedItems: 1,
                authorAvatarIndices: const [0, 1],
              ),
            ),
          ),
        );

        final cardFinder = find.byType(ShoppingListCard);
        final containers = tester.widgetList<Container>(
          find.descendant(of: cardFinder, matching: find.byType(Container)),
        );

        final hasCircleContainer = containers.any((c) {
          final dec = c.decoration;
          return dec is BoxDecoration && dec.shape == BoxShape.circle;
        });
        expect(hasCircleContainer, isFalse);

        final squareAvatars = containers.where((c) {
          final dec = c.decoration;
          return dec is BoxDecoration &&
              dec.shape == BoxShape.rectangle &&
              dec.borderRadius == AppRadius.xsBorder &&
              c.constraints?.maxWidth == 20.0;
        }).toList();
        expect(squareAvatars, hasLength(2));
      },
    );
  });
}
