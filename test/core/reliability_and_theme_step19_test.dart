import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/errors/auth_exception.dart';
import 'package:family_grocery_planner/core/errors/global_error_handler.dart';
import 'package:family_grocery_planner/core/logging/app_logger.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/data/family_activity_repository.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family_event.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/feedback/in_app_notification_overlay.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Step 19 global errors, NoSplash, auth error code, & mounted guards', () {
    test('installGlobalErrorHandlers logs FlutterError and PlatformDispatcher errors', () {
      final origFlutterError = FlutterError.onError;
      final origPlatformError = PlatformDispatcher.instance.onError;
      final logs = <String>[];
      FlutterErrorDetails? forwarded;

      AppLogger.configureForTesting(
        enabled: true,
        minLevel: AppLogLevel.error,
        sink: logs.add,
      );

      try {
        installGlobalErrorHandlers(
          onFlutterError: (details) => forwarded = details,
        );

        final details = FlutterErrorDetails(
          exception: StateError('framework boom'),
          stack: StackTrace.current,
        );
        FlutterError.onError!(details);

        expect(forwarded, same(details));
        expect(logs.any((l) => l.contains('[FlutterError]') && l.contains('framework boom')), isTrue);

        final handled = PlatformDispatcher.instance.onError!(
          ArgumentError('platform boom'),
          StackTrace.current,
        );
        expect(handled, isTrue);
        expect(logs.any((l) => l.contains('[PlatformError]') && l.contains('platform boom')), isTrue);
      } finally {
        FlutterError.onError = origFlutterError;
        PlatformDispatcher.instance.onError = origPlatformError;
        AppLogger.resetForTesting();
      }
    });

    test('AppTheme disables Material ripples globally via NoSplash.splashFactory', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        expect(theme.splashFactory, NoSplash.splashFactory);
        expect(theme.splashColor, Colors.transparent);
        expect(theme.filledButtonTheme.style?.splashFactory, NoSplash.splashFactory);
        expect(theme.outlinedButtonTheme.style?.splashFactory, NoSplash.splashFactory);
        expect(theme.textButtonTheme.style?.splashFactory, NoSplash.splashFactory);
        expect(theme.iconButtonTheme.style?.splashFactory, NoSplash.splashFactory);
      }
    });

    test('AuthException maps too-many-requests to AuthErrorCode.tooManyAttempts in EN and RU', () async {
      final ex = AuthException.fromFirebase(
        FirebaseAuthException(code: 'too-many-requests'),
      );
      expect(ex.code, AuthErrorCode.tooManyAttempts);

      final l10nEn = await AppLocalizations.delegate.load(const Locale('en'));
      final l10nRu = await AppLocalizations.delegate.load(const Locale('ru'));
      expect(ex.code.localizedMessage(l10nEn), l10nEn.tooManyAttemptsError);
      expect(ex.code.localizedMessage(l10nRu), l10nRu.tooManyAttemptsError);
      expect(ex.code.localizedMessage(l10nRu), isNot(equals(l10nRu.authFailed)));
    });

    testWidgets(
      'InAppNotificationOverlay safely ignores async completion after unmount',
      (tester) async {
        final controller = StreamController<List<FamilyEvent>>.broadcast();
        addTearDown(controller.close);

        final profile = UserProfile(
          uid: 'user_1',
          email: 'user1@example.com',
          familyId: 'fam_1',
          createdAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => Stream.value(profile)),
              familyActivitiesStreamProvider.overrideWith(
                (ref, familyId) => controller.stream,
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: InAppNotificationOverlay(
                child: Scaffold(body: Text('home')),
              ),
            ),
          ),
        );
        await tester.pump();

        // Первый снимок помечает _isInitialLoad = false
        controller.add([
          FamilyEvent(
            id: 'ev_init',
            familyId: 'fam_1',
            authorId: 'user_2',
            authorName: 'Мария',
            type: FamilyEventType.itemAdded,
            itemTitle: 'Хлеб',
            createdAt: DateTime.now(),
          ),
        ]);
        await tester.pump();

        // Второй снимок запускает await _isNotificationTypeAllowed(...)
        controller.add([
          FamilyEvent(
            id: 'ev_new',
            familyId: 'fam_1',
            authorId: 'user_2',
            authorName: 'Мария',
            type: FamilyEventType.itemAdded,
            itemTitle: 'Молоко',
            createdAt: DateTime.now().add(const Duration(seconds: 1)),
          ),
        ]);
        await tester.pump();

        // Сразу демонтируем оверлей до завершения async-проверки настроек
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}
