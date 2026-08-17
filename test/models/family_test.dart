import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/models.dart';

import 'test_utils.dart';

void main() {
  final createdAt = DateTime.utc(2026, 8, 17, 10);
  final updatedAt = DateTime.utc(2026, 8, 17, 11);

  Map<String, dynamic> createFamilyMap() {
    return {
      'id': 'family_1',
      'name': 'Smith Family',
      'ownerId': 'uid_1',
      'memberIds': ['uid_1', 'uid_2'],
      'inviteCode': 'K4T9LZ',
      'primaryListId': 'family_1',
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  group('Family.fromMap', () {
    test('парсит все поля', () {
      final family = Family.fromMap(createFamilyMap());

      expect(family.id, 'family_1');
      expect(family.name, 'Smith Family');
      expect(family.ownerId, 'uid_1');
      expect(family.memberIds, ['uid_1', 'uid_2']);
      expect(family.inviteCode, 'K4T9LZ');
      expect(family.primaryListId, 'family_1');
      expectSameMoment(family.createdAt, createdAt);
      expectSameMoment(family.updatedAt, updatedAt);
    });

    test('фильтрует невалидные memberIds', () {
      final map = createFamilyMap()
        ..['memberIds'] = ['uid_1', 123, null, 'uid_2'];

      final family = Family.fromMap(map);

      expect(family.memberIds, ['uid_1', 'uid_2']);
    });

    test('использует primaryListId равный id, если поле отсутствует', () {
      final map = createFamilyMap()..remove('primaryListId');

      final family = Family.fromMap(map);

      expect(family.primaryListId, 'family_1');
    });

    test('использует дефолтное имя, если name отсутствует', () {
      final map = createFamilyMap()..remove('name');

      final family = Family.fromMap(map);

      expect(family.name, 'My Family');
    });

    test('корректно обрабатывает отсутствующий inviteCode', () {
      final map = createFamilyMap()..remove('inviteCode');

      final family = Family.fromMap(map);

      expect(family.inviteCode, isNull);
    });
  });

  group('Family helpers', () {
    test('isMember возвращает true для участника семьи', () {
      final family = Family.fromMap(createFamilyMap());

      expect(family.isMember('uid_1'), isTrue);
      expect(family.isMember('uid_2'), isTrue);
      expect(family.isMember('uid_3'), isFalse);
    });

    test('isOwner возвращает true только для владельца', () {
      final family = Family.fromMap(createFamilyMap());

      expect(family.isOwner('uid_1'), isTrue);
      expect(family.isOwner('uid_2'), isFalse);
    });
  });

  group('Family.toMap', () {
    test('возвращает корректный Firestore map', () {
      final family = Family(
        id: 'family_1',
        name: 'Smith Family',
        ownerId: 'uid_1',
        memberIds: const ['uid_1', 'uid_2'],
        inviteCode: 'K4T9LZ',
        primaryListId: 'family_1',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = family.toMap();

      expect(map['id'], 'family_1');
      expect(map['name'], 'Smith Family');
      expect(map['ownerId'], 'uid_1');
      expect(map['memberIds'], ['uid_1', 'uid_2']);
      expect(map['inviteCode'], 'K4T9LZ');
      expect(map['primaryListId'], 'family_1');
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['updatedAt'], isA<Timestamp>());
    });
  });

  group('Family roundtrip', () {
    test('fromMap -> toMap -> fromMap сохраняет данные', () {
      final original = Family.fromMap(createFamilyMap());

      final map = original.toMap();
      final restored = Family.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.ownerId, original.ownerId);
      expect(restored.memberIds, original.memberIds);
      expect(restored.inviteCode, original.inviteCode);
      expect(restored.primaryListId, original.primaryListId);
      expectSameMoment(restored.createdAt, original.createdAt);
      expectSameMoment(restored.updatedAt, original.updatedAt);
    });
  });

  group('Family.copyWith', () {
    test('обновляет указанные поля', () {
      final family = Family.fromMap(createFamilyMap());

      final updated = family.copyWith(
        name: 'Johnson Family',
        memberIds: ['uid_1'],
      );

      expect(updated.name, 'Johnson Family');
      expect(updated.memberIds, ['uid_1']);

      expect(updated.id, family.id);
      expect(updated.ownerId, family.ownerId);
    });

    test('clearInviteCode очищает inviteCode', () {
      final family = Family.fromMap(createFamilyMap());

      final updated = family.copyWith(clearInviteCode: true);

      expect(updated.inviteCode, isNull);
    });
  });
}