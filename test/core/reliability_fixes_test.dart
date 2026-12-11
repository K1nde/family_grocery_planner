import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/router/app_router.dart';
import 'package:family_grocery_planner/core/utils/stream_extensions.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/pending_invite_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/welcome_seen_provider.dart';
import 'package:family_grocery_planner/features/family/data/family_activity_repository.dart';
import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_setup_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';
import 'package:family_grocery_planner/ui/screens/family_setup/family_setup_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/welcome/welcome_screen.dart';

class _MockFamilyRepository extends Mock implements FamilyRepository {}

class _MockFamilyActivityRepository extends Mock
    implements FamilyActivityRepository {}

class _MockUser extends Mock implements User {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('StreamErrorFallbackExt & StreamProvider error resolution', () {
    test('onErrorReturnValue emits fallback data instead of leaving stream hanging',
        () async {
      final source = Stream<List<String>>.error(Exception('permission-denied'));
      final values = await source.onErrorReturnValue(const <String>[]).toList();
      expect(values, [<String>[]]);
    });

    test('familyMembersStreamProvider resolves to AsyncData([]) on repository stream error',
        () async {
      final mockRepo = _MockFamilyRepository();
      final mockUser = _MockUser();
      when(() => mockUser.uid).thenReturn('u1');
      when(() => mockRepo.streamFamilyMembers('fam_1')).thenAnswer(
        (_) => Stream<List<Map<String, dynamic>>>.error(
          Exception('permission-denied'),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
          authStateProvider.overrideWithValue(
            const AsyncData(
              UserProfile(
                uid: 'u1',
                email: 'u1@example.com',
                familyId: 'fam_1',
              ),
            ),
          ),
          familyRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(
        familyMembersStreamProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(sub.close);

      final resolved = await container.read(familyMembersStreamProvider.future);
      expect(resolved, isEmpty);
      expect(
        container.read(familyMembersStreamProvider),
        isA<AsyncData<List<Map<String, dynamic>>>>(),
      );
    });
  });

  group('autoDispose race & call ordering in family_setup_providers', () {
    test(
      'joinFamilyProvider survives autoDispose mid-await, relies on atomic server join, clears caches, and logs join',
      () async {
        final mockRepo = _MockFamilyRepository();
        final mockActivityRepo = _MockFamilyActivityRepository();
        final callOrder = <String>[];
        final logGate = Completer<void>();

        final newFamily = Family(
          id: 'fam_new',
          name: 'New Family',
          ownerId: 'owner_new',
          inviteCode: 'NEW123',
          memberIds: const ['owner_new', 'u1'],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );

        when(() => mockRepo.joinFamilyByInviteCode('NEW123', 'u1'))
            .thenAnswer((_) async {
          callOrder.add('join');
          return newFamily;
        });
        when(
          () => mockActivityRepo.logUserJoined(
            familyId: any(named: 'familyId'),
            memberId: any(named: 'memberId'),
            memberName: any(named: 'memberName'),
            memberAvatarIndex: any(named: 'memberAvatarIndex'),
          ),
        ).thenAnswer((_) async {
          callOrder.add('log_joined');
          await logGate.future;
        });

        final container = ProviderContainer(
          overrides: [
            currentUserIdProvider.overrideWithValue('u1'),
            authStateProvider.overrideWithValue(
              const AsyncData(
                UserProfile(
                  uid: 'u1',
                  email: 'u1@example.com',
                  displayName: 'Alex',
                  familyId: 'fam_old',
                  avatarIndex: 2,
                ),
              ),
            ),
            familyRepositoryProvider.overrideWithValue(mockRepo),
            familyActivityRepositoryProvider.overrideWithValue(mockActivityRepo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(pendingInviteCodeProvider.notifier).save('NEW123');
        container.read(activeShoppingListProvider.notifier).selectList(
              ShoppingList(
                id: 'list_1',
                familyId: 'fam_old',
                name: 'Groceries',
                createdBy: 'u1',
                createdAt: DateTime(2026, 1, 1),
                updatedAt: DateTime(2026, 1, 1),
              ),
            );

        // Имитируем единственного подписчика UI, который отпишется после редиректа.
        final subscription = container.listen(
          joinFamilyProvider,
          (_, _) {},
          fireImmediately: true,
        );
        final notifier = container.read(joinFamilyProvider.notifier);

        final future = notifier.joinFamily('NEW123');
        await Future<void>.delayed(Duration.zero);

        expect(callOrder, ['join', 'log_joined']);
        expect(container.read(activeShoppingListProvider), isNull);
        expect(container.read(pendingInviteCodeProvider), isNull);

        // UI размонтируется до завершения оставшихся await.
        subscription.close();
        logGate.complete();
        await expectLater(future, completes);

        verifyNever(
          () => mockRepo.leaveFamily(
            familyId: any(named: 'familyId'),
            userId: any(named: 'userId'),
            clearUserFamilyId: any(named: 'clearUserFamilyId'),
          ),
        );
        verifyNever(() => mockRepo.linkUserToFamily(any(), any()));
      },
    );

    test('createFamilyProvider links owner atomically and survives autoDispose mid-await without throwing',
        () async {
      final mockRepo = _MockFamilyRepository();
      final createGate = Completer<void>();

      final createdFamily = Family(
        id: 'fam_created',
        name: 'Created',
        ownerId: 'u1',
        inviteCode: 'CRT123',
        memberIds: const ['u1'],
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(
        () => mockRepo.createFamily(
          any(),
          'u1',
          initialStores: any(named: 'initialStores'),
          initialTags: any(named: 'initialTags'),
          currency: any(named: 'currency'),
          linkOwnerToFamily: true,
        ),
      ).thenAnswer((_) async {
        await createGate.future;
        return createdFamily;
      });

      final container = ProviderContainer(
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          familyRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(pendingInviteCodeProvider.notifier).save('CRT123');

      final subscription = container.listen(
        createFamilyProvider,
        (_, _) {},
        fireImmediately: true,
      );
      final notifier = container.read(createFamilyProvider.notifier);

      final future = notifier.createFamily('Created');
      await Future<void>.delayed(Duration.zero);

      subscription.close();
      createGate.complete();
      await expectLater(future, completes);

      expect(container.read(pendingInviteCodeProvider), isNull);
      verify(
        () => mockRepo.createFamily(
          any(),
          'u1',
          initialStores: any(named: 'initialStores'),
          initialTags: any(named: 'initialTags'),
          currency: any(named: 'currency'),
          linkOwnerToFamily: true,
        ),
      ).called(1);
      verifyNever(() => mockRepo.linkUserToFamily(any(), any()));
    });
  });

  group('app_router kicked-member cleanup & transient authState errors', () {
    testWidgets(
      'pops imperative routes when kicked (familyId becomes null) and keeps route on transient profile error',
      (tester) async {
        final fakeFirestore = FakeFirebaseFirestore();
        await fakeFirestore.collection('families').doc('fam_1').set({
          'name': 'Test Family',
          'ownerId': 'owner_1',
          'memberIds': ['owner_1', 'u1'],
          'inviteCode': 'ABC123',
          'shoppingListId': 'fam_1',
          'createdAt': DateTime(2026, 1, 1),
          'updatedAt': DateTime(2026, 1, 1),
        });

        final mockUser = _MockUser();
        when(() => mockUser.uid).thenReturn('u1');

        final profileController = StreamController<UserProfile?>.broadcast();
        addTearDown(profileController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeFirestore),
              authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
              authStateProvider.overrideWith((ref) => profileController.stream),
              welcomeSeenProvider.overrideWith(
                () => _FixedWelcomeSeenNotifier(true),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                final router = ref.watch(routerProvider);
                return MaterialApp.router(
                  routerConfig: router,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('en'),
                );
              },
            ),
          ),
        );
        await tester.pump();

        // 1a. Начальный временный сбой снимка профиля на /splash не должен уводить на /auth или /welcome.
        profileController.addError(Exception('initial_transient_error'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(AuthScreen), findsNothing);
        expect(find.byType(WelcomeScreen), findsNothing);

        // Загружаем профиль с семьёй -> переход на ShoppingListScreen.
        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            familyId: 'fam_1',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(ShoppingListScreen), findsOneWidget);

        // 1b. Временная ошибка Firestore после загрузки не должна выбрасывать на /auth или /welcome.
        profileController.addError(Exception('unavailable'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(ShoppingListScreen), findsOneWidget);
        expect(find.byType(AuthScreen), findsNothing);

        // Восстанавливаем профиль с семьёй и открываем императивный модальный экран.
        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            familyId: 'fam_1',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final shoppingListContext = tester.element(
          find.byType(ShoppingListScreen),
        );
        unawaited(
          Navigator.of(shoppingListContext).push<void>(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => const Scaffold(
                body: Center(child: Text('imperative_modal_probe')),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('imperative_modal_probe'), findsOneWidget);

        // 2. Участника исключили из семьи (familyId == null): императивный роут закрыт,
        // пользователь переведён на FamilySetupScreen.
        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            familyId: null,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('imperative_modal_probe'), findsNothing);
        expect(find.byType(FamilySetupScreen), findsOneWidget);
      },
    );
  });
}

class _FixedWelcomeSeenNotifier extends WelcomeSeenNotifier {
  _FixedWelcomeSeenNotifier(this._seen);

  final bool _seen;

  @override
  bool? build() => _seen;
}
