import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/firestore_date.dart';

void main() {
  group('parseFirestoreDate', () {
    test('парсит Timestamp', () {
      final date = DateTime.utc(2026, 8, 17, 12, 30);
      final timestamp = Timestamp.fromDate(date);

      final parsed = parseFirestoreDate(timestamp);

      expect(
        parsed.millisecondsSinceEpoch,
        date.millisecondsSinceEpoch,
      );
    });

    test('парсит DateTime', () {
      final date = DateTime.utc(2026, 8, 17, 12, 30);

      final parsed = parseFirestoreDate(date);

      expect(
        parsed.millisecondsSinceEpoch,
        date.millisecondsSinceEpoch,
      );
    });

    test('возвращает текущее время для неподдерживаемого значения', () {
      final before = DateTime.now();

      final parsed = parseFirestoreDate('not-a-date');

      final after = DateTime.now();

      expect(
        parsed.millisecondsSinceEpoch >= before.millisecondsSinceEpoch,
        isTrue,
      );

      expect(
        parsed.millisecondsSinceEpoch <= after.millisecondsSinceEpoch,
        isTrue,
      );
    });
  });

  group('toFirestoreDate', () {
    test('конвертирует DateTime в Timestamp', () {
      final date = DateTime.utc(2026, 8, 17, 12, 30);

      final timestamp = toFirestoreDate(date);

      expect(
        timestamp.toDate().millisecondsSinceEpoch,
        date.millisecondsSinceEpoch,
      );
    });
  });
}