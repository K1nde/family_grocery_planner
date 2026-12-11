import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/stores/services/stores_service.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/fields/store_selector.dart';
import 'package:family_grocery_planner/ui/components/illustrations/mascot_illustration.dart';
import 'package:family_grocery_planner/ui/components/qr/notion_qr_code_view.dart';
import 'package:family_grocery_planner/ui/screens/settings/store_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/stores_settings_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_colors.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

String _assetNameOf(Image image) {
  final provider = image.image;
  final unwrapped = provider is ResizeImage ? provider.imageProvider : provider;
  return (unwrapped as AssetImage).assetName;
}

class _MissingImageStoresNotifier extends CustomStoresNotifier {
  _MissingImageStoresNotifier(this.rawStores);

  final List<String> rawStores;

  @override
  List<String> build() => rawStores;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    NotionQrCodeView.debugClearCache();
  });

  group('Step 20 Performance & Rendering Optimizations', () {
    testWidgets(
      'NotionQrCodeView caches encoded QR matrix, skips repaint on rebuild, and wraps CustomPaint in RepaintBoundary',
      (tester) async {
        final m1 = NotionQrCodeView.debugEncodeMatrix('sambag://join?code=ABCDEF');
        final m2 = NotionQrCodeView.debugEncodeMatrix('sambag://join?code=ABCDEF');
        final m3 = NotionQrCodeView.debugEncodeMatrix('sambag://join?code=123456');

        expect(identical(m1, m2), isTrue);
        expect(identical(m1, m3), isFalse);

        // Cache remains bounded when inserting more than 16 distinct keys.
        for (var i = 0; i < 25; i++) {
          final entry = NotionQrCodeView.debugEncodeMatrix('sambag://join?code=TEST$i');
          expect(entry, isNotEmpty);
        }
        // Recent key stays cached with the exact same instance.
        final recentA = NotionQrCodeView.debugEncodeMatrix('sambag://join?code=TEST24');
        final recentB = NotionQrCodeView.debugEncodeMatrix('sambag://join?code=TEST24');
        expect(identical(recentA, recentB), isTrue);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: NotionQrCodeView(
                key: ValueKey('qr_v1'),
                data: 'sambag://join?code=XYZ999',
              ),
            ),
          ),
        );
        await tester.pump();

        final boundaryFinder = find.ancestor(
          of: find.descendant(
            of: find.byType(NotionQrCodeView),
            matching: find.byType(CustomPaint),
          ),
          matching: find.byType(RepaintBoundary),
        );
        expect(boundaryFinder, findsAtLeastNWidgets(1));

        final firstPaint = tester.widget<CustomPaint>(
          find.descendant(
            of: find.byType(NotionQrCodeView),
            matching: find.byType(CustomPaint),
          ),
        );
        final firstPainter = firstPaint.painter!;

        // Rebuild NotionQrCodeView with identical data -> cached matrix instance -> shouldRepaint == false.
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: NotionQrCodeView(
                key: ValueKey('qr_v2'),
                data: 'sambag://join?code=XYZ999',
              ),
            ),
          ),
        );
        await tester.pump();

        final secondPaint = tester.widget<CustomPaint>(
          find.descendant(
            of: find.byType(NotionQrCodeView),
            matching: find.byType(CustomPaint),
          ),
        );
        final secondPainter = secondPaint.painter!;
        expect(secondPainter.shouldRepaint(firstPainter), isFalse);
      },
    );

    testWidgets(
      'MascotIllustration tints via Image.asset(color:) without ColorFiltered saveLayer wrapper',
      (tester) async {
        // Light theme + adaptiveTheme: true
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: const Scaffold(
              body: MascotIllustration(
                assetPath: MascotAssets.emptyBag,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(MascotIllustration),
            matching: find.byType(ColorFiltered),
          ),
          findsNothing,
        );
        final lightImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(MascotIllustration),
            matching: find.byType(Image),
          ),
        );
        expect(_assetNameOf(lightImage), MascotAssets.emptyBag);
        expect(lightImage.color, AppColors.textPrimary);
        expect(lightImage.colorBlendMode, BlendMode.srcIn);

        // Dark theme + adaptiveTheme: true with known mascot -> dedicated silhouette asset, no srcIn
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('dark_mascot_app'),
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: MascotIllustration(
                assetPath: MascotAssets.emptyBag,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final darkImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(MascotIllustration),
            matching: find.byType(Image),
          ),
        );
        expect(
          _assetNameOf(darkImage),
          MascotAssets.darkAssetFor(MascotAssets.emptyBag),
        );
        expect(darkImage.color, isNull);
        expect(darkImage.colorBlendMode, isNull);

        // Dark theme + adaptiveTheme: true with custom non-mascot asset -> tints with textPrimary
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('dark_custom_mascot_app'),
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: MascotIllustration(
                assetPath: 'lib/assets/images/avatar_00.png',
              ),
            ),
          ),
        );
        await tester.pump();

        final customDarkImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(MascotIllustration),
            matching: find.byType(Image),
          ),
        );
        expect(
          _assetNameOf(customDarkImage),
          'lib/assets/images/avatar_00.png',
        );
        expect(customDarkImage.color, AppThemeColors.dark.textPrimary);
        expect(customDarkImage.colorBlendMode, BlendMode.srcIn);

        // adaptiveTheme: false -> uses original asset without tint color or blend mode
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: MascotIllustration(
                assetPath: MascotAssets.emptyBag,
                adaptiveTheme: false,
              ),
            ),
          ),
        );
        await tester.pump();

        final plainImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(MascotIllustration),
            matching: find.byType(Image),
          ),
        );
        expect(_assetNameOf(plainImage), MascotAssets.emptyBag);
        expect(plainImage.color, isNull);
        expect(plainImage.colorBlendMode, isNull);
      },
    );

    testWidgets(
      'StoreFormScreen renders nonexistent customImagePath without existsSync and builds fallback in errorBuilder',
      (tester) async {
        const missingPath = '/nonexistent/step20/missing_store.png';
        final store = AppStore.custom(
          'Local Shop',
          iconName: 'bakery',
          customImagePath: missingPath,
        );

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              customStoresProvider.overrideWith(
                () => _MissingImageStoresNotifier([
                  StoresService.serializeStore(store),
                ]),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: StoreFormScreen(initialStore: store),
            ),
          ),
        );
        await tester.pump();

        final imageFinder = find.descendant(
          of: find.byType(StoreFormScreen),
          matching: find.byType(Image),
        );
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.errorBuilder, isNotNull);

        final context = tester.element(imageFinder);
        final fallback = imageWidget.errorBuilder!(
          context,
          Exception('missing file'),
          StackTrace.empty,
        );
        expect(fallback, isA<Icon>());
        expect((fallback as Icon).icon, StoreIcons.getIcon('bakery'));

        // Drain any async image decoder error from missing test file path.
        tester.takeException();
      },
    );

    testWidgets(
      'StoresSettingsScreen renders nonexistent customImagePath without existsSync and falls back in errorBuilder',
      (tester) async {
        const missingPath = '/nonexistent/step20/missing_tile.png';
        final brandedWithMissingImg = AppStore.custom(
          'Costco',
          iconName: 'storefront',
          customImagePath: missingPath,
        );

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              customStoresProvider.overrideWith(
                () => _MissingImageStoresNotifier([
                  StoresService.serializeStore(brandedWithMissingImg),
                ]),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: StoresSettingsScreen(),
            ),
          ),
        );
        await tester.pump();

        final imageFinder = find.descendant(
          of: find.byType(StoresSettingsScreen),
          matching: find.byType(Image),
        );
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.errorBuilder, isNotNull);

        final context = tester.element(imageFinder);
        final fallback = imageWidget.errorBuilder!(
          context,
          Exception('missing file'),
          StackTrace.empty,
        );
        expect(fallback, isA<BrandedStoreLogo>());

        // Drain any async image decoder error from missing test file path.
        tester.takeException();
      },
    );
  });
}
