import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/stream_extensions.dart';
import '../../../models/family_event.dart';
import '../../../models/shopping_item.dart';
import '../../auth/providers/auth_providers.dart';

final familyActivityRepositoryProvider = Provider<FamilyActivityRepository>((ref) {
  return FamilyActivityRepository(firestore: ref.watch(firestoreProvider));
});

final familyActivitiesStreamProvider =
    StreamProvider.autoDispose.family<List<FamilyEvent>, String>((ref, familyId) {
  final repo = ref.watch(familyActivityRepositoryProvider);
  return repo.streamRecentActivities(familyId);
});

class FamilyActivityRepository {
  FamilyActivityRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _activitiesCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('activities');

  Future<void> logEvent(FamilyEvent event) async {
    if (event.familyId.isEmpty) return;
    try {
      final col = _activitiesCol(event.familyId);
      final docRef = event.id.isNotEmpty ? col.doc(event.id) : col.doc();
      final now = FieldValue.serverTimestamp();

      final data = event.toMap()
        ..['id'] = docRef.id
        ..['createdAt'] = now;

      await docRef.set(data);
    } catch (_) {
      // Игнорируем ошибки логирования в оффлайн-режиме
    }
  }

  Future<void> logItemAdded({
    required String familyId,
    required ShoppingItem item,
    required String authorId,
    required String authorName,
    required int authorAvatarIndex,
  }) async {
    final event = FamilyEvent(
      id: '',
      familyId: familyId,
      authorId: authorId,
      authorName: authorName,
      authorAvatarIndex: authorAvatarIndex,
      type: FamilyEventType.itemAdded,
      listId: item.listId,
      itemId: item.id,
      itemTitle: item.name,
      details: '${item.quantity}',
      createdAt: DateTime.now(),
    );
    await logEvent(event);
  }

  Future<void> logItemDeleted({
    required String familyId,
    required String itemName,
    String? listId,
    required String authorId,
    required String authorName,
    required int authorAvatarIndex,
  }) async {
    final event = FamilyEvent(
      id: '',
      familyId: familyId,
      authorId: authorId,
      authorName: authorName,
      authorAvatarIndex: authorAvatarIndex,
      type: FamilyEventType.itemDeleted,
      listId: listId,
      itemTitle: itemName,
      createdAt: DateTime.now(),
    );
    await logEvent(event);
  }

  Future<void> logItemEdited({
    required String familyId,
    required ShoppingItem item,
    required String authorId,
    required String authorName,
    required int authorAvatarIndex,
  }) async {
    final event = FamilyEvent(
      id: '',
      familyId: familyId,
      authorId: authorId,
      authorName: authorName,
      authorAvatarIndex: authorAvatarIndex,
      type: FamilyEventType.itemEdited,
      listId: item.listId,
      itemId: item.id,
      itemTitle: item.name,
      details: '${item.quantity}',
      createdAt: DateTime.now(),
    );
    await logEvent(event);
  }

  Future<void> logItemStatusChanged({
    required String familyId,
    required ShoppingItem item,
    required bool isDone,
    required String authorId,
    required String authorName,
    required int authorAvatarIndex,
  }) async {
    final event = FamilyEvent(
      id: '',
      familyId: familyId,
      authorId: authorId,
      authorName: authorName,
      authorAvatarIndex: authorAvatarIndex,
      type: FamilyEventType.itemStatusChanged,
      listId: item.listId,
      itemId: item.id,
      itemTitle: item.name,
      details: isDone ? 'purchased' : 'restored',
      createdAt: DateTime.now(),
    );
    await logEvent(event);
  }

  Future<void> logUserJoined({
    required String familyId,
    required String memberId,
    required String memberName,
    required int memberAvatarIndex,
  }) async {
    final event = FamilyEvent(
      id: '',
      familyId: familyId,
      authorId: memberId,
      authorName: memberName,
      authorAvatarIndex: memberAvatarIndex,
      type: FamilyEventType.userJoined,
      details: 'joined',
      createdAt: DateTime.now(),
    );
    await logEvent(event);
  }

  Stream<List<FamilyEvent>> streamRecentActivities(
    String familyId, {
    int limit = 30,
  }) {
    if (familyId.isEmpty) return Stream.value([]);

    return _activitiesCol(familyId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => FamilyEvent.fromMap(doc.id, doc.data()))
          .toList(growable: false);
    }).onErrorReturnValue(
      const <FamilyEvent>[],
      logTag: 'FamilyActivity',
      logMessage: 'streamRecentActivities failed',
    );
  }
}
