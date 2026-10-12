import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:animated_list_plus/transitions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/author_resolver.dart';
import '../../../core/utils/user_display_name.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/data/family_activity_repository.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/swipeable_shopping_item_tile.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/fields/tag_selector.dart';
import '../../components/popovers/notion_anchored_popover.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../item_form/controllers/item_form_controller.dart';
import '../item_form/item_form_screen.dart';
import 'widgets/notion_edit_list_dialog.dart';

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
    extends ConsumerState<SingleShoppingListScreen> {
  late final TextEditingController _inlineAddController;
  late final FocusNode _inlineAddFocusNode;
  bool _hasInlineText = false;
  bool _isInlineAddFocused = false;

  bool _isEditingListName = false;
  late final TextEditingController _listNameController;
  late final FocusNode _listNameFocusNode;

  int _quickQuantity = 1;
  String? _quickStoreName;
  ItemTag? _quickTag;

  Set<String>? _selectedStoreKeys;
  Set<String>? _selectedAuthors;
  Set<String>? _selectedTagIds;
  GroupingMode _currentGrouping = GroupingMode.none;
  final GlobalKey _groupingButtonKey = GlobalKey();
  final GlobalKey _filterButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _inlineAddController = TextEditingController();
    _inlineAddFocusNode = FocusNode();
    _inlineAddController.addListener(_onInlineTextChanged);
    _inlineAddFocusNode.addListener(_onInlineFocusChanged);

    _listNameController =
        TextEditingController(text: widget.shoppingList.name);
    _listNameFocusNode = FocusNode();
    _listNameFocusNode.addListener(_onListNameFocusChanged);
  }

  @override
  void dispose() {
    _listNameFocusNode.removeListener(_onListNameFocusChanged);
    _listNameController.dispose();
    _listNameFocusNode.dispose();
    _inlineAddFocusNode.removeListener(_onInlineFocusChanged);
    _inlineAddController.removeListener(_onInlineTextChanged);
    _inlineAddController.dispose();
    _inlineAddFocusNode.dispose();
    super.dispose();
  }

  void _onInlineFocusChanged() {
    if (_isInlineAddFocused != _inlineAddFocusNode.hasFocus) {
      setState(() => _isInlineAddFocused = _inlineAddFocusNode.hasFocus);
    }
  }

  void _onInlineTextChanged() {
    final hasText = _inlineAddController.text.trim().isNotEmpty;
    if (hasText != _hasInlineText) {
      setState(() => _hasInlineText = hasText);
    }
  }

  bool _isFiltered(List<AppStore> allStores) {
    if (_selectedStoreKeys != null && _selectedStoreKeys!.isNotEmpty) return true;
    if (_selectedAuthors != null && _selectedAuthors!.isNotEmpty) return true;
    if (_selectedTagIds != null && _selectedTagIds!.isNotEmpty) return true;
    return false;
  }

  List<ShoppingItem> _getVisibleItems(
    List<ShoppingItem> items,
    List<AppStore> allStores,
  ) {
    var filtered = List.of(items);

    if (_selectedStoreKeys != null && _selectedStoreKeys!.isNotEmpty) {
      filtered = filtered.where((item) {
        final key = item.storeKey.trim().toLowerCase();
        if (_selectedStoreKeys!.contains(key)) return true;
        if ((key == 'other' || key == 'другой') &&
            _selectedStoreKeys!.contains('other')) {
          return true;
        }
        return false;
      }).toList();
    }

    if (_selectedAuthors != null && _selectedAuthors!.isNotEmpty) {
      filtered = filtered.where((item) => _selectedAuthors!.contains(item.addedBy)).toList();
    }

    if (_selectedTagIds != null && _selectedTagIds!.isNotEmpty) {
      filtered = filtered.where((item) {
        final tagKey = (item.tagId == null || item.tagId!.isEmpty) ? '' : item.tagId!;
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
    ref.read(activeShoppingListProvider.notifier).clear();
  }

  void _onListNameFocusChanged() {
    if (!_listNameFocusNode.hasFocus && _isEditingListName) {
      _saveEditedListName();
    }
  }

  Future<void> _saveEditedListName() async {
    final currentList =
        ref.read(activeShoppingListProvider) ?? widget.shoppingList;
    final newName = _listNameController.text.trim();
    if (newName.isEmpty || newName == currentList.name) {
      _listNameController.text = currentList.name;
      if (mounted) {
        setState(() => _isEditingListName = false);
      }
      return;
    }

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: newName,
        icon: currentList.emoji,
      );
      final updatedList = currentList.copyWith(name: newName);
      ref.read(activeShoppingListProvider.notifier).selectList(updatedList);
      if (mounted) {
        setState(() => _isEditingListName = false);
        showAppSnackBar(context, context.l10n.listUpdated);
      }
    } catch (_) {
      if (mounted) {
        _listNameController.text = currentList.name;
        setState(() => _isEditingListName = false);
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
  }

  Future<void> _showListIconPicker(ShoppingList currentList) async {
    final selectedIcon = await NotionIconPickerDialog.show(
      context,
      initialIcon: currentList.emoji,
    );
    if (selectedIcon == null || selectedIcon == currentList.emoji || !mounted) return;

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: currentList.name,
        icon: selectedIcon,
      );
      final updatedList = currentList.copyWith(emoji: selectedIcon);
      ref.read(activeShoppingListProvider.notifier).selectList(updatedList);
      if (mounted) {
        showAppSnackBar(context, context.l10n.listUpdated);
      }
    } catch (_) {}
  }

  Future<void> _toggleItem(ShoppingItem item) async {
    final repo = ref.read(itemsRepositoryProvider);

    try {
      await repo.toggleDone(item);

      final userProfile = ref.read(authStateProvider).value;
      final familyId = widget.shoppingList.familyId;
      if (userProfile != null && familyId.isNotEmpty) {
        final authorName = resolveDisplayName(userProfile);

        ref.read(familyActivityRepositoryProvider).logItemStatusChanged(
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

  Future<void> _quickAddText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    final repo = ref.read(itemsRepositoryProvider);
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);

    final defaultStoreKey = (_selectedStoreKeys != null && _selectedStoreKeys!.length == 1)
        ? _selectedStoreKeys!.first
        : 'walmart';

    final effectiveStoreKey = _quickStoreName ?? defaultStoreKey;
    final effectiveQuantity = _quickQuantity;
    final effectiveTag = _quickTag;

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
      currency: 'USD',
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
        ref.read(familyActivityRepositoryProvider).logItemAdded(
              familyId: familyId,
              item: newItem.copyWith(id: docId),
              authorId: userProfile.uid,
              authorName: authorName,
              authorAvatarIndex: userProfile.avatarIndex ?? 0,
            );
      }
      HapticFeedback.lightImpact();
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
          _storeTypeToKey(result['store'] as StoreType? ?? StoreType.walmart),
      tagId: result['tagId'] as String?,
      tagName: result['tagName'] as String?,
      tagColor: result['tagColor'] as int?,
      estimatedPrice: (result['price'] as num?)?.toDouble(),
      currency: 'USD',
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
        ref.read(familyActivityRepositoryProvider).logItemAdded(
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
    final result = await ItemFormScreen.show(
      context,
      initialMode: mode,
      initialName: initialName,
      initialQuantity: _quickQuantity > 1 ? _quickQuantity : null,
      initialStoreKey: _quickStoreName,
      initialTag: _quickTag,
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

    // Multivariable item detection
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
        final store = itemMap['store'] as StoreType? ?? StoreType.walmart;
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
            storeKey: _storeTypeToKey(store),
            tagId: tagId,
            tagName: tagName,
            tagColor: tagColor,
            estimatedPrice: price,
            currency: 'USD',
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
            ref.read(familyActivityRepositoryProvider).logItemAdded(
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
          _storeTypeToKey(result['store'] as StoreType),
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

        ref.read(familyActivityRepositoryProvider).logItemEdited(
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

  Widget _buildNotionFilterAndGroupBar(
    BuildContext context,
    List<ShoppingItem> items,
    List<AppStore> allStores, {
    double totalListPrice = 0.0,
  }) {
    // 1. Grouping label
    final groupingLabel = switch (_currentGrouping) {
      GroupingMode.none => context.l10n.groupingNoGroups,
      GroupingMode.tag => context.l10n.groupingByTags,
      GroupingMode.store => context.l10n.groupingByStores,
    };

    // 2. Active filters count
    int activeFiltersCount = 0;
    if (_selectedStoreKeys != null && _selectedStoreKeys!.isNotEmpty) {
      activeFiltersCount += _selectedStoreKeys!.length;
    }
    if (_selectedTagIds != null && _selectedTagIds!.isNotEmpty) {
      activeFiltersCount += _selectedTagIds!.length;
    }
    if (_selectedAuthors != null && _selectedAuthors!.isNotEmpty) {
      activeFiltersCount += _selectedAuthors!.length;
    }
    final hasActiveFilters = activeFiltersCount > 0;

    final filtersLabel = hasActiveFilters
        ? context.l10n.filterCountLabel(activeFiltersCount)
        : context.l10n.filter;

    return Container(
      height: 38,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Row(
        children: [
          // 1. Grouping dropdown pill (opens Notion Anchored Popover)
          _buildNotionDropdownPill<GroupingMode>(
            anchorKey: _groupingButtonKey,
            icon: _currentGrouping != GroupingMode.none
                ? Icons.grid_view_rounded
                : Icons.format_list_bulleted_rounded,
            label: groupingLabel,
            isActive: _currentGrouping != GroupingMode.none,
            items: [
              NotionDropdownMenuItem(
                value: GroupingMode.none,
                title: context.l10n.groupingNoGrouping,
                icon: Icons.format_list_bulleted_rounded,
                isSelected: _currentGrouping == GroupingMode.none,
              ),
              NotionDropdownMenuItem(
                value: GroupingMode.tag,
                title: context.l10n.groupingByTags,
                icon: Icons.local_offer_outlined,
                isSelected: _currentGrouping == GroupingMode.tag,
              ),
              NotionDropdownMenuItem(
                value: GroupingMode.store,
                title: context.l10n.groupingByStores,
                icon: Icons.storefront_outlined,
                isSelected: _currentGrouping == GroupingMode.store,
              ),
            ],
            onSelected: (mode) => setState(() => _currentGrouping = mode),
            onClear: _currentGrouping != GroupingMode.none
                ? () => setState(() => _currentGrouping = GroupingMode.none)
                : null,
          ),
          const SizedBox(width: 8),

          // 2. Filter pill (opens Notion Anchored Popover)
          Container(
            key: _filterButtonKey,
            height: 32,
            decoration: BoxDecoration(
              color: hasActiveFilters
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: hasActiveFilters
                    ? AppColors.primary
                    : AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () =>
                      _showNotionFilterPopover(context, items, allStores),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 9,
                      right: hasActiveFilters ? 3 : 8,
                      top: 5,
                      bottom: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 14,
                          color: hasActiveFilters
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          filtersLabel,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: hasActiveFilters
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: hasActiveFilters
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: hasActiveFilters
                              ? AppColors.primary
                              : AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (hasActiveFilters)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedStoreKeys = null;
                        _selectedTagIds = null;
                        _selectedAuthors = null;
                      });
                    },
                    child: const Padding(
                      padding: EdgeInsets.only(left: 2, right: 8),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (totalListPrice > 0) ...[
            const Spacer(),
            Tooltip(
              message: context.l10n.estimatedTotal,
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.functions_rounded,
                      size: 13,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '≈ \$${totalListPrice.toStringAsFixed(2)}',
                      style: AppTextStyles.labelMedium.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showNotionFilterPopover(
    BuildContext context,
    List<ShoppingItem> items,
    List<AppStore> allStores,
  ) {
    final renderBox =
        _filterButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final buttonOffset =
        renderBox?.localToGlobal(Offset.zero) ?? const Offset(120, 100);
    final buttonSize = renderBox?.size ?? const Size(100, 32);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Filters',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 140),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            alignment: Alignment.topLeft,
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, anim1, anim2) {
        final screenWidth = MediaQuery.of(ctx).size.width;
        final screenHeight = MediaQuery.of(ctx).size.height;
        const popoverWidth = 280.0;
        final left = math.max(
          12.0,
          math.min(buttonOffset.dx, screenWidth - popoverWidth - 12.0),
        );
        final top = buttonOffset.dy + buttonSize.height + 4;
        final maxHeight = math.max(220.0, screenHeight - top - 32.0);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ),
            Positioned(
              left: left,
              top: top,
              width: math.min(popoverWidth, screenWidth - 24.0),
              child: _NotionFilterPopover(
                items: items,
                allStores: allStores,
                maxHeight: maxHeight,
                selectedStores: _selectedStoreKeys,
                selectedTags: _selectedTagIds,
                selectedAuthors: _selectedAuthors,
                onStoresChanged: (stores) {
                  setState(() => _selectedStoreKeys = stores);
                },
                onTagsChanged: (tags) {
                  setState(() => _selectedTagIds = tags);
                },
                onAuthorsChanged: (authors) {
                  setState(() => _selectedAuthors = authors);
                },
                onResetAll: () {
                  setState(() {
                    _selectedStoreKeys = null;
                    _selectedTagIds = null;
                    _selectedAuthors = null;
                  });
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNotionDropdownPill<T>({
    required IconData icon,
    required String label,
    required bool isActive,
    required List<PopupMenuEntry<T>> Function(BuildContext) itemBuilder,
    required ValueChanged<T> onSelected,
    VoidCallback? onClear,
  }) {
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? AppColors.primary : AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Theme(
            data: Theme.of(context).copyWith(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
            child: PopupMenuButton<T>(
              tooltip: '',
              elevation: 6,
              shadowColor: Colors.black.withValues(alpha: 0.18),
              color: AppColors.background,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(
                  color: AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              position: PopupMenuPosition.under,
              padding: EdgeInsets.zero,
              itemBuilder: itemBuilder,
              onSelected: onSelected,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 9,
                  right: onClear != null ? 3 : 8,
                  top: 5,
                  bottom: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 14,
                      color: isActive
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isActive
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: isActive
                          ? AppColors.primary
                          : AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onClear != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onClear();
              },
              child: const Padding(
                padding: EdgeInsets.only(left: 2, right: 8),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  PopupMenuItem<T> _buildNotionMenuItem<T>({
    required T value,
    required String title,
    IconData? icon,
    Widget? leading,
    int? count,
    required bool isSelected,
  }) {
    return PopupMenuItem<T>(
      value: value,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (leading != null) ...[
            leading,
            const SizedBox(width: 10),
          ] else if (icon != null) ...[
            Icon(
              icon,
              size: 16,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.bodyPrimary.copyWith(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 6),
            Text(
              '($count)',
              style: AppTextStyles.bodySecondary.copyWith(
                fontSize: 11.5,
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (isSelected) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.check_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ],
      ),
    );
  }

  IconData _resolveAuthorIcon(ShoppingItem item) {
    final currentUser = ref.watch(authStateProvider).value;
    final familyMembers =
        ref.watch(familyMembersStreamProvider).value ?? const [];
    final avatarIndex = resolveItemAuthorAvatarIndex(
      item: item,
      currentUser: currentUser,
      familyMembers: familyMembers,
    );
    return AppAvatars.getAvatarIcon(avatarIndex);
  }


  List<Widget> _buildGroupedSlivers(List<ShoppingItem> items, List<AppStore> allStores) {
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
              return SizeFadeTransition(
                sizeFraction: 0.7,
                curve: Curves.easeInOut,
                animation: animation,
                child: _buildDismissibleItemTile(item, isFirst, isLast),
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
        final key = item.storeKey;
        groups.putIfAbsent(key, () => []).add(item);
      }
    }

    final sortedKeys = groups.keys.toList()..sort((a, b) {
      if (a.isEmpty) return 1;
      if (b.isEmpty) return -1;
      return a.compareTo(b);
    });

    return sortedKeys.map((key) {
      final groupItems = groups[key]!;
      String groupTitle = '';
      Color groupColor = AppColors.primary;

      if (_currentGrouping == GroupingMode.tag) {
        if (key.isEmpty) {
          groupTitle = context.l10n.untagged;
          groupColor = AppColors.textTertiary;
        } else {
          groupTitle = groupItems.first.tagName ?? 'Тег';
          if (groupItems.first.tagColor != null) {
            groupColor = Color(groupItems.first.tagColor!);
          }
        }
      } else {
        if (key.isEmpty) {
          groupTitle = context.l10n.untagged; // 'Без магазина' ideally
          groupColor = AppColors.textTertiary;
        } else {
          final store = allStores.firstWhere((s) => s.id == key, orElse: () => AppStore.custom('Магазин'));
          groupTitle = store.name;
          if (store.colorValue != null) {
            groupColor = Color(store.colorValue!);
          }
        }
      }

      return SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: false,
            delegate: _GroupHeaderDelegate(
              title: groupTitle,
              color: groupColor,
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
              return SizeFadeTransition(
                sizeFraction: 0.7,
                curve: Curves.easeInOut,
                animation: animation,
                child: _buildDismissibleItemTile(item, isFirst, isLast),
              );
            },
          ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
        ],
      );
    }).toList();
  }

  Widget _buildDismissibleItemTile(ShoppingItem item, bool isFirst, bool isLast) {
    return SwipeableShoppingItemTile(
      key: ValueKey(item.id),
      item: item,
      isFirst: isFirst,
      isLast: isLast,
      authorIcon: _resolveAuthorIcon(item),
      onToggle: () => _toggleItem(item),
      onDelete: () async {
        final confirmed = await showAppConfirmDialog(
          context,
          title: context.l10n.deleteItemDialogTitle,
          message: '"${item.name}" ${context.l10n.deleteItemDialogMessage}',
          confirmLabel: context.l10n.deleteAction,
          cancelLabel: context.l10n.cancel,
          isDestructive: true,
        );
        if (confirmed == true) {
          final repo = ref.read(itemsRepositoryProvider);
          final finalFamilyId = widget.shoppingList.familyId;
          await repo.deleteItem(
            item.id,
            familyId: finalFamilyId,
          );

          final userProfile = ref.read(authStateProvider).value;
          if (userProfile != null && finalFamilyId.isNotEmpty) {
            final authorName = resolveDisplayName(userProfile);

            ref.read(familyActivityRepositoryProvider).logItemDeleted(
                  familyId: finalFamilyId,
                  itemName: item.name,
                  authorId: userProfile.uid,
                  authorName: authorName,
                  authorAvatarIndex: userProfile.avatarIndex ?? 0,
                );
          }
        }
      },
      onTap: () => _editItem(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allStores = ref.watch(allStoresProvider);
    final itemsAsync = ref.watch(itemsByListStreamProvider((
      familyId: widget.shoppingList.familyId,
      listId: widget.shoppingList.id,
    )));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _navigateBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: itemsAsync.when(
          loading: () => const LoadingState(),
          error: (error, stack) => ErrorState(
            message: 'Error loading items',
            onRetry: () => ref.invalidate(itemsByListStreamProvider((
              familyId: widget.shoppingList.familyId,
              listId: widget.shoppingList.id,
            ))),
          ),
          data: (items) => _buildContent(items, allStores),
        ),
      ),
    );
  }

  Widget _buildContent(List<ShoppingItem> items, List<AppStore> allStores) {
    final isFiltered = _isFiltered(allStores);
    final visibleItems = _getVisibleItems(items, allStores);
    final pendingItems = visibleItems.where((item) => !item.isDone).toList();
    final purchasedItems = visibleItems.where((item) => item.isDone).toList();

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
      children: [
        Positioned.fill(
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverAppBar(
                leading: SpringyButton(
                  scaleDown: 0.88,
                  onTap: _navigateBack,
                  child: Container(
                    margin: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                      
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                leadingWidth: 52,
                title: Builder(
                  builder: (context) {
                    final current = ref.watch(activeShoppingListProvider) ??
                        widget.shoppingList;
                    if (!_isEditingListName &&
                        _listNameController.text != current.name) {
                      _listNameController.text = current.name;
                    }

                    if (_isEditingListName) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ListIconResolver.resolve(current.emoji),
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: TextField(
                              controller: _listNameController,
                              focusNode: _listNameFocusNode,
                              autofocus: true,
                              style: AppTextStyles.headlineSmall,
                              textAlign: TextAlign.center,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 4),
                                filled: false,
                                fillColor: Colors.transparent,
                                border: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                                enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              onSubmitted: (_) => _saveEditedListName(),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: const Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                            onPressed: _saveEditedListName,
                          ),
                        ],
                      );
                    }

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SpringyButton(
                          scaleDown: 0.90,
                          onTap: () => _showListIconPicker(current),
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Icon(
                              ListIconResolver.resolve(current.emoji),
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _isEditingListName = true);
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                _listNameFocusNode.requestFocus();
                                _listNameController.selection = TextSelection(
                                  baseOffset: 0,
                                  extentOffset:
                                      _listNameController.text.length,
                                );
                              });
                            },
                            child: Text(
                              current.name,
                              style: AppTextStyles.headlineSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            setState(() => _isEditingListName = true);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _listNameFocusNode.requestFocus();
                              _listNameController.selection = TextSelection(
                                baseOffset: 0,
                                extentOffset:
                                    _listNameController.text.length,
                              );
                            });
                          },
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                centerTitle: true,
                backgroundColor: AppColors.background,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                floating: false,
                snap: false,
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1.0),
                  child: Divider(
                    height: 1.0,
                    thickness: 1.0,
                    color: AppColors.divider,
                  ),
                ),
              ),

              // Notion Filter & Group Toolbar
              SliverToBoxAdapter(
                child: _buildNotionFilterAndGroupBar(
                  context,
                  items,
                  allStores,
                  totalListPrice: pendingTotal + purchasedTotal,
                ),
              ),

              // Empty list state
              if (visibleItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: isFiltered
                      ? EmptyState(
                          icon: Icons.filter_alt_off_outlined,
                          title: context.l10n.noFilterResultsTitle,
                          message: context.l10n.noFilterResultsPrompt,
                        )
                      : EmptyState(
                          // TODO: Заглушка для состояния 2 (Созданный список пуст)
                          imageWidget: const Placeholder(fallbackHeight: 140, fallbackWidth: 140, color: Colors.grey),
                          icon: null,
                          title: context.l10n.emptyShoppingListTitle,
                          message: context.l10n.emptyShoppingListPrompt,
                        ),
                )
              else ...[
                // Zone 1: TO BUY
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      16,
                      AppSpacing.screenPadding,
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
                                fontSize: 13.5,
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
                          Text(
                            '≈ \$${pendingTotal.toStringAsFixed(2)}',
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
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
                        // TODO: Заглушка для состояния 3 (Все запланированные товары куплены)
                        imageWidget: const Placeholder(fallbackHeight: 140, fallbackWidth: 140, color: Colors.grey),
                        icon: null,
                        title: context.l10n.allPurchasedDone,
                      ),
                    ),
                  )
                else
                  ..._buildGroupedSlivers(pendingItems, allStores),

                // Zone 2: PURCHASED
                if (purchasedItems.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        16,
                        AppSpacing.screenPadding,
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
                                  fontSize: 13.5,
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
                            Text(
                              '≈ \$${purchasedTotal.toStringAsFixed(2)}',
                              style: AppTextStyles.bodySecondary.copyWith(
                                color: AppColors.textTertiary,
                                fontWeight: FontWeight.w500,
                                fontSize: 12.5,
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
                        return SizeFadeTransition(
                          sizeFraction: 0.7,
                          curve: Curves.easeInOut,
                          animation: animation,
                          child: _buildDismissibleItemTile(item, isFirst, isLast),
                        );
                      },
                    ),
                  ),
                ],

                // Bottom padding for smart action bar
                const SliverToBoxAdapter(
                  child: SizedBox(height: 90),
                ),
              ],
            ],
          ),
        ),

        // Smart Inline Action Bar (Notion Style)
        _buildSmartActionBar(context),
      ],
    );
  }

  Widget _buildSmartActionBar(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final showQuickChips = _isInlineAddFocused ||
        _hasInlineText ||
        _quickQuantity > 1 ||
        _quickTag != null ||
        _quickStoreName != null;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.background.withValues(alpha: 0.0),
              AppColors.background.withValues(alpha: 0.85),
              AppColors.background,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          bottomInset > 0
              ? bottomInset + 8
              : math.max(12.0, bottomPadding + 6),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Панель быстрых атрибутов (чипы) над строкой ввода
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: showQuickChips
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildQuickAttributeChips(context),
                    )
                  : const SizedBox.shrink(),
            ),

            // Основная строка ввода (48 px)
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.outlineVariant, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Левая акцентная иконка добавления
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Поле ввода: высота ровно 28 px, идеально отцентрировано
                  Expanded(
                    child: Center(
                      child: SizedBox(
                        height: 28,
                        child: TextField(
                          controller: _inlineAddController,
                          focusNode: _inlineAddFocusNode,
                          textInputAction: TextInputAction.done,
                          textAlignVertical: TextAlignVertical.center,
                          cursorHeight: 19,
                          cursorWidth: 1.8,
                          cursorRadius: const Radius.circular(1),
                          cursorColor: AppColors.textPrimary,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontSize: 15.0,
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 4),
                            hintText: context.l10n.addItemButton,
                            hintStyle: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.textTertiary,
                              fontSize: 15.0,
                              height: 1.3,
                            ),
                            border: InputBorder.none,
                          ),
                          onSubmitted: (val) {
                            if (val.trim().isNotEmpty) {
                              _quickAddText(val);
                              _inlineAddController.clear();
                              _inlineAddFocusNode.requestFocus();
                            }
                          },
                        ),
                      ),
                    ),
                  ),

                  // Правый блок действий
                  if (_hasInlineText) ...[
                    // Кнопка разворота в полную форму с уже введенным текстом и параметрами
                    _buildActionIconButton(
                      icon: Icons.open_in_new_rounded,
                      tooltip: 'Детали',
                      onTap: () => _addItem(
                        mode: ItemInputMode.manual,
                        initialName: _inlineAddController.text,
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Кнопка быстрого добавления в спокойном Notion-стиле (темный круг)
                    SpringyButton(
                      scaleDown: 0.90,
                      onTap: () {
                        final text = _inlineAddController.text;
                        if (text.trim().isNotEmpty) {
                          _quickAddText(text);
                          _inlineAddController.clear();
                          _inlineAddFocusNode.requestFocus();
                        }
                      },
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: Center(
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: AppColors.textPrimary,
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.arrow_upward_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Полная форма добавления товара в стиле Notion
                    _buildActionIconButton(
                      icon: Icons.open_in_full_rounded,
                      tooltip: context.l10n.addItemTitle,
                      onTap: () => _addItem(mode: ItemInputMode.manual),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAttributeChips(BuildContext context) {
    final isRussian =
        Localizations.localeOf(context).languageCode.startsWith('ru');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          // 1. Чип количества [ -  N шт  + ]
          Container(
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _quickQuantity > 1
                    ? AppColors.primary
                    : AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpringyButton(
                  scaleDown: 0.85,
                  onTap: _quickQuantity > 1
                      ? () {
                          HapticFeedback.selectionClick();
                          setState(() => _quickQuantity--);
                        }
                      : null,
                  child: Container(
                    width: 26,
                    height: 28,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.remove_rounded,
                      size: 14,
                      color: _quickQuantity > 1
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    '$_quickQuantity ${isRussian ? 'шт' : 'pcs'}',
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight:
                          _quickQuantity > 1 ? FontWeight.w700 : FontWeight.w500,
                      color: _quickQuantity > 1
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                SpringyButton(
                  scaleDown: 0.85,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _quickQuantity++);
                  },
                  child: Container(
                    width: 26,
                    height: 28,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_rounded,
                      size: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // 2. Чип выбора магазина
          SpringyButton(
            scaleDown: 0.92,
            onTap: () {
              final customStores = ref.read(customStoresProvider);
              StoreSelector.showStorePicker(
                context,
                currentStore: _quickStoreName != null
                    ? ItemFormController.storeKeyToType(_quickStoreName!)
                    : StoreType.walmart,
                currentStoreName: _quickStoreName,
                customStores: customStores,
                onSelect: (type) {
                  setState(() => _quickStoreName = type.name);
                },
                onSelectName: (name) {
                  setState(() => _quickStoreName = name);
                },
              );
            },
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: _quickStoreName != null
                    ? AppColors.primary.withValues(alpha: 0.10)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _quickStoreName != null
                      ? AppColors.primary
                      : AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 14,
                    color: _quickStoreName != null
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _quickStoreName ?? (isRussian ? 'Магазин' : 'Store'),
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight: _quickStoreName != null
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _quickStoreName != null
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (_quickStoreName != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _quickStoreName = null);
                      },
                      child: const Padding(
                        padding: EdgeInsets.only(left: 2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 3. Чип выбора тега / категории
          SpringyButton(
            scaleDown: 0.92,
            onTap: () {
              final tags = ref.read(customTagsProvider);
              TagSelector.showTagPicker(
                context,
                currentTag: _quickTag,
                availableTags: tags,
                onSelect: (tag) => setState(() => _quickTag = tag),
              );
            },
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: _quickTag != null
                    ? Color(_quickTag!.colorValue).withValues(alpha: 0.12)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _quickTag != null
                      ? Color(_quickTag!.colorValue)
                      : AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    size: 13,
                    color: _quickTag != null
                        ? Color(_quickTag!.colorValue)
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _quickTag?.name ?? (isRussian ? 'Категория' : 'Category'),
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight: _quickTag != null
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _quickTag != null
                          ? Color(_quickTag!.colorValue)
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (_quickTag != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _quickTag = null);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: Color(_quickTag!.colorValue),
                        ),
                      ),
                    )
                  else
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return SpringyButton(
      scaleDown: 0.88,
      onTap: onTap,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Center(
          child: Icon(
            icon,
            size: 19,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

enum GroupingMode { none, tag, store }




class _GroupHeaderDelegate extends SliverPersistentHeaderDelegate {
  _GroupHeaderDelegate({
    required this.title,
    required this.color,
    required this.itemCount,
  });

  final String title;
  final Color color;
  final int itemCount;

  @override
  double get minExtent => 38.0;
  @override
  double get maxExtent => 38.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
        vertical: 8.0,
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTextStyles.bodyPrimary.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '($itemCount)',
            style: AppTextStyles.bodySecondary.copyWith(
              color: AppColors.textTertiary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GroupHeaderDelegate oldDelegate) {
    return title != oldDelegate.title ||
        color != oldDelegate.color ||
        itemCount != oldDelegate.itemCount;
  }
}

class _NotionFilterPopover extends ConsumerStatefulWidget {
  const _NotionFilterPopover({
    required this.items,
    required this.allStores,
    required this.maxHeight,
    this.selectedStores,
    this.selectedTags,
    this.selectedAuthors,
    required this.onStoresChanged,
    required this.onTagsChanged,
    required this.onAuthorsChanged,
    required this.onResetAll,
  });

  final List<ShoppingItem> items;
  final List<AppStore> allStores;
  final double maxHeight;
  final Set<String>? selectedStores;
  final Set<String>? selectedTags;
  final Set<String>? selectedAuthors;
  final ValueChanged<Set<String>?> onStoresChanged;
  final ValueChanged<Set<String>?> onTagsChanged;
  final ValueChanged<Set<String>?> onAuthorsChanged;
  final VoidCallback onResetAll;

  @override
  ConsumerState<_NotionFilterPopover> createState() =>
      _NotionFilterPopoverState();
}

class _FilterStoreItem {
  final String key;
  final String name;
  final String? iconName;
  final int count;

  const _FilterStoreItem({
    required this.key,
    required this.name,
    this.iconName,
    required this.count,
  });
}

class _NotionFilterPopoverState extends ConsumerState<_NotionFilterPopover> {
  late Set<String>? _stores;
  late Set<String>? _tags;
  late Set<String>? _authors;

  @override
  void initState() {
    super.initState();
    _stores = widget.selectedStores != null
        ? Set<String>.from(widget.selectedStores!)
        : null;
    _tags = widget.selectedTags != null
        ? Set<String>.from(widget.selectedTags!)
        : null;
    _authors = widget.selectedAuthors != null
        ? Set<String>.from(widget.selectedAuthors!)
        : null;
  }

  void _toggleStore(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      final current =
          _stores != null ? Set<String>.from(_stores!) : <String>{};
      if (current.contains(key)) {
        current.remove(key);
      } else {
        current.add(key);
      }
      _stores = current.isEmpty ? null : current;
    });
    widget.onStoresChanged(_stores);
  }

  void _clearStores() {
    HapticFeedback.selectionClick();
    setState(() => _stores = null);
    widget.onStoresChanged(null);
  }

  void _toggleTag(String tagId) {
    HapticFeedback.selectionClick();
    setState(() {
      final current =
          _tags != null ? Set<String>.from(_tags!) : <String>{};
      if (current.contains(tagId)) {
        current.remove(tagId);
      } else {
        current.add(tagId);
      }
      _tags = current.isEmpty ? null : current;
    });
    widget.onTagsChanged(_tags);
  }

  void _clearTags() {
    HapticFeedback.selectionClick();
    setState(() => _tags = null);
    widget.onTagsChanged(null);
  }

  void _toggleAuthor(String author) {
    HapticFeedback.selectionClick();
    setState(() {
      final current =
          _authors != null ? Set<String>.from(_authors!) : <String>{};
      if (current.contains(author)) {
        current.remove(author);
      } else {
        current.add(author);
      }
      _authors = current.isEmpty ? null : current;
    });
    widget.onAuthorsChanged(_authors);
  }

  void _clearAuthors() {
    HapticFeedback.selectionClick();
    setState(() => _authors = null);
    widget.onAuthorsChanged(null);
  }

  void _resetAll() {
    HapticFeedback.selectionClick();
    setState(() {
      _stores = null;
      _tags = null;
      _authors = null;
    });
    widget.onResetAll();
  }

  @override
  Widget build(BuildContext context) {
    final hasActive = (_stores != null && _stores!.isNotEmpty) ||
        (_tags != null && _tags!.isNotEmpty) ||
        (_authors != null && _authors!.isNotEmpty);

    // 1. Available Stores (ONLY stores that actually exist on items in this list!)
    final storeCountMap = <String, int>{};
    for (final item in widget.items) {
      final key = item.storeKey.trim().toLowerCase();
      final canonicalKey = (key == 'другой') ? 'other' : key;
      storeCountMap[canonicalKey] = (storeCountMap[canonicalKey] ?? 0) + 1;
    }

    final availableStores = <_FilterStoreItem>[];
    final handledStoreKeys = <String>{};

    for (final store in widget.allStores) {
      final key = store.id.trim().toLowerCase();
      final canonicalKey = (key == 'другой') ? 'other' : key;
      final count = storeCountMap[canonicalKey] ?? 0;
      if (count > 0 && !handledStoreKeys.contains(canonicalKey)) {
        availableStores.add(_FilterStoreItem(
          key: canonicalKey,
          name: store.name,
          iconName: store.iconName,
          count: count,
        ));
        handledStoreKeys.add(canonicalKey);
      }
    }

    for (final item in widget.items) {
      final rawKey = item.storeKey.trim();
      final key = rawKey.toLowerCase();
      final canonicalKey = (key == 'другой') ? 'other' : key;
      if (rawKey.isNotEmpty && !handledStoreKeys.contains(canonicalKey)) {
        final count = storeCountMap[canonicalKey] ?? 0;
        if (count > 0) {
          availableStores.add(_FilterStoreItem(
            key: canonicalKey,
            name: rawKey,
            iconName: 'store',
            count: count,
          ));
          handledStoreKeys.add(canonicalKey);
        }
      }
    }

    // 2. Available Tags (ONLY tags that actually exist on items in this list!)
    final allTags = ref.watch(customTagsProvider);
    final allTagsMap = {for (final t in allTags) t.id: t};

    final tagCountMap = <String, int>{};
    final customTagMap = <String, ItemTag>{};

    for (final item in widget.items) {
      final tagId = item.tagId?.trim();
      if (tagId != null && tagId.isNotEmpty) {
        tagCountMap[tagId] = (tagCountMap[tagId] ?? 0) + 1;
        if (!allTagsMap.containsKey(tagId) && !customTagMap.containsKey(tagId)) {
          customTagMap[tagId] = ItemTag(
            id: tagId,
            name: item.tagName ?? tagId,
            colorValue: item.tagColor ?? ItemTag.presetColorValues.first,
          );
        }
      }
    }

    final availableTags = <ItemTag>[];
    for (final tagId in tagCountMap.keys) {
      final tag = allTagsMap[tagId] ?? customTagMap[tagId];
      if (tag != null) {
        availableTags.add(tag);
      }
    }
    availableTags.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final noTagCount = widget.items
        .where((i) => i.tagId == null || i.tagId!.trim().isEmpty)
        .length;

    // 3. Available Authors (ONLY authors who have items in this list!)
    final authorCounts = <String, int>{};
    for (final item in widget.items) {
      final name = item.addedBy.trim();
      if (name.isNotEmpty) {
        authorCounts[name] = (authorCounts[name] ?? 0) + 1;
      }
    }
    final authorsList = authorCounts.keys.toList()..sort();

    final hasStoresSection = availableStores.isNotEmpty;
    final hasTagsSection = availableTags.isNotEmpty || (noTagCount > 0 && availableTags.isNotEmpty);
    final hasAuthorsSection = authorsList.isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.outlineVariant, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Popover Header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 10, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    context.l10n.filter,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (hasActive)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _resetAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          context.l10n.filterResetAll,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),

            // Scrollable Sections
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // SECTION 1: STORES
                    if (hasStoresSection) ...[
                      _buildSectionHeader(
                        title: context.l10n.filterSectionStores,
                        activeCount: _stores?.length ?? 0,
                        onClear: _stores != null ? _clearStores : null,
                      ),
                      for (final store in availableStores)
                        _buildItemRow(
                          title: store.name,
                          count: store.count,
                          isChecked: _stores != null && _stores!.contains(store.key),
                          leading: Icon(
                            StoreIcons.getIcon(store.iconName),
                            size: 14,
                            color: (_stores != null && _stores!.contains(store.key))
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          onTap: () => _toggleStore(store.key),
                        ),
                    ],

                    // SECTION 2: TAGS
                    if (hasTagsSection) ...[
                      if (hasStoresSection)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            indent: 10,
                            endIndent: 10,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                      _buildSectionHeader(
                        title: context.l10n.filterSectionTags,
                        activeCount: _tags?.length ?? 0,
                        onClear: _tags != null ? _clearTags : null,
                      ),
                      for (final tag in availableTags) ...[
                        () {
                          final isChecked =
                              _tags != null && _tags!.contains(tag.id);
                          final count = tagCountMap[tag.id] ?? 0;
                          return _buildItemRow(
                            title: tag.name,
                            count: count,
                            isChecked: isChecked,
                            leading: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: tag.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            onTap: () => _toggleTag(tag.id),
                          );
                        }(),
                      ],
                      if (noTagCount > 0)
                        _buildItemRow(
                          title: context.l10n.filterNoTag,
                          count: noTagCount,
                          isChecked: _tags != null && _tags!.contains(''),
                          leading: const Icon(
                            Icons.label_off_outlined,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                          onTap: () => _toggleTag(''),
                        ),
                    ],

                    // SECTION 3: AUTHORS
                    if (hasAuthorsSection) ...[
                      if (hasStoresSection || hasTagsSection)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            indent: 10,
                            endIndent: 10,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                      _buildSectionHeader(
                        title: context.l10n.filterSectionAuthors,
                        activeCount: _authors?.length ?? 0,
                        onClear: _authors != null ? _clearAuthors : null,
                      ),
                      for (final author in authorsList) ...[
                        () {
                          final isChecked =
                              _authors != null && _authors!.contains(author);
                          final count = authorCounts[author] ?? 0;
                          return _buildItemRow(
                            title: author,
                            count: count,
                            isChecked: isChecked,
                            leading: const Icon(
                              Icons.person_outline_rounded,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            onTap: () => _toggleAuthor(author),
                          );
                        }(),
                      ],
                    ],

                    if (!hasStoresSection && !hasTagsSection && !hasAuthorsSection)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Text(
                          context.l10n.filterEmptyOptions,
                          style: AppTextStyles.bodySecondary.copyWith(fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required int activeCount,
    VoidCallback? onClear,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 10, 4),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textTertiary,
            ),
          ),
          if (activeCount > 0) ...[
            const SizedBox(width: 4),
            Text(
              '($activeCount)',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          const Spacer(),
          if (onClear != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClear,
              child: Text(
                context.l10n.filterResetSection,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemRow({
    required String title,
    required int count,
    required bool isChecked,
    required Widget leading,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          children: [
            _buildNotionCheckbox(isChecked),
            const SizedBox(width: 8),
            leading,
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
                  color: isChecked
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '($count)',
              style: AppTextStyles.bodySecondary.copyWith(
                fontSize: 11,
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotionCheckbox(bool isChecked) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: isChecked ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(3.5),
        border: Border.all(
          color: isChecked ? AppColors.primary : AppColors.outlineVariant,
          width: 1.2,
        ),
      ),
      child: isChecked
          ? const Center(
              child: Icon(
                Icons.check_rounded,
                size: 12,
                color: Colors.white,
              ),
            )
          : null,
    );
  }
}
