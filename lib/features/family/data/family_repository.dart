import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/string_utils.dart';

import '../../../models/family.dart';
import '../domain/family_exceptions.dart';

class FamilyRepository {
  FamilyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'families';
  static const String _invitesCollection = 'family_invites';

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

  CollectionReference<Map<String, dynamic>> get _invitesCol =>
      _firestore.collection(_invitesCollection);

  /// Создаёт семью и индекс приглашения в `family_invites/{inviteCode}`.
  Future<Family> createFamily(
    String name,
    String ownerId, {
    List<String> initialStores = const [],
    List<String> initialTags = const [],
    String? currency,
  }) async {
    final now = FieldValue.serverTimestamp();
    final docRef = _col.doc();
    final familyId = docRef.id;
    final inviteCode = _generateInviteCode();
    final normalizedName = normalizeFamilyName(name);
    final trimmedCurrency = currency?.trim().toUpperCase();
    final normalizedCurrency =
        (trimmedCurrency == null || trimmedCurrency.isEmpty)
            ? null
            : trimmedCurrency;

    // ✅ В MVP один список на семью, поэтому shoppingListId == familyId.
    // Поле можно вообще не передавать — оно по умолчанию равно id,
    // но для ясности оставляем явное указание.
    final family = Family(
      id: familyId,
      name: normalizedName.isEmpty ? 'My Family' : normalizedName,
      ownerId: ownerId,
      inviteCode: inviteCode,
      memberIds: [ownerId],
      customStores: initialStores,
      customTags: initialTags,
      currency: normalizedCurrency,
      // shoppingListId: familyId,  // можно убрать — дефолт = id
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final data = family.toMap()
      ..['createdAt'] = now
      ..['updatedAt'] = now;

    final batch = _firestore.batch();
    batch.set(docRef, data);
    batch.set(_invitesCol.doc(inviteCode), {
      'familyId': familyId,
      'ownerId': ownerId,
      'createdAt': now,
    });
    await batch.commit();
    return family;
  }

  /// Привязывает пользователя к семье (обновляет users/{uid}.familyId).
  Future<void> linkUserToFamily(String userId, String familyId) async {
    await _firestore.collection('users').doc(userId).update({
      'familyId': familyId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Находит семью по invite code (через индекс `family_invites`, с legacy-фоллбэком).
  Future<Family> getFamilyByInviteCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.length != 6) {
      throw const InvalidInviteCodeException();
    }

    final inviteSnap = await _invitesCol.doc(cleanCode).get();
    if (inviteSnap.exists && inviteSnap.data() != null) {
      final familyId = inviteSnap.data()!['familyId'] as String?;
      if (familyId == null || familyId.isEmpty) {
        throw const FamilyNotFoundException();
      }
      final doc = await _col.doc(familyId).get();
      if (!doc.exists || doc.data() == null) {
        throw const FamilyNotFoundException();
      }
      return Family.fromMap(doc.id, doc.data()!);
    }

    // Fallback для старых семей до создания индекса family_invites.
    try {
      final snapshot = await _col
          .where('inviteCode', isEqualTo: cleanCode)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        throw const FamilyNotFoundException();
      }

      final doc = snapshot.docs.first;
      return Family.fromMap(doc.id, doc.data());
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const FamilyNotFoundException();
      }
      rethrow;
    }
  }

  /// Присоединяет пользователя к семье по invite code и возвращает объект [Family].
  Future<Family> joinFamilyByInviteCode(String code, String userId) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.length != 6) {
      throw const InvalidInviteCodeException();
    }

    final inviteSnap = await _invitesCol.doc(cleanCode).get();
    if (inviteSnap.exists && inviteSnap.data() != null) {
      final familyId = inviteSnap.data()!['familyId'] as String?;
      if (familyId == null || familyId.isEmpty) {
        throw const FamilyNotFoundException();
      }

      // Если пользователь уже в семье — чтение пройдёт; если нет — ожидаем permission-denied
      // при включённых строгих правилах чтения `families`.
      try {
        final existingSnap = await _col.doc(familyId).get();
        if (existingSnap.exists && existingSnap.data() != null) {
          final existing = Family.fromMap(existingSnap.id, existingSnap.data()!);
          if (existing.memberIds.contains(userId)) {
            throw const AlreadyMemberException();
          }
        }
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
      }

      await _col.doc(familyId).update({
        'memberIds': FieldValue.arrayUnion([userId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final joinedSnap = await _col.doc(familyId).get();
      if (!joinedSnap.exists || joinedSnap.data() == null) {
        throw const FamilyNotFoundException();
      }
      return Family.fromMap(joinedSnap.id, joinedSnap.data()!);
    }

    // Fallback для старых семей без записи в family_invites.
    final family = await getFamilyByInviteCode(cleanCode);
    if (family.memberIds.contains(userId)) {
      throw const AlreadyMemberException();
    }

    await _col.doc(family.id).update({
      'memberIds': FieldValue.arrayUnion([userId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return family.copyWith(memberIds: [...family.memberIds, userId]);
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
        final cleanInviteCode = family.inviteCode.trim().toUpperCase();
        if (cleanInviteCode.isNotEmpty) {
          // Для старых семей индекс family_invites может отсутствовать (или
          // правила ещё не задеплоены): удаление несуществующего/недоступного
          // документа в одном batch отклонит всю операцию выхода на сервере.
          var inviteExists = false;
          try {
            final inviteSnap = await _invitesCol.doc(cleanInviteCode).get();
            inviteExists = inviteSnap.exists;
          } on FirebaseException catch (e) {
            if (e.code != 'permission-denied') rethrow;
          }
          if (inviteExists) {
            batch.delete(_invitesCol.doc(cleanInviteCode));
          }
        }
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

  /// Обновляет валюту семьи (ISO-код, например 'USD', 'RUB').
  Future<void> updateCurrency(String familyId, String currencyCode) async {
    await _col.doc(familyId).update({
      'currency': currencyCode.trim().toUpperCase(),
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