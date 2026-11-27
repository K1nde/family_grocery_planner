import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../../models/shopping_item.dart';
import '../../stores/services/stores_service.dart';

class ItemsRepository {
  ItemsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const int _batchChunkSize = 400;

  final FirebaseFirestore _firestore;
  final StreamController<({bool hasPendingWrites, bool isFromCache})>
      _syncMetaController = StreamController.broadcast();
  ({bool hasPendingWrites, bool isFromCache}) _lastSyncMeta =
      (hasPendingWrites: false, isFromCache: false);

  ({bool hasPendingWrites, bool isFromCache}) get currentSyncMeta =>
      _lastSyncMeta;

  Stream<({bool hasPendingWrites, bool isFromCache})> get syncMetaStream =>
      _syncMetaController.stream;

  void _emitMeta(SnapshotMetadata metadata) {
    final next = (
      hasPendingWrites: metadata.hasPendingWrites,
      isFromCache: metadata.isFromCache,
    );
    if (next != _lastSyncMeta) {
      _lastSyncMeta = next;
      if (!_syncMetaController.isClosed) {
        _syncMetaController.add(next);
      }
    }
  }

  void dispose() {
    unawaited(_syncMetaController.close());
  }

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

  /// Пакетное добавление товаров (с автоматическим разбиением по 400 записей).
  Future<void> addItemsBatch(List<ShoppingItem> items) async {
    if (items.isEmpty) return;
    for (var i = 0; i < items.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < items.length)
          ? i + _batchChunkSize
          : items.length;
      final chunk = items.sublist(i, end);
      final batch = _firestore.batch();
      for (final item in chunk) {
        final familyId = _resolveFamilyId(item);
        final col = _itemsCol(familyId);
        final docRef = item.id.isNotEmpty ? col.doc(item.id) : col.doc();
        final ts = Timestamp.fromDate(item.updatedAt);
        final data = _toData(item, isNew: false)
          ..['id'] = docRef.id
          ..['createdAt'] = ts
          ..['updatedAt'] = ts;
        batch.set(docRef, data);
      }
      await batch.commit();
    }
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

  Stream<List<ShoppingItem>> streamItemsByFamilyId(
    String familyId, {
    int limit = 200,
  }) {
    if (familyId.isEmpty) return Stream.value([]);
    return _itemsCol(familyId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          _emitMeta(snapshot.metadata);
          return snapshot.docs.map(_fromDoc).toList(growable: false);
        })
        .distinct(listEquals)
        .handleError((_) => <ShoppingItem>[]);
  }

  /// Стрим товаров конкретного списка семьи
  Stream<List<ShoppingItem>> streamItemsByList({
    required String familyId,
    required String listId,
    int limit = 500,
  }) {
    if (familyId.isEmpty || listId.isEmpty) return Stream.value([]);
    return _itemsCol(familyId)
        .where('listId', isEqualTo: listId)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          _emitMeta(snapshot.metadata);
          final items = snapshot.docs.map(_fromDoc).toList();
          items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return items;
        })
        .distinct(listEquals);
  }

  /// Удаление всех товаров списка
  Future<void> deleteItemsByListId({
    required String familyId,
    required String listId,
  }) async {
    try {
      final query = await _itemsCol(familyId)
          .where('listId', isEqualTo: listId)
          .get();
      final docs = query.docs;
      for (var i = 0; i < docs.length; i += _batchChunkSize) {
        final end = (i + _batchChunkSize < docs.length)
            ? i + _batchChunkSize
            : docs.length;
        final batch = _firestore.batch();
        for (final doc in docs.sublist(i, end)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  /// Обновляет название и цвет тега у всех товаров семьи с указанным [tagId].
  Future<void> updateItemsTag({
    required String familyId,
    required String tagId,
    required String newName,
    required int newColor,
  }) async {
    if (familyId.isEmpty || tagId.isEmpty) return;
    final snapshot = await _itemsCol(familyId)
        .where('tagId', isEqualTo: tagId)
        .get();
    if (snapshot.docs.isEmpty) return;

    final docs = snapshot.docs;
    for (var i = 0; i < docs.length; i += 400) {
      final end = (i + 400 < docs.length) ? i + 400 : docs.length;
      final batch = _firestore.batch();
      for (final doc in docs.sublist(i, end)) {
        batch.update(doc.reference, {
          'tagName': newName,
          'tagColor': newColor,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  /// Переименовывает магазин у всех товаров семьи, где магазин совпадает с [oldName] или его алиасами.
  Future<void> renameItemsStore({
    required String familyId,
    required String oldName,
    required String newName,
    Set<String> aliases = const {},
    bool healOrphanedCustomStores = false,
  }) async {
    if (familyId.isEmpty) return;
    final cleanOld = StoresService.extractStoreName(oldName).trim().toLowerCase();
    final cleanNew = StoresService.extractStoreName(newName).trim();
    if (cleanNew.isEmpty) return;
    final cleanNewLower = cleanNew.toLowerCase();
    final normalizedAliases = aliases
        .map((a) => a.trim().toLowerCase())
        .where((a) => a.isNotEmpty && a != cleanNewLower)
        .toSet();
    if ((cleanOld.isEmpty || cleanOld == cleanNewLower) &&
        normalizedAliases.isEmpty &&
        !healOrphanedCustomStores) {
      return;
    }

    final snapshot = await _itemsCol(familyId).get();
    if (snapshot.docs.isEmpty) return;

    final matchingDocs = snapshot.docs.where((doc) {
      final rawStoreKey = (doc.data()['storeKey'] ?? '').toString();
      final extracted =
          StoresService.extractStoreName(rawStoreKey).trim().toLowerCase();
      if (extracted.isEmpty || extracted == cleanNewLower) return false;
      if (extracted == cleanOld || normalizedAliases.contains(extracted)) {
        return true;
      }
      if (healOrphanedCustomStores &&
          extracted != 'walmart' &&
          extracted != 'kroger' &&
          extracted != 'other' &&
          extracted != 'without_store' &&
          extracted != 'другой') {
        return true;
      }
      return false;
    }).toList();

    for (var i = 0; i < matchingDocs.length; i += 400) {
      final end = (i + 400 < matchingDocs.length) ? i + 400 : matchingDocs.length;
      final batch = _firestore.batch();
      for (final doc in matchingDocs.sublist(i, end)) {
        batch.update(doc.reference, {
          'storeKey': cleanNew,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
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

  Stream<List<Map<String, dynamic>>> streamTransactions(
    String familyId, {
    int limit = 100,
  }) {
    if (familyId.isEmpty) return Stream.value([]);
    return _transactionsCol(familyId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  ShoppingItem _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data() ?? {});
    // Убеждаемся, что id всегда заполнен из документа Firestore.
    if ((data['id'] as String?)?.isEmpty ?? true) {
      data['id'] = doc.id;
    }
    return ShoppingItem.fromMap(data);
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
      'tagId': item.tagId,
      'tagName': item.tagName,
      'tagColor': item.tagColor,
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

}