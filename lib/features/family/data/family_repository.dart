import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/family.dart';
import '../domain/family_exceptions.dart';

class FamilyRepository {
  FamilyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'families';

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(_collection);

  /// Создаёт семью и возвращает объект Family.
  Future<Family> createFamily(String name, String ownerId) async {
    final now = FieldValue.serverTimestamp();
    final docRef = _col.doc();
    final familyId = docRef.id;
    final inviteCode = _generateInviteCode();

    // ✅ В MVP один список на семью, поэтому shoppingListId == familyId.
    // Поле можно вообще не передавать — оно по умолчанию равно id,
    // но для ясности оставляем явное указание.
    final family = Family(
      id: familyId,
      name: name.isEmpty ? 'My Family' : name,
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
    return Family.fromMap(doc.id, doc.data()!);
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

  /// Генерирует 6-символьный invite code.
  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }
}