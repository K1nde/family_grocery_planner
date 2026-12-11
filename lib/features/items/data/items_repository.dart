import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../../core/logging/app_logger.dart';
import '../../../core/network/firestore_sync_meta_tracker.dart';
import '../../../core/utils/stream_extensions.dart';
import '../../../models/shopping_item.dart';
import '../../stores/services/stores_service.dart';
import '../services/item_image_storage_service.dart';

class ItemsRepository {
  ItemsRepository({
    FirebaseFirestore? firestore,
    ItemImageStorageService? imageStorageService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _imageStorageService =
            imageStorageService ?? ItemImageStorageService();

  static const int _batchChunkSize = 400;
  static const int _storageDeleteChunkSize = 10;
  static const int defaultFamilyItemsLimit = 500;
  static const int defaultSuggestionsItemsLimit = 300;
  static const int defaultListItemsLimit = 500;
  static const int defaultAllTimeTransactionsLimit = 500;
  static const int defaultPeriodTransactionsLimit = 500;
  static const int defaultRenameScanPageSize = 400;

  final FirebaseFirestore _firestore;
  final ItemImageStorageService _imageStorageService;
  final FirestoreSyncMetaTracker _syncMetaTracker = FirestoreSyncMetaTracker();

  ({bool hasPendingWrites, bool isFromCache}) get currentSyncMeta =>
      _syncMetaTracker.current;

  Stream<({bool hasPendingWrites, bool isFromCache})> get syncMetaStream =>
      _syncMetaTracker.stream;

  int get pendingWriteEpoch => _syncMetaTracker.pendingWriteEpoch;

  void clearPendingWritesSyncMeta() => _syncMetaTracker.clearPendingWrites();

  void dispose() {
    _syncMetaTracker.dispose();
  }

  /// Ссылка на подколлекцию товаров семьи: /families/{familyId}/items
  CollectionReference<Map<String, dynamic>> _itemsCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('items');

  /// Ссылка на подколлекцию транзакций семьи: /families/{familyId}/transactions
  CollectionReference<Map<String, dynamic>> _transactionsCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('transactions');

  DocumentReference<Map<String, dynamic>> _listDoc(
    String familyId,
    String listId,
  ) =>
      _firestore
          .collection('families')
          .doc(familyId)
          .collection('lists')
          .doc(listId);

  /// Формирует снимок покупки для леджера `families/{familyId}/transactions`.
  static Map<String, dynamic> buildTransactionSnapshot(
    ShoppingItem item, {
    required String transactionId,
    required String familyId,
  }) {
    final now = FieldValue.serverTimestamp();
    return {
      'id': transactionId,
      'itemId': item.id.isNotEmpty ? item.id : transactionId,
      'familyId': familyId,
      'listId': item.listId,
      'name': item.name,
      'brand': item.brand,
      'size': item.size,
      'quantity': item.quantity,
      'storeKey': item.storeKey,
      'estimatedPrice': item.estimatedPrice,
      'currency': item.currency,
      'addedBy': item.addedBy,
      'authorAvatarIndex': item.authorAvatarIndex,
      'tagId': item.tagId,
      'tagName': item.tagName,
      'tagColor': item.tagColor,
      'purchasedAt': now,
      'createdAt': now,
      'updatedAt': now,
    };
  }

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
  /// Возвращает список ID созданных/обновлённых документов.
  Future<List<String>> addItemsBatch(
    List<ShoppingItem> items, {
    bool recordTransactionsForDone = false,
  }) async {
    if (items.isEmpty) return const <String>[];
    final createdIds = <String>[];
    for (var i = 0; i < items.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < items.length)
          ? i + _batchChunkSize
          : items.length;
      final chunk = items.sublist(i, end);
      final batch = _firestore.batch();
      final now = FieldValue.serverTimestamp();
      for (final item in chunk) {
        final familyId = _resolveFamilyId(item);
        final col = _itemsCol(familyId);
        final docRef = item.id.isNotEmpty ? col.doc(item.id) : col.doc();
        createdIds.add(docRef.id);
        final data = _toData(item, isNew: true)
          ..['id'] = docRef.id
          ..['createdAt'] = now
          ..['updatedAt'] = now;
        batch.set(docRef, data);
        if (recordTransactionsForDone && item.isDone) {
          batch.set(
            _transactionsCol(familyId).doc(docRef.id),
            buildTransactionSnapshot(
              item.copyWith(id: docRef.id),
              transactionId: docRef.id,
              familyId: familyId,
            ),
          );
        }
      }
      await batch.commit();
    }

    // Оптимистично обновляем денормализованные счётчики затронутых списков.
    final deltas = <({String familyId, String listId}),
        ({int total, int purchased, double cost, Set<int> avatars})>{};
    for (final item in items) {
      if (item.listId.isEmpty) continue;
      final familyId = _resolveFamilyId(item);
      final key = (familyId: familyId, listId: item.listId);
      final prev = deltas[key] ??
          (total: 0, purchased: 0, cost: 0.0, avatars: <int>{});
      final avatars = <int>{...prev.avatars};
      if (item.authorAvatarIndex != null) {
        avatars.add(item.authorAvatarIndex!);
      }
      deltas[key] = (
        total: prev.total + 1,
        purchased: prev.purchased + (item.isDone ? 1 : 0),
        cost: prev.cost + item.estimatedTotal,
        avatars: avatars,
      );
    }

    for (final entry in deltas.entries) {
      try {
        await _listDoc(entry.key.familyId, entry.key.listId).update({
          'totalItems': FieldValue.increment(entry.value.total),
          'purchasedItems': FieldValue.increment(entry.value.purchased),
          'totalCost': FieldValue.increment(entry.value.cost),
          if (entry.value.avatars.isNotEmpty)
            'authorAvatarIndices':
                FieldValue.arrayUnion(entry.value.avatars.toList()),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Игнорируем сбой обновления сводки (сверка выполнится при открытии списка)
      }
    }
    return createdIds;
  }

  Future<void> updateItem(ShoppingItem item) async {
    final familyId = _resolveFamilyId(item);
    final data = _toData(item, isNew: false)
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _itemsCol(familyId).doc(item.id).update(data);

    if (item.isDone) {
      try {
        await _transactionsCol(familyId).doc(item.id).update({
          'name': item.name,
          'brand': item.brand,
          'size': item.size,
          'quantity': item.quantity,
          'storeKey': item.storeKey,
          'estimatedPrice': item.estimatedPrice,
          'currency': item.currency,
          'tagId': item.tagId,
          'tagName': item.tagName,
          'tagColor': item.tagColor,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Если транзакция ещё не существовала (устаревший товар), обновление товара не блокируем
      }
    }
  }

  Future<void> _cleanupThumbnails(
    Iterable<String?> imageUrls, {
    String? expectedFamilyId,
  }) async {
    if (!_imageStorageService.isAvailable) return;
    final uniqueUrls = imageUrls
        .whereType<String>()
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (uniqueUrls.isEmpty) return;

    for (var i = 0; i < uniqueUrls.length; i += _storageDeleteChunkSize) {
      final end = (i + _storageDeleteChunkSize < uniqueUrls.length)
          ? i + _storageDeleteChunkSize
          : uniqueUrls.length;
      await Future.wait(
        uniqueUrls.sublist(i, end).map(
              (url) => _imageStorageService.deleteItemThumbnailByUrl(
                url,
                expectedFamilyId: expectedFamilyId,
              ),
            ),
      );
    }
  }

  Future<void> deleteItem(
    String itemId, {
    String? familyId,
    String? imageUrl,
  }) async {
    final fId = (familyId != null && familyId.isNotEmpty) ? familyId : null;
    if (fId == null) {
      AppLogger.warning(
        'deleteItem skipped: missing familyId for item $itemId',
        tag: 'ItemsRepo',
      );
      return;
    }

    final docRef = _itemsCol(fId).doc(itemId);
    var resolvedImageUrl = imageUrl?.trim();
    if ((resolvedImageUrl == null || resolvedImageUrl.isEmpty) &&
        _imageStorageService.isAvailable) {
      try {
        final snap = await docRef.get();
        resolvedImageUrl = snap.data()?['imageUrl'] as String?;
      } catch (_) {}
    }
    await docRef.delete();
    if (resolvedImageUrl != null && resolvedImageUrl.isNotEmpty) {
      await _cleanupThumbnails([resolvedImageUrl], expectedFamilyId: fId);
    }
  }

  Future<void> deleteItemFromFamily({
    required String familyId,
    required String itemId,
    String? imageUrl,
  }) async {
    await deleteItem(itemId, familyId: familyId, imageUrl: imageUrl);
  }

  /// Пакетное удаление списка товаров (по 400 записей) с очисткой привязанных миниатюр Storage.
  Future<void> deleteItemsBatch({
    required String familyId,
    required List<ShoppingItem> items,
  }) async {
    if (familyId.isEmpty || items.isEmpty) return;

    final imageUrls = <String>[];
    for (var i = 0; i < items.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < items.length)
          ? i + _batchChunkSize
          : items.length;
      final chunk = items.sublist(i, end);
      final batch = _firestore.batch();
      for (final item in chunk) {
        if (item.id.isEmpty) continue;
        batch.delete(_itemsCol(familyId).doc(item.id));
        final url = item.imageUrl?.trim();
        if (url != null && url.isNotEmpty) {
          imageUrls.add(url);
        }
      }
      await batch.commit();
    }

    if (imageUrls.isNotEmpty) {
      await _cleanupThumbnails(imageUrls, expectedFamilyId: familyId);
    }
  }

  Future<void> toggleDone(ShoppingItem item) async {
    final familyId = _resolveFamilyId(item);
    final newDone = !item.isDone;
    final batch = _firestore.batch();

    batch.update(_itemsCol(familyId).doc(item.id), {
      'isDone': newDone,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final txRef = _transactionsCol(familyId).doc(item.id);
    if (newDone) {
      batch.set(
        txRef,
        buildTransactionSnapshot(
          item,
          transactionId: item.id,
          familyId: familyId,
        ),
      );
    } else {
      batch.delete(txRef);
    }

    await batch.commit();
  }

  /// Одноразовое чтение всех товаров конкретного списка (например, для снимка Undo).
  Future<List<ShoppingItem>> getItemsByListOnce({
    required String familyId,
    required String listId,
  }) async {
    if (familyId.isEmpty || listId.isEmpty) return const <ShoppingItem>[];
    final snap = await _itemsCol(familyId)
        .where('listId', isEqualTo: listId)
        .get();
    return snap.docs.map(_fromDoc).toList(growable: false);
  }

  Stream<List<ShoppingItem>> streamItemsByFamilyId(
    String familyId, {
    int? limit,
  }) {
    if (familyId.isEmpty) return Stream.value([]);
    Query<Map<String, dynamic>> query =
        _itemsCol(familyId).orderBy('createdAt', descending: true);
    if (limit != null) {
      query = query.limit(limit);
    }
    return _syncMetaTracker
        .track(query.snapshots(includeMetadataChanges: true))
        .map((snapshot) {
          return snapshot.docs.map(_fromDoc).toList(growable: false);
        })
        .distinct(listEquals)
        .onErrorReturnValue(
          const <ShoppingItem>[],
          logTag: 'ItemsRepo',
          logMessage: 'streamItemsByFamilyId failed',
        );
  }

  /// Стрим активных (некупленных) товаров семьи с лимитом для расчёта запланированных трат.
  Stream<List<ShoppingItem>> streamPendingItemsByFamilyId(
    String familyId, {
    int limit = defaultFamilyItemsLimit,
  }) {
    if (familyId.isEmpty) return Stream.value(const <ShoppingItem>[]);
    return _syncMetaTracker
        .track(
          _itemsCol(familyId)
              .where('isDone', isEqualTo: false)
              .limit(limit)
              .snapshots(includeMetadataChanges: true),
        )
        .map((snapshot) {
          final items = snapshot.docs.map(_fromDoc).toList(growable: false)
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return items;
        })
        .distinct(listEquals)
        .onErrorReturnValue(
          const <ShoppingItem>[],
          logTag: 'ItemsRepo',
          logMessage: 'streamPendingItemsByFamilyId failed',
        );
  }

  /// Стрим товаров конкретного списка семьи
  Stream<List<ShoppingItem>> streamItemsByList({
    required String familyId,
    required String listId,
    int? limit,
  }) {
    if (familyId.isEmpty || listId.isEmpty) return Stream.value([]);
    Query<Map<String, dynamic>> query =
        _itemsCol(familyId).where('listId', isEqualTo: listId);
    if (limit != null) {
      query = query.limit(limit);
    }
    return _syncMetaTracker
        .track(query.snapshots(includeMetadataChanges: true))
        .map((snapshot) {
          final items = snapshot.docs.map(_fromDoc).toList();
          items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return items;
        })
        .distinct(listEquals);
  }

  /// Удаление всех товаров списка и очистка их миниатюр в Storage
  Future<void> deleteItemsByListId({
    required String familyId,
    required String listId,
  }) async {
    try {
      final query = await _itemsCol(familyId)
          .where('listId', isEqualTo: listId)
          .get();
      final docs = query.docs;
      final imageUrls = docs
          .map((doc) => doc.data()['imageUrl'] as String?)
          .where((url) => url != null && url.trim().isNotEmpty)
          .toList(growable: false);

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

      if (imageUrls.isNotEmpty) {
        await _cleanupThumbnails(imageUrls, expectedFamilyId: familyId);
      }
    } catch (e, stackTrace) {
      AppLogger.warning(
        'deleteItemsByListId failed',
        tag: 'ItemsRepo',
        error: e,
        stackTrace: stackTrace,
      );
    }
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
    for (var i = 0; i < docs.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < docs.length)
          ? i + _batchChunkSize
          : docs.length;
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
    int pageSize = defaultRenameScanPageSize,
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
        normalizedAliases.isEmpty) {
      return;
    }

    final effectivePageSize = pageSize < 1 ? defaultRenameScanPageSize : pageSize;
    DocumentSnapshot<Map<String, dynamic>>? lastDoc;

    while (true) {
      Query<Map<String, dynamic>> query =
          _itemsCol(familyId).orderBy(FieldPath.documentId);
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      query = query.limit(effectivePageSize);

      final page = await query.get();
      if (page.docs.isEmpty) break;
      if (lastDoc != null && page.docs.last.id == lastDoc.id) break;

      final matchingDocs = page.docs.where((doc) {
        final rawStoreKey = (doc.data()['storeKey'] ?? '').toString();
        final extracted =
            StoresService.extractStoreName(rawStoreKey).trim().toLowerCase();
        if (extracted.isEmpty || extracted == cleanNewLower) return false;
        return extracted == cleanOld || normalizedAliases.contains(extracted);
      }).toList(growable: false);

      for (var i = 0; i < matchingDocs.length; i += _batchChunkSize) {
        final end = (i + _batchChunkSize < matchingDocs.length)
            ? i + _batchChunkSize
            : matchingDocs.length;
        final batch = _firestore.batch();
        for (final doc in matchingDocs.sublist(i, end)) {
          batch.update(doc.reference, {
            'storeKey': cleanNew,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }

      if (page.docs.length < effectivePageSize) break;
      lastDoc = page.docs.last;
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

  Query<Map<String, dynamic>> _buildTransactionsQuery(
    String familyId, {
    DateTime? startAt,
    DateTime? endBefore,
    int? limit,
  }) {
    Query<Map<String, dynamic>> query = _transactionsCol(familyId);
    if (startAt != null) {
      query = query.where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(startAt),
      );
    }
    if (endBefore != null) {
      query = query.where(
        'createdAt',
        isLessThan: Timestamp.fromDate(endBefore),
      );
    }
    query = query.orderBy('createdAt', descending: true);
    if (limit != null) {
      query = query.limit(limit);
    }
    return query;
  }

  Stream<List<Map<String, dynamic>>> streamTransactions(
    String familyId, {
    DateTime? startAt,
    DateTime? endBefore,
    int? limit,
  }) {
    if (familyId.isEmpty) return Stream.value([]);
    return _buildTransactionsQuery(
      familyId,
      startAt: startAt,
      endBefore: endBefore,
      limit: limit,
    ).snapshots().map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  /// Стрим снимков покупок в виде [ShoppingItem] для аналитики и статистики.
  Stream<List<ShoppingItem>> streamTransactionItems(
    String familyId, {
    DateTime? startAt,
    DateTime? endBefore,
    int? limit,
  }) {
    if (familyId.isEmpty) return Stream.value(const <ShoppingItem>[]);
    return _buildTransactionsQuery(
      familyId,
      startAt: startAt,
      endBefore: endBefore,
      limit: limit,
    )
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(_transactionDocToItem)
              .toList(growable: false),
        )
        .distinct(listEquals)
        .onErrorReturnValue(
          const <ShoppingItem>[],
          logTag: 'ItemsRepo',
          logMessage: 'streamTransactionItems failed',
        );
  }

  ShoppingItem _transactionDocToItem(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = Map<String, dynamic>.from(doc.data() ?? {});
    final rawItemId = (data['itemId'] as String?)?.trim();
    data['id'] = (rawItemId != null && rawItemId.isNotEmpty)
        ? rawItemId
        : doc.id;
    data['isDone'] = true;
    data['updatedAt'] =
        data['purchasedAt'] ?? data['createdAt'] ?? data['updatedAt'];
    return ShoppingItem.fromMap(data);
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