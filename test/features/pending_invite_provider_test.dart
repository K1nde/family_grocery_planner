import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/pending_invite_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PendingInviteNotifier & Auth signOut cleanup', () {
    test('loads saved invite code and does not overwrite after clear()', () async {
      SharedPreferences.setMockInitialValues({'pending_invite_code': ' ab12cd '});

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Запускаем чтение (build() инициирует async _load) и сразу чистим.
      expect(container.read(pendingInviteCodeProvider), isNull);
      await container.read(pendingInviteCodeProvider.notifier).clear();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingInviteCodeProvider), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('pending_invite_code'), isNull);
    });

    test('save and clear normalize and persist invite code', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(pendingInviteCodeProvider.notifier).save(' xy89zw ');
      expect(container.read(pendingInviteCodeProvider), 'XY89ZW');

      await container.read(pendingInviteCodeProvider.notifier).clear();
      expect(container.read(pendingInviteCodeProvider), isNull);
    });

    test('AuthController.signOut clears pending invite code before signing out', () async {
      SharedPreferences.setMockInitialValues({'pending_invite_code': 'OLD999'});
      final mockAuthService = MockAuthService();
      when(() => mockAuthService.signOut()).thenAnswer((_) async {});

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(pendingInviteCodeProvider.notifier).save('FAM123');
      expect(container.read(pendingInviteCodeProvider), 'FAM123');

      await container.read(authControllerProvider.notifier).signOut();

      expect(container.read(pendingInviteCodeProvider), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('pending_invite_code'), isNull);
      verify(() => mockAuthService.signOut()).called(1);
    });

    testWidgets('AuthScreen allows dismissing the invite banner', (tester) async {
      SharedPreferences.setMockInitialValues({'pending_invite_code': 'FAM777'});
      final mockAuthService = MockAuthService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(mockAuthService),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: AuthScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text(
          "You've been invited to join a family. Create an account or log in to continue.",
        ),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "You've been invited to join a family. Create an account or log in to continue.",
        ),
        findsNothing,
      );
    });
  });
}
