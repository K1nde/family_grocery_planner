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

    test('парсит целое число миллисекунд и ISO-строку', () {
      final expectedUtc = DateTime.utc(2026, 8, 17, 12, 30);
      expect(
        parseFirestoreDate(expectedUtc.millisecondsSinceEpoch).millisecondsSinceEpoch,
        expectedUtc.millisecondsSinceEpoch,
      );
      expect(
        parseFirestoreDate('2026-08-17T12:30:00.000Z').millisecondsSinceEpoch,
        expectedUtc.millisecondsSinceEpoch,
      );
    });

    test('возвращает детерминированный epoch fallback для null и некорректных значений', () {
      expect(parseFirestoreDate('not-a-date'), firestoreEpochFallback);
      expect(parseFirestoreDate(null), firestoreEpochFallback);
      expect(parseFirestoreDate({'invalid': true}), firestoreEpochFallback);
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