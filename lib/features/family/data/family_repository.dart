import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/string_utils.dart';

import '../../../models/family.dart';
import '../domain/family_exceptions.dart';

class FamilyRepository {
  FamilyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'families';

  /// Максимальная длина названия семьи (чтобы не ломать шапку настроек).
  static const int maxFamilyNameLength = 30;

  /// Обрезает пробелы и ограничивает название семьи до [maxFamilyNameLength] символов.
  static String normalizeFamilyName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length > maxFamilyNameLength) {
      return trimmed.substring(0, maxFamilyNameLength).trimRight();
    }
    return trimmed;
  }

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(_collection);

  /// Создаёт семью и возвращает объект Family.
  Future<Family> createFamily(String name, String ownerId) async {
    final now = FieldValue.serverTimestamp();
    final docRef = _col.doc();
    final familyId = docRef.id;
    final inviteCode = _generateInviteCode();
    final normalizedName = normalizeFamilyName(name);

    // ✅ В MVP один список на семью, поэтому shoppingListId == familyId.
    // Поле можно вообще не передавать — оно по умолчанию равно id,
    // но для ясности оставляем явное указание.
    final family = Family(
      id: familyId,
      name: normalizedName.isEmpty ? 'My Family' : normalizedName,
      ownerId: ownerId,
      inviteCode: inviteCode,
      memberIds: [ownerId],
      // shoppingListId: familyId,  // можно убрать — дефолт = id
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final data = family.toMap()
      ..['createdAt'] = now
      ..['updatedAt'] = now;

    await docRef.set(data);
    return family;
  }

  /// Привязывает пользователя к семье (обновляет users/{uid}.familyId).
  Future<void> linkUserToFamily(String userId, String familyId) async {
    await _firestore.collection('users').doc(userId).update({
      'familyId': familyId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Находит семью по invite code.
  Future<Family> getFamilyByInviteCode(String code) async {
    if (code.length != 6) {
      throw const InvalidInviteCodeException();
    }

    final snapshot = await _col
        .where('inviteCode', isEqualTo: code.toUpperCase())
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      throw const FamilyNotFoundException();
    }

    final doc = snapshot.docs.first;
    return Family.fromMap(doc.id, doc.data());
  }

  /// Присоединяет пользователя к семье по invite code.
  Future<void> joinFamilyByInviteCode(String code, String userId) async {
    final family = await getFamilyByInviteCode(code);

    if (family.memberIds.contains(userId)) {
      throw const AlreadyMemberException();
    }

    await _col.doc(family.id).update({
      'memberIds': FieldValue.arrayUnion([userId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Стрим семьи по id.
  Stream<Family?> streamFamilyById(String familyId) {
    return _col.doc(familyId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data()!;
      return Family.fromMap(snapshot.id, data);
    });
  }

  /// Стрим пользователей-членов семьи
  Stream<List<Map<String, dynamic>>> streamFamilyMembers(String familyId) {
    return _firestore
        .collection('users')
        .where('familyId', isEqualTo: familyId)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = Map<String, dynamic>.from(d.data());
              data['uid'] = d.id;
              return data;
            }).toList());
  }

  /// Исключает участника из семьи и отвязывает его familyId
  Future<void> removeMember({
    required String familyId,
    required String memberId,
  }) async {
    final batch = _firestore.batch();

    // Удаляем из списка memberIds семьи
    final familyRef = _col.doc(familyId);
    batch.update(familyRef, {
      'memberIds': FieldValue.arrayRemove([memberId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Очищаем familyId у пользователя
    final userRef = _firestore.collection('users').doc(memberId);
    batch.update(userRef, {
      'familyId': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Добровольный выход пользователя из семьи.
  ///
  /// Если выходит создатель (`ownerId`):
  /// - при наличии других участников права создателя передаются следующему участнику;
  /// - если участник был единственным, документ семьи удаляется.
  Future<void> leaveFamily({
    required String familyId,
    required String userId,
    bool clearUserFamilyId = true,
  }) async {
    final familyRef = _col.doc(familyId);
    final familySnap = await familyRef.get();
    final batch = _firestore.batch();

    if (familySnap.exists && familySnap.data() != null) {
      final family = Family.fromMap(familySnap.id, familySnap.data()!);
      final remainingMembers =
          family.memberIds.where((id) => id != userId).toList();

      if (remainingMembers.isEmpty) {
        batch.delete(familyRef);
      } else {
        final updates = <String, dynamic>{
          'memberIds': remainingMembers,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (family.ownerId == userId) {
          updates['ownerId'] = remainingMembers.first;
        }
        batch.update(familyRef, updates);
      }
    }

    if (clearUserFamilyId) {
      final userRef = _firestore.collection('users').doc(userId);
      batch.set(
        userRef,
        {
          'familyId': null,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  /// Обновляет список пользовательских магазинов семьи
  Future<void> updateCustomStores(String familyId, List<String> customStores) async {
    await _col.doc(familyId).update({
      'customStores': customStores,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Обновляет список пользовательских тегов семьи
  Future<void> updateCustomTags(String familyId, List<String> customTags) async {
    await _col.doc(familyId).update({
      'customTags': customTags,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Обновляет месячный лимит бюджета семьи. Если budget == null, бюджет сбрасывается.
  Future<void> updateMonthlyBudget(String familyId, double? budget) async {
    await _col.doc(familyId).update({
      'monthlyBudget': budget,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Обновляет название семьи
  Future<void> updateFamilyName(String familyId, String newName) async {
    await _col.doc(familyId).update({
      'name': normalizeFamilyName(newName),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Генерирует 6-символьный invite code.
  String _generateInviteCode() => generateInviteCode();
}