import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/router/app_router.dart';
import 'package:family_grocery_planner/core/utils/invite_link_parser.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/welcome_seen_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/recipes/models/parsed_recipe.dart';
import 'package:family_grocery_planner/features/recipes/services/local_recipe_parser.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/buttons/app_button.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_settings_tile.dart';
import 'package:family_grocery_planner/ui/screens/auth/auth_screen.dart';
import 'package:family_grocery_planner/ui/screens/family_setup/family_setup_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/stores_settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/providers/shopping_list_providers.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/widgets/frequent_purchases_section.dart';
import 'package:family_grocery_planner/ui/screens/statistics/widgets/notion_purchase_history.dart';
import 'package:family_grocery_planner/ui/screens/welcome/welcome_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockUser extends Mock implements User {}

class _FixedWelcomeSeenNotifier extends WelcomeSeenNotifier {
  _FixedWelcomeSeenNotifier(this._value);

  final bool _value;

  @override
  bool? build() => _value;
}

class _FixedStoresNotifier extends CustomStoresNotifier {
  _FixedStoresNotifier(this._stores);

  final List<String> _stores;

  @override
  List<String> build() => _stores;
}

class _FixedTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

class _StubStoreRenamesNotifier extends StoreRenamesNotifier {
  @override
  Map<String, String> build() => const <String, String>{};
}

class _StubSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatus build() => SyncStatus.synced;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Step 29: Search Inside Shopping Lists', () {
    test('computeShoppingListViewState filters by name, note, tag, and store', () {
      final now = DateTime(2026, 12, 1);
      final items = <ShoppingItem>[
        ShoppingItem(
          id: '1',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Фермерское молоко',
          note: 'безлактозное',
          tagName: 'Молочка',
          storeKey: 'Walmart',
          addedBy: 'Сэм',
          updatedAt: now,
        ),
        ShoppingItem(
          id: '2',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Хлеб ржаной',
          note: 'в нарезке',
          tagName: 'Выпечка',
          storeKey: 'Магнит',
          addedBy: 'Сэм',
          updatedAt: now,
        ),
      ];

      final byName = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(searchQuery: 'хлеб'),
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        tagsMap: const <String, ItemTag>{},
      );
      expect(byName.visibleItems.map((i) => i.id).toList(), ['2']);
      expect(byName.isFiltered, isTrue);

      final byNote = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(searchQuery: 'БЕЗЛАКТОЗ'),
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        tagsMap: const <String, ItemTag>{},
      );
      expect(byNote.visibleItems.map((i) => i.id).toList(), ['1']);

      final byTag = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(searchQuery: 'выпечка'),
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        tagsMap: const <String, ItemTag>{},
      );
      expect(byTag.visibleItems.map((i) => i.id).toList(), ['2']);

      final byStore = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(searchQuery: 'магнит'),
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        tagsMap: const <String, ItemTag>{},
      );
      expect(byStore.visibleItems.map((i) => i.id).toList(), ['2']);

      final noMatch = computeShoppingListViewState(
        syncedItems: items,
        filter: const ShoppingListViewFilter(searchQuery: 'несуществующий'),
        allStores: const <AppStore>[],
        storeRenames: const <String, String>{},
        tagsMap: const <String, ItemTag>{},
      );
      expect(noMatch.visibleItems, isEmpty);
      expect(noMatch.allActiveItems.length, 2);
      expect(noMatch.searchQuery, 'несуществующий');
    });

    testWidgets(
      'SingleShoppingListScreen toggles search field, filters, shows empty search CTA, and clears',
      (tester) async {
        final fakeDb = FakeFirebaseFirestore();
        final list = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Продукты',
          createdBy: 'u1',
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );
        final items = <ShoppingItem>[
          ShoppingItem(
            id: 'i1',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Кофе зерновой',
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            updatedAt: DateTime(2026, 12, 1),
          ),
          ShoppingItem(
            id: 'i2',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Зелёный чай',
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            updatedAt: DateTime(2026, 12, 1),
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeDb),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
              authStateProvider.overrideWith(
                (ref) => Stream.value(
                  const UserProfile(
                    uid: 'u1',
                    email: 'u1@test.app',
                    displayName: 'Сэм',
                    familyId: 'fam_1',
                  ),
                ),
              ),
              familyMembersStreamProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              shoppingListsStreamProvider.overrideWith(
                (ref, _) => Stream.value(<ShoppingList>[list]),
              ),
              itemsByListStreamProvider.overrideWith(
                (ref, _) => Stream.value(items),
              ),
              customStoresProvider.overrideWith(
                () => _FixedStoresNotifier(const <String>['Walmart']),
              ),
              storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
              customTagsProvider.overrideWith(_FixedTagsNotifier.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: SingleShoppingListScreen(shoppingList: list),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Кофе зерновой'), findsOneWidget);
        expect(find.text('Зелёный чай'), findsOneWidget);
        expect(find.byKey(const ValueKey('list_search_field')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('list_search_toggle_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('list_search_field')), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('list_search_field')),
          'кофе',
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Кофе зерновой'), findsOneWidget);
        expect(find.text('Зелёный чай'), findsNothing);

        await tester.enterText(
          find.byKey(const ValueKey('list_search_field')),
          'авокадо',
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Ничего не найдено'), findsOneWidget);
        expect(find.text('Сбросить поиск'), findsOneWidget);

        final clearBtn = find.widgetWithText(AppButton, 'Сбросить поиск');
        await tester.ensureVisible(clearBtn);
        await tester.tap(clearBtn);
        await tester.pumpAndSettle();

        expect(find.text('Кофе зерновой'), findsOneWidget);
        expect(find.text('Зелёный чай'), findsOneWidget);
        expect(find.byKey(const ValueKey('list_search_field')), findsNothing);
      },
    );
  });

  group('Step 29: Frequent Purchases (1-Tap Add)', () {
    testWidgets(
      'Empty SingleShoppingListScreen displays FrequentPurchasesSection and 1-tap adds item',
      (tester) async {
        final fakeDb = FakeFirebaseFirestore();
        final list = ShoppingList(
          id: 'list_empty',
          familyId: 'fam_1',
          name: 'Новый список',
          createdBy: 'u1',
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );
        final historyItems = <ShoppingItem>[
          ShoppingItem(
            id: 'h1',
            listId: 'old_list',
            familyId: 'fam_1',
            name: 'Овсянка',
            estimatedPrice: 4.5,
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            isDone: true,
            updatedAt: DateTime(2026, 11, 20),
          ),
          ShoppingItem(
            id: 'h2',
            listId: 'old_list',
            familyId: 'fam_1',
            name: 'Овсянка',
            estimatedPrice: 4.5,
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            isDone: true,
            updatedAt: DateTime(2026, 11, 28),
          ),
          ShoppingItem(
            id: 'h3',
            listId: 'old_list',
            familyId: 'fam_1',
            name: 'Апельсины',
            estimatedPrice: 3.0,
            storeKey: '',
            addedBy: 'Сэм',
            isDone: true,
            updatedAt: DateTime(2026, 11, 25),
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeDb),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
              authStateProvider.overrideWith(
                (ref) => Stream.value(
                  const UserProfile(
                    uid: 'u1',
                    email: 'u1@test.app',
                    displayName: 'Сэм',
                    familyId: 'fam_1',
                  ),
                ),
              ),
              familyMembersStreamProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              shoppingListsStreamProvider.overrideWith(
                (ref, _) => Stream.value(<ShoppingList>[list]),
              ),
              itemsByListStreamProvider.overrideWith(
                (ref, _) => Stream.value(const <ShoppingItem>[]),
              ),
              familyAllItemsStreamProvider.overrideWith(
                (ref, _) => Stream.value(historyItems),
              ),
              familyRecentItemsStreamProvider.overrideWith(
                (ref, _) => Stream.value(historyItems),
              ),
              customStoresProvider.overrideWith(
                () => _FixedStoresNotifier(const <String>['Walmart']),
              ),
              storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
              customTagsProvider.overrideWith(_FixedTagsNotifier.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: SingleShoppingListScreen(shoppingList: list),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(FrequentPurchasesSection), findsOneWidget);
        expect(find.text('ЧАСТЫЕ ПОКУПКИ'), findsOneWidget);
        expect(find.text('Овсянка'), findsOneWidget);
        expect(find.text('Апельсины'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const ValueKey('frequent_chip_овсянка')),
        );
        await tester.tap(find.byKey(const ValueKey('frequent_chip_овсянка')));
        await tester.pumpAndSettle();

        final savedItems = await fakeDb
            .collection('families')
            .doc('fam_1')
            .collection('items')
            .get();
        expect(savedItems.docs.length, 1);
        expect(savedItems.docs.first.data()['name'], 'Овсянка');
        expect(savedItems.docs.first.data()['listId'], 'list_empty');
        expect(savedItems.docs.first.data()['storeKey'], 'Walmart');

        // Очистим очередь 4.5s таймера снекбара до завершения теста.
        await tester.pump(const Duration(seconds: 4));
      },
    );
  });

  group('Step 29: Virtualization (NotionPurchaseHistory & Settings)', () {
    testWidgets('StoresSettingsScreen virtualizes 100 stores with SliverList',
        (tester) async {
      final manyStores = List<String>.generate(100, (i) => 'Store_$i');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(
              () => _FixedStoresNotifier(manyStores),
            ),
            storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: const StoresSettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(CustomScrollView), findsOneWidget);
      final mountedTiles = tester.widgetList<SwipeableSettingsTile>(
        find.byType(SwipeableSettingsTile),
      );
      expect(mountedTiles.length, greaterThan(0));
      expect(mountedTiles.length, lessThan(40));
    });

    testWidgets(
      'NotionPurchaseHistory virtualizes large day item lists and paginates days',
      (tester) async {
        final today = DateTime.now();
        final manyTodayItems = List<ShoppingItem>.generate(
          80,
          (i) => ShoppingItem(
            id: 'hist_$i',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Товар_$i',
            storeKey: '',
            addedBy: 'Сэм',
            estimatedPrice: 1.5,
            isDone: true,
            updatedAt: today,
          ),
        );
        final multiDayItems = <ShoppingItem>[
          ...manyTodayItems,
          for (int d = 1; d <= 9; d++)
            ShoppingItem(
              id: 'day_$d',
              listId: 'list_1',
              familyId: 'fam_1',
              name: 'День_$d',
              storeKey: '',
              addedBy: 'Сэм',
              estimatedPrice: 2.0,
              isDone: true,
              updatedAt: today.subtract(Duration(days: d)),
            ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: SingleChildScrollView(
                child: NotionPurchaseHistory(purchasedItems: multiDayItems),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.byType(ListView),
          findsOneWidget,
        );
        // Виртуализованный ListView рисует только видимую часть из 80 товаров.
        final visibleItemTexts = find.textContaining('Товар_').evaluate().length;
        expect(visibleItemTexts, greaterThan(0));
        expect(visibleItemTexts, lessThan(35));

        final showMoreBtn =
            find.byKey(const ValueKey('history_show_more_days_button'));
        expect(showMoreBtn, findsOneWidget);
        await tester.ensureVisible(showMoreBtn);
        await tester.pumpAndSettle();
        await tester.tap(showMoreBtn);
        await tester.pumpAndSettle();

        expect(showMoreBtn, findsNothing);
      },
    );
  });

  group('Step 29: Negative Security, Router & Auth Guard Tests', () {
    testWidgets(
      'routerProvider redirects unauthenticated user away from protected routes',
      (tester) async {
        Future<void> verifyUnauthenticatedRedirect({
          required bool welcomeSeen,
          required String attemptedRoute,
          required Type expectedScreen,
        }) async {
          late GoRouter router;
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('unauth_${welcomeSeen}_$attemptedRoute'),
              overrides: [
                authStateChangesProvider.overrideWithValue(
                  const AsyncData<User?>(null),
                ),
                authStateProvider.overrideWithValue(
                  const AsyncData<UserProfile?>(null),
                ),
                welcomeSeenProvider.overrideWith(
                  () => _FixedWelcomeSeenNotifier(welcomeSeen),
                ),
              ],
              child: Consumer(
                builder: (context, ref, _) {
                  router = ref.watch(routerProvider);
                  return MaterialApp.router(
                    theme: AppTheme.light,
                    routerConfig: router,
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    locale: const Locale('ru'),
                  );
                },
              ),
            ),
          );

          await tester.pumpAndSettle();
          router.go(attemptedRoute);
          await tester.pumpAndSettle();

          expect(find.byType(expectedScreen), findsOneWidget);
          expect(find.byType(ShoppingListScreen), findsNothing);
        }

        await verifyUnauthenticatedRedirect(
          welcomeSeen: false,
          attemptedRoute: '/shopping-list',
          expectedScreen: WelcomeScreen,
        );
        await verifyUnauthenticatedRedirect(
          welcomeSeen: true,
          attemptedRoute: '/shopping-list/list_1',
          expectedScreen: AuthScreen,
        );
        await verifyUnauthenticatedRedirect(
          welcomeSeen: true,
          attemptedRoute: '/settings',
          expectedScreen: AuthScreen,
        );
        await verifyUnauthenticatedRedirect(
          welcomeSeen: true,
          attemptedRoute: '/create-family',
          expectedScreen: AuthScreen,
        );
      },
    );

    testWidgets(
      'routerProvider redirects signed-in user without family or mismatched uid away from /shopping-list',
      (tester) async {
        final mockUser = _MockUser();
        when(() => mockUser.uid).thenReturn('u_real');
        when(() => mockUser.emailVerified).thenReturn(true);

        late GoRouter router;

        // 1. Валидный пользователь без familyId -> обязан попасть на /family-setup.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('router_no_family'),
            overrides: [
              authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
              authStateProvider.overrideWithValue(
                const AsyncData<UserProfile?>(
                  UserProfile(
                    uid: 'u_real',
                    email: 'u@test.app',
                    displayName: 'Сэм',
                    familyId: null,
                  ),
                ),
              ),
              welcomeSeenProvider.overrideWith(
                () => _FixedWelcomeSeenNotifier(true),
              ),
              currentFamilyProvider.overrideWithValue(
                const AsyncData<Family?>(null),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(
                  theme: AppTheme.light,
                  routerConfig: router,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('ru'),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        router.go('/shopping-list/list_1');
        await tester.pumpAndSettle();
        expect(find.byType(FamilySetupScreen), findsOneWidget);
        expect(find.byType(ShoppingListScreen), findsNothing);

        // 2. Рассинхрон uid профиля и authUser -> считается незалогиненным, уходит на /auth.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('router_mismatched_uid'),
            overrides: [
              authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
              authStateProvider.overrideWithValue(
                const AsyncData<UserProfile?>(
                  UserProfile(
                    uid: 'u_other_stale',
                    email: 'other@test.app',
                    displayName: 'Чужой',
                    familyId: 'fam_other',
                  ),
                ),
              ),
              welcomeSeenProvider.overrideWith(
                () => _FixedWelcomeSeenNotifier(true),
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(
                  theme: AppTheme.light,
                  routerConfig: router,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('ru'),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(AuthScreen), findsOneWidget);
        expect(find.byType(ShoppingListScreen), findsNothing);
      },
    );

    testWidgets(
      'routerProvider protects authenticated family user from /auth and handles /join deep link',
      (tester) async {
        final fakeDb = FakeFirebaseFirestore();
        final mockUser = _MockUser();
        when(() => mockUser.uid).thenReturn('u1');
        when(() => mockUser.emailVerified).thenReturn(true);

        late GoRouter router;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeDb),
              authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
              authStateProvider.overrideWith(
                (ref) => Stream.value(
                  const UserProfile(
                    uid: 'u1',
                    email: 'u1@test.app',
                    displayName: 'Сэм',
                    familyId: 'fam_1',
                  ),
                ),
              ),
              welcomeSeenProvider.overrideWith(
                () => _FixedWelcomeSeenNotifier(true),
              ),
              currentFamilyProvider.overrideWith(
                (ref) => Stream.value(
                  const Family(
                    id: 'fam_1',
                    name: 'Семья',
                    ownerId: 'u1',
                    inviteCode: 'FAM123',
                    memberIds: ['u1'],
                  ),
                ),
              ),
              familyMembersStreamProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              shoppingListsStreamProvider.overrideWith(
                (ref, _) => Stream.value(const <ShoppingList>[]),
              ),
              familyAllItemsStreamProvider.overrideWith(
                (ref, _) => Stream.value(const <ShoppingItem>[]),
              ),
              familyPendingItemsStreamProvider.overrideWith(
                (ref, _) => Stream.value(const <ShoppingItem>[]),
              ),
              familyRecentItemsStreamProvider.overrideWith(
                (ref, _) => Stream.value(const <ShoppingItem>[]),
              ),
              customStoresProvider.overrideWith(
                () => _FixedStoresNotifier(const <String>['Walmart']),
              ),
              storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
              customTagsProvider.overrideWith(_FixedTagsNotifier.new),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(
                  theme: AppTheme.light,
                  routerConfig: router,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: const Locale('ru'),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(ShoppingListScreen), findsOneWidget);

        router.go('/auth');
        await tester.pumpAndSettle();
        expect(find.byType(ShoppingListScreen), findsOneWidget);

        router.go('/welcome');
        await tester.pumpAndSettle();
        expect(find.byType(ShoppingListScreen), findsOneWidget);

        router.go('/join?code=ABC123');
        await tester.pumpAndSettle();
        expect(find.byType(FamilySetupScreen), findsOneWidget);
      },
    );

    test('LocalRecipeParser blocks dangerous schemes, private IPs, and credentials',
        () async {
      final parser = LocalRecipeParser(useIsolate: false);
      const blockedUrls = <String>[
        'file:///etc/passwd',
        'javascript:alert(1)',
        'http://127.0.0.1/r',
        'http://169.254.169.254/latest/meta-data',
        'https://[::1]/r',
        'https://user:pass@example.com/r',
      ];

      for (final badUrl in blockedUrls) {
        await expectLater(
          parser.parseUrl(badUrl, fallbackTitle: 'Recipe'),
          throwsA(isA<RecipeImportException>()),
          reason: 'Blocked URL $badUrl must throw RecipeImportException',
        );
      }
    });

    test('InviteLinkParser rejects XSS, path traversal, and invalid code lengths',
        () {
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('sambag://join?code=%3Cscript%3Ealert(1)%3C/script%3E'),
        ),
        isNull,
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('https://sambag.app/join/../../admin'),
        ),
        isNull,
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('sambag://join?code=ABC'),
        ),
        isNull,
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('sambag://join?code=ABCDEFGH'),
        ),
        isNull,
      );
      expect(
        InviteLinkParser.extractFromRaw('<script>alert(1)</script>'),
        isNull,
      );
      expect(InviteLinkParser.extractFromRaw('../../admin'), isNull);
    });
  });
}
