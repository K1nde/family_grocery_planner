import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/core/router/app_router.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/welcome_seen_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/l10n/app_localizations_ru.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/settings/settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_lists_overview_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/statistics/providers/statistics_providers.dart';
import 'package:family_grocery_planner/ui/screens/statistics/statistics_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockUser extends Mock implements User {}

class _FixedWelcomeSeenNotifier extends WelcomeSeenNotifier {
  _FixedWelcomeSeenNotifier(this._value);

  final bool _value;

  @override
  bool? build() => _value;
}

class _TestCustomStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart'];
}

class _TestCustomTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(id: 'tag_1', name: 'Молочка', colorValue: 0xFF2196F3),
      ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Step 24 Navigation & Lazy Tabs', () {
    test('AppTheme configures native Predictive Back on Android and Cupertino on iOS/macOS', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        expect(
          theme.pageTransitionsTheme.builders[TargetPlatform.android],
          isA<PredictiveBackPageTransitionsBuilder>(),
        );
        expect(
          theme.pageTransitionsTheme.builders[TargetPlatform.iOS],
          isA<CupertinoPageTransitionsBuilder>(),
        );
        expect(
          theme.pageTransitionsTheme.builders[TargetPlatform.macOS],
          isA<CupertinoPageTransitionsBuilder>(),
        );
      }
    });

    testWidgets(
      'ShoppingListScreen lazy-mounts tabs 1 and 2 only when visited',
      (tester) async {
        int transactionsWatchCount = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              authStateProvider.overrideWith(
                (ref) => Stream.value(
                  const UserProfile(
                    uid: 'user_1',
                    email: 'sam@sambag.app',
                    displayName: 'Сэм',
                    familyId: 'fam_1',
                  ),
                ),
              ),
              currentFamilyProvider.overrideWith(
                (ref) => Stream.value(
                  const Family(
                    id: 'fam_1',
                    name: 'Семья',
                    ownerId: 'user_1',
                    inviteCode: 'ABC123',
                    memberIds: ['user_1'],
                  ),
                ),
              ),
              familyMembersStreamProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              shoppingListsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingList>[]),
              ),
              familyAllItemsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingItem>[]),
              ),
              familyPendingItemsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingItem>[]),
              ),
              familyRecentItemsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingItem>[]),
              ),
              familyTransactionsStreamProvider.overrideWith((ref, arg) {
                transactionsWatchCount++;
                return Stream.value(const <ShoppingItem>[]);
              }),
              firestoreSyncMetaStreamProvider.overrideWith(
                (ref) => Stream.value(const FirestoreSyncMeta()),
              ),
              customStoresProvider.overrideWith(_TestCustomStoresNotifier.new),
              customTagsProvider.overrideWith(_TestCustomTagsNotifier.new),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('ru'),
              home: ShoppingListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizationsRu();

        // Tab 0 is mounted; tabs 1 and 2 are NOT mounted yet.
        expect(find.byType(ShoppingListsOverviewScreen), findsOneWidget);
        expect(find.byType(StatisticsScreen, skipOffstage: false), findsNothing);
        expect(find.byType(SettingsScreen, skipOffstage: false), findsNothing);
        expect(transactionsWatchCount, 0);

        // Tap Tab 1 (Statistics): StatisticsScreen mounts & subscribes, Tab 2 still unmounted.
        await tester.tap(find.text(l10n.tabStats).last);
        await tester.pumpAndSettle();

        expect(find.byType(StatisticsScreen), findsOneWidget);
        expect(find.byType(SettingsScreen, skipOffstage: false), findsNothing);
        expect(transactionsWatchCount, greaterThanOrEqualTo(1));

        // Tap Tab 2 (Profile): SettingsScreen mounts; Tab 1 remains mounted offstage.
        await tester.tap(find.text(l10n.tabProfile).last);
        await tester.pumpAndSettle();

        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(
          find.byType(StatisticsScreen, skipOffstage: false),
          findsOneWidget,
        );

        // Return to Tab 0: Overview stays mounted.
        await tester.tap(find.text(l10n.tabList).last);
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingListsOverviewScreen), findsOneWidget);
        expect(
          find.byType(StatisticsScreen, skipOffstage: false),
          findsOneWidget,
        );
        expect(
          find.byType(SettingsScreen, skipOffstage: false),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'routerProvider pushes /shopping-list/:listId with native pop disposition, live rename, and clears activeShoppingListProvider on pop',
      (tester) async {
        final fakeFirestore = FakeFirebaseFirestore();
        final mockUser = _MockUser();
        when(() => mockUser.uid).thenReturn('u1');
        when(() => mockUser.emailVerified).thenReturn(true);

        final listsController = StreamController<List<ShoppingList>>.broadcast();
        addTearDown(listsController.close);

        final initialList = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Продукты',
          createdBy: 'u1',
          totalItems: 1,
          purchasedItems: 0,
          totalCost: 100.0,
          authorAvatarIndices: const [0],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );
        final secondList = ShoppingList(
          id: 'list_2',
          familyId: 'fam_1',
          name: 'Дача',
          createdBy: 'u1',
          totalItems: 0,
          purchasedItems: 0,
          totalCost: 0.0,
          authorAvatarIndices: const <int>[],
          createdAt: DateTime(2026, 1, 2),
          updatedAt: DateTime(2026, 1, 2),
        );

        late GoRouter router;
        late WidgetRef rootRef;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeFirestore),
              authStateChangesProvider.overrideWithValue(AsyncData(mockUser)),
              authStateProvider.overrideWith(
                (ref) => Stream.value(
                  const UserProfile(
                    uid: 'u1',
                    email: 'u1@example.com',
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
                    inviteCode: 'ABC123',
                    memberIds: ['u1'],
                  ),
                ),
              ),
              familyMembersStreamProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              shoppingListsStreamProvider.overrideWith(
                (ref, familyId) => listsController.stream,
              ),
              familyAllItemsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingItem>[]),
              ),
              familyPendingItemsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingItem>[]),
              ),
              familyRecentItemsStreamProvider.overrideWith(
                (ref, familyId) => Stream.value(const <ShoppingItem>[]),
              ),
              itemsByListStreamProvider.overrideWith(
                (ref, arg) => Stream.value(const <ShoppingItem>[]),
              ),
              firestoreSyncMetaStreamProvider.overrideWith(
                (ref) => Stream.value(const FirestoreSyncMeta()),
              ),
              customStoresProvider.overrideWith(_TestCustomStoresNotifier.new),
              customTagsProvider.overrideWith(_TestCustomTagsNotifier.new),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                rootRef = ref;
                router = ref.watch(routerProvider);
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

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        listsController.add([initialList, secondList]);
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingListsOverviewScreen), findsOneWidget);
        expect(find.text('Продукты'), findsOneWidget);

        // Tap list card -> navigates to /shopping-list/list_1
        await tester.tap(find.text('Продукты'));
        await tester.pumpAndSettle();
        listsController.add([initialList, secondList]);
        await tester.pumpAndSettle();

        expect(find.byType(SingleShoppingListScreen), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/shopping-list/list_1',
        );
        expect(router.canPop(), isTrue);

        // ModalRoute allows native pop (Cupertino swipe-back & Android Predictive Back)
        final detailRoute = ModalRoute.of(
          tester.element(find.byType(SingleShoppingListScreen)),
        );
        expect(detailRoute, isNotNull);
        expect(detailRoute!.popDisposition, RoutePopDisposition.pop);

        // Remote rename from stream updates app bar title live
        final renamedList = initialList.copyWith(name: 'Продукты на неделю');
        listsController.add([renamedList, secondList]);
        await tester.pumpAndSettle();
        expect(find.text('Продукты на неделю'), findsOneWidget);

        // Popping returns to /shopping-list and clears activeShoppingListProvider
        router.pop();
        await tester.pumpAndSettle();

        expect(find.byType(SingleShoppingListScreen), findsNothing);
        expect(find.byType(ShoppingListsOverviewScreen), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/shopping-list',
        );
        expect(rootRef.read(activeShoppingListProvider), isNull);

        // Deep link without extra resolves from shoppingListsStreamProvider
        router.go('/shopping-list/list_2');
        await tester.pump();
        listsController.add([renamedList, secondList]);
        await tester.pumpAndSettle();

        expect(find.byType(SingleShoppingListScreen), findsOneWidget);
        expect(find.text('Дача'), findsOneWidget);

        // Partner deletes the currently open list -> auto-returns to /shopping-list
        listsController.add([renamedList]);
        await tester.pumpAndSettle();
        await tester.pumpAndSettle();

        expect(find.byType(SingleShoppingListScreen), findsNothing);
        expect(find.byType(ShoppingListsOverviewScreen), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/shopping-list',
        );
      },
    );
  });
}
