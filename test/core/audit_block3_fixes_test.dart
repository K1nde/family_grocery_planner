import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/core/errors/global_error_handler.dart';
import 'package:family_grocery_planner/core/logging/app_logger.dart';
import 'package:family_grocery_planner/core/network/sync_status_provider.dart';
import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/pending_invite_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/data/items_repository.dart';
import 'package:family_grocery_planner/features/items/data/shopping_lists_repository.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/items/services/barcode_catalog_service.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';
import 'package:family_grocery_planner/features/items/services/pending_item_image_queue.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/item_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_properties_card.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_scanner_section.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_voice_section.dart';
import 'package:family_grocery_planner/ui/screens/shopping_list/shopping_list_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockPendingInviteNotifier extends PendingInviteNotifier {
  @override
  Future<void> clear() async {
    throw StateError('Simulated prefs failure during signOut');
  }
}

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

Widget _wrapTestApp(
  Widget child, {
  List<dynamic> overrides = const [],
  MediaQueryData? mediaQuery,
  Locale locale = const Locale('en'),
}) {
  Widget app = MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    home: Scaffold(body: child),
  );
  if (mediaQuery != null) {
    app = MediaQuery(data: mediaQuery, child: app);
  }
  return ProviderScope(
    overrides: overrides.cast(),
    child: app,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Block 3 Audit Fixes', () {
    test(
      'Fix #14: installGlobalErrorHandlers invokes onReportError and only swallows release errors when reporter is configured',
      () {
        final origFlutterError = FlutterError.onError;
        final origPlatformError = PlatformDispatcher.instance.onError;
        final reported = <({Object error, bool fatal, String? reason})>[];

        try {
          installGlobalErrorHandlers(
            isReleaseMode: true,
            onFlutterError: (_) {},
          );
          final handledWithoutReporter = PlatformDispatcher.instance.onError!(
            StateError('release platform boom'),
            StackTrace.current,
          );
          expect(handledWithoutReporter, isFalse);

          installGlobalErrorHandlers(
            isReleaseMode: true,
            onFlutterError: (_) {},
            onReportError: (error, stack, {required fatal, reason}) {
              reported.add((error: error, fatal: fatal, reason: reason));
            },
          );
          FlutterError.onError!(
            FlutterErrorDetails(
              exception: StateError('flutter boom'),
              stack: StackTrace.current,
              context: ErrorDescription('during widget build'),
            ),
          );
          final handledWithReporter = PlatformDispatcher.instance.onError!(
            ArgumentError('platform reported'),
            StackTrace.current,
          );

          expect(handledWithReporter, isTrue);
          expect(reported.length, 2);
          expect(reported[0].fatal, isTrue);
          expect(reported[0].reason, 'during widget build');
          expect(reported[1].fatal, isTrue);
          expect(reported[1].reason, 'PlatformDispatcher.onError');
        } finally {
          FlutterError.onError = origFlutterError;
          PlatformDispatcher.instance.onError = origPlatformError;
          AppLogger.resetForTesting();
        }
      },
    );

    test(
      'Fix #23: DecimalTextInputFormatter rejects negative/NaN/Infinity/exponent and enforces JPY 0 decimals',
      () {
        final usdFormatter = DecimalTextInputFormatter(decimalRange: 2);
        const oldVal = TextEditingValue(text: '12');

        for (final invalid in const [
          '-5',
          '+5',
          'NaN',
          'Infinity',
          '1e5',
          '12.345',
          '1.2.3',
          '12 3',
        ]) {
          final result = usdFormatter.formatEditUpdate(
            oldVal,
            TextEditingValue(text: invalid),
          );
          expect(result.text, '12', reason: 'Should reject "$invalid"');
        }

        final commaConverted = usdFormatter.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(text: '19,95'),
        );
        expect(commaConverted.text, '19.95');

        final jpyFormatter = DecimalTextInputFormatter(decimalRange: 0);
        for (final invalidJpy in const ['12.5', '12,5', '.', '-100']) {
          final result = jpyFormatter.formatEditUpdate(
            const TextEditingValue(text: '1500'),
            TextEditingValue(text: invalidJpy),
          );
          expect(result.text, '1500', reason: 'JPY should reject "$invalidJpy"');
        }
        final validJpy = jpyFormatter.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(text: '1500'),
        );
        expect(validJpy.text, '1500');
      },
    );

    testWidgets(
      'Fix #23: ItemFormPropertiesCard 5+ field lets user clear and type 12 without prepending 1, and defaults empty to 1 on blur',
      (tester) async {
        final controller = ItemFormController();
        final outsideFocus = FocusNode();
        addTearDown(() {
          controller.dispose();
          outsideFocus.dispose();
        });

        await tester.pumpWidget(
          _wrapTestApp(
            Column(
              children: [
                TextField(focusNode: outsideFocus),
                ItemFormPropertiesCard(controller: controller),
              ],
            ),
          ),
        );

        await tester.tap(find.text('5+'));
        await tester.pump();
        expect(controller.quantityController.text, '5');

        final qtyField = find.descendant(
          of: find.byType(ItemFormPropertiesCard),
          matching: find.byType(TextFormField),
        ).first;

        await tester.enterText(qtyField, '');
        await tester.pump();
        expect(controller.quantityController.text, '');

        await tester.enterText(qtyField, '12');
        await tester.pump();
        expect(controller.quantityController.text, '12');

        await tester.enterText(qtyField, '');
        await tester.pump();
        outsideFocus.requestFocus();
        await tester.pump();
        expect(controller.quantityController.text, '1');
      },
    );

    testWidgets(
      'Fix #15: ItemFormScreen Add more forwards isMultiple voice batch to onSaveAndContinue and resets state',
      (tester) async {
        final savedPayloads = <Map<String, Object?>>[];
        await tester.pumpWidget(
          _wrapTestApp(
            ItemFormScreen(
              initialMode: ItemInputMode.manual,
              onSaveAndContinue: (data) async {
                savedPayloads.add(data);
              },
            ),
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              customStoresProvider.overrideWith(_FixedStoresNotifier.new),
              customTagsProvider.overrideWith(_FixedTagsNotifier.new),
              storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // Enable "Add more" switch
        await tester.tap(find.byType(Switch));
        await tester.pump();

        // Switch to Voice mode and enter multi-item transcript
        await tester.tap(find.text('Voice'));
        await tester.pumpAndSettle();

        final voiceField = find.descendant(
          of: find.byType(ItemFormVoiceSection),
          matching: find.byType(TextField),
        );
        await tester.enterText(voiceField, '2 milk, 3 bread');
        await tester.pump();

        // Trigger continuous save
        await tester.tap(find.text('Add all 2 items'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(savedPayloads.length, 1);
        expect(savedPayloads.single['isMultiple'], isTrue);
        final items = savedPayloads.single['items'] as List;
        expect(items.length, 2);
        // Form remains open and multi-voice items were cleared by resetForNextItem()
        expect(find.byType(ItemFormScreen), findsOneWidget);
        expect(find.text('Add all 2 items'), findsNothing);
        expect(find.text('Added 2 items'), findsNothing);
      },
    );

    testWidgets(
      'Fix #17: ShoppingListScreen bottom nav applies unclamped safeBottom >= 48 for 3-button Android navigation',
      (tester) async {
        const fakeUser = UserProfile(
          uid: 'u1',
          email: 'u1@example.com',
          familyId: 'fam_1',
        );
        final fakeFamily = Family(
          id: 'fam_1',
          name: 'Home',
          ownerId: 'u1',
          inviteCode: 'FAM123',
          memberIds: const ['u1'],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            const ShoppingListScreen(),
            mediaQuery: const MediaQueryData(
              size: Size(390, 844),
              viewPadding: EdgeInsets.only(bottom: 48),
              padding: EdgeInsets.only(bottom: 48),
            ),
            overrides: [
              authStateProvider.overrideWithValue(const AsyncData(fakeUser)),
              currentUserIdProvider.overrideWithValue('u1'),
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              currentFamilyProvider.overrideWithValue(AsyncData(fakeFamily)),
              shoppingListsStreamProvider('fam_1')
                  .overrideWithValue(const AsyncData(<ShoppingList>[])),
              familyAllItemsStreamProvider('fam_1')
                  .overrideWithValue(const AsyncData(<ShoppingItem>[])),
              customStoresProvider.overrideWith(_FixedStoresNotifier.new),
              customTagsProvider.overrideWith(_FixedTagsNotifier.new),
              storeRenamesProvider.overrideWith(_StubStoreRenamesNotifier.new),
              syncStatusProvider.overrideWith(_StubSyncStatusNotifier.new),
            ],
          ),
        );
        await tester.pump();

        final bottomNavPadding = tester
            .widgetList<Container>(find.byType(Container))
            .map((c) => c.padding)
            .whereType<EdgeInsets>()
            .firstWhere((p) => p.left == 20 && p.right == 20 && p.top == 12);

        expect(bottomNavPadding.bottom, 54.0);
      },
    );

    testWidgets(
      'Fix #18: ItemFormScannerSection animates laser using RepaintBoundary + Transform.translate',
      (tester) async {
        final controller = ItemFormController(vsync: const TestVSync());
        controller.setMode(ItemInputMode.scan);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTestApp(ItemFormScannerSection(controller: controller)),
        );

        final scannerTransforms = find.descendant(
          of: find.byType(ItemFormScannerSection),
          matching: find.byType(Transform),
        );
        expect(scannerTransforms, findsWidgets);

        final scannerRepaintBoundaries = find.descendant(
          of: find.byType(ItemFormScannerSection),
          matching: find.byType(RepaintBoundary),
        );
        expect(scannerRepaintBoundaries, findsWidgets);
      },
    );

    test(
      'Fix #29: PendingItemImageQueue serializes concurrent enqueue() and schedules follow-up flush when enqueued mid-flush',
      () async {
        final tempDir =
            Directory.systemTemp.createTempSync('pending_img_queue_test_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        var uploadCount = 0;
        final firstUploadStarted = Completer<void>();
        final allowFirstUploadFinish = Completer<void>();
        final updatedItemIds = <String>[];

        final storageService = ItemImageStorageService(
          isStorageAvailable: () => true,
          uploader: ({
            required String storagePath,
            required Uint8List bytes,
            required String contentType,
            required String cacheControl,
          }) async {
            uploadCount++;
            if (uploadCount == 1) {
              firstUploadStarted.complete();
              await allowFirstUploadFinish.future;
            }
            return 'https://example.com/thumb_$uploadCount.jpg';
          },
          deleter: ({required String storagePath}) async {},
        );

        var tick = 1000;
        final queue = PendingItemImageQueue(
          storageService: storageService,
          supportDirProvider: () async => tempDir,
          clock: () => DateTime.fromMillisecondsSinceEpoch(tick++),
          itemImageUpdater: ({
            required String familyId,
            required String itemId,
            required String imageUrl,
          }) async {
            updatedItemIds.add(itemId);
          },
        );

        // Concurrent enqueues without auto-flush must preserve all entries.
        await Future.wait([
          queue.enqueue(
            familyId: 'fam_1',
            itemId: 'item_a',
            bytes: Uint8List.fromList([1, 2, 3]),
            triggerFlush: false,
          ),
          queue.enqueue(
            familyId: 'fam_1',
            itemId: 'item_b',
            bytes: Uint8List.fromList([4, 5, 6]),
            triggerFlush: false,
          ),
        ]);
        expect(await queue.pendingCount(), 2);

        // Start flush; while upload #1 is paused, enqueue item_c with triggerFlush=true.
        final flushFuture = queue.flush();
        await firstUploadStarted.future;

        await queue.enqueue(
          familyId: 'fam_1',
          itemId: 'item_c',
          bytes: Uint8List.fromList([7, 8, 9]),
          triggerFlush: true,
        );

        allowFirstUploadFinish.complete();
        final flushedCount = await flushFuture;

        expect(flushedCount, 3);
        expect(updatedItemIds, unorderedEquals(['item_a', 'item_b', 'item_c']));
        expect(await queue.pendingCount(), 0);
      },
    );

    test(
      'Fix #29: ShoppingListsRepository.restoreListDoneSnapshot skips deleted items and ItemsRepository.addItemsBatch returns IDs',
      () async {
        final fakeFirestore = FakeFirebaseFirestore();
        final itemsRepo = ItemsRepository(firestore: fakeFirestore);
        final listsRepo = ShoppingListsRepository(
          firestore: fakeFirestore,
          itemsRepository: itemsRepo,
        );

        await fakeFirestore
            .collection('families')
            .doc('fam_1')
            .collection('lists')
            .doc('list_1')
            .set({
          'id': 'list_1',
          'familyId': 'fam_1',
          'name': 'Groceries',
          'totalItems': 2,
          'purchasedItems': 2,
        });

        final createdIds = await itemsRepo.addItemsBatch([
          ShoppingItem(
            id: '',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Milk',
            storeKey: 'Walmart',
            isDone: true,
            addedBy: 'Alex',
            updatedAt: DateTime(2026),
          ),
          ShoppingItem(
            id: '',
            listId: 'list_1',
            familyId: 'fam_1',
            name: 'Bread',
            storeKey: 'Walmart',
            isDone: true,
            addedBy: 'Alex',
            updatedAt: DateTime(2026),
          ),
        ]);
        expect(createdIds.length, 2);

        // Concurrently delete second item before Undo runs.
        await fakeFirestore
            .collection('families')
            .doc('fam_1')
            .collection('items')
            .doc(createdIds[1])
            .delete();

        await listsRepo.restoreListDoneSnapshot(
          familyId: 'fam_1',
          listId: 'list_1',
          previousListDone: false,
          previousItemDoneStates: {
            createdIds[0]: true,
            createdIds[1]: true,
          },
        );

        final listSnap = await fakeFirestore
            .collection('families')
            .doc('fam_1')
            .collection('lists')
            .doc('list_1')
            .get();
        expect(listSnap.data()!['isDone'], isFalse);
        expect(listSnap.data()!['purchasedItems'], 1);
      },
    );

    test(
      'Fix #29: AuthController.signOut still invokes authService.signOut() if a cleanup step throws',
      () async {
        addTearDown(BarcodeCatalogService.clearMemoryCache);
        final mockAuth = _MockAuthService();
        when(() => mockAuth.signOut()).thenAnswer((_) async {});

        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(mockAuth),
            pendingInviteCodeProvider
                .overrideWith(_MockPendingInviteNotifier.new),
          ],
        );
        addTearDown(container.dispose);

        await container.read(authControllerProvider.notifier).signOut();

        verify(() => mockAuth.signOut()).called(1);
      },
    );
  });
}
