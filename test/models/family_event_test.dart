import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/models.dart';

import 'test_utils.dart';

void main() {
  final createdAt = DateTime.utc(2026, 8, 30, 20);

  Map<String, dynamic> createFamilyEventMap() {
    return {
      'id': 'event_1',
      'familyId': 'family_1',
      'authorId': 'user_1',
      'authorName': 'Anna',
      'authorAvatarIndex': 2,
      'type': 'itemAdded',
      'itemId': 'item_1',
      'itemTitle': 'Apples',
      'details': '2 шт.',
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  group('FamilyEvent.fromMap', () {
    test('парсит все поля', () {
      final map = createFamilyEventMap();
      final event = FamilyEvent.fromMap('event_1', map);

      expect(event.id, 'event_1');
      expect(event.familyId, 'family_1');
      expect(event.authorId, 'user_1');
      expect(event.authorName, 'Anna');
      expect(event.authorAvatarIndex, 2);
      expect(event.type, FamilyEventType.itemAdded);
      expect(event.itemId, 'item_1');
      expect(event.itemTitle, 'Apples');
      expect(event.details, '2 шт.');
      expectSameMoment(event.createdAt, createdAt);
    });

    test('парсит различные типы событий', () {
      expect(FamilyEventType.fromString('itemDeleted'), FamilyEventType.itemDeleted);
      expect(FamilyEventType.fromString('itemEdited'), FamilyEventType.itemEdited);
      expect(FamilyEventType.fromString('itemStatusChanged'), FamilyEventType.itemStatusChanged);
      expect(FamilyEventType.fromString('userJoined'), FamilyEventType.userJoined);
      expect(FamilyEventType.fromString('unknown'), FamilyEventType.itemAdded);
    });

    test('toMap и roundtrip сохраняют данные', () {
      final map = createFamilyEventMap();
      final event = FamilyEvent.fromMap('event_1', map);
      final generatedMap = event.toMap();

      expect(generatedMap['id'], 'event_1');
      expect(generatedMap['familyId'], 'family_1');
      expect(generatedMap['authorName'], 'Anna');
      expect(generatedMap['type'], 'itemAdded');
      expect(generatedMap['itemTitle'], 'Apples');
    });
  });
}
