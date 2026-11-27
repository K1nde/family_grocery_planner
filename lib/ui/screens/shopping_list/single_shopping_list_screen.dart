import 'dart:async';
import 'dart:math' as math;

import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:animated_list_plus/transitions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/author_resolver.dart';
import '../../../core/utils/string_utils.dart';
import '../../../core/utils/user_display_name.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/data/family_activity_repository.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../../models/user_profile.dart';
import '../../components/cards/swipeable_shopping_item_tile.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/feedback/sync_status_banner.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../item_form/item_form_screen.dart';
import 'widgets/group_header_delegate.dart';
import 'widgets/shopping_list_filter_bar.dart';
import 'widgets/shopping_list_sliver_app_bar.dart';
import 'widgets/smart_action_dock.dart';

class SingleShoppingListScreen extends ConsumerStatefulWidget {
  const SingleShoppingListScreen({
    super.key,
    required this.shoppingList,
  });

  final ShoppingList shoppingList;

  @override
  ConsumerState<SingleShoppingListScreen> createState() =>
      _SingleShoppingListScreenState();
}

class _SingleShoppingListScreenState
    extends ConsumerState<SingleShoppingListScreen>
    with TickerProviderStateMixin {
  late final TextEditingController _inlineAddController;
  late final FocusNode _inlineAddFocusNode;
  bool _hasInlineText = false;
  bool _isInlineAddFocused = false;

  late final AnimationController _backSlideController;
  late Animation<double> _backSlideAnimation;
  final ValueNotifier<double> _backSlideOffset = ValueNotifier<double>(0.0);
  bool _isBackDragging = false;

  int _quickQuantity = 1;
  String? _quickStoreName;
  ItemTag? _quickTag;

  Set<String>? _selectedStoreKeys;
  Set<String>? _selectedAuthors;
  Set<String>? _selectedTagIds;
  GroupingMode _currentGrouping = GroupingMode.none;

  final Set<String> _pendingDeleteItemIds = <String>{};
  final Map<String, Timer> _pendingDeleteItemTimers = <String, Timer>{};
  final Map<String, Future<void> Function()> _pendingDeleteItemCommits =
      <String, Future<void> Function()>{};

  bool _hadUnpurchasedItems = false;
  bool _shouldCelebrateCompletion = false;

  @override
  void didUpdateWidget(covariant SingleShoppingListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shoppingList.id != widget.shoppingList.id) {
      _hadUnpurchasedItems = false;
      _shouldCelebrateCompletion = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _inlineAddController = TextEditingController();
    _inlineAddFocusNode = FocusNode();
    _inlineAddController.addListener(_onInlineTextChanged);
    _inlineAddFocusNode.addListener(_onInlineFocusChanged);

    _backSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        _backSlideOffset.value = _backSlideAnimation.value;
      });
    _backSlideAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(_backSlideController);
  }

  @override
  void dispose() {
    for (final timer in _pendingDeleteItemTimers.values) {
      timer.cancel();
    }
    _pendingDeleteItemTimers.clear();
    for (final commit in _pendingDeleteItemCommits.values) {
      unawaited(commit());
    }
    _pendingDeleteItemCommits.clear();
    _inlineAddFocusNode.removeListener(_onInlineFocusChanged);
    _inlineAddController.removeListener(_onInlineTextChanged);
    _inlineAddController.dispose();
    _inlineAddFocusNode.dispose();
    _backSlideController.dispose();
    _backSlideOffset.dispose();
    super.dispose();
  }

  Future<void> _commitDeleteItem(String itemId) async {
    _pendingDeleteItemTimers.remove(itemId)?.cancel();
    final commit = _pendingDeleteItemCommits.remove(itemId);
    if (commit == null) return;

    try {
      await commit();
    } catch (_) {
      if (mounted) {
        setState(() {
          _pendingDeleteItemIds.remove(itemId);
        });
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
      return;
    }

    if (mounted) {
      setState(() {
        _pendingDeleteItemIds.remove(itemId);
      });
    }
  }

  void _deleteItemWithUndo(ShoppingItem item) {
    final repo = ref.read(itemsRepositoryProvider);
    final activityRepo = ref.read(familyActivityRepositoryProvider);
    final finalFamilyId = widget.shoppingList.familyId;
    final userProfile = ref.read(authStateProvider).value;

    _pendingDeleteItemTimers.remove(item.id)?.cancel();

    setState(() {
      _pendingDeleteItemIds.add(item.id);
    });

    _pendingDeleteItemCommits[item.id] = () async {
      await repo.deleteItem(
        item.id,
        familyId: finalFamilyId,
      );
      if (userProfile != null && finalFamilyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);
        await activityRepo.logItemDeleted(
          familyId: finalFamilyId,
          itemName: item.name,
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

    showAppSnackBar(
      context,
      '${context.l10n.itemDeletedSuccess}: ${item.name}',
      actionLabel: context.l10n.undoAction,
      onPressed: () {
        _pendingDeleteItemTimers.remove(item.id)?.cancel();
        _pendingDeleteItemCommits.remove(item.id);
        if (mounted) {
          setState(() {
            _pendingDeleteItemIds.remove(item.id);
          });
        }
      },
    );
  }

  void _onEdgeDragStart(DragStartDetails details) {
    if (_backSlideController.isAnimating) return;
    _isBackDragging = true;
    _dismissKeyboard();
  }

  void _onEdgeDragUpdate(DragUpdateDetails details) {
    if (!_isBackDragging) return;
    final delta = details.primaryDelta ?? 0.0;
    _backSlideOffset.value = math.max(0.0, _backSlideOffset.value + delta);
  }

  void _onEdgeDragEnd(DragEndDetails details) {
    if (!_isBackDragging) return;
    _isBackDragging = false;
    final screenWidth = MediaQuery.of(context).size.width;
    final velocity = details.primaryVelocity ?? 0.0;
    if (_backSlideOffset.value > screenWidth * 0.25 || velocity > 300) {
      _completeBackSlide(screenWidth);
    } else {
      _cancelBackSlide();
    }
  }

  void _onEdgeDragCancel() {
    if (_isBackDragging) {
      _isBackDragging = false;
      _cancelBackSlide();
    }
  }

  void _completeBackSlide(double screenWidth) {
    _dismissKeyboard();
    _backSlideAnimation = Tween<double>(
      begin: _backSlideOffset.value,
      end: screenWidth,
    ).animate(
      CurvedAnimation(parent: _backSlideController, curve: Curves.easeOutCubic),
    );
    _backSlideController.forward(from: 0.0).then((_) {
      if (mounted) {
        ref.read(activeShoppingListProvider.notifier).clear();
      }
    });
  }

  void _cancelBackSlide() {
    _backSlideAnimation = Tween<double>(
      begin: _backSlideOffset.value,
      end: 0.0,
    ).animate(
      CurvedAnimation(parent: _backSlideController, curve: Curves.easeOutCubic),
    );
    _backSlideController.forward(from: 0.0);
  }

  DateTime? _lastInlineAddUnfocusTime;

  void _onInlineFocusChanged() {
    if (_isInlineAddFocused != _inlineAddFocusNode.hasFocus) {
      if (_isInlineAddFocused && !_inlineAddFocusNode.hasFocus) {
        _lastInlineAddUnfocusTime = DateTime.now();
      }
      setState(() => _isInlineAddFocused = _inlineAddFocusNode.hasFocus);
    }
  }

  void _dismissKeyboard() {
    _inlineAddFocusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  bool get _isKeyboardOrInputActive {
    if (_isInlineAddFocused || _inlineAddFocusNode.hasFocus) {
      return true;
    }
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return true;
    }
    if (_lastInlineAddUnfocusTime != null) {
      final elapsed = DateTime.now()
          .difference(_lastInlineAddUnfocusTime!)
          .inMilliseconds;
      if (elapsed < 350) {
        return true;
      }
    }
    return false;
  }

  void _onInlineTextChanged() {
    final hasText = _inlineAddController.text.trim().isNotEmpty;
    if (hasText != _hasInlineText) {
      setState(() => _hasInlineText = hasText);
    }
  }

  bool _isFiltered(List<AppStore> allStores) {
    if (_selectedStoreKeys != null && _selectedStoreKeys!.isNotEmpty) {
      return true;
    }
    if (_selectedAuthors != null && _selectedAuthors!.isNotEmpty) return true;
    if (_selectedTagIds != null && _selectedTagIds!.isNotEmpty) return true;
    return false;
  }

  ShoppingItem _syncItemMetadata(
    ShoppingItem item,
    Map<String, ItemTag> tagsMap,
    Map<String, String> storeRenames,
    List<AppStore> allStores,
  ) {
    final tagId = item.tagId?.trim();
    final liveTag =
        (tagId != null && tagId.isNotEmpty) ? tagsMap[tagId] : null;
    final effectiveStoreKey = item.storeKey.isNotEmpty
        ? resolveSyncedStoreKey(item.storeKey, storeRenames, allStores)
        : item.storeKey;

    if (liveTag == null && effectiveStoreKey == item.storeKey) {
      return item;
    }

    return item.copyWith(
      storeKey: effectiveStoreKey,
      tagName: liveTag?.name ?? item.tagName,
      tagColor: liveTag?.colorValue ?? item.tagColor,
    );
  }

  Set<String>? _normalizeSelectedStores(
    Set<String>? selected,
    Map<String, String> storeRenames,
    List<AppStore> allStores,
  ) {
    if (selected == null || selected.isEmpty) {
      return selected;
    }
    return selected.map((k) {
      if (k == '__no_store__') return k;
      final synced = resolveSyncedStoreKey(k, storeRenames, allStores);
      return synced.isNotEmpty ? synced.trim().toLowerCase() : k;
    }).toSet();
  }

  List<ShoppingItem> _getVisibleItems(
    List<ShoppingItem> items,
    List<AppStore> allStores,
    Map<String, String> storeRenames,
  ) {
    var filtered =
        items.where((i) => !_pendingDeleteItemIds.contains(i.id)).toList();

    final selectedStores =
        _normalizeSelectedStores(_selectedStoreKeys, storeRenames, allStores);
    if (selectedStores != null && selectedStores.isNotEmpty) {
      filtered = filtered.where((item) {
        final extractedName = resolveSyncedStoreKey(
          item.storeKey,
          storeRenames,
          allStores,
        );
        final key = extractedName.toLowerCase();
        final isNoStore = key.isEmpty ||
            key == 'without_store' ||
            key == 'other' ||
            key == 'другой';
        if (isNoStore && selectedStores.contains('__no_store__')) {
          return true;
        }
        return selectedStores.contains(key);
      }).toList();
    }

    if (_selectedAuthors != null && _selectedAuthors!.isNotEmpty) {
      filtered = filtered
          .where((item) => _selectedAuthors!.contains(item.addedBy))
          .toList();
    }

    if (_selectedTagIds != null && _selectedTagIds!.isNotEmpty) {
      filtered = filtered.where((item) {
        final tagKey =
            (item.tagId == null || item.tagId!.isEmpty) ? '' : item.tagId!;
        return _selectedTagIds!.contains(tagKey);
      }).toList();
    }

    filtered.sort((a, b) {
      if (a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return filtered;
  }

  String _storeTypeToKey(StoreType type) => switch (type) {
        StoreType.kroger => 'kroger',
        StoreType.other => 'other',
        StoreType.walmart => 'walmart',
      };

  void _navigateBack() {
    _dismissKeyboard();
    final screenWidth = MediaQuery.of(context).size.width;
    _completeBackSlide(screenWidth);
  }

  Future<void> _toggleItem(ShoppingItem item) async {
    if (_isKeyboardOrInputActive) {
      _dismissKeyboard();
      return;
    }

    final repo = ref.read(itemsRepositoryProvider);

    try {
      await repo.toggleDone(item);

      final userProfile = ref.read(authStateProvider).value;
      final familyId = widget.shoppingList.familyId;
      if (userProfile != null && familyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);

        await ref.read(familyActivityRepositoryProvider).logItemStatusChanged(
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
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  void _resetQuickAdd() {
    unawaited(HapticFeedback.selectionClick());
    _inlineAddController.clear();
    _inlineAddFocusNode.unfocus();
    setState(() {
      _quickQuantity = 1;
      _quickStoreName = null;
      _quickTag = null;
    });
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
    final tagsMap = {for (final t in ref.read(customTagsProvider)) t.id: t};
    final normalizedSelectedStores = _normalizeSelectedStores(
      _selectedStoreKeys,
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

    final effectiveStoreKey =
        (_quickStoreName != null && _quickStoreName!.isNotEmpty)
            ? resolveSyncedStoreKey(_quickStoreName!, storeRenames, allStores)
            : defaultStoreKey;
    final effectiveQuantity = _quickQuantity;
    final effectiveTag =
        _quickTag != null ? (tagsMap[_quickTag!.id] ?? _quickTag) : null;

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

    setState(() {
      _quickQuantity = 1;
      _quickStoreName = null;
      _quickTag = null;
    });

    try {
      final docId = await repo.addItem(newItem);
      if (userProfile != null && familyId.isNotEmpty) {
        await ref.read(familyActivityRepositoryProvider).logItemAdded(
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
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
  }

  Future<void> _persistNewItemFromMap(Map<String, Object?> result) async {
    final rawName = result['name'] as String? ?? '';
    final name = rawName.trim();
    if (name.isEmpty) return;

    final repo = ref.read(itemsRepositoryProvider);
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

    try {
      final docId = await repo.addItem(newItem);
      if (userProfile != null && familyId.isNotEmpty) {
        await ref.read(familyActivityRepositoryProvider).logItemAdded(
              familyId: familyId,
              item: newItem.copyWith(id: docId),
              authorId: userProfile.uid,
              authorName: authorName,
              authorAvatarIndex: userProfile.avatarIndex ?? 0,
            );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
  }

  Future<void> _addItem({
    ItemInputMode mode = ItemInputMode.manual,
    String? initialName,
  }) async {
    final storeRenames = ref.read(storeRenamesProvider);
    final allStores = ref.read(allStoresProvider);
    final tagsMap = {for (final t in ref.read(customTagsProvider)) t.id: t};
    final syncedInitialStoreKey =
        (_quickStoreName != null && _quickStoreName!.isNotEmpty)
            ? resolveSyncedStoreKey(_quickStoreName!, storeRenames, allStores)
            : _quickStoreName;
    final syncedInitialTag =
        _quickTag != null ? (tagsMap[_quickTag!.id] ?? _quickTag) : null;

    final result = await ItemFormScreen.show(
      context,
      initialMode: mode,
      initialName: initialName,
      initialQuantity: _quickQuantity > 1 ? _quickQuantity : null,
      initialStoreKey: syncedInitialStoreKey,
      initialTag: syncedInitialTag,
      onSaveAndContinue: (itemData) async {
        await _persistNewItemFromMap(itemData);
        _inlineAddController.clear();
        if (mounted) {
          setState(() {
            _quickQuantity = 1;
            _quickStoreName = null;
            _quickTag = null;
          });
        }
      },
    );

    if (result == null) return;

    _inlineAddController.clear();
    setState(() {
      _quickQuantity = 1;
      _quickStoreName = null;
      _quickTag = null;
    });

    if (result['isMultiple'] == true && result['items'] is List) {
      final itemsList = result['items'] as List;
      final List<ShoppingItem> newItems = [];
      final repo = ref.read(itemsRepositoryProvider);
      final familyId = widget.shoppingList.familyId;
      final listId = widget.shoppingList.id;
      final userProfile = ref.read(authStateProvider).value;
      final authorName = resolveDisplayName(userProfile);

      for (final rawItem in itemsList) {
        final itemMap = rawItem as Map<String, Object?>;
        final name = (itemMap['name'] as String?)?.trim() ?? '';
        if (name.isEmpty) continue;
        final qty = (itemMap['quantity'] as num?)?.toInt() ?? 1;
        final store = itemMap['store'] as StoreType?;
        final price = (itemMap['price'] as num?)?.toDouble();
        final note = itemMap['note'] as String?;

        final tagId = itemMap['tagId'] as String?;
        final tagName = itemMap['tagName'] as String?;
        final tagColor = itemMap['tagColor'] as int?;

        newItems.add(
          ShoppingItem(
            id: '',
            listId: listId,
            familyId: familyId,
            name: name,
            quantity: qty,
            storeKey: (itemMap['storeKey'] as String?) ??
                (store != null ? _storeTypeToKey(store) : ''),
            tagId: tagId,
            tagName: tagName,
            tagColor: tagColor,
            estimatedPrice: price,
            currency: ref.read(currencyProvider).code,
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

      try {
        for (final item in newItems) {
          final docId = await repo.addItem(item);
          if (userProfile != null && familyId.isNotEmpty) {
            await ref.read(familyActivityRepositoryProvider).logItemAdded(
                  familyId: familyId,
                  item: item.copyWith(id: docId),
                  authorId: userProfile.uid,
                  authorName: authorName,
                  authorAvatarIndex: userProfile.avatarIndex ?? 0,
                );
          }
        }
        if (mounted) {
          showAppSnackBar(
            context,
            context.l10n.itemsAddedCount(newItems.length),
          );
        }
      } catch (e) {
        if (mounted) {
          showAppSnackBar(context, context.l10n.addItemFailed);
        }
      }
      return;
    }

    await _persistNewItemFromMap(result);
  }

  Future<void> _editItem(ShoppingItem item) async {
    if (_isKeyboardOrInputActive) {
      _dismissKeyboard();
      return;
    }

    final result = await ItemFormScreen.show(context, item: item);

    if (result == null) return;

    final repo = ref.read(itemsRepositoryProvider);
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

      final familyId = widget.shoppingList.familyId;
      if (userProfile != null && familyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);

        await ref.read(familyActivityRepositoryProvider).logItemEdited(
              familyId: familyId,
              item: updatedItem,
              authorId: userProfile.uid,
              authorName: authorName,
              authorAvatarIndex: userProfile.avatarIndex ?? 0,
            );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateItemFailed);
      }
    }
  }

  Widget _buildItemTransition(Animation<double> animation, Widget child) {
    if (animation == kAlwaysCompleteAnimation) {
      return child;
    }
    return SizeFadeTransition(
      sizeFraction: 0.7,
      curve: Curves.easeInOut,
      animation: animation,
      child: child,
    );
  }

  List<Widget> _buildGroupedSlivers(
    List<ShoppingItem> items,
    List<AppStore> allStores,
    Map<String, String> storeRenames,
    Map<String, ItemTag> tagsMap,
    UserProfile? currentUser,
    List<Map<String, dynamic>> familyMembers,
  ) {
    if (_currentGrouping == GroupingMode.none) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          sliver: SliverImplicitlyAnimatedList<ShoppingItem>(
            items: items,
            areItemsTheSame: (a, b) => a.id == b.id,
            itemBuilder: (context, animation, item, index) {
              final isFirst = index == 0;
              final isLast = index == items.length - 1;
              return _buildItemTransition(
                animation,
                _buildDismissibleItemTile(
                  item,
                  isFirst,
                  isLast,
                  currentUser,
                  familyMembers,
                ),
              );
            },
          ),
        ),
      ];
    }

    final groups = <String, List<ShoppingItem>>{};

    if (_currentGrouping == GroupingMode.tag) {
      for (final item in items) {
        final key = item.tagId ?? '';
        groups.putIfAbsent(key, () => []).add(item);
      }
    } else if (_currentGrouping == GroupingMode.store) {
      for (final item in items) {
        final rawKey = item.storeKey.trim();
        final extractedName = rawKey.isNotEmpty
            ? resolveSyncedStoreKey(rawKey, storeRenames, allStores).trim()
            : '';
        final lower = extractedName.toLowerCase();
        final String groupKey;
        if (lower.isEmpty ||
            lower == 'without_store' ||
            lower == 'other' ||
            lower == 'другой') {
          groupKey = '';
        } else if (lower == 'walmart') {
          groupKey = 'walmart';
        } else if (lower == 'kroger') {
          groupKey = 'kroger';
        } else {
          groupKey = lower;
        }
        groups.putIfAbsent(groupKey, () => []).add(item);
      }
    }

    final sortedKeys = groups.keys.toList()
      ..sort((a, b) {
        if (_currentGrouping == GroupingMode.tag) {
          if (a.isEmpty) return 1;
          if (b.isEmpty) return -1;
          return a.compareTo(b);
        } else {
          if (a.isEmpty) return 1;
          if (b.isEmpty) return -1;
          return a.compareTo(b);
        }
      });

    return sortedKeys.map((key) {
      final groupItems = groups[key]!;
      String groupTitle = '';
      Color? dotColor;

      if (_currentGrouping == GroupingMode.tag) {
        if (key.isEmpty) {
          groupTitle = context.l10n.untagged;
          dotColor = AppColors.textTertiary;
        } else {
          final liveTag = tagsMap[key];
          groupTitle =
              liveTag?.name ?? groupItems.first.tagName ?? context.l10n.tagLabel;
          final effectiveColorValue =
              liveTag?.colorValue ?? groupItems.first.tagColor;
          if (effectiveColorValue != null) {
            dotColor = Color(effectiveColorValue);
          } else {
            dotColor = AppColors.textTertiary;
          }
        }
      } else {
        // При группировке по магазинам кружок не отображается
        dotColor = null;

        if (key.isEmpty) {
          groupTitle = context.l10n.noStoreLabel;
        } else if (key == 'walmart') {
          groupTitle = 'Walmart';
        } else if (key == 'kroger') {
          groupTitle = 'Kroger';
        } else {
          final storeMatch = allStores.cast<AppStore?>().firstWhere(
            (s) =>
                s != null &&
                (s.id.toLowerCase() == key || s.name.toLowerCase() == key),
            orElse: () => null,
          );
          if (storeMatch != null) {
            groupTitle = storeMatch.name;
          } else {
            final firstRaw = groupItems.first.storeKey.trim();
            final extracted = StoresService.extractStoreName(firstRaw).trim();
            groupTitle = extracted.isNotEmpty ? extracted : key;
          }
        }
      }

      return SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: false,
            delegate: GroupHeaderDelegate(
              title: groupTitle,
              dotColor: dotColor,
              itemCount: groupItems.length,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            sliver: SliverImplicitlyAnimatedList<ShoppingItem>(
              items: groupItems,
              areItemsTheSame: (a, b) => a.id == b.id,
              itemBuilder: (context, animation, item, index) {
                final isFirst = index == 0;
                final isLast = index == groupItems.length - 1;
                return _buildItemTransition(
                  animation,
                  _buildDismissibleItemTile(
                    item,
                    isFirst,
                    isLast,
                    currentUser,
                    familyMembers,
                  ),
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
        ],
      );
    }).toList();
  }

  Widget _buildDismissibleItemTile(
    ShoppingItem item,
    bool isFirst,
    bool isLast,
    UserProfile? currentUser,
    List<Map<String, dynamic>> familyMembers,
  ) {
    return RepaintBoundary(
      child: IgnorePointer(
        ignoring: _isInlineAddFocused,
        child: SwipeableShoppingItemTile(
          key: ValueKey(item.id),
          item: item,
          isFirst: isFirst,
          isLast: isLast,
          authorAvatarIndex: resolveItemAuthorAvatarIndex(
            item: item,
            currentUser: currentUser,
            familyMembers: familyMembers,
          ),
          onToggle: () => _toggleItem(item),
          onDelete: () => _deleteItemWithUndo(item),
          onTap: () => _editItem(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allStores = ref.watch(allStoresProvider);
    final allTags = ref.watch(customTagsProvider);
    final storeRenames = ref.watch(storeRenamesProvider);
    final tagsMap = {for (final t in allTags) t.id: t};
    final itemsAsync = ref.watch(itemsByListStreamProvider((
      familyId: widget.shoppingList.familyId,
      listId: widget.shoppingList.id,
    )));

    final screenWidth = MediaQuery.sizeOf(context).width;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _navigateBack();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder<double>(
            valueListenable: _backSlideOffset,
            child: Scaffold(
              backgroundColor: AppColors.background,
              body: itemsAsync.when(
                loading: () => const LoadingState(),
                error: (error, stack) => ErrorState(
                  message: context.l10n.itemsLoadError,
                  onRetry: () => ref.invalidate(itemsByListStreamProvider((
                    familyId: widget.shoppingList.familyId,
                    listId: widget.shoppingList.id,
                  ))),
                ),
                data: (items) => _buildContent(
                  items
                      .where((i) => !_pendingDeleteItemIds.contains(i.id))
                      .map((i) => _syncItemMetadata(
                            i,
                            tagsMap,
                            storeRenames,
                            allStores,
                          ))
                      .toList(),
                  allStores,
                  tagsMap,
                  storeRenames,
                ),
              ),
            ),
            builder: (context, offset, scaffoldChild) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Затемнение нижнего экрана при свайпе (iOS scrim)
                  if (offset > 0)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: ((1.0 - (offset / screenWidth)) * 0.12)
                              .clamp(0.0, 0.12),
                          child: const ColoredBox(color: Colors.black),
                        ),
                      ),
                    ),

                  // Экран списка со сдвигом вправо и тонкой границей без перестройки контента
                  Transform.translate(
                    offset: Offset(offset, 0),
                    child: DecoratedBox(
                      decoration: offset > 0
                          ? const BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: AppColors.outlineVariant,
                                  width: 1.0,
                                ),
                              ),
                            )
                          : const BoxDecoration(),
                      child: scaffoldChild,
                    ),
                  ),
                ],
              );
            },
          ),

          // Левая зона интерактивного свайпа "назад"
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 32,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: _onEdgeDragStart,
              onHorizontalDragUpdate: _onEdgeDragUpdate,
              onHorizontalDragEnd: _onEdgeDragEnd,
              onHorizontalDragCancel: _onEdgeDragCancel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    List<ShoppingItem> items,
    List<AppStore> allStores,
    Map<String, ItemTag> tagsMap,
    Map<String, String> storeRenames,
  ) {
    final currentUser = ref.watch(authStateProvider).value;
    final currency = ref.watch(currencyProvider);
    final familyMembers =
        ref.watch(familyMembersStreamProvider).value ?? const [];
    final isFiltered = _isFiltered(allStores);
    final visibleItems = _getVisibleItems(items, allStores, storeRenames);
    final normalizedSelectedStores = _normalizeSelectedStores(
      _selectedStoreKeys,
      storeRenames,
      allStores,
    );
    final effectiveQuickTag =
        _quickTag != null ? (tagsMap[_quickTag!.id] ?? _quickTag) : null;
    final effectiveQuickStoreName =
        (_quickStoreName != null && _quickStoreName!.isNotEmpty)
            ? resolveSyncedStoreKey(_quickStoreName!, storeRenames, allStores)
            : _quickStoreName;
    final pendingItems = visibleItems.where((item) => !item.isDone).toList();
    final purchasedItems = visibleItems.where((item) => item.isDone).toList();

    final unfilteredActiveItems = items
        .where((item) => !_pendingDeleteItemIds.contains(item.id))
        .toList();
    final unfilteredPendingCount =
        unfilteredActiveItems.where((item) => !item.isDone).length;
    final unfilteredPurchasedCount =
        unfilteredActiveItems.where((item) => item.isDone).length;

    if (unfilteredPendingCount > 0) {
      _hadUnpurchasedItems = true;
      _shouldCelebrateCompletion = false;
    } else if (unfilteredPurchasedCount > 0 && _hadUnpurchasedItems) {
      _hadUnpurchasedItems = false;
      _shouldCelebrateCompletion = true;
    }

    final pendingTotal = pendingItems.fold<double>(
      0.0,
      (sum, item) =>
          sum +
          (item.estimatedPrice != null
              ? item.estimatedPrice! * item.quantity
              : 0.0),
    );
    final purchasedTotal = purchasedItems.fold<double>(
      0.0,
      (sum, item) =>
          sum +
          (item.estimatedPrice != null
              ? item.estimatedPrice! * item.quantity
              : 0.0),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _dismissKeyboard,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: Builder(
                  builder: (context) {
                    final mediaQuery = MediaQuery.of(context);
                    return MediaQuery(
                      data: mediaQuery.copyWith(
                        padding: mediaQuery.padding.copyWith(
                          bottom: MediaQuery.paddingOf(context).bottom + 72.0,
                        ),
                      ),
                      child: CustomScrollView(
                        primary: false,
                        scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              physics: visibleItems.isEmpty
                  ? const NeverScrollableScrollPhysics()
                  : const SnappyBouncingScrollPhysics(),
              slivers: [
              SliverIgnorePointer(
                ignoring: _isInlineAddFocused,
                sliver: ShoppingListSliverAppBar(
                  shoppingList: widget.shoppingList,
                  onNavigateBack: _navigateBack,
                ),
              ),

              const SliverToBoxAdapter(
                child: SyncStatusBanner(),
              ),

              // Панель фильтрации и группировки Notion
              if (items.isNotEmpty)
                SliverToBoxAdapter(
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      ignoring: _isInlineAddFocused,
                      child: ShoppingListFilterBar(
                      items: items,
                      allStores: allStores,
                      currentGrouping: _currentGrouping,
                      onGroupingChanged: (mode) =>
                          setState(() => _currentGrouping = mode),
                      selectedStores: normalizedSelectedStores,
                      selectedTags: _selectedTagIds,
                      selectedAuthors: _selectedAuthors,
                      onStoresChanged: (stores) =>
                          setState(() => _selectedStoreKeys = stores),
                      onTagsChanged: (tags) =>
                          setState(() => _selectedTagIds = tags),
                      onAuthorsChanged: (authors) =>
                          setState(() => _selectedAuthors = authors),
                      onResetFilters: () {
                        setState(() {
                          _selectedStoreKeys = null;
                          _selectedTagIds = null;
                          _selectedAuthors = null;
                        });
                      },
                      totalListPrice: pendingTotal + purchasedTotal,
                    ),
                  ),
                  ),
                ),

              // Пустое состояние списка
              if (visibleItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewPadding.bottom + 84,
                    ),
                    child: isFiltered
                        ? EmptyState(
                            icon: Icons.filter_alt_off_outlined,
                            title: context.l10n.noFilterResultsTitle,
                            message: context.l10n.noFilterResultsPrompt,
                          )
                        : EmptyState(
                            imageAsset: MascotAssets.emptyBag,
                            title: context.l10n.emptyShoppingListTitle,
                            message: context.l10n.emptyShoppingListPrompt,
                          ),
                  ),
                )
              else ...[
                // Zone 1: К ПОКУПКЕ
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      16,
                      AppSpacing.screenPadding + 14,
                      8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.l10n.toBuySection,
                              style: AppTextStyles.bodyPrimary.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(${pendingItems.length})',
                              style: AppTextStyles.bodySecondary.copyWith(
                                color: AppColors.textTertiary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        if (pendingTotal > 0)
                          Flexible(
                            child: Tooltip(
                              message:
                                  '${context.l10n.estimatedTotal}: ${formatCurrencyExact(pendingTotal, currency: currency)}',
                              child: Text(
                                formatCurrencySmart(
                                  pendingTotal,
                                  currency: currency,
                                ),
                                style: AppTextStyles.price(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                if (pendingItems.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: EmptyState(
                        imageAsset: MascotAssets.allDone,
                        title: context.l10n.allPurchasedDone,
                        celebrate: _shouldCelebrateCompletion && !isFiltered,
                      ),
                    ),
                  )
                else
                  ..._buildGroupedSlivers(
                    pendingItems,
                    allStores,
                    storeRenames,
                    tagsMap,
                    currentUser,
                    familyMembers,
                  ),

                // Zone 2: КУПЛЕНО
                if (purchasedItems.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        16,
                        AppSpacing.screenPadding + 14,
                        8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.l10n.purchasedSection,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '(${purchasedItems.length})',
                                style: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          if (purchasedTotal > 0)
                            Flexible(
                              child: Tooltip(
                                message:
                                    '${context.l10n.estimatedTotal}: ${formatCurrencyExact(purchasedTotal, currency: currency)}',
                                child: Text(
                                  formatCurrencySmart(
                                    purchasedTotal,
                                    currency: currency,
                                  ),
                                  style: AppTextStyles.price(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textTertiary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    sliver: SliverImplicitlyAnimatedList<ShoppingItem>(
                      items: purchasedItems,
                      areItemsTheSame: (a, b) => a.id == b.id,
                      itemBuilder: (context, animation, item, index) {
                        final isFirst = index == 0;
                        final isLast = index == purchasedItems.length - 1;
                        return _buildItemTransition(
                          animation,
                          _buildDismissibleItemTile(
                            item,
                            isFirst,
                            isLast,
                            currentUser,
                            familyMembers,
                          ),
                        );
                      },
                    ),
                  ),
                ],

                // Нижний отступ под док быстрого ввода
                const SliverToBoxAdapter(
                  child: SizedBox(height: 110),
                ),
              ],
            ],
          ),
                    );
                  },
                ),
        ),
      ),
    ),
  ),

        // Умный док быстрого ввода в стиле Notion
        SmartActionDock(
          controller: _inlineAddController,
          focusNode: _inlineAddFocusNode,
          hasInlineText: _hasInlineText,
          isInlineAddFocused: _isInlineAddFocused,
          quickQuantity: _quickQuantity,
          quickStoreName: effectiveQuickStoreName,
          quickTag: effectiveQuickTag,
          onQuantityChanged: (qty) => setState(() => _quickQuantity = qty),
          onStoreChanged: (store) => setState(() => _quickStoreName = store),
          onTagChanged: (tag) => setState(() => _quickTag = tag),
          onResetAll: _resetQuickAdd,
          onQuickAdd: _quickAddText,
          onOpenFullForm: () => _addItem(
            mode: ItemInputMode.manual,
            initialName: _hasInlineText ? _inlineAddController.text : null,
          ),
        ),
      ],
    );
  }
}
