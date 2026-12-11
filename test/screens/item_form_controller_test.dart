import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/items/services/item_image_storage_service.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';

class _MockSpeechToText extends Mock implements SpeechToText {}

class _MockMobileScannerController extends Mock
    implements MobileScannerController {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ItemFormController Tests', () {
    test('инициализируется с дефолтными значениями при создании нового товара', () {
      final controller = ItemFormController();

      expect(controller.isEditing, isFalse);
      expect(controller.nameController.text, isEmpty);
      expect(controller.quantityController.text, '1');
      expect(controller.priceController.text, isEmpty);
      expect(controller.noteController.text, isEmpty);
      expect(controller.selectedStore, isNull);
      expect(controller.selectedStoreName, isNull);
      expect(controller.currentMode, ItemInputMode.manual);
      expect(controller.selectedImageUrl, isNull);

      controller.dispose();
    });

    test('инициализируется со значениями существующего товара при редактировании', () {
      final existingItem = ShoppingItem(
        id: 'test_item_1',
        listId: 'list_1',
        familyId: 'family_1',
        name: 'Молоко 3.2%',
        quantity: 3,
        storeKey: 'kroger',
        estimatedPrice: 2.99,
        note: 'Обязательно свежее',
        imageUrl: 'https://example.com/milk.jpg',
        addedBy: 'user_1',
        updatedAt: DateTime.now(),
      );

      final controller = ItemFormController(initialItem: existingItem);

      expect(controller.isEditing, isTrue);
      expect(controller.nameController.text, 'Молоко 3.2%');
      expect(controller.quantityController.text, '3');
      expect(controller.priceController.text, '2.99');
      expect(controller.noteController.text, 'Обязательно свежее');
      expect(controller.selectedStore, StoreType.kroger);
      expect(controller.selectedImageUrl, 'https://example.com/milk.jpg');
      expect(controller.userCustomPhoto, isTrue);

      controller.dispose();
    });

    test('изменение количества через incrementQuantity и decrementQuantity', () {
      final controller = ItemFormController();

      expect(controller.quantityController.text, '1');

      // decrement at min bound (1) does nothing
      controller.decrementQuantity();
      expect(controller.quantityController.text, '1');

      // increment
      controller.incrementQuantity();
      expect(controller.quantityController.text, '2');

      controller.incrementQuantity();
      expect(controller.quantityController.text, '3');

      // decrement
      controller.decrementQuantity();
      expect(controller.quantityController.text, '2');

      controller.dispose();
    });

    test('переключение режимов ввода (manual, voice, scan)', () {
      final controller = ItemFormController();

      expect(controller.currentMode, ItemInputMode.manual);

      controller.setMode(ItemInputMode.voice);
      expect(controller.currentMode, ItemInputMode.voice);

      controller.setMode(ItemInputMode.scan);
      expect(controller.currentMode, ItemInputMode.scan);

      controller.dispose();
    });

    test('очистка изображения через clearImage', () {
      final controller = ItemFormController();
      controller.selectedImageUrl = 'https://example.com/photo.jpg';
      controller.userCustomPhoto = true;

      controller.clearImage();

      expect(controller.selectedImageUrl, isNull);
      expect(controller.userCustomPhoto, isFalse);
      expect(controller.userClearedPhoto, isTrue);
      expect(controller.isAutoFetchedImage, isFalse);

      controller.dispose();
    });

    test('парсинг одиночного товара через handleVoiceInput', () {
      final controller = ItemFormController();

      controller.handleVoiceInput('молоко 2 шт в Волмарт за 3.50');

      expect(controller.lastParsedVoiceData, isNotNull);
      expect(controller.lastParsedVoiceData!.name.toLowerCase(), contains('молоко'));
      expect(controller.lastParsedVoiceData!.quantity, 2);
      expect(controller.nameController.text.toLowerCase(), contains('молоко'));
      expect(controller.quantityController.text, '2');
      expect(controller.parsedVoiceItems, isEmpty);

      controller.dispose();
    });

    test('парсинг списка товаров через handleVoiceInput и удаление элемента', () {
      final controller = ItemFormController();

      controller.handleVoiceInput('хлеб 1 шт, сыр 2 шт и яблоки 3 шт');

      expect(controller.parsedVoiceItems.length, 3);

      controller.removeParsedVoiceItem(1);
      expect(controller.parsedVoiceItems.length, 2);

      controller.clearVoiceInput();
      expect(controller.parsedVoiceItems, isEmpty);
      expect(controller.voiceTextController.text, isEmpty);

      controller.dispose();
    });

    test('изоляция данных между режимами ввода (manual, voice, scan)', () {
      final controller = ItemFormController();

      // Ручной ввод
      controller.nameController.text = 'Картофель';
      controller.quantityController.text = '5';
      controller.priceController.text = '120.00';

      // Переключаемся на голосовой ввод: поля очищены для нового режима
      controller.setMode(ItemInputMode.voice);
      expect(controller.nameController.text, isEmpty);
      expect(controller.quantityController.text, '1');
      expect(controller.priceController.text, isEmpty);

      // Переключаемся на сканер: поля также изолированы
      controller.setMode(ItemInputMode.scan);
      expect(controller.nameController.text, isEmpty);

      // Возвращаемся в ручной ввод: данные восстанавливаются
      controller.setMode(ItemInputMode.manual);
      expect(controller.nameController.text, 'Картофель');
      expect(controller.quantityController.text, '5');
      expect(controller.priceController.text, '120.00');

      controller.dispose();
    });

    test('инициализируется с переданными initialName, initialQuantity, initialStoreKey, initialTag', () {
      const tag = ItemTag(id: 'tag_veg', name: 'Овощи', colorValue: 0xFF4CAF50);
      final controller = ItemFormController(
        initialName: 'Томаты',
        initialQuantity: 4,
        initialStoreKey: 'Kroger',
        initialTag: tag,
      );

      expect(controller.nameController.text, 'Томаты');
      expect(controller.quantityController.text, '4');
      expect(controller.selectedStore, StoreType.kroger);
      expect(controller.selectedStoreName, 'Kroger');
      expect(controller.selectedTag, tag);

      controller.dispose();
    });

    test('resetForNextItem очищает имя, цену, заметку и сбрасывает количество, сохраняя магазин и категорию', () {
      const tag = ItemTag(id: 'tag_fruits', name: 'Фрукты', colorValue: 0xFFFF9800);
      final controller = ItemFormController(
        initialName: 'Бананы',
        initialQuantity: 3,
        initialStoreKey: 'kroger',
        initialTag: tag,
      );

      controller.priceController.text = '1.99';
      controller.noteController.text = 'Спелые';
      controller.selectedImageUrl = 'https://example.com/banana.jpg';

      controller.resetForNextItem();

      expect(controller.nameController.text, isEmpty);
      expect(controller.quantityController.text, '1');
      expect(controller.priceController.text, isEmpty);
      expect(controller.noteController.text, isEmpty);
      expect(controller.selectedImageUrl, isNull);
      // Магазин и тег сохранены для серийного ввода
      expect(controller.selectedStore, StoreType.kroger);
      expect(controller.selectedTag, tag);

      controller.dispose();
    });

    test('pickImage downsizes to 320x320@78, uploads thumbnail, and replaces selectedImageUrl with HTTPS URL', () async {
      double? pickedWidth;
      double? pickedHeight;
      int? pickedQuality;

      final storageService = ItemImageStorageService(
        isStorageAvailable: () => true,
        uploader: ({
          required storagePath,
          required bytes,
          required contentType,
          required cacheControl,
        }) async {
          return 'https://firebasestorage.googleapis.com/v0/b/test/o/item.jpg';
        },
      );

      final controller = ItemFormController(
        familyId: 'family_1',
        imageStorageService: storageService,
        imagePicker: (source, {maxWidth, maxHeight, imageQuality}) async {
          pickedWidth = maxWidth;
          pickedHeight = maxHeight;
          pickedQuality = imageQuality;
          return XFile.fromData(
            Uint8List.fromList(<int>[1, 2, 3, 4]),
            path: '/tmp/local_picked.jpg',
          );
        },
      );

      await controller.pickImage(ImageSource.gallery);

      expect(pickedWidth, ItemImageStorageService.thumbnailMaxDimension);
      expect(pickedHeight, ItemImageStorageService.thumbnailMaxDimension);
      expect(pickedQuality, ItemImageStorageService.thumbnailQuality);
      expect(
        controller.selectedImageUrl,
        'https://firebasestorage.googleapis.com/v0/b/test/o/item.jpg',
      );
      expect(controller.userCustomPhoto, isTrue);
      expect(controller.isUploadingImage, isFalse);

      controller.dispose();
    });

    test('pickImage ignores late upload result after clearImage() and falls back to local path on upload failure', () async {
      final uploadCompleter = Completer<String>();
      final controller = ItemFormController(
        familyId: 'family_1',
        imageStorageService: ItemImageStorageService(
          isStorageAvailable: () => true,
          uploader: ({
            required storagePath,
            required bytes,
            required contentType,
            required cacheControl,
          }) => uploadCompleter.future,
        ),
        imagePicker: (source, {maxWidth, maxHeight, imageQuality}) async {
          return XFile.fromData(
            Uint8List.fromList(<int>[1, 2, 3, 4]),
            path: '/tmp/local_picked.jpg',
          );
        },
      );

      final future = controller.pickImage(ImageSource.camera);
      await Future<void>.delayed(Duration.zero);
      expect(controller.selectedImageUrl, '/tmp/local_picked.jpg');
      expect(controller.isUploadingImage, isTrue);

      controller.clearImage();
      expect(controller.selectedImageUrl, isNull);
      expect(controller.isUploadingImage, isFalse);

      uploadCompleter.complete('https://firebasestorage.googleapis.com/stale.jpg');
      await future;
      expect(controller.selectedImageUrl, isNull);
      controller.dispose();

      final offlineController = ItemFormController(
        familyId: 'family_1',
        imageStorageService: ItemImageStorageService(
          isStorageAvailable: () => false,
        ),
        imagePicker: (source, {maxWidth, maxHeight, imageQuality}) async {
          return XFile.fromData(
            Uint8List.fromList(<int>[5, 6, 7]),
            path: '/tmp/offline_thumb.jpg',
          );
        },
      );
      await offlineController.pickImage(ImageSource.gallery);
      expect(offlineController.selectedImageUrl, '/tmp/offline_thumb.jpg');
      expect(offlineController.isUploadingImage, isFalse);
      offlineController.dispose();
    });

    test('toggleVoiceListening sets permission error without simulating Russian phrases when mic denied',
        () async {
      final mockSpeech = _MockSpeechToText();
      when(() => mockSpeech.isListening).thenReturn(false);
      when(
        () => mockSpeech.initialize(
          onStatus: any(named: 'onStatus'),
          onError: any(named: 'onError'),
        ),
      ).thenAnswer((_) async => false);
      when(() => mockSpeech.hasPermission).thenAnswer((_) async => false);

      final controller = ItemFormController(speechToText: mockSpeech);

      await controller.toggleVoiceListening(
        localeCode: 'en_US',
        permissionDeniedMessage: 'Microphone permission denied',
        unavailableMessage: 'Voice unavailable',
      );

      expect(controller.isListening, isFalse);
      expect(controller.voiceTextController.text, isEmpty);
      expect(controller.voicePermissionDenied, isTrue);
      expect(controller.voiceErrorMessage, 'Microphone permission denied');

      controller.dispose();
    });

    test('pickImage maps camera_access_denied PlatformException to permissionDeniedText',
        () async {
      String? reportedError;
      final controller = ItemFormController(
        imagePicker: (source, {maxWidth, maxHeight, imageQuality}) async {
          throw PlatformException(code: 'camera_access_denied');
        },
      );

      await controller.pickImage(
        ImageSource.camera,
        uploadErrorText: 'Upload failed',
        permissionDeniedText: 'Photo access denied',
        onError: (msg) => reportedError = msg,
      );

      expect(reportedError, 'Photo access denied');
      controller.dispose();
    });

    test('scanner animation and camera lifecycle stay idle outside scan mode and stop on exit',
        () {
      final mockCamera = _MockMobileScannerController();
      when(() => mockCamera.start()).thenAnswer((_) async {});
      when(() => mockCamera.stop()).thenAnswer((_) async {});
      when(() => mockCamera.dispose()).thenAnswer((_) async {});

      var factoryCalls = 0;
      final controller = ItemFormController(
        vsync: const TestVSync(),
        cameraControllerFactory: () {
          factoryCalls++;
          return mockCamera;
        },
      );

      expect(controller.currentMode, ItemInputMode.manual);
      expect(controller.scannerAnimController, isNotNull);
      expect(controller.scannerAnimController!.isAnimating, isFalse);
      expect(controller.cameraController, isNull);
      expect(factoryCalls, 0);

      controller.setMode(ItemInputMode.voice);
      expect(controller.scannerAnimController!.isAnimating, isFalse);
      expect(controller.cameraController, isNull);
      expect(factoryCalls, 0);

      controller.setMode(ItemInputMode.scan);
      expect(controller.scannerAnimController!.isAnimating, isTrue);
      expect(factoryCalls, 1);
      expect(controller.cameraController, same(mockCamera));

      controller.setMode(ItemInputMode.manual);
      expect(controller.scannerAnimController!.isAnimating, isFalse);
      verify(() => mockCamera.stop()).called(1);

      controller.setMode(ItemInputMode.scan);
      expect(controller.scannerAnimController!.isAnimating, isTrue);
      expect(factoryCalls, 1);
      verify(() => mockCamera.start()).called(1);

      controller.setMode(ItemInputMode.voice);
      expect(controller.scannerAnimController!.isAnimating, isFalse);
      verify(() => mockCamera.stop()).called(1);

      controller.dispose();
      verify(() => mockCamera.dispose()).called(1);
    });
  });
}
