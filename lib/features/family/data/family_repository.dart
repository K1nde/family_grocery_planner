import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../../core/utils/string_utils.dart';

import '../../../models/family.dart';
import '../domain/family_exceptions.dart';

/// Вызов серверной Cloud Function для операций семьи: (имя, payload) -> ответ.
typedef FamilyCloudCaller = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

class FamilyRepository {
  FamilyRepository({
    FirebaseFirestore? firestore,
    FamilyCloudCaller? cloudCaller,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _cloudCaller = cloudCaller ?? _defaultCloudCaller;

  final FirebaseFirestore _firestore;
  final FamilyCloudCaller _cloudCaller;

  static const String _collection = 'families';
  static const String _invitesCollection = 'family_invites';
  static final RegExp _inviteCodePattern = RegExp(r'^[A-Z0-9]{6}$');

  static Future<Map<String, dynamic>> _defaultCloudCaller(
    String name,
    Map<String, dynamic> data,
  ) async {
    final result = await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(name)
        .call<Object?>(data);
    final raw = result.data;
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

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

  /// Создаёт семью, индекс приглашения в `family_invites/{inviteCode}`
  /// и (при [linkOwnerToFamily] == true) атомарно привязывает `users/{ownerId}` в одном batch.
  Future<Family> createFamily(
    String name,
    String ownerId, {
    List<String> initialStores = const [],
    List<String> initialTags = const [],
    String? currency,
    bool linkOwnerToFamily = false,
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
    if (linkOwnerToFamily) {
      batch.update(_firestore.collection('users').doc(ownerId), {
        'familyId': familyId,
        'updatedAt': now,
      });
    }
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

  /// Присоединяет пользователя к семье через серверную функцию `joinFamilyByInvite`
  /// и возвращает объект [Family].
  Future<Family> joinFamilyByInviteCode(String code, String userId) async {
    final cleanCode = code.trim().toUpperCase();
    if (!_inviteCodePattern.hasMatch(cleanCode)) {
      throw const InvalidInviteCodeException();
    }

    final Map<String, dynamic> response;
    try {
      response = await _cloudCaller('joinFamilyByInvite', {'code': cleanCode});
    } on FirebaseFunctionsException catch (e) {
      final reason =
          e.details is Map ? (e.details as Map)['reason']?.toString() : null;
      switch (reason) {
        case 'invalid-invite-code':
          throw const InvalidInviteCodeException();
        case 'family-not-found':
          throw const FamilyNotFoundException();
        case 'already-member':
          throw const AlreadyMemberException();
        case 'family-full':
          throw const FamilyFullException();
        case 'too-many-requests':
          throw const TooManyJoinAttemptsException();
      }
      if (e.code == 'not-found') {
        throw const FamilyNotFoundException();
      }
      if (e.code == 'already-exists') {
        throw const AlreadyMemberException();
      }
      if (e.code == 'resource-exhausted') {
        throw const TooManyJoinAttemptsException();
      }
      throw FamilyJoinFailedException(e.message ?? e.code);
    }

    final familyId = response['familyId'] as String?;
    if (familyId == null || familyId.isEmpty) {
      throw const FamilyNotFoundException();
    }

    final joinedSnap = await _col.doc(familyId).get();
    if (!joinedSnap.exists || joinedSnap.data() == null) {
      throw const FamilyNotFoundException();
    }
    return Family.fromMap(joinedSnap.id, joinedSnap.data()!);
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
    final userRef = _firestore.collection('users').doc(userId);

    await _firestore.runTransaction((transaction) async {
      final familySnap = await transaction.get(familyRef);
      var shouldDeleteFamily = false;
      DocumentReference<Map<String, dynamic>>? inviteRefToDelete;
      Map<String, dynamic>? familyUpdates;

      if (familySnap.exists && familySnap.data() != null) {
        final family = Family.fromMap(familySnap.id, familySnap.data()!);
        final remainingMembers =
            family.memberIds.where((id) => id != userId).toList();

        if (remainingMembers.isEmpty) {
          shouldDeleteFamily = true;
          final cleanInviteCode = family.inviteCode.trim().toUpperCase();
          if (cleanInviteCode.isNotEmpty) {
            final inviteRef = _invitesCol.doc(cleanInviteCode);
            var inviteExists = false;
            try {
              final inviteSnap = await transaction.get(inviteRef);
              inviteExists = inviteSnap.exists;
            } on FirebaseException catch (e) {
              if (e.code != 'permission-denied') rethrow;
            }
            if (inviteExists) {
              inviteRefToDelete = inviteRef;
            }
          }
        } else {
          familyUpdates = <String, dynamic>{
            'memberIds': remainingMembers,
            'updatedAt': FieldValue.serverTimestamp(),
            if (family.ownerId == userId) 'ownerId': remainingMembers.first,
          };
        }
      }

      if (shouldDeleteFamily) {
        transaction.delete(familyRef);
        if (inviteRefToDelete != null) {
          transaction.delete(inviteRefToDelete);
        }
      } else if (familyUpdates != null) {
        transaction.update(familyRef, familyUpdates);
      }

      if (clearUserFamilyId) {
        transaction.set(
          userRef,
          {
            'familyId': null,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
    });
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

  /// Перегенерирует код приглашения семьи через серверную Cloud Function (owner-only)
  /// и атомарно обновляет индекс `family_invites`.
  Future<String> rotateInviteCode(String familyId) async {
    final trimmedId = familyId.trim();
    if (trimmedId.isEmpty) {
      throw ArgumentError.value(familyId, 'familyId', 'Family ID must not be empty');
    }
    final data = await _cloudCaller('rotateFamilyInviteCode', {
      'familyId': trimmedId,
    });
    final nextCode = (data['inviteCode'] as String?)?.trim().toUpperCase() ?? '';
    if (!_inviteCodePattern.hasMatch(nextCode)) {
      throw StateError('Invalid rotated invite code returned by server');
    }
    return nextCode;
  }

  /// Генерирует 6-символьный invite code.
  String _generateInviteCode() => generateInviteCode();
}