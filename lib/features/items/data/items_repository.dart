import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/shopping_item.dart';

class ItemsRepository {
  ItemsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'items';

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(_collection);

  Future<String> addItem(ShoppingItem item) async {
    final now = FieldValue.serverTimestamp();
    final data = _toData(item, isNew: true)
      ..['createdAt'] = now
      ..['updatedAt'] = now;

    final docId = item.id.isNotEmpty ? item.id : _col.doc().id;
    final dataWithId = {...data, 'id': docId};

    await _col.doc(docId).set(dataWithId);
    return docId;
  }

  Future<void> updateItem(ShoppingItem item) async {
    final data = _toData(item, isNew: false)
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _col.doc(item.id).update(data);
  }

  Future<void> deleteItem(String itemId) async {
    await _col.doc(itemId).delete();
  }

  Future<void> toggleDone(ShoppingItem item) async {
    await _col.doc(item.id).update({
      'isDone': !item.isDone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ShoppingItem>> streamItemsByListId(String listId) {
    return _col
        .where('listId', isEqualTo: listId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_fromDoc).toList(growable: false));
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
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  DateTime? _toDateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}