import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/network/firestore_sync_meta_tracker.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/single_shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class _MockSnapshotMetadata extends Mock implements SnapshotMetadata {}

class _MockShoppingListsRepository extends Mock
    implements ShoppingListsRepository {}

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

QuerySnapshot<Map<String, dynamic>> _buildSnap({
  required bool hasPendingWrites,
  bool isFromCache = false,
}) {
  final snap = _MockQuerySnapshot();
  final meta = _MockSnapshotMetadata();
  when(() => meta.hasPendingWrites).thenReturn(hasPendingWrites);
  when(() => meta.isFromCache).thenReturn(isFromCache);
  when(() => snap.metadata).thenReturn(meta);
  return snap;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('FirestoreSyncMetaTracker', () {
    test(
      'cancelling a stream with hasPendingWrites=true clears current.hasPendingWrites immediately',
      () async {
        final tracker = FirestoreSyncMetaTracker();
        addTearDown(tracker.dispose);

        final source = StreamController<QuerySnapshot<Map<String, dynamic>>>();
        addTearDown(source.close);

        final emitted = <SyncMetaSnapshot>[];
        final metaSub = tracker.stream.listen(emitted.add);
        addTearDown(metaSub.cancel);

        final trackedSub = tracker.track(source.stream).listen((_) {});
        source.add(_buildSnap(hasPendingWrites: true));
        await Future<void>.delayed(Duration.zero);

        expect(tracker.current.hasPendingWrites, isTrue);
        expect(emitted.last.hasPendingWrites, isTrue);

        await trackedSub.cancel();
        await Future<void>.delayed(Duration.zero);

        expect(tracker.current.hasPendingWrites, isFalse);
        expect(emitted.last.hasPendingWrites, isFalse);
      },
    );

    test(
      'keeps hasPendingWrites=true across two active streams until both clear or cancel',
      () async {
        final tracker = FirestoreSyncMetaTracker();
        addTearDown(tracker.dispose);

        final sourceA = StreamController<QuerySnapshot<Map<String, dynamic>>>();
        final sourceB = StreamController<QuerySnapshot<Map<String, dynamic>>>();
        addTearDown(sourceA.close);
        addTearDown(sourceB.close);

        final subA = tracker.track(sourceA.stream).listen((_) {});
        final subB = tracker.track(sourceB.stream).listen((_) {});

        sourceA.add(_buildSnap(hasPendingWrites: true));
        sourceB.add(_buildSnap(hasPendingWrites: true));
        await Future<void>.delayed(Duration.zero);
        expect(tracker.current.hasPendingWrites, isTrue);

        sourceA.add(_buildSnap(hasPendingWrites: false));
        await Future<void>.delayed(Duration.zero);
        expect(tracker.current.hasPendingWrites, isTrue);

        await subB.cancel();
        expect(tracker.current.hasPendingWrites, isFalse);

        await subA.cancel();
      },
    );

    test(
      'clearPendingWrites resets hasPendingWrites while preserving isFromCache and incrementing epoch',
      () async {
        final tracker = FirestoreSyncMetaTracker();
        addTearDown(tracker.dispose);

        final source = StreamController<QuerySnapshot<Map<String, dynamic>>>();
        addTearDown(source.close);

        final sub = tracker.track(source.stream).listen((_) {});
        addTearDown(sub.cancel);

        expect(tracker.pendingWriteEpoch, 0);
        source.add(_buildSnap(hasPendingWrites: true, isFromCache: true));
        await Future<void>.delayed(Duration.zero);
        expect(tracker.pendingWriteEpoch, 1);
        expect(tracker.current, (hasPendingWrites: true, isFromCache: true));

        source.add(_buildSnap(hasPendingWrites: true, isFromCache: true));
        await Future<void>.delayed(Duration.zero);
        expect(tracker.pendingWriteEpoch, 2);

        tracker.clearPendingWrites();
        expect(tracker.current, (hasPendingWrites: false, isFromCache: true));
      },
    );
  });

  group('SyncStatusNotifier waitForPendingWrites recovery', () {
    test(
      'recovers from stuck SyncStatus.syncing to synced once waitForPendingWrites resolves',
      () async {
        final waitCompleter = Completer<void>();
        final container = ProviderContainer(
          overrides: [
            syncStatusTestTimerEnabledProvider.overrideWithValue(true),
            syncReachabilityProbeProvider.overrideWithValue(() async => true),
            syncWaitForPendingWritesProvider.overrideWithValue(
              () => waitCompleter.future,
            ),
            firestoreSyncMetaStreamProvider.overrideWith(
              (ref) => Stream.value(const FirestoreSyncMeta()),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(syncStatusProvider);
        final notifier = container.read(syncStatusProvider.notifier);

        notifier.debugHandleMetaChanged(
          const FirestoreSyncMeta(hasPendingWrites: true),
        );
        await Future<void>.delayed(const Duration(milliseconds: 1050));

        expect(container.read(syncStatusProvider), SyncStatus.syncing);

        // Even if no hasPendingWrites=false snapshot ever arrives, completing
        // waitForPendingWrites() restores SyncStatus.synced.
        waitCompleter.complete();
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(container.read(syncStatusProvider), SyncStatus.synced);
      },
    );

    test(
      'does not clear to synced prematurely when a newer pending write arrives mid-wait',
      () async {
        final firstWait = Completer<void>();
        final secondWait = Completer<void>();
        var callCount = 0;

        final container = ProviderContainer(
          overrides: [
            syncStatusTestTimerEnabledProvider.overrideWithValue(true),
            syncReachabilityProbeProvider.overrideWithValue(() async => true),
            syncWaitForPendingWritesProvider.overrideWithValue(() {
              callCount++;
              return callCount == 1 ? firstWait.future : secondWait.future;
            }),
            firestoreSyncMetaStreamProvider.overrideWith(
              (ref) => Stream.value(const FirestoreSyncMeta()),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(syncStatusProvider);
        final notifier = container.read(syncStatusProvider.notifier);

        notifier.debugHandleMetaChanged(
          const FirestoreSyncMeta(hasPendingWrites: true),
        );
        await Future<void>.delayed(const Duration(milliseconds: 1050));
        expect(container.read(syncStatusProvider), SyncStatus.syncing);
        expect(callCount, 1);

        // Another rapid write arrives while first waitForPendingWrites is still active.
        notifier.debugHandleMetaChanged(
          const FirestoreSyncMeta(hasPendingWrites: true),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(callCount, 2);

        // Completing the stale first wait must NOT reset status to synced.
        firstWait.complete();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(syncStatusProvider), SyncStatus.syncing);

        // Completing the latest wait transitions cleanly to synced.
        secondWait.complete();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(syncStatusProvider), SyncStatus.synced);
      },
    );

    test(
      'fast writes completing inside the 1000ms debounce window never show syncing',
      () async {
        final statuses = <SyncStatus>[];
        final container = ProviderContainer(
          overrides: [
            syncStatusTestTimerEnabledProvider.overrideWithValue(true),
            syncReachabilityProbeProvider.overrideWithValue(() async => true),
            syncWaitForPendingWritesProvider.overrideWithValue(() async {}),
            firestoreSyncMetaStreamProvider.overrideWith(
              (ref) => Stream.value(const FirestoreSyncMeta()),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          syncStatusProvider,
          (_, next) => statuses.add(next),
          fireImmediately: true,
        );
        final notifier = container.read(syncStatusProvider.notifier);

        notifier.debugHandleMetaChanged(
          const FirestoreSyncMeta(hasPendingWrites: true),
        );
        await Future<void>.delayed(const Duration(milliseconds: 500));
        notifier.debugHandleMetaChanged(
          const FirestoreSyncMeta(hasPendingWrites: false),
        );
        await Future<void>.delayed(const Duration(milliseconds: 600));

        expect(statuses, everyElement(SyncStatus.synced));
      },
    );
  });

  group('SingleShoppingListScreen summary sync debounce', () {
    testWidgets(
      'debounces rapid item additions into one syncListSummary call and flushes cleanly on dispose',
      (tester) async {
        final fakeDb = FakeFirebaseFirestore();
        final mockListsRepo = _MockShoppingListsRepository();
        when(() => mockListsRepo.currentSyncMeta)
            .thenReturn((hasPendingWrites: false, isFromCache: false));
        when(() => mockListsRepo.syncMetaStream)
            .thenAnswer((_) => const Stream.empty());
        when(() => mockListsRepo.pendingWriteEpoch).thenReturn(0);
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
          totalItems: 0,
          purchasedItems: 0,
          totalCost: 0.0,
          authorAvatarIndices: const <int>[],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );

        final itemsController = StreamController<List<ShoppingItem>>();
        addTearDown(itemsController.close);

        ShoppingItem makeItem(String id, String name) => ShoppingItem(
              id: id,
              listId: 'list_1',
              familyId: 'fam_1',
              name: name,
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
                (ref, _) => itemsController.stream,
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

        await tester.pump();

        final item1 = makeItem('i1', 'Молоко');
        final item2 = makeItem('i2', 'Хлеб');
        final item3 = makeItem('i3', 'Яблоки');

        // Rapidly add 3 items within 200ms total.
        itemsController.add([item1]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        itemsController.add([item1, item2]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        itemsController.add([item1, item2, item3]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Still inside the 500ms debounce window: no syncListSummary yet.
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

        // Once 500ms elapses after the last item, exactly one summary update fires.
        await tester.pump(const Duration(milliseconds: 250));
        verify(
          () => mockListsRepo.syncListSummary(
            familyId: 'fam_1',
            listId: 'list_1',
            totalItems: 3,
            purchasedItems: 0,
            totalCost: 300.0,
            authorAvatarIndices: const <int>[0],
          ),
        ).called(1);

        // Add a 4th item and immediately unmount before 500ms: dispose flushes cleanly.
        final item4 = makeItem('i4', 'Сыр');
        itemsController.add([item1, item2, item3, item4]);
        await tester.pump(const Duration(milliseconds: 50));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        verify(
          () => mockListsRepo.syncListSummary(
            familyId: 'fam_1',
            listId: 'list_1',
            totalItems: 4,
            purchasedItems: 0,
            totalCost: 400.0,
            authorAvatarIndices: const <int>[0],
          ),
        ).called(1);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
