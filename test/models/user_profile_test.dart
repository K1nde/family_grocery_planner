import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/models.dart';

import 'test_utils.dart';

void main() {
  final createdAt = DateTime.utc(2026, 8, 17, 10);
  final updatedAt = DateTime.utc(2026, 8, 17, 11);

  Map<String, dynamic> createUserProfileMap() {
    return {
      'uid': 'uid_1',
      'email': 'anna@example.com',
      'displayName': 'Anna',
      'familyId': 'family_1',
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  group('UserProfile.fromMap', () {
    test('парсит все поля', () {
      final map = createUserProfileMap();

      final profile = UserProfile.fromMap(map);

      expect(profile.uid, 'uid_1');
      expect(profile.email, 'anna@example.com');
      expect(profile.displayName, 'Anna');
      expect(profile.familyId, 'family_1');
      expectSameMoment(profile.createdAt, createdAt);
      expectSameMoment(profile.updatedAt, updatedAt);
    });

    test('корректно обрабатывает nullable поля', () {
      final map = createUserProfileMap()
        ..remove('displayName')
        ..remove('familyId');

      final profile = UserProfile.fromMap(map);

      expect(profile.uid, 'uid_1');
      expect(profile.email, 'anna@example.com');
      expect(profile.displayName, isNull);
      expect(profile.familyId, isNull);
    });

    test('использует дефолты, если uid и email отсутствуют', () {
      final map = createUserProfileMap()
        ..remove('uid')
        ..remove('email');

      final profile = UserProfile.fromMap(map);

      expect(profile.uid, '');
      expect(profile.email, '');
    });
  });

  group('UserProfile.toMap', () {
    test('возвращает корректный Firestore map', () {
      final profile = UserProfile(
        uid: 'uid_1',
        email: 'anna@example.com',
        displayName: 'Anna',
        familyId: 'family_1',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = profile.toMap();

      expect(map['uid'], 'uid_1');
      expect(map['email'], 'anna@example.com');
      expect(map['displayName'], 'Anna');
      expect(map['familyId'], 'family_1');
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());

      expectSameMoment(
        (map['createdAt'] as Timestamp).toDate(),
        createdAt,
      );

      expectSameMoment(
        (map['updatedAt'] as Timestamp).toDate(),
        updatedAt,
      );
    });
  });

  group('UserProfile roundtrip', () {
    test('fromMap -> toMap -> fromMap сохраняет данные', () {
      final original = UserProfile.fromMap(createUserProfileMap());

      final map = original.toMap();
      final restored = UserProfile.fromMap(map);

      expect(restored.uid, original.uid);
      expect(restored.email, original.email);
      expect(restored.displayName, original.displayName);
      expect(restored.familyId, original.familyId);
      expectSameMoment(restored.createdAt, original.createdAt);
      expectSameMoment(restored.updatedAt, original.updatedAt);
    });
  });

  group('UserProfile.copyWith', () {
    test('обновляет указанные поля', () {
      final profile = UserProfile.fromMap(createUserProfileMap());

      final updated = profile.copyWith(
        displayName: 'Ann',
        email: 'ann@example.com',
      );

      expect(updated.displayName, 'Ann');
      expect(updated.email, 'ann@example.com');

      expect(updated.uid, profile.uid);
      expect(updated.familyId, profile.familyId);
    });

    test('clearFamilyId очищает familyId', () {
      final profile = UserProfile.fromMap(createUserProfileMap());

      final updated = profile.copyWith(clearFamilyId: true);

      expect(updated.familyId, isNull);
    });
  });
}