import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/models.dart';

import 'test_utils.dart';

void main() {
  final updatedAt = DateTime.utc(2026, 8, 17, 12);

  Map<String, dynamic> createShoppingItemMap() {
    return {
      'id': 'item_1',
      'listId': 'family_1',
      'familyId': 'family_1',
      'name': 'Milk',
      'brand': 'Horizon',
      'size': '1 gal',
      'quantity': 2,
      'storeKey': 'walmart',
      'estimatedPrice': 3.49,
      'currency': 'USD',
      'note': '2% milk',
      'isDone': false,
      'addedBy': 'uid_1',
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  group('ShoppingItem.fromMap', () {
    test('парсит все поля', () {
      final item = ShoppingItem.fromMap(createShoppingItemMap());

      expect(item.id, 'item_1');
      expect(item.listId, 'family_1');
      expect(item.familyId, 'family_1');
      expect(item.name, 'Milk');
      expect(item.brand, 'Horizon');
      expect(item.size, '1 gal');
      expect(item.quantity, 2);
      expect(item.storeKey, 'walmart');
      expect(item.estimatedPrice, 3.49);
      expect(item.currency, 'USD');
      expect(item.note, '2% milk');
      expect(item.isDone, false);
      expect(item.addedBy, 'uid_1');
      expectSameMoment(item.updatedAt, updatedAt);
    });

    test('использует дефолты для отсутствующих полей', () {
      final map = createShoppingItemMap()
        ..remove('brand')
        ..remove('size')
        ..remove('quantity')
        ..remove('estimatedPrice')
        ..remove('currency')
        ..remove('note')
        ..remove('isDone');

      final item = ShoppingItem.fromMap(map);

      expect(item.brand, isNull);
      expect(item.size, isNull);
      expect(item.quantity, 1);
      expect(item.estimatedPrice, isNull);
      expect(item.currency, 'USD');
      expect(item.note, isNull);
      expect(item.isDone, false);
    });

    test('парсит quantity из double', () {
      final map = createShoppingItemMap()
        ..['quantity'] = 3.0;

      final item = ShoppingItem.fromMap(map);

      expect(item.quantity, 3);
    });

    test('парсит estimatedPrice из int', () {
      final map = createShoppingItemMap()
        ..['estimatedPrice'] = 4;

      final item = ShoppingItem.fromMap(map);

      expect(item.estimatedPrice, 4.0);
    });

    test('обрабатывает отсутствующий storeKey', () {
      final map = createShoppingItemMap()
        ..remove('storeKey');

      final item = ShoppingItem.fromMap(map);

      expect(item.store, StoreKey.other);
    });

    test('store getter возвращает other для невалидного storeKey', () {
      final map = createShoppingItemMap()
        ..['storeKey'] = 'target';

      final item = ShoppingItem.fromMap(map);

      expect(item.store, StoreKey.other);
    });
  });

  group('ShoppingItem estimatedTotal', () {
    test('считает price × quantity', () {
      final item = ShoppingItem.fromMap(createShoppingItemMap());

      expect(item.estimatedTotal, closeTo(6.98, 0.0001));
    });

    test('возвращает 0, если цена не указана', () {
      final map = createShoppingItemMap()
        ..remove('estimatedPrice');

      final item = ShoppingItem.fromMap(map);

      expect(item.estimatedTotal, 0);
    });

    test('возвращает 0, если цена null', () {
      final map = createShoppingItemMap()
        ..['estimatedPrice'] = null;

      final item = ShoppingItem.fromMap(map);

      expect(item.estimatedTotal, 0);
    });

    test('учитывает quantity', () {
      final map = createShoppingItemMap()
        ..['estimatedPrice'] = 10.0
        ..['quantity'] = 3;

      final item = ShoppingItem.fromMap(map);

      expect(item.estimatedTotal, closeTo(30.0, 0.0001));
    });
  });

  group('ShoppingItem.toMap', () {
    test('возвращает корректный Firestore map', () {
      final item = ShoppingItem(
        id: 'item_1',
        listId: 'family_1',
        familyId: 'family_1',
        name: 'Milk',
        brand: 'Horizon',
        size: '1 gal',
        quantity: 2,
        storeKey: StoreKey.walmart.value,
        estimatedPrice: 3.49,
        currency: 'USD',
        note: '2% milk',
        isDone: false,
        addedBy: 'uid_1',
        updatedAt: updatedAt,
      );

      final map = item.toMap();

      expect(map['id'], 'item_1');
      expect(map['listId'], 'family_1');
      expect(map['familyId'], 'family_1');
      expect(map['name'], 'Milk');
      expect(map['brand'], 'Horizon');
      expect(map['size'], '1 gal');
      expect(map['quantity'], 2);
      expect(map['storeKey'], 'walmart');
      expect(map['estimatedPrice'], 3.49);
      expect(map['currency'], 'USD');
      expect(map['note'], '2% milk');
      expect(map['isDone'], false);
      expect(map['addedBy'], 'uid_1');
      expect(map['updatedAt'], isA<Timestamp>());

      expectSameMoment(
        (map['updatedAt'] as Timestamp).toDate(),
        updatedAt,
      );
    });

    test('сохраняет null для опциональных полей', () {
      final item = ShoppingItem(
        id: 'item_1',
        listId: 'family_1',
        familyId: 'family_1',
        name: 'Milk',
        storeKey: StoreKey.walmart.value,
        addedBy: 'uid_1',
        updatedAt: updatedAt,
      );

      final map = item.toMap();

      expect(map['brand'], isNull);
      expect(map['size'], isNull);
      expect(map['estimatedPrice'], isNull);
      expect(map['note'], isNull);
    });
  });

  group('ShoppingItem roundtrip', () {
    test('fromMap -> toMap -> fromMap сохраняет данные', () {
      final original = ShoppingItem.fromMap(createShoppingItemMap());

      final map = original.toMap();
      final restored = ShoppingItem.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.listId, original.listId);
      expect(restored.familyId, original.familyId);
      expect(restored.name, original.name);
      expect(restored.brand, original.brand);
      expect(restored.size, original.size);
      expect(restored.quantity, original.quantity);
      expect(restored.storeKey, original.storeKey);
      expect(restored.estimatedPrice, original.estimatedPrice);
      expect(restored.currency, original.currency);
      expect(restored.note, original.note);
      expect(restored.isDone, original.isDone);
      expect(restored.addedBy, original.addedBy);
      expectSameMoment(restored.updatedAt, original.updatedAt);
    });
  });

  group('ShoppingItem.copyWith', () {
    test('обновляет указанные поля', () {
      final item = ShoppingItem.fromMap(createShoppingItemMap());

      final updated = item.copyWith(
        name: 'Eggs',
        quantity: 12,
        storeKey: StoreKey.kroger.value,
        estimatedPrice: 4.20,
        isDone: true,
      );

      expect(updated.name, 'Eggs');
      expect(updated.quantity, 12);
      expect(updated.storeKey, 'kroger');
      expect(updated.estimatedPrice, 4.20);
      expect(updated.isDone, true);

      expect(updated.id, item.id);
      expect(updated.listId, item.listId);
      expect(updated.familyId, item.familyId);
    });

    test('clear флаги очищают nullable поля', () {
      final item = ShoppingItem.fromMap(createShoppingItemMap()).copyWith(
        imageUrl: 'https://example.com/milk.png',
      );

      final updated = item.copyWith(
        clearBrand: true,
        clearSize: true,
        clearEstimatedPrice: true,
        clearNote: true,
        clearImageUrl: true,
      );

      expect(updated.brand, isNull);
      expect(updated.size, isNull);
      expect(updated.estimatedPrice, isNull);
      expect(updated.note, isNull);
      expect(updated.imageUrl, isNull);
    });

    test('copyWith обновляет imageUrl', () {
      final item = ShoppingItem.fromMap(createShoppingItemMap());
      final updated = item.copyWith(imageUrl: 'https://example.com/photo.jpg');

      expect(updated.imageUrl, 'https://example.com/photo.jpg');
    });

    test('copyWith не меняет оригинальный объект', () {
      final item = ShoppingItem.fromMap(createShoppingItemMap());

      final updated = item.copyWith(name: 'Eggs');

      expect(item.name, 'Milk');
      expect(updated.name, 'Eggs');
    });
  });
}