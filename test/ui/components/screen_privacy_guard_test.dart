import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/core/security/screen_privacy_service.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/security/screen_privacy_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<bool> secureCalls;

  setUp(() async {
    secureCalls = <bool>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      ScreenPrivacyService.channel,
      (MethodCall call) async {
        if (call.method == 'setSecure') {
          final args = call.arguments as Map<Object?, Object?>;
          secureCalls.add(args['secure'] as bool);
        }
        return null;
      },
    );
    await ScreenPrivacyService.resetForTesting();
    secureCalls.clear();
  });

  tearDown(() async {
    await ScreenPrivacyService.resetForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ScreenPrivacyService.channel, null);
    TestWidgetsFlutterBinding
        .instance
        .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  Widget wrapWithApp(Widget child, {Locale locale = const Locale('en')}) {
    return MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );
  }

  group('ScreenPrivacyGuard', () {
    testWidgets(
      'acquires native privacy on mount, obscures on background states, and releases on dispose',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithApp(
            const ScreenPrivacyGuard(
              child: Text('INVITE-CODE-1234'),
            ),
          ),
        );

        expect(find.text('INVITE-CODE-1234'), findsOneWidget);
        expect(find.byKey(ScreenPrivacyGuard.veilKey), findsNothing);
        expect(ScreenPrivacyService.isProtected, isTrue);
        expect(secureCalls, <bool>[true]);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pump();
        expect(find.byKey(ScreenPrivacyGuard.veilKey), findsOneWidget);
        expect(find.text('Invite hidden'), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump();
        expect(find.byKey(ScreenPrivacyGuard.veilKey), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(find.byKey(ScreenPrivacyGuard.veilKey), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(find.byKey(ScreenPrivacyGuard.veilKey), findsNothing);

        await tester.pumpWidget(wrapWithApp(const SizedBox.shrink()));
        expect(ScreenPrivacyService.isProtected, isFalse);
        expect(secureCalls, <bool>[true, false]);
      },
    );

    testWidgets(
      'displays localized Russian veil text when inactive',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithApp(
            const ScreenPrivacyGuard(child: Text('CODE')),
            locale: const Locale('ru'),
          ),
        );

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pump();

        expect(find.text('Приглашение скрыто'), findsOneWidget);
      },
    );

    testWidgets(
      'reference-counts overlapping guards before disabling native privacy',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithApp(
            const Column(
              children: [
                ScreenPrivacyGuard(child: Text('Guard A')),
                ScreenPrivacyGuard(child: Text('Guard B')),
              ],
            ),
          ),
        );

        expect(ScreenPrivacyService.isProtected, isTrue);
        expect(secureCalls, <bool>[true]);

        await tester.pumpWidget(
          wrapWithApp(
            const Column(
              children: [
                ScreenPrivacyGuard(child: Text('Guard A')),
              ],
            ),
          ),
        );

        expect(ScreenPrivacyService.isProtected, isTrue);
        expect(secureCalls, <bool>[true]);

        await tester.pumpWidget(wrapWithApp(const SizedBox.shrink()));
        expect(ScreenPrivacyService.isProtected, isFalse);
        expect(secureCalls, <bool>[true, false]);
      },
    );
  });
}
