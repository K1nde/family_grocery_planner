import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../../core/network/firestore_sync_meta_tracker.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import 'items_repository.dart';

/// Репозиторий управления списками покупок внутри семьи.
class ShoppingListsRepository {
  ShoppingListsRepository({
    FirebaseFirestore? firestore,
    ItemsRepository? itemsRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _itemsRepository = itemsRepository ?? ItemsRepository(firestore: firestore);

  static const int _batchChunkSize = 400;
  static const int _maxSummaryAvatars = 50;
  static const int defaultListsLimit = 200;
  static const int defaultArchivedPageSize = 30;

  final FirebaseFirestore _firestore;
  final ItemsRepository _itemsRepository;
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

  CollectionReference<Map<String, dynamic>> _listsCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('lists');

  CollectionReference<Map<String, dynamic>> _transactionsCol(String familyId) =>
      _firestore
          .collection('families')
          .doc(familyId)
          .collection('transactions');

  ({
    int totalItems,
    int purchasedItems,
    double totalCost,
    List<int> authorAvatarIndices,
  }) _computeSummaryFromDocs(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    var totalItems = 0;
    var purchasedItems = 0;
    var totalCost = 0.0;
    final avatars = <int>[];
    final seenAvatars = <int>{};

    for (final doc in docs) {
      final data = doc.data();
      totalItems++;
      if (data['isDone'] == true) {
        purchasedItems++;
      }
      final price = (data['estimatedPrice'] as num?)?.toDouble();
      final qty = (data['quantity'] as num?)?.toInt() ?? 1;
      if (price != null) {
        totalCost += price * qty;
      }
      final avatarIdx = (data['authorAvatarIndex'] as num?)?.toInt();
      if (avatarIdx != null &&
          seenAvatars.add(avatarIdx) &&
          avatars.length < _maxSummaryAvatars) {
        avatars.add(avatarIdx);
      }
    }

    return (
      totalItems: totalItems,
      purchasedItems: purchasedItems,
      totalCost: totalCost,
      authorAvatarIndices: avatars,
    );
  }

  final Set<String> _checkedFamilyIds = <String>{};

  /// Автоматическая миграция: если коллекция списков пуста, но в items есть товары,
  /// они переносятся в автоматически созданный список "old".
  Future<void> _checkAndMigrateOldItems(String familyId) async {
    if (familyId.isEmpty || _checkedFamilyIds.contains(familyId)) return;
    _checkedFamilyIds.add(familyId);

    try {
      final listsSnapshot = await _listsCol(familyId).limit(1).get();
      if (listsSnapshot.docs.isNotEmpty) {
        return;
      }

      final itemsCol = _firestore.collection('families').doc(familyId).collection('items');
      final itemsSnapshot = await itemsCol.get();
      if (itemsSnapshot.docs.isEmpty) {
        return;
      }

      final summary = _computeSummaryFromDocs(itemsSnapshot.docs);
      final now = FieldValue.serverTimestamp();
      final oldListRef = _listsCol(familyId).doc('old');
      await oldListRef.set({
        'id': 'old',
        'familyId': familyId,
        'name': 'old',
        'createdBy': 'system',
        'isArchived': false,
        'totalItems': summary.totalItems,
        'purchasedItems': summary.purchasedItems,
        'totalCost': summary.totalCost,
        'authorAvatarIndices': summary.authorAvatarIndices,
        'createdAt': now,
        'updatedAt': now,
      });

      final docs = itemsSnapshot.docs;
      for (var i = 0; i < docs.length; i += _batchChunkSize) {
        final end = (i + _batchChunkSize < docs.length)
            ? i + _batchChunkSize
            : docs.length;
        final batch = _firestore.batch();
        var hasUpdates = false;
        for (final doc in docs.sublist(i, end)) {
          final currentListId = doc.data()['listId'] as String?;
          if (currentListId != 'old') {
            batch.update(doc.reference, {'listId': 'old'});
            hasUpdates = true;
          }
        }
        if (hasUpdates) {
          await batch.commit();
        }
      }
    } catch (_) {
      // Игнорируем ошибку миграции в оффлайн-режиме
    }
  }

  /// Стрим списков конкретной семьи с ограничением количества читаемых документов.
  Stream<List<ShoppingList>> streamLists(
    String familyId, {
    int? limit = defaultListsLimit,
  }) {
    if (familyId.isEmpty) return Stream.value([]);
    unawaited(_checkAndMigrateOldItems(familyId));

    Query<Map<String, dynamic>> query = _listsCol(familyId);
    if (limit != null) {
      query = query.limit(limit);
    }

    return _syncMetaTracker
        .track(query.snapshots(includeMetadataChanges: true))
        .map((snap) {
          final lists = snap.docs.map(_fromDoc).toList();
          lists.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return lists;
        })
        .distinct(listEquals);
  }

  /// Пагинированный стрим архивных списков семьи (`isArchived == true`).
  Stream<List<ShoppingList>> streamArchivedLists(
    String familyId, {
    int limit = defaultArchivedPageSize,
  }) {
    if (familyId.isEmpty) return Stream.value(const <ShoppingList>[]);
    return _syncMetaTracker
        .track(
          _listsCol(familyId)
              .where('isArchived', isEqualTo: true)
              .limit(limit)
              .snapshots(includeMetadataChanges: true),
        )
        .map((snap) {
          final lists = snap.docs.map(_fromDoc).toList(growable: false)
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return lists;
        })
        .distinct(listEquals);
  }

  /// Создание нового списка покупок
  Future<String> createList({
    required String familyId,
    required String name,
    required String userId,
    String icon = 'cart',
  }) async {
    final col = _listsCol(familyId);
    final docRef = col.doc();
    final now = FieldValue.serverTimestamp();

    await docRef.set({
      'id': docRef.id,
      'familyId': familyId,
      'name': name.trim(),
      'emoji': icon,
      'createdBy': userId,
      'isArchived': false,
      'totalItems': 0,
      'purchasedItems': 0,
      'totalCost': 0.0,
      'authorAvatarIndices': const <int>[],
      'createdAt': now,
      'updatedAt': now,
    });

    return docRef.id;
  }

  /// Создаёт копию существующего списка вместе со всеми его товарами.
  Future<ShoppingList> duplicateList({
    required ShoppingList sourceList,
    required String newName,
    required String userId,
    required String addedBy,
    int authorAvatarIndex = 0,
    bool resetPurchased = true,
  }) async {
    final familyId = sourceList.familyId;
    final trimmedName =
        newName.trim().isNotEmpty ? newName.trim() : sourceList.name;

    final sourceItems = await _itemsRepository.getItemsByListOnce(
      familyId: familyId,
      listId: sourceList.id,
    );

    final col = _listsCol(familyId);
    final newListRef = col.doc();
    final newListId = newListRef.id;
    final now = DateTime.now();
    final serverNow = FieldValue.serverTimestamp();

    var purchasedCount = 0;
    var totalCost = 0.0;
    final clonedItems = <ShoppingItem>[];

    for (final item in sourceItems) {
      final clonedDone = resetPurchased ? false : item.isDone;
      if (clonedDone) purchasedCount++;
      totalCost += item.estimatedTotal;
      clonedItems.add(
        ShoppingItem(
          id: '',
          listId: newListId,
          familyId: familyId,
          name: item.name,
          brand: item.brand,
          size: item.size,
          quantity: item.quantity,
          storeKey: item.storeKey,
          tagId: item.tagId,
          tagName: item.tagName,
          tagColor: item.tagColor,
          estimatedPrice: item.estimatedPrice,
          currency: item.currency,
          note: item.note,
          imageUrl: item.imageUrl,
          isDone: clonedDone,
          addedBy: addedBy,
          authorAvatarIndex: authorAvatarIndex,
          updatedAt: now,
        ),
      );
    }

    await newListRef.set({
      'id': newListId,
      'familyId': familyId,
      'name': trimmedName,
      'emoji': sourceList.emoji,
      'createdBy': userId,
      'isArchived': false,
      'totalItems': clonedItems.length,
      'purchasedItems': purchasedCount,
      'totalCost': totalCost,
      'authorAvatarIndices': <int>[authorAvatarIndex],
      'createdAt': serverNow,
      'updatedAt': serverNow,
    });

    if (clonedItems.isNotEmpty) {
      await _itemsRepository.addItemsBatch(clonedItems);
    }

    return ShoppingList(
      id: newListId,
      familyId: familyId,
      name: trimmedName,
      emoji: sourceList.emoji,
      createdBy: userId,
      isDone: !resetPurchased &&
          clonedItems.isNotEmpty &&
          purchasedCount == clonedItems.length,
      isArchived: false,
      totalItems: clonedItems.length,
      purchasedItems: purchasedCount,
      totalCost: totalCost,
      authorAvatarIndices: <int>[authorAvatarIndex],
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Синхронизирует денормализованные счётчики карточки списка.
  Future<void> syncListSummary({
    required String familyId,
    required String listId,
    required int totalItems,
    required int purchasedItems,
    required double totalCost,
    required List<int> authorAvatarIndices,
  }) async {
    if (familyId.isEmpty || listId.isEmpty) return;
    final cappedAvatars = authorAvatarIndices.length > _maxSummaryAvatars
        ? authorAvatarIndices.sublist(0, _maxSummaryAvatars)
        : authorAvatarIndices;
    await _listsCol(familyId).doc(listId).update({
      'totalItems': totalItems,
      'purchasedItems': purchasedItems,
      'totalCost': totalCost,
      'authorAvatarIndices': cappedAvatars,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Обновление названия и/или иконки списка
  Future<void> updateList({
    required String familyId,
    required String listId,
    required String name,
    String? icon,
  }) async {
    final updateData = <String, dynamic>{
      'name': name.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (icon != null) {
      updateData['emoji'] = icon;
    }
    await _listsCol(familyId).doc(listId).update(updateData);
  }

  /// Пометить список и все его товары как купленные/активные
  Future<void> toggleListDone({
    required String familyId,
    required String listId,
    required bool isDone,
  }) async {
    final itemsQuery = _firestore
        .collection('families')
        .doc(familyId)
        .collection('items')
        .where('listId', isEqualTo: listId);
    final itemsSnap = await itemsQuery.get();
    final docs = itemsSnap.docs;
    final summary = _computeSummaryFromDocs(docs);

    await _listsCol(familyId).doc(listId).update({
      'isDone': isDone,
      'totalItems': summary.totalItems,
      'purchasedItems': isDone ? summary.totalItems : 0,
      'totalCost': summary.totalCost,
      'authorAvatarIndices': summary.authorAvatarIndices,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    try {
      final txCol = _transactionsCol(familyId);
      const halfChunk = _batchChunkSize ~/ 2;
      for (var i = 0; i < docs.length; i += halfChunk) {
        final end = (i + halfChunk < docs.length) ? i + halfChunk : docs.length;
        final batch = _firestore.batch();
        for (final doc in docs.sublist(i, end)) {
          final data = Map<String, dynamic>.from(doc.data());
          if ((data['id'] as String?)?.isEmpty ?? true) {
            data['id'] = doc.id;
          }
          final wasDone = data['isDone'] == true;
          batch.update(doc.reference, {
            'isDone': isDone,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          if (isDone && !wasDone) {
            final item = ShoppingItem.fromMap(data);
            batch.set(
              txCol.doc(doc.id),
              ItemsRepository.buildTransactionSnapshot(
                item,
                transactionId: doc.id,
                familyId: familyId,
              ),
            );
          } else if (!isDone && wasDone) {
            batch.delete(txCol.doc(doc.id));
          }
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  /// Восстанавливает состояние списка и индивидуальные статусы isDone его товаров (для Undo).
  Future<void> restoreListDoneSnapshot({
    required String familyId,
    required String listId,
    required bool previousListDone,
    required Map<String, bool> previousItemDoneStates,
  }) async {
    final itemsCol = _firestore
        .collection('families')
        .doc(familyId)
        .collection('items');
    final listDocsSnap =
        await itemsCol.where('listId', isEqualTo: listId).get();
    final docsById = {
      for (final d in listDocsSnap.docs) d.id: d,
    };

    final survivingEntries = previousItemDoneStates.entries
        .where((entry) => docsById.containsKey(entry.key))
        .toList(growable: false);
    final restoredPurchasedCount = listDocsSnap.docs.where((doc) {
      return previousItemDoneStates[doc.id] ?? (doc.data()['isDone'] == true);
    }).length;

    await _listsCol(familyId).doc(listId).update({
      'isDone': previousListDone,
      'purchasedItems': restoredPurchasedCount,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final txCol = _transactionsCol(familyId);
    const halfChunk = _batchChunkSize ~/ 2;
    for (var i = 0; i < survivingEntries.length; i += halfChunk) {
      final end = (i + halfChunk < survivingEntries.length)
          ? i + halfChunk
          : survivingEntries.length;
      final batch = _firestore.batch();
      for (final entry in survivingEntries.sublist(i, end)) {
        batch.update(itemsCol.doc(entry.key), {
          'isDone': entry.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (entry.value) {
          final existingDoc = docsById[entry.key]!;
          if (existingDoc.data()['isDone'] != true) {
            final data = Map<String, dynamic>.from(existingDoc.data());
            if ((data['id'] as String?)?.isEmpty ?? true) {
              data['id'] = existingDoc.id;
            }
            final item = ShoppingItem.fromMap(data);
            batch.set(
              txCol.doc(entry.key),
              ItemsRepository.buildTransactionSnapshot(
                item,
                transactionId: entry.key,
                familyId: familyId,
              ),
            );
          }
        } else {
          batch.delete(txCol.doc(entry.key));
        }
      }
      await batch.commit();
    }
  }

  /// Поместить список в архив или восстановить из архива
  Future<void> archiveList({
    required String familyId,
    required String listId,
    required bool isArchived,
  }) async {
    await _listsCol(familyId).doc(listId).update({
      'isArchived': isArchived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Массовое архивирование завершённых списков (с разбиением по 400 операций)
  Future<List<String>> archiveAllCompletedLists({
    required String familyId,
    required List<String> listIds,
  }) async {
    if (listIds.isEmpty) return [];
    final listsCol = _listsCol(familyId);
    for (var i = 0; i < listIds.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < listIds.length)
          ? i + _batchChunkSize
          : listIds.length;
      final batch = _firestore.batch();
      for (final id in listIds.sublist(i, end)) {
        batch.update(listsCol.doc(id), {
          'isArchived': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
    return listIds;
  }

  /// Массовое разархивирование списков (с разбиением по 400 операций)
  Future<void> unarchiveLists({
    required String familyId,
    required List<String> listIds,
  }) async {
    if (listIds.isEmpty) return;
    final listsCol = _listsCol(familyId);
    for (var i = 0; i < listIds.length; i += _batchChunkSize) {
      final end = (i + _batchChunkSize < listIds.length)
          ? i + _batchChunkSize
          : listIds.length;
      final batch = _firestore.batch();
      for (final id in listIds.sublist(i, end)) {
        batch.update(listsCol.doc(id), {
          'isArchived': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  /// Удаление списка и всех привязанных к нему товаров
  Future<void> deleteList({
    required String familyId,
    required String listId,
  }) async {
    await _listsCol(familyId).doc(listId).delete();
    await _itemsRepository.deleteItemsByListId(
      familyId: familyId,
      listId: listId,
    );
  }

  ShoppingList _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data() ?? {});
    if ((data['id'] as String?)?.isEmpty ?? true) {
      data['id'] = doc.id;
    }
    return ShoppingList.fromMap(data);
  }
}
