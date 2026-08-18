import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/family.dart';
import '../domain/family_exceptions.dart';
import '../../../models/firestore_date.dart';

class FamilyRepository {
  final FirebaseFirestore _firestore;

  FamilyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _families =>
      _firestore.collection('families');

  /// Генерирует уникальный 6-символьный invite code.
  /// Используются только однозначные символы (без 0/O, 1/I/L),
  /// чтобы пользователю было проще вводить код вручную.
  Future<String> _generateUniqueInviteCode() async {
    const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rng = Random();
    while (true) {
      final code =
          List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
      final q = await _families
          .where('inviteCode', isEqualTo: code)
          .limit(1)
          .get();
      if (q.docs.isEmpty) return code;
    }
  }

  /// Создаёт новую семью.
  /// [ownerId] автоматически добавляется в memberIds.
  /// В MVP primaryListId == familyId (один список на семью).
  Future<Family> createFamily(String name, String ownerId) async {
    try {
      final inviteCode = await _generateUniqueInviteCode();
      final docRef = _families.doc();
      final now = DateTime.now();
      final family = Family(
        id: docRef.id,
        name: name.trim().isEmpty ? 'My Family' : name.trim(),
        ownerId: ownerId,
        memberIds: [ownerId],
        inviteCode: inviteCode,
        primaryListId: docRef.id,
        createdAt: now,
        updatedAt: now,
      );
      await docRef.set(family.toMap());
      return family;
    } catch (e) {
      throw FamilyRepositoryException('Failed to create family', e);
    }
  }

  /// Ищет семью по 6-символьному invite code.
  Future<Family> getFamilyByInviteCode(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.length != 6) throw const InvalidInviteCodeException();
    try {
      final q = await _families
          .where('inviteCode', isEqualTo: normalized)
          .limit(1)
          .get();
      if (q.docs.isEmpty) {
        throw const FamilyNotFoundException(
          'Family with this invite code not found',
        );
      }
      return Family.fromMap(q.docs.first.data());
    } on FamilyNotFoundException {
      rethrow;
    } on InvalidInviteCodeException {
      rethrow;
    } catch (e) {
      throw FamilyRepositoryException(
        'Failed to fetch family by invite code',
        e,
      );
    }
  }

  /// Присоединяет пользователя к семье по invite code.
  /// Добавляет uid в memberIds только если его там ещё нет.
  Future<void> joinFamilyByInviteCode(String code, String uid) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.length != 6) throw const InvalidInviteCodeException();
    try {
      final q = await _families
          .where('inviteCode', isEqualTo: normalized)
          .limit(1)
          .get();
      if (q.docs.isEmpty) {
        throw const FamilyNotFoundException(
          'Family with this invite code not found',
        );
      }
      final doc = q.docs.first;
      final family = Family.fromMap(doc.data());
      if (family.isMember(uid)) throw const AlreadyMemberException();

      // Атомарно добавляем uid в массив + обновляем updatedAt
      await doc.reference.update({
        'memberIds': FieldValue.arrayUnion([uid]),
        'updatedAt': toFirestoreDate(DateTime.now()),
      });
    } on FamilyNotFoundException {
      rethrow;
    } on InvalidInviteCodeException {
      rethrow;
    } on AlreadyMemberException {
      rethrow;
    } catch (e) {
      throw FamilyRepositoryException('Failed to join family', e);
    }
  }

  /// Получает семью по её document ID.
  Future<Family> getFamilyById(String familyId) async {
    try {
      final doc = await _families.doc(familyId).get();
      if (!doc.exists) throw const FamilyNotFoundException();
      return Family.fromMap(doc.data()!);
    } on FamilyNotFoundException {
      rethrow;
    } catch (e) {
      throw FamilyRepositoryException('Failed to fetch family by id', e);
    }
  }

  /// Стримит семью для real-time обновлений.
  Stream<Family> streamFamily(String familyId) {
    return _families.doc(familyId).snapshots().map((snapshot) {
      if (!snapshot.exists) throw const FamilyNotFoundException();
      return Family.fromMap(snapshot.data()!);
    });
  }

  /// Привязывает пользователя к семье (обновляет familyId в документе users).
Future<void> linkUserToFamily(String userId, String familyId) async {
  try {
    // Используем set + merge вместо update:
    // - update требует, чтобы документ уже существовал
    // - set + merge работает и при создании, и при обновлении
    await _firestore.collection('users').doc(userId).set({
      'familyId': familyId,
      'updatedAt': toFirestoreDate(DateTime.now()),
    }, SetOptions(merge: true));
  } catch (e) {
    throw FamilyRepositoryException('Failed to link user to family', e);
  }
}
}