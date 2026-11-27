import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/router/app_router.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/welcome_seen_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/app_top_bar.dart';
import 'package:family_grocery_planner/ui/components/chips/app_segmented_control.dart';
import 'package:family_grocery_planner/ui/components/illustrations/mascot_illustration.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';
import 'package:family_grocery_planner/ui/screens/family_setup/family_setup_screen.dart';
import 'package:family_grocery_planner/ui/screens/welcome/welcome_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('WelcomeSeenNotifier', () {
    test('defaults to false, persists markSeen(), and supports reset()', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(welcomeSeenProvider), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(welcomeSeenProvider), isFalse);

      await container.read(welcomeSeenProvider.notifier).markSeen();
      expect(container.read(welcomeSeenProvider), isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kWelcomeSeenPrefKey), isTrue);

      await container.read(welcomeSeenProvider.notifier).reset();
      expect(container.read(welcomeSeenProvider), isFalse);
      expect(prefs.getBool(kWelcomeSeenPrefKey), isNull);
    });
  });

  group('WelcomeScreen', () {
    testWidgets('shows 3 slides with Sam and completes on final CTA', (tester) async {
      var completed = false;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: WelcomeScreen(
              onCompleted: () => completed = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Slide 1
      expect(find.byType(MascotIllustration), findsOneWidget);
      final slide1Mascot = tester.widget<MascotIllustration>(
        find.byType(MascotIllustration),
      );
      expect(slide1Mascot.assetPath, MascotAssets.welcomeFamily);
      expect(find.text('Пропустить'), findsOneWidget);
      expect(find.text('Шаг 1 из 3'), findsOneWidget);
      expect(find.text('Один список покупок для всей семьи'), findsOneWidget);
      expect(find.text('Далее'), findsOneWidget);

      // Go to Slide 2
      await tester.tap(find.byKey(const ValueKey('welcome_primary_cta')));
      await tester.pumpAndSettle();

      expect(find.text('Шаг 2 из 3'), findsOneWidget);
      expect(find.text('Магазины, теги и штрихкоды в облаке'), findsOneWidget);
      final slide2Mascot = tester.widget<MascotIllustration>(
        find.byType(MascotIllustration),
      );
      expect(slide2Mascot.assetPath, MascotAssets.welcomeCloud);
      expect(find.text('Далее'), findsOneWidget);

      // Go to Slide 3
      await tester.tap(find.byKey(const ValueKey('welcome_primary_cta')));
      await tester.pumpAndSettle();

      expect(find.text('Шаг 3 из 3'), findsOneWidget);
      expect(find.text('Контроль расходов и история покупок'), findsOneWidget);
      final slide3Mascot = tester.widget<MascotIllustration>(
        find.byType(MascotIllustration),
      );
      expect(slide3Mascot.assetPath, MascotAssets.welcomeBudget);
      expect(find.text('Начать'), findsOneWidget);
      expect(completed, isFalse);

      // Complete onboarding on Slide 3
      await tester.tap(find.byKey(const ValueKey('welcome_primary_cta')));
      await tester.pumpAndSettle();

      expect(completed, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kWelcomeSeenPrefKey), isTrue);
    });

    testWidgets('tapping Skip on Slide 1 marks welcome seen and completes', (tester) async {
      var completed = false;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: WelcomeScreen(
              onCompleted: () => completed = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('welcome_skip_button')));
      await tester.pumpAndSettle();

      expect(completed, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kWelcomeSeenPrefKey), isTrue);
    });

    testWidgets('all 3 Russian slides fit compact 360x640 screen at textScaleFactor 1.3 without overflow',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: WelcomeScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('welcome_primary_cta')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('welcome_primary_cta')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('AuthScreen renders in Russian on compact 360x640 screen at textScaleFactor 1.3 without overflow',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: AuthScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(MascotIllustration), findsOneWidget);
      expect(find.text('Добро пожаловать!'), findsOneWidget);
    });
  });

  group('Router Welcome -> Auth flow', () {
    testWidgets('unauthenticated user sees WelcomeScreen first and Skip navigates to AuthScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateChangesProvider.overrideWithValue(
              const AsyncData<User?>(null),
            ),
            authStateProvider.overrideWithValue(
              const AsyncData<UserProfile?>(null),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(routerProvider);
              return MaterialApp.router(
                routerConfig: router,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('ru'),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('Пропустить'), findsOneWidget);
      expect(find.byType(AuthScreen), findsNothing);

      await tester.tap(find.byKey(const ValueKey('welcome_skip_button')));
      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('unauthenticated user with welcome already seen goes straight to AuthScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({kWelcomeSeenPrefKey: true});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateChangesProvider.overrideWithValue(
              const AsyncData<User?>(null),
            ),
            authStateProvider.overrideWithValue(
              const AsyncData<UserProfile?>(null),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(routerProvider);
              return MaterialApp.router(
                routerConfig: router,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('ru'),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });
  });

  group('FamilySetupScreen', () {
    testWidgets(
        'renders Sambag branding, context-specific Sam illustrations, paste button, and no overflow on 360x640 at textScaleFactor 1.3',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: FamilySetupScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.byType(AppTopBar), findsNothing);
      expect(find.byKey(const ValueKey('family_setup_back_button')), findsOneWidget);
      expect(find.text('Ваша семья в Sambag'), findsOneWidget);
      expect(find.textContaining('FamilyCart'), findsNothing);
      expect(
        find.text(
          'Придумайте название для семейного пространства — после этого вы сможете пригласить близких в семью.',
        ),
        findsOneWidget,
      );

      final createMascot = tester.widget<MascotIllustration>(
        find.byType(MascotIllustration),
      );
      expect(createMascot.assetPath, MascotAssets.createFamily);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);

      // Switch to Join tab
      await tester.tap(find.text('Присоединиться'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final joinMascot = tester.widget<MascotIllustration>(
        find.byType(MascotIllustration),
      );
      expect(joinMascot.assetPath, MascotAssets.joinFamily);
      expect(
        find.text(
          'Введите 6-значный код приглашения от участника вашей семьи или отсканируйте QR-код.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.tag_rounded), findsOneWidget);
      expect(find.byKey(const ValueKey('paste_invite_code_button')), findsOneWidget);
      // Only a single QR icon button/CTA below the field (no duplicate inside input)
      expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);
      expect(find.byIcon(Icons.vpn_key_outlined), findsNothing);
      expect(find.byIcon(Icons.key_outlined), findsNothing);
    });

    testWidgets(
        'keeps mascot, segmented control, and primary CTA vertical positions aligned when switching tabs',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(402, 874),
              textScaler: TextScaler.linear(1.0),
            ),
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: FamilySetupScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final createSegmentTop =
          tester.getTopLeft(find.byType(AppSegmentedControl<FamilySetupMode>)).dy;
      final createCtaTop =
          tester.getTopLeft(find.byKey(const ValueKey('family_setup_primary_cta'))).dy;

      await tester.tap(find.text('Присоединиться'));
      await tester.pumpAndSettle();

      final joinSegmentTop =
          tester.getTopLeft(find.byType(AppSegmentedControl<FamilySetupMode>)).dy;
      final joinCtaTop =
          tester.getTopLeft(find.byKey(const ValueKey('family_setup_primary_cta'))).dy;

      expect(joinSegmentTop, closeTo(createSegmentTop, 0.5));
      expect(joinCtaTop, closeTo(createCtaTop, 0.5));
    });
  });
}
