part of 'single_shopping_list_screen.dart';

/// Item CRUD, archive restore, quick-add, and undo-delete flows separated from
/// [_SingleShoppingListScreenState] to keep widget build code readable.
extension _SingleShoppingListActions on _SingleShoppingListScreenState {
  Future<void> _commitDeleteItem(String itemId) async {
    _pendingDeleteItemTimers.remove(itemId)?.cancel();
    final commit = _pendingDeleteItemCommits.remove(itemId);
    if (commit == null) return;

    try {
      await commit();
    } catch (_) {
      if (mounted) {
        ref
            .read(shoppingListViewFilterProvider(_listKey).notifier)
            .removePendingDelete(itemId);
        _showListSnackBar(context.l10n.updateStatusFailed, isError: true);
      }
      return;
    }

    if (mounted) {
      ref
          .read(shoppingListViewFilterProvider(_listKey).notifier)
          .removePendingDelete(itemId);
    }
  }

  void _deleteItemWithUndo(ShoppingItem item) {
    final repo = ref.read(itemsRepositoryProvider);
    final activityRepo = ref.read(familyActivityRepositoryProvider);
    final pendingImageQueue = ref.read(pendingItemImageQueueProvider);
    final finalFamilyId = widget.shoppingList.familyId;
    final userProfile = ref.read(authStateProvider).value;
    final listKey = _listKey;

    _pendingDeleteItemTimers.remove(item.id)?.cancel();

    ref
        .read(shoppingListViewFilterProvider(listKey).notifier)
        .addPendingDelete(item.id);

    _pendingDeleteItemCommits[item.id] = () async {
      await repo.deleteItem(
        item.id,
        familyId: finalFamilyId,
        imageUrl: item.imageUrl,
      );
      if (finalFamilyId.isNotEmpty) {
        unawaited(
          pendingImageQueue.removeForItem(
            familyId: finalFamilyId,
            itemId: item.id,
          ),
        );
      }
      if (userProfile != null && finalFamilyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);
        await activityRepo.logItemDeleted(
          familyId: finalFamilyId,
          itemName: item.name,
          listId: item.listId,
          authorId: userProfile.uid,
          authorName: authorName,
          authorAvatarIndex: userProfile.avatarIndex ?? 0,
        );
      }
    };

    _pendingDeleteItemTimers[item.id] = Timer(
      const Duration(milliseconds: 4500),
      () => unawaited(_commitDeleteItem(item.id)),
    );

    _showListSnackBar(
      '${context.l10n.itemDeletedSuccess}: ${item.name}',
      actionLabel: context.l10n.undoAction,
      onPressed: () {
        _pendingDeleteItemTimers.remove(item.id)?.cancel();
        _pendingDeleteItemCommits.remove(item.id);
        if (mounted) {
          ref
              .read(shoppingListViewFilterProvider(listKey).notifier)
              .removePendingDelete(item.id);
        }
      },
    );
  }

  Future<void> _toggleItem(ShoppingItem item) async {
    if (_isKeyboardOrInputActive) {
      _dismissKeyboard();
      return;
    }
    if (_togglingItemIds.contains(item.id)) return;
    _togglingItemIds.add(item.id);

    final repo = ref.read(itemsRepositoryProvider);
    final activityRepo = ref.read(familyActivityRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;
    final familyId = widget.shoppingList.familyId;

    try {
      await repo.toggleDone(item);

      if (userProfile != null && familyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);

        await activityRepo.logItemStatusChanged(
          familyId: familyId,
          item: item,
          isDone: !item.isDone,
          authorId: userProfile.uid,
          authorName: authorName,
          authorAvatarIndex: userProfile.avatarIndex ?? 0,
        );
      }
    } catch (e) {
      if (mounted) {
        _showListSnackBar(context.l10n.updateStatusFailed, isError: true);
      }
    } finally {
      _togglingItemIds.remove(item.id);
    }
  }

  void _resetQuickAdd() {
    unawaited(HapticFeedback.selectionClick());
    _inlineAddController.clear();
    _inlineAddFocusNode.unfocus();
    _quickQuantityNotifier.value = 1;
    _quickStoreNameNotifier.value = null;
    _quickTagNotifier.value = null;
  }

  Future<void> _clearPurchasedItems(List<ShoppingItem> purchasedItems) async {
    if (purchasedItems.isEmpty || _isClearingPurchased) return;
    final confirmed = await showClearPurchasedDialog(
      context,
      purchasedCount: purchasedItems.length,
    );
    if (confirmed != true || !mounted) return;

    _isClearingPurchased = true;
    final repo = ref.read(itemsRepositoryProvider);
    final familyId = widget.shoppingList.familyId;
    try {
      await repo.deleteItemsBatch(familyId: familyId, items: purchasedItems);
    } catch (_) {
      if (mounted) {
        _showListSnackBar(
          context.l10n.clearPurchasedFailed,
          isError: true,
        );
      }
    } finally {
      _isClearingPurchased = false;
    }
  }

  Future<void> _restoreArchivedList() async {
    if (_isRestoringArchive) return;
    _isRestoringArchive = true;
    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.archiveList(
        familyId: widget.shoppingList.familyId,
        listId: widget.shoppingList.id,
        isArchived: false,
      );
      if (mounted) {
        _updateScreenState(() => _restoredFromArchive = true);
      }
    } catch (_) {
      if (mounted) {
        _showListSnackBar(context.l10n.updateStatusFailed, isError: true);
      }
    } finally {
      _isRestoringArchive = false;
    }
  }

  Future<void> _quickAddSuggestion(ItemSuggestion suggestion) async {
    final key = suggestion.name.trim().toLowerCase();
    if (key.isEmpty || _addingSuggestionKeys.contains(key)) return;

    _updateScreenState(() => _addingSuggestionKeys.add(key));
    final repo = ref.read(itemsRepositoryProvider);
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);

    String resolvedStoreKey = '';
    if (suggestion.lastUsedAt != null && suggestion.storeKey.trim().isNotEmpty) {
      final storeRenames = ref.read(storeRenamesProvider);
      final allStores = ref.read(allStoresProvider);
      resolvedStoreKey = resolveSyncedStoreKey(
        suggestion.storeKey,
        storeRenames,
        allStores,
      );
    }

    final newItem = ShoppingItem(
      id: '',
      listId: listId,
      familyId: familyId,
      name: suggestion.name.trim(),
      quantity: 1,
      estimatedPrice: suggestion.estimatedPrice,
      storeKey: resolvedStoreKey,
      currency: ref.read(currencyProvider).code,
      isDone: false,
      addedBy: authorName,
      authorAvatarIndex: userProfile?.avatarIndex ?? 0,
      updatedAt: DateTime.now(),
    );

    final activityRepo = ref.read(familyActivityRepositoryProvider);
    try {
      final docId = await repo.addItem(newItem);
      if (userProfile != null && familyId.isNotEmpty) {
        await activityRepo.logItemAdded(
          familyId: familyId,
          item: newItem.copyWith(id: docId),
          authorId: userProfile.uid,
          authorName: authorName,
          authorAvatarIndex: userProfile.avatarIndex ?? 0,
        );
      }
      unawaited(HapticFeedback.lightImpact());
    } catch (_) {
      if (mounted) {
        _showListSnackBar(context.l10n.addItemFailed, isError: true);
      }
    } finally {
      _updateScreenState(() => _addingSuggestionKeys.remove(key));
    }
  }

  Future<void> _quickAddText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    final repo = ref.read(itemsRepositoryProvider);
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);

    final storeRenames = ref.read(storeRenamesProvider);
    final allStores = ref.read(allStoresProvider);
    final tagsMap = ref.read(tagsByIdProvider);
    final selectedStoreKeys =
        ref.read(shoppingListViewFilterProvider(_listKey)).selectedStoreKeys;
    final normalizedSelectedStores = normalizeSelectedStores(
      selectedStoreKeys,
      storeRenames,
      allStores,
    );

    final defaultStoreKey = (normalizedSelectedStores != null &&
            normalizedSelectedStores.length == 1 &&
            normalizedSelectedStores.first != '__no_store__')
        ? resolveSyncedStoreKey(
            normalizedSelectedStores.first,
            storeRenames,
            allStores,
          )
        : '';

    final quickStoreName = _quickStoreNameNotifier.value;
    final effectiveStoreKey =
        (quickStoreName != null && quickStoreName.isNotEmpty)
            ? resolveSyncedStoreKey(quickStoreName, storeRenames, allStores)
            : defaultStoreKey;
    final effectiveQuantity = _quickQuantityNotifier.value;
    final quickTag = _quickTagNotifier.value;
    final effectiveTag =
        quickTag != null ? (tagsMap[quickTag.id] ?? quickTag) : null;

    final newItem = ShoppingItem(
      id: '',
      listId: listId,
      familyId: familyId,
      name: text,
      quantity: effectiveQuantity,
      storeKey: effectiveStoreKey,
      tagId: effectiveTag?.id,
      tagName: effectiveTag?.name,
      tagColor: effectiveTag?.colorValue,
      currency: ref.read(currencyProvider).code,
      isDone: false,
      addedBy: authorName,
      authorAvatarIndex: userProfile?.avatarIndex ?? 0,
      updatedAt: DateTime.now(),
    );

    _quickQuantityNotifier.value = 1;
    _quickStoreNameNotifier.value = null;
    _quickTagNotifier.value = null;

    final activityRepo = ref.read(familyActivityRepositoryProvider);

    try {
      final docId = await repo.addItem(newItem);
      if (userProfile != null && familyId.isNotEmpty) {
        await activityRepo.logItemAdded(
          familyId: familyId,
          item: newItem.copyWith(id: docId),
          authorId: userProfile.uid,
          authorName: authorName,
          authorAvatarIndex: userProfile.avatarIndex ?? 0,
        );
      }
      unawaited(HapticFeedback.lightImpact());
    } catch (e) {
      if (mounted) {
        _showListSnackBar(context.l10n.addItemFailed, isError: true);
      }
    }
  }

  Future<void> _persistFormResult(
    Map<String, Object?> result, {
    bool rethrowOnError = false,
  }) async {
    if (result['isMultiple'] == true && result['items'] is List) {
      await _persistMultipleItemsFromMap(
        result,
        rethrowOnError: rethrowOnError,
      );
      return;
    }
    await _persistNewItemFromMap(result, rethrowOnError: rethrowOnError);
  }

  Future<void> _persistNewItemFromMap(
    Map<String, Object?> result, {
    bool rethrowOnError = false,
  }) async {
    final rawName = result['name'] as String? ?? '';
    final name = rawName.trim();
    if (name.isEmpty) return;

    final repo = ref.read(itemsRepositoryProvider);
    final pendingImageQueue = ref.read(pendingItemImageQueueProvider);
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);

    final newItem = ShoppingItem(
      id: '',
      listId: listId,
      familyId: familyId,
      name: name,
      brand: null,
      size: null,
      quantity: (result['quantity'] as num?)?.toInt() ?? 1,
      storeKey: (result['storeKey'] as String?) ??
          (result['store'] != null
              ? _storeTypeToKey(result['store'] as StoreType)
              : ''),
      tagId: result['tagId'] as String?,
      tagName: result['tagName'] as String?,
      tagColor: result['tagColor'] as int?,
      estimatedPrice: (result['price'] as num?)?.toDouble(),
      currency: ref.read(currencyProvider).code,
      note: result['note'] as String?,
      imageUrl: result['imageUrl'] as String?,
      isDone: false,
      addedBy: authorName,
      authorAvatarIndex: userProfile?.avatarIndex ?? 0,
      updatedAt: DateTime.now(),
    );

    final activityRepo = ref.read(familyActivityRepositoryProvider);

    try {
      final docId = await repo.addItem(newItem);
      final pendingBytes = result['pendingImageBytes'];
      if (pendingBytes is Uint8List && familyId.isNotEmpty) {
        unawaited(
          pendingImageQueue.enqueue(
            familyId: familyId,
            itemId: docId,
            bytes: pendingBytes,
          ),
        );
      }
      if (userProfile != null && familyId.isNotEmpty) {
        await activityRepo.logItemAdded(
          familyId: familyId,
          item: newItem.copyWith(id: docId),
          authorId: userProfile.uid,
          authorName: authorName,
          authorAvatarIndex: userProfile.avatarIndex ?? 0,
        );
      }
    } catch (e) {
      if (rethrowOnError) rethrow;
      if (mounted) {
        _showListSnackBar(context.l10n.addItemFailed, isError: true);
      }
    }
  }

  Future<void> _persistMultipleItemsFromMap(
    Map<String, Object?> result, {
    bool rethrowOnError = false,
  }) async {
    final itemsList = result['items'] as List;
    final newItems = <ShoppingItem>[];
    final repo = ref.read(itemsRepositoryProvider);
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);
    final currencyCode = ref.read(currencyProvider).code;

    for (final rawItem in itemsList) {
      if (rawItem is! Map) continue;
      final itemMap = Map<String, Object?>.from(rawItem);
      final name = (itemMap['name'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;
      final qty = (itemMap['quantity'] as num?)?.toInt() ?? 1;
      final store = itemMap['store'] as StoreType?;
      final price = (itemMap['price'] as num?)?.toDouble();
      final note = itemMap['note'] as String?;

      newItems.add(
        ShoppingItem(
          id: '',
          listId: listId,
          familyId: familyId,
          name: name,
          quantity: qty < 1 ? 1 : qty,
          storeKey: (itemMap['storeKey'] as String?) ??
              (store != null ? _storeTypeToKey(store) : ''),
          tagId: itemMap['tagId'] as String?,
          tagName: itemMap['tagName'] as String?,
          tagColor: itemMap['tagColor'] as int?,
          estimatedPrice: price,
          currency: currencyCode,
          note: note,
          imageUrl: itemMap['imageUrl'] as String?,
          isDone: false,
          addedBy: authorName,
          authorAvatarIndex: userProfile?.avatarIndex ?? 0,
          updatedAt: DateTime.now(),
        ),
      );
    }

    if (newItems.isEmpty) return;

    final activityRepo = ref.read(familyActivityRepositoryProvider);

    try {
      final docIds = await repo.addItemsBatch(newItems);
      if (userProfile != null && familyId.isNotEmpty) {
        final avatarIndex = userProfile.avatarIndex ?? 0;
        await Future.wait([
          for (var i = 0; i < newItems.length; i++)
            activityRepo
                .logItemAdded(
                  familyId: familyId,
                  item: newItems[i].copyWith(
                    id: i < docIds.length ? docIds[i] : '',
                  ),
                  authorId: userProfile.uid,
                  authorName: authorName,
                  authorAvatarIndex: avatarIndex,
                )
                .catchError((Object _) {}),
        ]);
      }
    } catch (e) {
      if (rethrowOnError) rethrow;
      if (mounted) {
        _showListSnackBar(context.l10n.addItemFailed, isError: true);
      }
    }
  }

  Future<void> _addItem({
    ItemInputMode mode = ItemInputMode.manual,
    String? initialName,
  }) async {
    final storeRenames = ref.read(storeRenamesProvider);
    final allStores = ref.read(allStoresProvider);
    final tagsMap = ref.read(tagsByIdProvider);
    final quickStoreName = _quickStoreNameNotifier.value;
    final quickQuantity = _quickQuantityNotifier.value;
    final quickTag = _quickTagNotifier.value;
    final syncedInitialStoreKey =
        (quickStoreName != null && quickStoreName.isNotEmpty)
            ? resolveSyncedStoreKey(quickStoreName, storeRenames, allStores)
            : quickStoreName;
    final syncedInitialTag =
        quickTag != null ? (tagsMap[quickTag.id] ?? quickTag) : null;

    final result = await ItemFormScreen.show(
      context,
      initialMode: mode,
      initialName: initialName,
      initialQuantity: quickQuantity > 1 ? quickQuantity : null,
      initialStoreKey: syncedInitialStoreKey,
      initialTag: syncedInitialTag,
      onSaveAndContinue: (itemData) async {
        await _persistFormResult(
          itemData,
          rethrowOnError: true,
        );
        if (mounted) {
          _inlineAddController.clear();
          _quickQuantityNotifier.value = 1;
          _quickStoreNameNotifier.value = null;
          _quickTagNotifier.value = null;
        }
      },
    );

    if (result == null || !mounted) return;

    _inlineAddController.clear();
    _quickQuantityNotifier.value = 1;
    _quickStoreNameNotifier.value = null;
    _quickTagNotifier.value = null;

    await _persistFormResult(
      result,
      rethrowOnError: false,
    );
  }

  Future<void> _editItem(ShoppingItem item) async {
    if (_isKeyboardOrInputActive) {
      _dismissKeyboard();
      return;
    }

    final result = await ItemFormScreen.show(
      context,
      item: item,
      onDelete: () => _deleteItemWithUndo(item),
    );

    if (result == null || !mounted) return;

    final repo = ref.read(itemsRepositoryProvider);
    final activityRepo = ref.read(familyActivityRepositoryProvider);
    final storageService = ref.read(itemImageStorageServiceProvider);
    final userProfile = ref.read(authStateProvider).value;

    final updatedItem = ShoppingItem(
      id: item.id,
      listId: item.listId,
      familyId: item.familyId,
      name: result['name'] as String,
      brand: item.brand,
      size: item.size,
      quantity: result['quantity'] as int,
      storeKey: (result['storeKey'] as String?) ??
          (result['store'] != null
              ? _storeTypeToKey(result['store'] as StoreType)
              : ''),
      tagId: result['tagId'] as String?,
      tagName: result['tagName'] as String?,
      tagColor: result['tagColor'] as int?,
      estimatedPrice: result['price'] as double?,
      currency: item.currency,
      note: result['note'] as String?,
      imageUrl: result['imageUrl'] as String?,
      isDone: item.isDone,
      addedBy: item.addedBy,
      authorAvatarIndex:
          item.authorAvatarIndex ?? userProfile?.avatarIndex ?? 0,
      updatedAt: DateTime.now(),
    );

    try {
      await repo.updateItem(updatedItem);

      final previousUrl = item.imageUrl?.trim();
      final nextUrl = updatedItem.imageUrl?.trim();
      if (previousUrl != null &&
          previousUrl.isNotEmpty &&
          previousUrl != nextUrl &&
          item.familyId.isNotEmpty) {
        unawaited(
          storageService.deleteItemThumbnailByUrl(
            previousUrl,
            expectedFamilyId: item.familyId,
          ),
        );
      }

      final pendingBytes = result['pendingImageBytes'];
      if (pendingBytes is Uint8List && item.familyId.isNotEmpty) {
        unawaited(
          ref.read(pendingItemImageQueueProvider).enqueue(
                familyId: item.familyId,
                itemId: item.id,
                bytes: pendingBytes,
              ),
        );
      } else if (updatedItem.imageUrl == null && item.familyId.isNotEmpty) {
        unawaited(
          ref.read(pendingItemImageQueueProvider).removeForItem(
                familyId: item.familyId,
                itemId: item.id,
              ),
        );
      }

      final familyId = widget.shoppingList.familyId;
      if (userProfile != null && familyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);

        await activityRepo.logItemEdited(
          familyId: familyId,
          item: updatedItem,
          authorId: userProfile.uid,
          authorName: authorName,
          authorAvatarIndex: userProfile.avatarIndex ?? 0,
        );
      }
    } catch (e) {
      if (mounted) {
        _showListSnackBar(context.l10n.updateItemFailed, isError: true);
      }
    }
  }

  Future<void> _exportChecklist(ShoppingListViewState viewState) async {
    final l10n = context.l10n;
    final currency = ref.read(currencyProvider);
    final pending = viewState.allActiveItems.where((i) => !i.isDone).toList();
    final purchased = viewState.allActiveItems.where((i) => i.isDone).toList();
    final text = formatShoppingListAsChecklist(
      list: widget.shoppingList,
      pendingItems: pending,
      purchasedItems: purchased,
      toBuyLabel: l10n.toBuySection,
      purchasedLabel: l10n.purchasedSection,
      emptyLabel: l10n.checklistEmptyExport,
      currency: currency,
    );
    final shared = await InviteShareService.shareText(text);
    if (!shared && mounted) {
      _showListSnackBar(l10n.checklistCopiedSuccess);
    }
  }

  Future<void> _duplicateCurrentList() async {
    final l10n = context.l10n;
    final repo = ref.read(shoppingListsRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;
    final copyName = l10n.listCopyName(widget.shoppingList.name);

    try {
      final duplicated = await repo.duplicateList(
        sourceList: widget.shoppingList,
        newName: copyName,
        userId: userProfile?.uid ?? '',
        addedBy: resolveDisplayName(userProfile),
        authorAvatarIndex: userProfile?.avatarIndex ?? 0,
      );
      if (mounted) {
        _showListSnackBar(
          l10n.listDuplicatedSuccess(duplicated.name),
        );
      }
    } catch (_) {
      if (mounted) {
        _showListSnackBar(
          l10n.duplicateListFailed,
          isError: true,
        );
      }
    }
  }

  Future<void> _scanReceipt(ShoppingListViewState viewState) async {
    final source = await showReceiptSourceDialog(context);
    if (source == null || !mounted) return;

    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final picker = ImagePicker();
    XFile? picked;
    try {
      picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
    } catch (_) {
      if (mounted) {
        _showListSnackBar(l10n.receiptScanFailed, isError: true);
      }
      return;
    }
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty || !mounted) return;

    final pathLower = picked.path.toLowerCase();
    final mimeType = pathLower.endsWith('.png')
        ? 'image/png'
        : pathLower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';

    _showListSnackBar(l10n.receiptScanningStatus);

    ParsedReceiptResult receipt;
    try {
      receipt = await ReceiptOcrService().recognizeReceipt(
        imageBytes: bytes,
        mimeType: mimeType,
        locale: localeCode,
      );
    } catch (_) {
      if (mounted) {
        _showListSnackBar(l10n.receiptScanFailed, isError: true);
      }
      return;
    }

    if (!mounted) return;
    if (receipt.items.isEmpty) {
      _showListSnackBar(l10n.receiptEmptyError, isError: true);
      return;
    }

    final matches = matchReceiptToShoppingList(
      receiptItems: receipt.items,
      listItems: viewState.allActiveItems,
    );
    final currency = ref.read(currencyProvider);
    final selected = await showReceiptReviewDialog(
      context,
      receipt: receipt,
      matches: matches,
      currency: currency,
    );
    if (selected == null || selected.isEmpty || !mounted) return;

    final repo = ref.read(itemsRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);
    final avatarIndex = userProfile?.avatarIndex ?? 0;
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final now = DateTime.now();

    var updatedCount = 0;
    final newItems = <ShoppingItem>[];

    try {
      for (final match in selected) {
        final existing = match.matchedListItem;
        final unitPrice = match.receiptItem.effectiveUnitPrice;
        if (existing != null) {
          final updated = existing.copyWith(
            estimatedPrice: unitPrice ?? existing.estimatedPrice,
            updatedAt: now,
          );
          if (unitPrice != null && unitPrice != existing.estimatedPrice) {
            await repo.updateItem(updated);
          }
          if (!existing.isDone) {
            await repo.toggleDone(updated.copyWith(isDone: false));
          }
          updatedCount++;
        } else {
          newItems.add(
            ShoppingItem(
              id: '',
              listId: listId,
              familyId: familyId,
              name: match.receiptItem.name,
              quantity: match.receiptItem.quantity,
              storeKey: '',
              estimatedPrice: unitPrice,
              currency: currency.code,
              note: match.receiptItem.note,
              isDone: true,
              addedBy: authorName,
              authorAvatarIndex: avatarIndex,
              updatedAt: now,
            ),
          );
        }
      }

      if (newItems.isNotEmpty) {
        await repo.addItemsBatch(newItems, recordTransactionsForDone: true);
      }

      if (mounted) {
        _showListSnackBar(
          l10n.receiptAppliedSuccess(updatedCount, newItems.length),
        );
      }
    } catch (_) {
      if (mounted) {
        _showListSnackBar(l10n.receiptScanFailed, isError: true);
      }
    }
  }
}
