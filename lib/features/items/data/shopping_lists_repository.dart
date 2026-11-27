import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;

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

  final FirebaseFirestore _firestore;
  final ItemsRepository _itemsRepository;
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

  CollectionReference<Map<String, dynamic>> _listsCol(String familyId) =>
      _firestore.collection('families').doc(familyId).collection('lists');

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

      final now = FieldValue.serverTimestamp();
      final oldListRef = _listsCol(familyId).doc('old');
      await oldListRef.set({
        'id': 'old',
        'familyId': familyId,
        'name': 'old',
        'createdBy': 'system',
        'createdAt': now,
        'updatedAt': now,
      });

      final batch = _firestore.batch();
      for (final doc in itemsSnapshot.docs) {
        final currentListId = doc.data()['listId'] as String?;
        if (currentListId != 'old') {
          batch.update(doc.reference, {'listId': 'old'});
        }
      }
      await batch.commit();
    } catch (_) {
      // Игнорируем ошибку миграции в оффлайн-режиме
    }
  }

  /// Стрим всех списков конкретной семьи
  Stream<List<ShoppingList>> streamLists(String familyId) {
    if (familyId.isEmpty) return Stream.value([]);
    unawaited(_checkAndMigrateOldItems(familyId));

    return _listsCol(familyId)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
          _emitMeta(snap.metadata);
          final lists = snap.docs.map(_fromDoc).toList();
          lists.sort((a, b) => a.createdAt.compareTo(b.createdAt));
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
      'createdAt': now,
      'updatedAt': now,
    });

    return docRef.id;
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
    await _listsCol(familyId).doc(listId).update({
      'isDone': isDone,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    try {
      final itemsCol = _firestore
          .collection('families')
          .doc(familyId)
          .collection('items')
          .where('listId', isEqualTo: listId);
      final itemsSnap = await itemsCol.get();
      final docs = itemsSnap.docs;
      for (var i = 0; i < docs.length; i += _batchChunkSize) {
        final end = (i + _batchChunkSize < docs.length)
            ? i + _batchChunkSize
            : docs.length;
        final batch = _firestore.batch();
        for (final doc in docs.sublist(i, end)) {
          batch.update(doc.reference, {
            'isDone': isDone,
            'updatedAt': FieldValue.serverTimestamp(),
          });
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
    final batch = _firestore.batch();
    batch.update(_listsCol(familyId).doc(listId), {
      'isDone': previousListDone,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final itemsCol = _firestore
        .collection('families')
        .doc(familyId)
        .collection('items');
    for (final entry in previousItemDoneStates.entries) {
      batch.update(itemsCol.doc(entry.key), {
        'isDone': entry.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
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

  /// Массовое архивирование завершённых списков
  Future<List<String>> archiveAllCompletedLists({
    required String familyId,
    required List<String> listIds,
  }) async {
    if (listIds.isEmpty) return [];
    final batch = _firestore.batch();
    for (final id in listIds) {
      batch.update(_listsCol(familyId).doc(id), {
        'isArchived': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return listIds;
  }

  /// Массовое разархивирование списков
  Future<void> unarchiveLists({
    required String familyId,
    required List<String> listIds,
  }) async {
    if (listIds.isEmpty) return;
    final batch = _firestore.batch();
    for (final id in listIds) {
      batch.update(_listsCol(familyId).doc(id), {
        'isArchived': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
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
