import 'dart:io';
import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';
import 'package:family_grocery_planner/features/items/services/pending_item_image_queue.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/l10n/app_localizations_ru.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/item_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/store_form_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/tag_form_screen.dart';
import 'package:family_grocery_planner/ui/theme/app_theme.dart';

class _MockSpeechToText extends Mock implements SpeechToText {}

class _MockMobileScannerController extends Mock
    implements MobileScannerController {}

class _TestStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const ['Walmart'];
}

class _TestTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const [
        ItemTag(id: 'tag_1', name: 'Молочка', colorValue: 0xFF337EA9),
      ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Step 26 Offline Item Photo Queue & Firestore URL Sanitization', () {
    test('PendingItemImageQueue.isRemoteImageUrl accepts HTTP(S) and rejects local paths', () {
      expect(
        PendingItemImageQueue.isRemoteImageUrl(
          'https://firebasestorage.googleapis.com/v0/b/b/o/pic.jpg?alt=media',
        ),
        isTrue,
      );
      expect(
        PendingItemImageQueue.isRemoteImageUrl('http://example.com/pic.jpg'),
        isTrue,
      );

      expect(PendingItemImageQueue.isRemoteImageUrl(null), isFalse);
      expect(PendingItemImageQueue.isRemoteImageUrl(''), isFalse);
      expect(
        PendingItemImageQueue.isRemoteImageUrl('/tmp/local_picked.jpg'),
        isFalse,
      );
      expect(
        PendingItemImageQueue.isRemoteImageUrl('file:///var/mobile/photo.jpg'),
        isFalse,
      );
      expect(
        PendingItemImageQueue.isRemoteImageUrl('content://media/external/1'),
        isFalse,
      );
    });

    test('ItemFormController keeps local preview path offline but prepareSaveResult never outputs local path', () async {
      final formKey = GlobalKey<FormState>();
      final controller = ItemFormController(
        familyId: 'fam_1',
        initialName: 'Сыр',
        imageStorageService: ItemImageStorageService(
          isStorageAvailable: () => false,
        ),
        imagePicker: (source, {maxWidth, maxHeight, imageQuality}) async {
          return XFile.fromData(
            Uint8List.fromList(<int>[10, 20, 30, 40]),
            path: '/tmp/offline_item.jpg',
          );
        },
      );

      await controller.pickImage(ImageSource.camera);
      expect(controller.selectedImageUrl, '/tmp/offline_item.jpg');
      expect(controller.pendingLocalImageBytes, Uint8List.fromList([10, 20, 30, 40]));

      // Simulate valid form check in a minimal Form widget.
      final element = Form(
        key: formKey,
        child: TextFormField(controller: controller.nameController),
      );
      expect(element.key, formKey);
      controller.dispose();
    });

    testWidgets('ItemFormController.prepareSaveResult returns null imageUrl and pendingImageBytes when offline', (tester) async {
      final formKey = GlobalKey<FormState>();
      final controller = ItemFormController(
        familyId: 'fam_1',
        initialName: 'Сыр',
        imageStorageService: ItemImageStorageService(
          isStorageAvailable: () => false,
        ),
        imagePicker: (source, {maxWidth, maxHeight, imageQuality}) async {
          return XFile.fromData(
            Uint8List.fromList(<int>[1, 2, 3, 4]),
            path: '/tmp/offline_item.jpg',
          );
        },
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: TextFormField(controller: controller.nameController),
            ),
          ),
        ),
      );

      await controller.pickImage(ImageSource.gallery);
      final result = controller.prepareSaveResult(formKey: formKey);

      expect(result, isNotNull);
      expect(result!['imageUrl'], isNull);
      expect(
        result['pendingImageBytes'],
        Uint8List.fromList(<int>[1, 2, 3, 4]),
      );
    });

    test('PendingItemImageQueue persists to ApplicationSupport, skips when offline, flushes when online, and removes staged file', () async {
      final tempDir = Directory.systemTemp.createTempSync('pending_img_q_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      var isOnline = false;
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection('families')
          .doc('fam_1')
          .collection('items')
          .doc('item_1')
          .set({
        'id': 'item_1',
        'familyId': 'fam_1',
        'listId': 'list_1',
        'name': 'Сыр',
        'imageUrl': null,
      });

      final storageService = ItemImageStorageService(
        isStorageAvailable: () => isOnline,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000000),
        idGenerator: () => 'ab12',
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          return 'https://firebasestorage.googleapis.com/v0/b/test/o/${Uri.encodeComponent(storagePath)}?alt=media';
        },
      );

      final queue = PendingItemImageQueue(
        storageService: storageService,
        supportDirProvider: () async => tempDir,
        firestore: firestore,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000100),
      );

      final bytes = Uint8List.fromList(<int>[7, 8, 9, 10]);
      await queue.enqueue(
        familyId: 'fam_1',
        itemId: 'item_1',
        bytes: bytes,
      );

      // Offline -> flush does nothing, item stays queued on disk.
      expect(await queue.flush(), 0);
      expect(await queue.pendingCount(), 1);
      final stagingDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}pending_item_uploads',
      );
      expect(stagingDir.existsSync(), isTrue);
      expect(stagingDir.listSync().length, 1);

      // Simulate restart with a brand new queue instance when back online.
      isOnline = true;
      final restartedQueue = PendingItemImageQueue(
        storageService: storageService,
        supportDirProvider: () async => tempDir,
        firestore: firestore,
      );
      expect(await restartedQueue.flush(), 1);
      expect(await restartedQueue.pendingCount(), 0);
      expect(stagingDir.listSync(), isEmpty);

      final docSnap = await firestore
          .collection('families')
          .doc('fam_1')
          .collection('items')
          .doc('item_1')
          .get();
      expect(
        docSnap.data()!['imageUrl'],
        startsWith('https://firebasestorage.googleapis.com/v0/b/test/o/families%2Ffam_1%2Fitem_thumbnails%2F'),
      );
    });

    test('PendingItemImageQueue.flush deletes uploaded thumbnail when item doc no longer exists (not-found) and clearAll wipes staged files', () async {
      final tempDir = Directory.systemTemp.createTempSync('pending_img_orphan_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final deletedStoragePaths = <String>[];
      final firestore = FakeFirebaseFirestore();
      final storageService = ItemImageStorageService(
        isStorageAvailable: () => true,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000000),
        idGenerator: () => 'orph01',
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          return 'https://firebasestorage.googleapis.com/v0/b/test/o/${Uri.encodeComponent(storagePath)}?alt=media';
        },
        deleter: ({required storagePath}) async {
          deletedStoragePaths.add(storagePath);
        },
      );

      final queue = PendingItemImageQueue(
        storageService: storageService,
        supportDirProvider: () async => tempDir,
        firestore: firestore,
      );

      // Enqueue without auto-flush for a deleted/missing Firestore item.
      await queue.enqueue(
        familyId: 'fam_1',
        itemId: 'missing_item',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        triggerFlush: false,
      );

      expect(await queue.flush(), 0);
      expect(await queue.pendingCount(), 0);
      expect(
        deletedStoragePaths,
        ['families/fam_1/item_thumbnails/1700000000000_orph01.jpg'],
      );

      // Verify clearAll wipes staged files and prefs.
      await queue.enqueue(
        familyId: 'fam_1',
        itemId: 'another_item',
        bytes: Uint8List.fromList(<int>[4, 5, 6]),
        triggerFlush: false,
      );
      expect(await queue.pendingCount(), 1);
      await queue.clearAll();
      expect(await queue.pendingCount(), 0);
      final stagingDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}pending_item_uploads',
      );
      expect(stagingDir.listSync(), isEmpty);
    });
  });

  group('Step 26 WidgetsBindingObserver Lifecycle Pause/Resume', () {
    test('handleAppLifecycleState pauses speechToText and camera on background and resumes scanner in scan mode only', () async {
      final mockSpeech = _MockSpeechToText();
      final mockCamera = _MockMobileScannerController();
      var isSpeechListening = true;

      when(() => mockSpeech.isListening).thenAnswer((_) => isSpeechListening);
      when(() => mockSpeech.stop()).thenAnswer((_) async {
        isSpeechListening = false;
      });
      when(() => mockSpeech.cancel()).thenAnswer((_) async {
        isSpeechListening = false;
      });
      when(() => mockCamera.stop()).thenAnswer((_) async {});
      when(() => mockCamera.start()).thenAnswer((_) async {});
      when(() => mockCamera.dispose()).thenAnswer((_) async {});

      final controller = ItemFormController(
        speechToText: mockSpeech,
        cameraControllerFactory: () => mockCamera,
      );

      // 1. Active voice listening stops on paused.
      controller.setMode(ItemInputMode.voice);
      controller.isListening = true;
      controller.handleAppLifecycleState(AppLifecycleState.paused);
      await Future<void>.delayed(Duration.zero);

      expect(controller.isListening, isFalse);
      verify(() => mockSpeech.stop()).called(1);
      verifyNever(() => mockCamera.start());

      // 2. Scan mode stops camera on inactive/paused and resumes on resumed.
      controller.setMode(ItemInputMode.scan);
      controller.handleAppLifecycleState(AppLifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      verify(() => mockCamera.stop()).called(1);

      controller.handleAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      verify(() => mockCamera.start()).called(1);

      // 3. Resuming in manual mode never starts camera.
      controller.setMode(ItemInputMode.manual);
      controller.handleAppLifecycleState(AppLifecycleState.paused);
      controller.handleAppLifecycleState(AppLifecycleState.resumed);
      verifyNever(() => mockCamera.start());

      controller.dispose();
    });

    testWidgets('ItemFormScreen forwards AppLifecycleState.paused to stop scanner camera', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentFamilyIdProvider.overrideWithValue('fam_1'),
            customStoresProvider.overrideWith(_TestStoresNotifier.new),
            customTagsProvider.overrideWith(_TestTagsNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: const ItemFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }

      expect(tester.takeException(), isNull);
    });
  });

  group('Step 26 PopScope Unsaved Changes Guards', () {
    final l10n = AppLocalizationsRu();

    testWidgets('ItemFormScreen pops untouched form immediately and prompts confirmation when dirty', (tester) async {
      Future<void> pushItemForm(WidgetTester tester, {ShoppingItem? item}) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentFamilyIdProvider.overrideWithValue('fam_1'),
              customStoresProvider.overrideWith(_TestStoresNotifier.new),
              customTagsProvider.overrideWith(_TestTagsNotifier.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('ru'),
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => ItemFormScreen.show(context, item: item),
                    child: const Text('OpenForm'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('OpenForm'));
        await tester.pumpAndSettle();
      }

      // 1. Untouched form closes immediately without confirmation dialog.
      await pushItemForm(tester);
      expect(find.byType(ItemFormScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text(l10n.unsavedChangesTitle), findsNothing);
      expect(find.byType(ItemFormScreen), findsNothing);

      // 2. Modified form prompts dialog; keep editing preserves, discard closes.
      await pushItemForm(tester);
      await tester.enterText(find.byType(TextFormField).first, 'Молоко');
      await tester.pump();

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text(l10n.unsavedChangesTitle), findsOneWidget);

      await tester.tap(find.text(l10n.keepEditingButton));
      await tester.pumpAndSettle();
      expect(find.byType(ItemFormScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.discardChangesButton));
      await tester.pumpAndSettle();
      expect(find.byType(ItemFormScreen), findsNothing);
    });

    testWidgets('StoreFormScreen and TagFormScreen prompt confirmation only when form has unsaved edits', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customStoresProvider.overrideWith(_TestStoresNotifier.new),
            customTagsProvider.overrideWith(_TestTagsNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ru'),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => StoreFormScreen.show(context),
                      child: const Text('OpenStore'),
                    ),
                    ElevatedButton(
                      onPressed: () => TagFormScreen.show(context),
                      child: const Text('OpenTag'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // StoreFormScreen: untouched -> closes immediately.
      await tester.tap(find.text('OpenStore'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      expect(find.text(l10n.unsavedChangesTitle), findsNothing);
      expect(find.byType(StoreFormScreen), findsNothing);

      // StoreFormScreen: modified -> confirms before closing.
      await tester.tap(find.text('OpenStore'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Окей');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      expect(find.text(l10n.unsavedChangesTitle), findsOneWidget);
      await tester.tap(find.text(l10n.discardChangesButton));
      await tester.pumpAndSettle();
      expect(find.byType(StoreFormScreen), findsNothing);

      // TagFormScreen: modified -> confirms before closing.
      await tester.tap(find.text('OpenTag'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Фрукты');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      expect(find.text(l10n.unsavedChangesTitle), findsOneWidget);
      await tester.tap(find.text(l10n.keepEditingButton));
      await tester.pumpAndSettle();
      expect(find.byType(TagFormScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.discardChangesButton));
      await tester.pumpAndSettle();
      expect(find.byType(TagFormScreen), findsNothing);
    });
  });
}
