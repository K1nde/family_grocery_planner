import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/data/family_activity_repository.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/family/presentation/screens/invite_screen.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/family_event.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_profile_card.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_section_cards.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Fix #43: FamilyEvent listId serialization & logging', () {
    test('FamilyEvent serializes, parses, and compares listId cleanly', () {
      final now = DateTime(2026, 6, 1, 10, 30);
      final event = FamilyEvent(
        id: 'e1',
        familyId: 'fam_1',
        authorId: 'u1',
        authorName: 'Alex',
        type: FamilyEventType.itemStatusChanged,
        listId: 'list_weekly',
        itemId: 'item_1',
        itemTitle: 'Milk',
        details: 'restored',
        createdAt: now,
      );

      final map = event.toMap();
      expect(map['listId'], 'list_weekly');

      final decoded = FamilyEvent.fromMap('e1', map);
      expect(decoded, equals(event));
      expect(decoded.listId, 'list_weekly');
    });

    test('FamilyActivityRepository persists listId on add, edit, status change, and delete', () async {
      final db = FakeFirebaseFirestore();
      final repo = FamilyActivityRepository(firestore: db);
      final item = ShoppingItem(
        id: 'item_1',
        listId: 'list_123',
        familyId: 'fam_1',
        name: 'Apples',
        quantity: 3,
        storeKey: 'walmart',
        addedBy: 'Alex',
        updatedAt: DateTime(2026, 6, 1),
      );

      await repo.logItemAdded(
        familyId: 'fam_1',
        item: item,
        authorId: 'u1',
        authorName: 'Alex',
        authorAvatarIndex: 0,
      );
      await repo.logItemEdited(
        familyId: 'fam_1',
        item: item,
        authorId: 'u1',
        authorName: 'Alex',
        authorAvatarIndex: 0,
      );
      await repo.logItemStatusChanged(
        familyId: 'fam_1',
        item: item,
        isDone: false,
        authorId: 'u1',
        authorName: 'Alex',
        authorAvatarIndex: 0,
      );
      await repo.logItemDeleted(
        familyId: 'fam_1',
        itemName: 'Apples',
        listId: 'list_123',
        authorId: 'u1',
        authorName: 'Alex',
        authorAvatarIndex: 0,
      );

      final snap = await db
          .collection('families')
          .doc('fam_1')
          .collection('activities')
          .get();
      expect(snap.docs, hasLength(4));
      for (final doc in snap.docs) {
        expect(doc.data()['listId'], 'list_123');
      }
    });
  });

  group('Fix #39: Invite code rotation repository & InviteScreen', () {
    test('FamilyRepository.rotateInviteCode calls Cloud Function and validates code format', () async {
      String? calledFn;
      Map<String, dynamic>? calledPayload;

      final repo = FamilyRepository(
        firestore: FakeFirebaseFirestore(),
        cloudCaller: (fnName, data) async {
          calledFn = fnName;
          calledPayload = data;
          return {'familyId': 'fam_1', 'inviteCode': 'k9p2m4'};
        },
      );

      final rotated = await repo.rotateInviteCode('fam_1');
      expect(calledFn, 'rotateFamilyInviteCode');
      expect(calledPayload, {'familyId': 'fam_1'});
      expect(rotated, 'K9P2M4');

      final invalidRepo = FamilyRepository(
        firestore: FakeFirebaseFirestore(),
        cloudCaller: (_, _) async => {'inviteCode': 'bad'},
      );
      await expectLater(
        invalidRepo.rotateInviteCode('fam_1'),
        throwsStateError,
      );
    });

    testWidgets(
      'InviteScreen renders Reset code button for owner only and updates displayed code after confirmation',
      (tester) async {
        final family = Family(
          id: 'fam_1',
          name: 'Family',
          ownerId: 'u1',
          inviteCode: 'OLD123',
          memberIds: const ['u1'],
          createdAt: DateTime(2026, 6, 1),
          updatedAt: DateTime(2026, 6, 1),
        );

        // Обычный участник не видит кнопку сброса кода.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: InviteScreen(family: family),
          ),
        );
        expect(find.text('Reset code'), findsNothing);

        // Владелец видит кнопку, подтверждает сброс и получает обновлённый код.
        var rotatedCalls = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: InviteScreen(
              family: family,
              canRotateCode: true,
              onRotateCode: () async {
                rotatedCalls++;
                return 'NEW789';
              },
            ),
          ),
        );

        expect(find.text('OLD123'), findsOneWidget);
        expect(find.text('Reset code'), findsOneWidget);

        await tester.tap(find.text('Reset code'));
        await tester.pumpAndSettle();

        expect(find.text('Reset invite code?'), findsOneWidget);
        await tester.tap(find.text('Generate new code'));
        await tester.pumpAndSettle();

        expect(rotatedCalls, 1);
        expect(find.text('NEW789'), findsOneWidget);
        expect(find.text('OLD123'), findsNothing);
      },
    );
  });

  group('Fix #2: Account deletion UI & AuthController cleanup', () {
    test('AuthController.deleteAccount calls server deletion and clears session even if signOut fails', () async {
      final mockAuthService = _MockAuthService();
      when(() => mockAuthService.deleteAccountOnServer()).thenAnswer((_) async {});
      when(() => mockAuthService.signOut()).thenThrow(Exception('already gone'));

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuthService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).deleteAccount();

      verify(() => mockAuthService.deleteAccountOnServer()).called(1);
      verify(() => mockAuthService.signOut()).called(1);
    });

    testWidgets('Delete Account tile is rendered in SettingsProfileCard instead of SettingsSupportCard', (tester) async {
      final controller = SettingsController();
      addTearDown(controller.dispose);
      var deleteTapped = false;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    SettingsProfileCard(
                      controller: controller,
                      displayName: 'Alex',
                      email: 'alex@example.com',
                      isCreator: true,
                      userId: 'u1',
                      onDeleteAccount: () => deleteTapped = true,
                    ),
                    SettingsSupportCard(controller: controller),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SettingsSupportCard),
          matching: find.text('Sign Out'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SettingsSupportCard),
          matching: find.text('Delete Account'),
        ),
        findsNothing,
      );

      final profileDeleteTile = find.descendant(
        of: find.byType(SettingsProfileCard),
        matching: find.text('Delete Account'),
      );
      expect(profileDeleteTile, findsOneWidget);

      await tester.tap(profileDeleteTile);
      await tester.pump();
      expect(deleteTapped, isTrue);
    });
  });
}
