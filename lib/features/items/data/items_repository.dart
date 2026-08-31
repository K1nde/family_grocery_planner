import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/shopping_item.dart';

class ItemsRepository {
  ItemsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Ссылка на подколлекцию товаров семьи: /families/{familyId}/items
  CollectionReference<Map<String, dynamic>> _itemsCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('items');

  /// Ссылка на подколлекцию транзакций семьи: /families/{familyId}/transactions
  CollectionReference<Map<String, dynamic>> _transactionsCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('transactions');

  String _resolveFamilyId(ShoppingItem item) {
    if (item.familyId.isNotEmpty) return item.familyId;
    if (item.listId.isNotEmpty) return item.listId;
    throw ArgumentError('familyId or listId must not be empty');
  }

  Future<String> addItem(ShoppingItem item) async {
    final familyId = _resolveFamilyId(item);
    final col = _itemsCol(familyId);

    final now = FieldValue.serverTimestamp();
    final data = _toData(item, isNew: true)
      ..['createdAt'] = now
      ..['updatedAt'] = now;

    final docRef = item.id.isNotEmpty ? col.doc(item.id) : col.doc();
    final docId = docRef.id;
    final dataWithId = {...data, 'id': docId};

    await docRef.set(dataWithId);
    return docId;
  }

  Future<void> updateItem(ShoppingItem item) async {
    final familyId = _resolveFamilyId(item);
    final data = _toData(item, isNew: false)
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _itemsCol(familyId).doc(item.id).update(data);
  }

  Future<void> deleteItem(String itemId, {String? familyId}) async {
    final fId = (familyId != null && familyId.isNotEmpty) ? familyId : null;
    if (fId != null) {
      await _itemsCol(fId).doc(itemId).delete();
      return;
    }

    // Fallback search if familyId was not explicitly passed
    try {
      final query = await _firestore
          .collectionGroup('items')
          .where('id', isEqualTo: itemId)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        await query.docs.first.reference.delete();
      }
    } catch (_) {}
  }

  Future<void> deleteItemFromFamily({
    required String familyId,
    required String itemId,
  }) async {
    await _itemsCol(familyId).doc(itemId).delete();
  }

  Future<void> toggleDone(ShoppingItem item) async {
    final familyId = _resolveFamilyId(item);
    await _itemsCol(familyId).doc(item.id).update({
      'isDone': !item.isDone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ShoppingItem>> streamItemsByFamilyId(String familyId) {
    if (familyId.isEmpty) return Stream.value([]);
    return _itemsCol(familyId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_fromDoc).toList(growable: false))
        .handleError((_) => <ShoppingItem>[]);
  }

  /// Стрим товаров активного списка/семьи
  Stream<List<ShoppingItem>> streamItemsByListId(String listId) =>
      streamItemsByFamilyId(listId);

  // ───────────────────────────────────────────────────────────────────────────
  // ТРАНЗАКЦИИ / ИСТОРИЯ ПОКУПОК
  // ───────────────────────────────────────────────────────────────────────────

  Future<String> addTransaction({
    required String familyId,
    required Map<String, dynamic> transactionData,
  }) async {
    final col = _transactionsCol(familyId);
    final docRef = col.doc();
    await docRef.set({
      ...transactionData,
      'id': docRef.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Stream<List<Map<String, dynamic>>> streamTransactions(String familyId) {
    if (familyId.isEmpty) return Stream.value([]);
    return _transactionsCol(familyId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  ShoppingItem _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return ShoppingItem(
      id: data['id'] as String? ?? doc.id,
      listId: data['listId'] as String? ?? '',
      familyId: data['familyId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      brand: data['brand'] as String?,
      size: data['size'] as String?,
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      storeKey: data['storeKey'] as String? ?? 'walmart',
      estimatedPrice: (data['estimatedPrice'] as num?)?.toDouble(),
      currency: data['currency'] as String? ?? 'USD',
      note: data['note'] as String?,
      isDone: data['isDone'] as bool? ?? false,
      addedBy: data['addedBy'] as String? ?? '',
      authorAvatarIndex: (data['authorAvatarIndex'] as num?)?.toInt(),
      imageUrl: data['imageUrl'] as String?,
      updatedAt: _toDateTime(data['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> _toData(ShoppingItem item, {required bool isNew}) {
    return {
      'listId': item.listId,
      'familyId': item.familyId,
      'name': item.name,
      'brand': item.brand,
      'size': item.size,
      'quantity': item.quantity,
      'storeKey': item.storeKey,
      'estimatedPrice': item.estimatedPrice,
      'currency': item.currency,
      'note': item.note,
      'isDone': item.isDone,
      'addedBy': item.addedBy,
      'authorAvatarIndex': item.authorAvatarIndex,
      'imageUrl': item.imageUrl,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  DateTime? _toDateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}