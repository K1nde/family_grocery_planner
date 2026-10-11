import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/features/items/models/store_type.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';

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
      expect(controller.selectedStore, StoreType.walmart);
      expect(controller.selectedStoreName, 'Walmart');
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
      final tag = ItemTag(id: 'tag_veg', name: 'Овощи', colorValue: 0xFF4CAF50);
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
      final tag = ItemTag(id: 'tag_fruits', name: 'Фрукты', colorValue: 0xFFFF9800);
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
  });
}
