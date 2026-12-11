import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/notifications/push_notification_service.dart';
import 'package:family_grocery_planner/core/router/app_router.dart';
import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';
import 'package:family_grocery_planner/features/auth/data/email_verification_service.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/welcome_seen_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/screens/invite_screen.dart';
import 'package:family_grocery_planner/features/items/data/items_repository.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/items/providers/item_suggestions_provider.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_list_card.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/archived_lists_screen.dart';
import 'package:family_grocery_planner/ui/screens/splash/splash_screen.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockUser extends Mock implements User {
  @override
  String get uid => 'u_test_1';
}

class _DelayedBarcodeService extends BarcodeCatalogService {
  final Map<String, Completer<BarcodeProductInfo?>> completers = {};

  @override
  Future<BarcodeProductInfo?> lookupOnline(
    String barcode, {
    StoreType? preferredStore,
    FirebaseFirestore? firestore,
    String? familyId,
  }) {
    final c = Completer<BarcodeProductInfo?>();
    completers[barcode] = c;
    return c.future;
  }
}

class _SpyAuthController extends AuthController {
  int signOutCalls = 0;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class _FixedWelcomeSeenNotifier extends WelcomeSeenNotifier {
  @override
  bool? build() => true;
}

class _EmptyStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>[];
}

class _EmptyRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

class _EmptyTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

Widget _wrapTestApp(
  Widget child, {
  Locale locale = const Locale('en'),
  List<dynamic> overrides = const [],
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [...overrides],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Block 5 Audit Fixes', () {
    test(
      'Fix #13: streamPendingItemsByFamilyId filters pending items, renameItemsStore paginates by cursor, and streamArchivedLists paginates',
      () async {
        final firestore = FakeFirebaseFirestore();
        final itemsRepo = ItemsRepository(firestore: firestore);
        final listsRepo = ShoppingListsRepository(
          firestore: firestore,
          itemsRepository: itemsRepo,
        );
        addTearDown(() {
          itemsRepo.dispose();
          listsRepo.dispose();
        });

        final now = DateTime(2026, 6, 1, 12);
        await itemsRepo.addItemsBatch([
          for (var i = 0; i < 6; i++)
            ShoppingItem(
              id: 'item_$i',
              listId: 'l1',
              familyId: 'fam_1',
              name: 'Product $i',
              storeKey: i == 5 ? 'Costco' : (i.isEven ? 'OldStore' : 'LegacyAlias'),
              isDone: i >= 4,
              addedBy: 'u1',
              updatedAt: now.add(Duration(minutes: i)),
            ),
        ]);

        // streamPendingItemsByFamilyId: only isDone == false, bounded by limit
        final pendingAll =
            await itemsRepo.streamPendingItemsByFamilyId('fam_1').first;
        expect(pendingAll.length, 4);
        expect(pendingAll.every((e) => !e.isDone), isTrue);

        final pendingLimited = await itemsRepo
            .streamPendingItemsByFamilyId('fam_1', limit: 2)
            .first;
        expect(pendingLimited.length, 2);

        // renameItemsStore across multiple cursor pages (pageSize: 2 over 6 items)
        await itemsRepo.renameItemsStore(
          familyId: 'fam_1',
          oldName: 'OldStore',
          newName: 'Magnit',
          aliases: const {'legacyalias'},
          pageSize: 2,
        );

        final itemsSnap = await firestore
            .collection('families')
            .doc('fam_1')
            .collection('items')
            .get();
        for (final doc in itemsSnap.docs) {
          if (doc.id == 'item_5') {
            expect(doc.data()['storeKey'], 'Costco');
          } else {
            expect(doc.data()['storeKey'], 'Magnit');
          }
        }

        // Archived lists pagination
        final listsCol =
            firestore.collection('families').doc('fam_1').collection('lists');
        for (var i = 0; i < 4; i++) {
          await listsCol.doc('list_$i').set({
            'id': 'list_$i',
            'familyId': 'fam_1',
            'name': 'List $i',
            'createdBy': 'u1',
            'isDone': i < 3,
            'isArchived': i < 3,
            'totalItems': i + 1,
            'purchasedItems': i + 1,
            'totalCost': (i + 1) * 2.0,
            'authorAvatarIndices': const <int>[],
            'createdAt': Timestamp.fromDate(now),
            'updatedAt': Timestamp.fromDate(now.add(Duration(minutes: i))),
          });
        }

        final archivedPage1 =
            await listsRepo.streamArchivedLists('fam_1', limit: 2).first;
        expect(archivedPage1.length, 2);
        expect(archivedPage1.every((l) => l.isArchived), isTrue);

        final archivedAll =
            await listsRepo.streamArchivedLists('fam_1', limit: 10).first;
        expect(archivedAll.length, 3);

        // Providers: familyRecentItemsStreamProvider + statisticsSummaryProvider via familyPendingItemsStreamProvider
        final providerContainer = ProviderContainer(
          overrides: [
            firestoreProvider.overrideWithValue(firestore),
            customStoresProvider.overrideWith(_EmptyStoresNotifier.new),
            storeRenamesProvider.overrideWith(_EmptyRenamesNotifier.new),
            customTagsProvider.overrideWith(_EmptyTagsNotifier.new),
          ],
        );
        addTearDown(providerContainer.dispose);
        final suggestions =
            providerContainer.read(familyItemSuggestionsProvider('fam_1'));
        expect(suggestions, isNotEmpty);

        final statsSub = providerContainer.listen(
          statisticsSummaryProvider((
            familyId: 'fam_1',
            selectedListId: null,
            period: StatsPeriod.allTime,
          )),
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(statsSub.close);
        await providerContainer
            .read(familyPendingItemsStreamProvider('fam_1').future);
        final statsState = statsSub.read();
        expect(statsState.hasValue, isTrue);
        expect(statsState.value!.pendingItems.length, 4);
      },
    );

    testWidgets(
      'Fix #13: ArchivedListsScreen renders Load more when page is full and expands limit on tap',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        final now = DateTime(2026, 6, 2);
        final listsCol =
            firestore.collection('families').doc('fam_1').collection('lists');
        for (var i = 0; i < 3; i++) {
          await listsCol.doc('arch_$i').set({
            'id': 'arch_$i',
            'familyId': 'fam_1',
            'name': 'Archived List $i',
            'createdBy': 'u1',
            'isDone': true,
            'isArchived': true,
            'totalItems': 1,
            'purchasedItems': 1,
            'totalCost': 5.0,
            'authorAvatarIndices': const <int>[],
            'createdAt': Timestamp.fromDate(now),
            'updatedAt': Timestamp.fromDate(now.add(Duration(minutes: i))),
          });
        }

        await tester.pumpWidget(
          _wrapTestApp(
            const ArchivedListsScreen(pageSize: 2),
            overrides: [
              firestoreProvider.overrideWithValue(firestore),
              currentFamilyIdProvider.overrideWithValue('fam_1'),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Load more'), findsOneWidget);
        expect(find.byType(SwipeableShoppingListCard), findsNWidgets(2));

        await tester.tap(find.widgetWithText(AppButton, 'Load more'));
        await tester.pumpAndSettle();

        expect(find.byType(SwipeableShoppingListCard), findsNWidgets(3));
        expect(find.text('Archived List 0'), findsOneWidget);
        expect(find.text('Archived List 1'), findsOneWidget);
        expect(find.text('Archived List 2'), findsOneWidget);
        expect(find.text('Load more'), findsNothing);
      },
    );

    test(
      'Fix #25: AuthController clears pendingRegistration immediately when userCreated == true even if signIn fails',
      () async {
        final mockAuth = _MockAuthService();
        when(
          () => mockAuth.signIn(
            email: any(named: 'email'),
            password: any(named: 'password'),
            fallbackDisplayName: any(named: 'fallbackDisplayName'),
          ),
        ).thenThrow(Exception('Transient signIn failure'));

        final verificationService = EmailVerificationService(
          caller: (name, data) async {
            if (name == 'requestEmailCode') {
              return {'ok': true, 'resendAfterSeconds': 60};
            }
            if (name == 'verifyEmailCode') {
              return {'verified': true, 'userCreated': true, 'uid': 'uid_new'};
            }
            return {};
          },
        );

        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(mockAuth),
            emailVerificationServiceProvider
                .overrideWithValue(verificationService),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(authControllerProvider.notifier);
        final started = await controller.startRegistration(
          email: 'new@example.com',
          password: 'password123',
          displayName: 'Alex',
        );
        expect(started, isTrue);
        expect(controller.pendingRegistration, isNotNull);

        final verified = await controller.verifyEmailAndRegister('123456');
        expect(verified, isFalse);
        expect(controller.pendingRegistration, isNull);
      },
    );

    test(
      'Fix #27: SettingsController, ItemFormController, and Stores/Tags notifiers guard async completions after dispose and stale scan',
      () async {
        // 1. SettingsController disposed while permission check awaits
        final permCompleter = Completer<PushPermissionState>();
        final pushService = PushNotificationService(
          firestore: FakeFirebaseFirestore(),
          checkPermissionOverride: () => permCompleter.future,
          getTokenOverride: () async => 'tok',
          getInitialMessageOverride: () async => null,
        );
        addTearDown(pushService.dispose);

        final settingsController = SettingsController(
          pushNotificationService: pushService,
        );
        final refreshFuture = settingsController.refreshPushPermissionStatus();
        settingsController.dispose();
        permCompleter.complete(PushPermissionState.denied);
        await refreshFuture; // must not throw on notifyListeners

        // 2. ItemFormController generation guard in onBarcodeScanned & null-safe prepareSaveResult
        final delayedBarcode = _DelayedBarcodeService();
        final formController = ItemFormController(
          barcodeService: delayedBarcode,
        );
        addTearDown(formController.dispose);

        // prepareSaveResult safely handles unmounted FormKey without NPE
        expect(
          formController.prepareSaveResult(formKey: GlobalKey<FormState>()),
          isNull,
        );

        final scan1 = formController.onBarcodeScanned(
          '11111111',
          notFoundMessage: 'Not found',
        );
        final scan2 = formController.onBarcodeScanned(
          '22222222',
          notFoundMessage: 'Not found',
        );

        delayedBarcode.completers['22222222']!.complete(
          const BarcodeProductInfo(
            barcode: '22222222',
            name: 'Newer Scan Product',
            suggestedStore: StoreType.walmart,
            source: 'Custom',
          ),
        );
        await scan2;
        expect(formController.nameController.text, 'Newer Scan Product');

        // Stale scan1 arrives later with a different product -> ignored!
        delayedBarcode.completers['11111111']!.complete(
          const BarcodeProductInfo(
            barcode: '11111111',
            name: 'Stale Scan Product',
            suggestedStore: StoreType.kroger,
            source: 'Custom',
          ),
        );
        await scan1;
        expect(formController.nameController.text, 'Newer Scan Product');

        // 3. Container disposed while CustomStoresNotifier / CustomTagsNotifier _init awaits
        final storeTagContainer = ProviderContainer(
          overrides: [
            familySyncEnabledProvider.overrideWithValue(false),
          ],
        );
        storeTagContainer.read(customStoresProvider);
        storeTagContainer.read(customTagsProvider);
        storeTagContainer.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
    );

    testWidgets(
      'Fix #28: SplashScreen renders ErrorState+Retry+SignOut on profile error, GoRouter handles unknown routes and /invite without extra',
      (tester) async {
        final spyAuthController = _SpyAuthController();
        final mockUser = _MockUser();

        // 1. SplashScreen ErrorState + Sign Out
        await tester.pumpWidget(
          _wrapTestApp(
            const SplashScreen(),
            overrides: [
              authStateChangesProvider.overrideWith((ref) => Stream.value(mockUser)),
              authStateProvider.overrideWith(
                (ref) => Stream<UserProfile?>.error(Exception('network down')),
              ),
              authControllerProvider.overrideWith(() => spyAuthController),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Sign Out'), findsOneWidget);

        await tester.tap(find.widgetWithText(AppButton, 'Sign Out'));
        await tester.pump();
        expect(spyAuthController.signOutCalls, 1);

        // 2. GoRouter errorBuilder & /invite resolving Family from currentFamilyProvider
        const testProfile = UserProfile(
          uid: 'u_test_1',
          email: 'u@example.com',
          displayName: 'Sam',
          familyId: 'fam_1',
        );
        const testFamily = Family(
          id: 'fam_1',
          name: 'My Household',
          ownerId: 'u_test_1',
          inviteCode: 'INV789',
          memberIds: <String>['u_test_1'],
        );

        late dynamic router;
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              welcomeSeenProvider.overrideWith(_FixedWelcomeSeenNotifier.new),
              authStateChangesProvider
                  .overrideWith((ref) => Stream.value(mockUser)),
              authStateProvider
                  .overrideWith((ref) => Stream.value(testProfile)),
              currentFamilyProvider
                  .overrideWith((ref) => Stream.value(testFamily)),
              familyMembersStreamProvider
                  .overrideWith((ref) => Stream.value(const [])),
              shoppingListsStreamProvider
                  .overrideWith((ref, _) => Stream.value(const <ShoppingList>[])),
              familyAllItemsStreamProvider
                  .overrideWith((ref, _) => Stream.value(const <ShoppingItem>[])),
              familyPendingItemsStreamProvider
                  .overrideWith((ref, _) => Stream.value(const <ShoppingItem>[])),
              familyRecentItemsStreamProvider
                  .overrideWith((ref, _) => Stream.value(const <ShoppingItem>[])),
              customStoresProvider.overrideWith(CustomStoresNotifier.new),
              customTagsProvider.overrideWith(CustomTagsNotifier.new),
              familySyncEnabledProvider.overrideWithValue(false),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(
                  theme: AppTheme.light,
                  routerConfig: router,
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('en'),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        router.go('/invite');
        await tester.pumpAndSettle();
        expect(find.byType(InviteScreen), findsOneWidget);
        expect(find.text('INV789'), findsOneWidget);

        router.go('/totally-non-existent-route');
        await tester.pumpAndSettle();
        expect(find.text('Page not found'), findsOneWidget);
        expect(find.text('Go to home'), findsOneWidget);
      },
    );

    test(
      'Fix #28: PushNotificationService.sanitizeNavigationRoute allows allowlisted routes and drops malformed/unknown routes',
      () {
        expect(
          PushNotificationService.sanitizeNavigationRoute('/shopping-list'),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/shopping-list/list_1'),
          '/shopping-list/list_1',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/settings'),
          '/settings',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/invite'),
          '/invite',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/family-setup?code=ABC123'),
          '/family-setup?code=ABC123',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/join/ABC123'),
          '/join/ABC123',
        );

        expect(
          PushNotificationService.sanitizeNavigationRoute('//evil.example/phish'),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('https://evil.example/a'),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/shopping-list/../settings'),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/shopping-list/a/b'),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute('/admin'),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute(''),
          '/shopping-list',
        );
        expect(
          PushNotificationService.sanitizeNavigationRoute(null),
          '/shopping-list',
        );
      },
    );
  });
}
