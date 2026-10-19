import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/models.dart';

import 'test_utils.dart';

void main() {
  final createdAt = DateTime.utc(2026, 8, 17, 10);
  final updatedAt = DateTime.utc(2026, 8, 17, 11);

  Map<String, dynamic> createShoppingListMap() {
    return {
      'id': 'family_1',
      'familyId': 'family_1',
      'name': 'Shopping List',
      'createdBy': 'uid_1',
      'isDone': true,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  group('ShoppingList.fromMap', () {
    test('парсит все поля', () {
      final list = ShoppingList.fromMap(createShoppingListMap());

      expect(list.id, 'family_1');
      expect(list.familyId, 'family_1');
      expect(list.name, 'Shopping List');
      expect(list.createdBy, 'uid_1');
      expect(list.isDone, isTrue);
      expect(list.isArchived, isFalse);
      expectSameMoment(list.createdAt, createdAt);
      expectSameMoment(list.updatedAt, updatedAt);
    });

    test('парсит isArchived когда true', () {
      final map = createShoppingListMap()..['isArchived'] = true;
      final list = ShoppingList.fromMap(map);
      expect(list.isArchived, isTrue);
    });

    test('использует дефолтное имя, если name отсутствует', () {
      final map = createShoppingListMap()..remove('name');

      final list = ShoppingList.fromMap(map);

      expect(list.name, 'Shopping List');
    });
  });

  group('ShoppingList.toMap', () {
    test('возвращает корректный Firestore map', () {
      final list = ShoppingList(
        id: 'family_1',
        familyId: 'family_1',
        name: 'Shopping List',
        createdBy: 'uid_1',
        isArchived: true,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = list.toMap();

      expect(map['id'], 'family_1');
      expect(map['familyId'], 'family_1');
      expect(map['name'], 'Shopping List');
      expect(map['createdBy'], 'uid_1');
      expect(map['isArchived'], isTrue);
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());
    });
  });

  group('ShoppingList roundtrip', () {
    test('fromMap -> toMap -> fromMap сохраняет данные', () {
      final original = ShoppingList.fromMap(
        createShoppingListMap()..['isArchived'] = true,
      );

      final map = original.toMap();
      final restored = ShoppingList.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.familyId, original.familyId);
      expect(restored.name, original.name);
      expect(restored.createdBy, original.createdBy);
      expect(restored.isArchived, isTrue);
      expectSameMoment(restored.createdAt, original.createdAt);
      expectSameMoment(restored.updatedAt, original.updatedAt);
    });
  });

  group('ShoppingList.copyWith', () {
    test('обновляет указанные поля', () {
      final list = ShoppingList.fromMap(createShoppingListMap());

      final updated = list.copyWith(
        name: 'Weekly Groceries',
        isArchived: true,
      );

      expect(updated.name, 'Weekly Groceries');
      expect(updated.isArchived, isTrue);
      expect(updated.id, list.id);
      expect(updated.familyId, list.familyId);
    });
  });
}