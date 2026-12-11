import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/data/family_activity_repository.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/data/items_repository.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/services/pending_item_image_queue.dart';
import 'package:family_grocery_planner/features/stores/models/app_store.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family_event.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/cards/swipeable_shopping_item_tile.dart';
import 'package:family_grocery_planner/ui/components/feedback/in_app_notification_overlay.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/providers/shopping_list_providers.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockItemsRepository extends Mock implements ItemsRepository {}

class _MockShoppingListsRepository extends Mock
    implements ShoppingListsRepository {}

class _MockFamilyActivityRepository extends Mock
    implements FamilyActivityRepository {}

class _MockPendingItemImageQueue extends Mock
    implements PendingItemImageQueue {}

class _FixedStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>['Walmart'];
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

  group('Block 1 P0 Audit Fixes', () {
    test(
      'Fix #4: computeShoppingListViewState preserves unfilteredTotalCost when searched or filtered',
      () {
        final now = DateTime(2026, 12, 1);
        final items = <ShoppingItem>[
          ShoppingItem(
            id: 'i1',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Молоко',
            quantity: 2,
            estimatedPrice: 100.0,
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            updatedAt: now,
          ),
          ShoppingItem(
            id: 'i2',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Хлеб',
            quantity: 1,
            estimatedPrice: 50.0,
            storeKey: 'Kroger',
            isDone: true,
            addedBy: 'Сэм',
            updatedAt: now,
          ),
        ];

        final unfiltered = computeShoppingListViewState(
          syncedItems: items,
          filter: const ShoppingListViewFilter(),
          allStores: const <AppStore>[],
          storeRenames: const <String, String>{},
          tagsMap: const <String, ItemTag>{},
        );
        expect(unfiltered.totalListPrice, 250.0);
        expect(unfiltered.unfilteredTotalCost, 250.0);

        final searched = computeShoppingListViewState(
          syncedItems: items,
          filter: const ShoppingListViewFilter(searchQuery: 'молоко'),
          allStores: const <AppStore>[],
          storeRenames: const <String, String>{},
          tagsMap: const <String, ItemTag>{},
        );
        expect(searched.totalListPrice, 200.0);
        expect(searched.unfilteredTotalCost, 250.0);

        final filteredNoMatch = computeShoppingListViewState(
          syncedItems: items,
          filter: const ShoppingListViewFilter(
            selectedStoreKeys: <String>{'other_store'},
          ),
          allStores: const <AppStore>[],
          storeRenames: const <String, String>{},
          tagsMap: const <String, ItemTag>{},
        );
        expect(filteredNoMatch.totalListPrice, 0.0);
        expect(filteredNoMatch.unfilteredTotalCost, 250.0);
      },
    );

    testWidgets(
      'Fix #4 & #12: Searching in SingleShoppingListScreen debounces 180ms and never overwrites Firestore totalCost',
      (tester) async {
        final fakeDb = FakeFirebaseFirestore();
        final mockListsRepo = _MockShoppingListsRepository();
        when(() => mockListsRepo.currentSyncMeta)
            .thenReturn((hasPendingWrites: false, isFromCache: false));
        when(() => mockListsRepo.syncMetaStream)
            .thenAnswer((_) => const Stream.empty());
        when(
          () => mockListsRepo.syncListSummary(
            familyId: any(named: 'familyId'),
            listId: any(named: 'listId'),
            totalItems: any(named: 'totalItems'),
            purchasedItems: any(named: 'purchasedItems'),
            totalCost: any(named: 'totalCost'),
            authorAvatarIndices: any(named: 'authorAvatarIndices'),
          ),
        ).thenAnswer((_) async {});

        final list = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Продукты',
          createdBy: 'u1',
          totalItems: 2,
          purchasedItems: 0,
          totalCost: 250.0,
          authorAvatarIndices: const <int>[0],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );
        final items = <ShoppingItem>[
          ShoppingItem(
            id: 'i1',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Кофе зерновой',
            quantity: 1,
            estimatedPrice: 200.0,
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            authorAvatarIndex: 0,
            updatedAt: DateTime(2026, 12, 1),
          ),
          ShoppingItem(
            id: 'i2',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Чай зелёный',
            quantity: 1,
            estimatedPrice: 50.0,
            storeKey: 'Walmart',
            addedBy: 'Сэм',
            authorAvatarIndex: 0,
            updatedAt: DateTime(2026, 12, 1),
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeDb),
              shoppingListsRepositoryProvider.overrideWithValue(mockListsRepo),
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
              customStoresProvider.overrideWith(_FixedStoresNotifier.new),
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

        verifyNever(
          () => mockListsRepo.syncListSummary(
            familyId: any(named: 'familyId'),
            listId: any(named: 'listId'),
            totalItems: any(named: 'totalItems'),
            purchasedItems: any(named: 'purchasedItems'),
            totalCost: any(named: 'totalCost'),
            authorAvatarIndices: any(named: 'authorAvatarIndices'),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('list_search_toggle_button')));
        await tester.pumpAndSettle();

        // Enter search query and verify debounce delays filtering for 180ms
        await tester.enterText(
          find.byKey(const ValueKey('list_search_field')),
          'кофе',
        );
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.text('Чай зелёный'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 150));
        await tester.pumpAndSettle();
        expect(find.text('Кофе зерновой'), findsOneWidget);
        expect(find.text('Чай зелёный'), findsNothing);

        // Filtered view must NOT overwrite totalCost (250.0) in Firestore
        verifyNever(
          () => mockListsRepo.syncListSummary(
            familyId: any(named: 'familyId'),
            listId: any(named: 'listId'),
            totalItems: any(named: 'totalItems'),
            purchasedItems: any(named: 'purchasedItems'),
            totalCost: any(named: 'totalCost'),
            authorAvatarIndices: any(named: 'authorAvatarIndices'),
          ),
        );

        // Clearing to empty string resets search immediately without waiting 180ms
        await tester.enterText(
          find.byKey(const ValueKey('list_search_field')),
          '',
        );
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('Чай зелёный'), findsOneWidget);
      },
    );

    testWidgets(
      'Fix #5: Deleting an item and disposing SingleShoppingListScreen during Undo window commits cleanly without StateError',
      (tester) async {
        final fakeDb = FakeFirebaseFirestore();
        final mockItemsRepo = _MockItemsRepository();
        final mockQueue = _MockPendingItemImageQueue();
        final mockActivityRepo = _MockFamilyActivityRepository();

        when(
          () => mockItemsRepo.deleteItem(
            any(),
            familyId: any(named: 'familyId'),
            imageUrl: any(named: 'imageUrl'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => mockQueue.removeForItem(
            familyId: any(named: 'familyId'),
            itemId: any(named: 'itemId'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => mockActivityRepo.logItemDeleted(
            familyId: any(named: 'familyId'),
            itemName: any(named: 'itemName'),
            authorId: any(named: 'authorId'),
            authorName: any(named: 'authorName'),
            authorAvatarIndex: any(named: 'authorAvatarIndex'),
          ),
        ).thenAnswer((_) async {});

        final list = ShoppingList(
          id: 'list_1',
          familyId: 'fam_1',
          name: 'Продукты',
          createdBy: 'u1',
          totalItems: 1,
          purchasedItems: 0,
          totalCost: 100.0,
          authorAvatarIndices: const <int>[0],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );
        final item = ShoppingItem(
          id: 'item_del_1',
          listId: 'list_1',
          familyId: 'fam_1',
          name: 'Яблоки',
          quantity: 1,
          estimatedPrice: 100.0,
          storeKey: 'Walmart',
          addedBy: 'Сэм',
          authorAvatarIndex: 0,
          updatedAt: DateTime(2026, 12, 1),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreProvider.overrideWithValue(fakeDb),
              itemsRepositoryProvider.overrideWithValue(mockItemsRepo),
              pendingItemImageQueueProvider.overrideWithValue(mockQueue),
              familyActivityRepositoryProvider
                  .overrideWithValue(mockActivityRepo),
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
                (ref, _) => Stream.value(<ShoppingItem>[item]),
              ),
              customStoresProvider.overrideWith(_FixedStoresNotifier.new),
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

        final tileFinder = find.byType(SwipeableShoppingItemTile);
        expect(tileFinder, findsOneWidget);
        final swipeTile = tester.widget<SwipeableShoppingItemTile>(tileFinder);
        swipeTile.onDelete();
        await tester.pump();

        // Unmount screen immediately inside the 4.5s undo window (triggers dispose)
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        verify(
          () => mockItemsRepo.deleteItem(
            'item_del_1',
            familyId: 'fam_1',
            imageUrl: null,
          ),
        ).called(1);
        verify(
          () => mockQueue.removeForItem(
            familyId: 'fam_1',
            itemId: 'item_del_1',
          ),
        ).called(1);
      },
    );

    testWidgets(
      'Fix #6: Swiping up on InAppNotificationOverlay dismisses cleanly without Dismissible tree error',
      (tester) async {
        final activitiesController =
            StreamController<List<FamilyEvent>>.broadcast();
        addTearDown(activitiesController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              familySyncEnabledProvider.overrideWithValue(true),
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
              familyActivitiesStreamProvider.overrideWith(
                (ref, familyId) => activitiesController.stream,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: const InAppNotificationOverlay(
                child: Scaffold(body: Center(child: Text('Home'))),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Initial non-empty load marks existing events as seen
        activitiesController.add([
          FamilyEvent(
            id: 'ev_0',
            familyId: 'fam_1',
            authorId: 'u2',
            authorName: 'Аня',
            authorAvatarIndex: 1,
            type: FamilyEventType.itemAdded,
            itemId: 'item_0',
            itemTitle: 'Хлеб',
            details: '1',
            createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
          ),
        ]);
        await tester.pumpAndSettle();

        // New event from another family member triggers notification banner
        activitiesController.add([
          FamilyEvent(
            id: 'ev_1',
            familyId: 'fam_1',
            authorId: 'u2',
            authorName: 'Аня',
            authorAvatarIndex: 1,
            type: FamilyEventType.itemAdded,
            itemId: 'item_1',
            itemTitle: 'Сыр',
            details: '1',
            createdAt: DateTime.now().add(const Duration(seconds: 1)),
          ),
        ]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(Dismissible), findsOneWidget);

        // Swipe up to dismiss
        await tester.drag(
          find.byType(Dismissible),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Dismissible), findsNothing);
      },
    );

    testWidgets(
      'Fix #10: NotionCrossFadeIndexedStack uses FadeTransition + RepaintBoundary without Opacity saveLayer',
      (tester) async {
        var activeTab = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                home: Scaffold(
                  body: NotionCrossFadeIndexedStack(
                    index: activeTab,
                    lazy: true,
                    children: const [
                      Text('Tab 0'),
                      Text('Tab 1'),
                      Text('Tab 2'),
                    ],
                  ),
                  floatingActionButton: FloatingActionButton(
                    onPressed: () => setState(() => activeTab = (activeTab + 1) % 3),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final stackFinder = find.byType(NotionCrossFadeIndexedStack);
        expect(
          find.descendant(of: stackFinder, matching: find.byType(Opacity)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: stackFinder,
            matching: find.byType(FadeTransition),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: stackFinder,
            matching: find.byType(RepaintBoundary),
          ),
          findsWidgets,
        );

        // Rapidly switch tabs twice mid-animation
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pump(const Duration(milliseconds: 40));
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pump(const Duration(milliseconds: 40));

        expect(
          find.descendant(of: stackFinder, matching: find.byType(Opacity)),
          findsNothing,
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Tab 2'), findsOneWidget);
      },
    );
  });
}
