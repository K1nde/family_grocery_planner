import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/app/app.dart';
import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/router/app_router.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/feedback/in_app_notification_overlay.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _UnrelatedBuildCounterProbe extends StatelessWidget {
  const _UnrelatedBuildCounterProbe({required this.onBuild});

  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return const Text('static_probe');
  }
}

class _CurrencyProbe extends StatelessWidget {
  const _CurrencyProbe();

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrencyScope.of(context);
    return Text('currency:${currency.code}');
  }
}

class _TextScaleProbe extends StatelessWidget {
  const _TextScaleProbe({required this.onMeasured});

  final ValueChanged<double> onMeasured;

  @override
  Widget build(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(10);
    onMeasured(scaled);
    return Text('scaled:$scaled');
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppTheme.light and AppTheme.dark return cached singleton instances', () {
    expect(identical(AppTheme.light, AppTheme.light), isTrue);
    expect(identical(AppTheme.dark, AppTheme.dark), isTrue);
    expect(identical(AppTheme.light, AppTheme.dark), isFalse);
  });

  testWidgets(
    'Root app clamps text scaling, isolates currency updates, and avoids root rebuilds on viewInsets',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetViewInsets);

      var unrelatedBuilds = 0;
      double? latestScaled10;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Column(
                children: [
                  _UnrelatedBuildCounterProbe(
                    onBuild: () => unrelatedBuilds++,
                  ),
                  const _CurrencyProbe(),
                  _TextScaleProbe(
                    onMeasured: (val) => latestScaled10 = val,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream<UserProfile?>.value(null),
            ),
            routerProvider.overrideWithValue(router),
          ],
          child: const FamilyGroceryPlannerApp(),
        ),
      );
      await tester.pumpAndSettle();

      final initialBuilds = unrelatedBuilds;
      expect(initialBuilds, greaterThanOrEqualTo(1));
      expect(find.text('currency:USD'), findsOneWidget);

      final materialAppBefore = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      final overlayBefore = tester.widget<InAppNotificationOverlay>(
        find.byType(InAppNotificationOverlay),
      );

      // 1. Text scaling clamping (0.85 .. 2.0)
      tester.platformDispatcher.textScaleFactorTestValue = 3.0;
      await tester.pumpAndSettle();
      expect(latestScaled10, closeTo(20.0, 0.01));

      tester.platformDispatcher.textScaleFactorTestValue = 0.5;
      await tester.pumpAndSettle();
      expect(latestScaled10, closeTo(8.5, 0.01));

      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      await tester.pumpAndSettle();
      final buildsBeforeMutations = unrelatedBuilds;

      // 2. Currency change updates AppCurrencyScope without rebuilding root MaterialApp,
      // InAppNotificationOverlay, or unrelated subtree widgets.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FamilyGroceryPlannerApp)),
      );
      await container.read(currencyProvider.notifier).setCurrency(AppCurrency.rub);
      await tester.pump();

      expect(find.text('currency:RUB'), findsOneWidget);
      final materialAppAfterCurrency = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      final overlayAfterCurrency = tester.widget<InAppNotificationOverlay>(
        find.byType(InAppNotificationOverlay),
      );
      expect(identical(materialAppBefore, materialAppAfterCurrency), isTrue);
      expect(identical(overlayBefore, overlayAfterCurrency), isTrue);
      expect(unrelatedBuilds, buildsBeforeMutations);

      // 3. Keyboard viewInsets change must not rebuild MaterialApp,
      // InAppNotificationOverlay, or unrelated widgets above MediaQuery consumers.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();

      final materialAppAfterKeyboard = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      final overlayAfterKeyboard = tester.widget<InAppNotificationOverlay>(
        find.byType(InAppNotificationOverlay),
      );
      expect(identical(materialAppBefore, materialAppAfterKeyboard), isTrue);
      expect(identical(overlayBefore, overlayAfterKeyboard), isTrue);
      expect(unrelatedBuilds, buildsBeforeMutations);
    },
  );
}
