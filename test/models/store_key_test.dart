import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/store_key.dart';

void main() {
  group('StoreKey', () {
    test('value возвращает ключи для Firestore', () {
      expect(StoreKey.walmart.value, 'walmart');
      expect(StoreKey.kroger.value, 'kroger');
      expect(StoreKey.other.value, 'other');
    });

    test('label возвращает человекочитаемые названия', () {
      expect(StoreKey.walmart.label, 'Walmart');
      expect(StoreKey.kroger.label, 'Kroger');
      expect(StoreKey.other.label, 'Other');
    });

    test('fromValue парсит валидные значения', () {
      expect(StoreKey.fromValue('walmart'), StoreKey.walmart);
      expect(StoreKey.fromValue('kroger'), StoreKey.kroger);
      expect(StoreKey.fromValue('other'), StoreKey.other);
    });

    test('fromValue возвращает other для невалидных значений', () {
      expect(StoreKey.fromValue(null), StoreKey.other);
      expect(StoreKey.fromValue(''), StoreKey.other);
      expect(StoreKey.fromValue('target'), StoreKey.other);
      expect(StoreKey.fromValue('WALMART'), StoreKey.other);
    });
  });
}