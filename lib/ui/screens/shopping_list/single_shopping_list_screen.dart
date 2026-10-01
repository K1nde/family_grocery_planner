import 'package:flutter/material.dart';
import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:animated_list_plus/transitions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/user_display_name.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/data/family_activity_repository.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/swipeable_shopping_item_tile.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../item_form/item_form_screen.dart';
import 'shopping_list_screen.dart';
import 'widgets/create_list_sheet.dart';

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
  Set<String>? _selectedStoreKeys;
  Set<String>? _selectedAuthors;
  Set<String>? _selectedTagIds;
  _FilterTab _lastActiveFilterTab = _FilterTab.store;
  GroupingMode _currentGrouping = GroupingMode.none;

  bool _isFiltered(List<AppStore> allStores) {
    if (_selectedStoreKeys != null && _selectedStoreKeys!.length < allStores.length) return true;
    if (_selectedAuthors != null) return true;
    if (_selectedTagIds != null) return true;
    return false;
  }

  List<ShoppingItem> _getVisibleItems(
    List<ShoppingItem> items,
    List<AppStore> allStores,
  ) {
    var filtered = List.of(items);

    if (_selectedStoreKeys != null && _selectedStoreKeys!.length < allStores.length) {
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

    if (_selectedAuthors != null) {
      filtered = filtered.where((item) => _selectedAuthors!.contains(item.addedBy)).toList();
    }

    if (_selectedTagIds != null) {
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

  int _countForStore(List<ShoppingItem> items, AppStore store) {
    final targetId = store.id.toLowerCase();
    return items.where((item) {
      final itemKey = item.storeKey.trim().toLowerCase();
      if (itemKey == targetId) return true;
      if (targetId == 'other' &&
          (itemKey == 'other' || itemKey == 'другой')) {
        return true;
      }
      return false;
    }).length;
  }

  void _navigateBack() {
    ref.read(activeShoppingListProvider.notifier).clear();
  }

  Future<void> _renameCurrentList() async {
    final currentList = ref.read(activeShoppingListProvider) ?? widget.shoppingList;
    final newName = await CreateListSheet.show(
      context,
      initialName: currentList.name,
    );
    if (newName == null ||
        newName.trim().isEmpty ||
        newName == currentList.name ||
        !mounted) {
      return;
    }

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: newName.trim(),
      );
      final updatedList = currentList.copyWith(name: newName.trim());
      ref.read(activeShoppingListProvider.notifier).selectList(updatedList);
      if (mounted) {
        showAppSnackBar(context, context.l10n.listUpdated);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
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

  Future<void> _addItem() async {
    final result = await ItemFormScreen.show(context);

    if (result == null) return;

    final repo = ref.read(itemsRepositoryProvider);
    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    final userProfile = ref.read(authStateProvider).value;
    final authorName = resolveDisplayName(userProfile);

    // Multivariable item detection
    if (result['isMultiple'] == true && result['items'] is List) {
      final itemsList = result['items'] as List;
      final List<ShoppingItem> newItems = [];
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

    final newItem = ShoppingItem(
      id: '',
      listId: listId,
      familyId: familyId,
      name: result['name'] as String,
      brand: null,
      size: null,
      quantity: result['quantity'] as int,
      storeKey: (result['storeKey'] as String?) ??
          _storeTypeToKey(result['store'] as StoreType),
      tagId: result['tagId'] as String?,
      tagName: result['tagName'] as String?,
      tagColor: result['tagColor'] as int?,
      estimatedPrice: result['price'] as double?,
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

  void _showGroupingDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Группировка списка',
                  style: AppTextStyles.headlineSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                _buildGroupingOption(
                  icon: Icons.list_rounded,
                  title: 'Без группировки',
                  mode: GroupingMode.none,
                  ctx: ctx,
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildGroupingOption(
                  icon: Icons.style_outlined,
                  title: 'По тегам',
                  mode: GroupingMode.tag,
                  ctx: ctx,
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildGroupingOption(
                  icon: Icons.storefront_outlined,
                  title: 'По магазинам',
                  mode: GroupingMode.store,
                  ctx: ctx,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGroupingOption({
    required IconData icon,
    required String title,
    required GroupingMode mode,
    required BuildContext ctx,
  }) {
    final isSelected = _currentGrouping == mode;
    return InkWell(
      onTap: () {
        setState(() {
          _currentGrouping = mode;
        });
        Navigator.pop(ctx);
      },
      borderRadius: AppRadius.mediumBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryShadow.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: AppRadius.mediumBorder,
          border: Border.all(
            color: isSelected ? AppColors.primaryShadow : AppColors.divider,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primaryShadow : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodyPrimary.copyWith(
                  color: isSelected ? AppColors.primaryShadow : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryShadow,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilterDialog(
    BuildContext context,
    List<ShoppingItem> allItems,
    List<AppStore> allStores,
  ) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FilterSheet(
        allItems: allItems,
        allStores: allStores,
        initialStores: _selectedStoreKeys,
        initialAuthors: _selectedAuthors,
        initialTags: _selectedTagIds,
        initialTab: _lastActiveFilterTab,
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _lastActiveFilterTab = result['activeTab'] as _FilterTab;
        
        final stores = result['stores'] as Set<String>;
        if (stores.length == allStores.length) {
          _selectedStoreKeys = null;
        } else {
          _selectedStoreKeys = stores;
        }

        final authors = result['authors'] as Set<String>;
        final allAuthorsCount = allItems.map((e) => e.addedBy).where((e) => e.isNotEmpty).toSet().length;
        if (authors.length == allAuthorsCount) {
          _selectedAuthors = null;
        } else {
          _selectedAuthors = authors;
        }

        final tags = result['tags'] as Set<String>;
        final allTagsCount = allItems.map((e) => e.tagId ?? '').toSet().length;
        if (tags.length == allTagsCount) {
          _selectedTagIds = null;
        } else {
          _selectedTagIds = tags;
        }
      });
    }
  }

  IconData _resolveAuthorIcon(ShoppingItem item) {
    final currentUser = ref.watch(authStateProvider).value;
    final familyMembers =
        ref.watch(familyMembersStreamProvider).value ?? const [];

    final currentDisplayName = resolveDisplayName(currentUser);

    // 1. Current user
    if (currentUser != null &&
        (item.addedBy == currentDisplayName ||
            item.addedBy == currentUser.email ||
            item.addedBy == currentUser.uid ||
            item.addedBy == 'User')) {
      return AppAvatars.getAvatarIcon(currentUser.avatarIndex);
    }

    // 2. Family member
    for (final member in familyMembers) {
      final mDisplayName = member['displayName'] as String?;
      final mEmail = member['email'] as String? ?? '';
      final mUid = member['uid'] as String? ?? '';
      final memberName = (mDisplayName != null && mDisplayName.isNotEmpty)
          ? mDisplayName
          : (mEmail.isNotEmpty ? mEmail.split('@').first : '');

      if (item.addedBy == memberName ||
          item.addedBy == mEmail ||
          item.addedBy == mUid) {
        final avatarIdx = (member['avatarIndex'] as num?)?.toInt();
        return AppAvatars.getAvatarIcon(avatarIdx);
      }
    }

    // 3. Fallback
    return AppAvatars.getAvatarIcon(
        item.authorAvatarIndex ?? currentUser?.avatarIndex);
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
              return SizeFadeTransition(
                sizeFraction: 0.7,
                curve: Curves.easeInOut,
                animation: animation,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _buildDismissibleItemTile(item),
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
              return SizeFadeTransition(
                sizeFraction: 0.7,
                curve: Curves.easeInOut,
                animation: animation,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _buildDismissibleItemTile(item),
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

  Widget _buildDismissibleItemTile(ShoppingItem item) {
    return SwipeableShoppingItemTile(
      key: ValueKey(item.id),
      item: item,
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
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.divider,
                          offset: Offset(0, 2),
                          blurRadius: 0,
                        ),
                      ],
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
                title: SpringyButton(
                  scaleDown: 0.95,
                  onTap: _renameCurrentList,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          (ref.watch(activeShoppingListProvider) ?? widget.shoppingList).name,
                          style: AppTextStyles.headlineSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColors.textTertiary,
                      ),
                    ],
                  ),
                ),
                centerTitle: true,
                backgroundColor: AppColors.background,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                floating: false,
                snap: false,
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: SpringyButton(
                      scaleDown: 0.88,
                      onTap: () => _showFilterDialog(context, items, allStores),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isFiltered
                                ? AppColors.primaryShadow
                                : AppColors.divider,
                            width: isFiltered ? 1.5 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isFiltered
                                  ? AppColors.primaryShadow
                                  : AppColors.divider,
                              offset: const Offset(0, 2),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Center(
                          child: FunnelIcon(
                            size: 18,
                            strokeWidth: isFiltered ? 2.0 : 1.6,
                            color: isFiltered
                                ? AppColors.primaryShadow
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: SpringyButton(
                      scaleDown: 0.88,
                      onTap: _showGroupingDialog,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _currentGrouping != GroupingMode.none
                                ? AppColors.primaryShadow
                                : AppColors.divider,
                            width: _currentGrouping != GroupingMode.none ? 1.5 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _currentGrouping != GroupingMode.none
                                  ? AppColors.primaryShadow
                                  : AppColors.divider,
                              offset: const Offset(0, 2),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            Icons.grid_view_rounded,
                            size: 18,
                            color: _currentGrouping != GroupingMode.none
                                ? AppColors.primaryShadow
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1.0),
                  child: Divider(
                    height: 1.0,
                    thickness: 1.0,
                    color: AppColors.divider,
                  ),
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
                      AppSpacing.screenPadding + AppSpacing.md + 1.0,
                      8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${context.l10n.toBuySection} (${pendingItems.length})',
                          style: AppTextStyles.authFieldLabel.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (pendingTotal > 0)
                          Text(
                            '\$${pendingTotal.toStringAsFixed(2)}',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.secondaryShadow,
                              fontWeight: FontWeight.w700,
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
                        AppSpacing.screenPadding + AppSpacing.md + 1.0,
                        8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${context.l10n.purchasedSection} (${purchasedItems.length})',
                            style: AppTextStyles.authFieldLabel.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          if (purchasedTotal > 0)
                            Text(
                              '\$${purchasedTotal.toStringAsFixed(2)}',
                              style: AppTextStyles.titleSmall.copyWith(
                                color: AppColors.primaryShadow,
                                fontWeight: FontWeight.w700,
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
                        return SizeFadeTransition(
                          sizeFraction: 0.7,
                          curve: Curves.easeInOut,
                          animation: animation,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: _buildDismissibleItemTile(item),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                // Bottom padding for floating add button
                const SliverToBoxAdapter(
                  child: SizedBox(height: 80),
                ),
              ],
            ],
          ),
        ),

        // Floating add button
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Colors.transparent,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              8,
              AppSpacing.screenPadding,
              12,
            ),
            child: SpringyButton(
              onTap: _addItem,
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
                decoration: const BoxDecoration(
                  borderRadius: AppRadius.mediumBorder,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryShadow,
                      offset: Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add, color: Colors.white, size: 20),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        context.l10n.addItemButton,
                        style: AppTextStyles.authButtonLabel,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
enum _FilterTab { store, author, tag }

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
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding, vertical: 8.0),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            title,
            style: AppTextStyles.bodyPrimary.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              itemCount.toString(),
              style: AppTextStyles.labelMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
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

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.allItems,
    required this.allStores,
    this.initialStores,
    this.initialAuthors,
    this.initialTags,
    this.initialTab = _FilterTab.store,
  });

  final List<ShoppingItem> allItems;
  final List<AppStore> allStores;
  final Set<String>? initialStores;
  final Set<String>? initialAuthors;
  final Set<String>? initialTags;
  final _FilterTab initialTab;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late _FilterTab _currentTab;

  late Set<String> _tempStores;
  late Set<String> _tempAuthors;
  late Set<String> _tempTags;

  late List<String> _allAuthors;
  late List<Map<String, dynamic>> _allTags;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
    
    _allAuthors = widget.allItems
        .map((e) => e.addedBy)
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final Map<String, Map<String, dynamic>> tagMap = {};
    bool hasUntagged = false;
    for (final item in widget.allItems) {
      if (item.tagId != null && item.tagId!.isNotEmpty) {
        tagMap[item.tagId!] = {
          'id': item.tagId!,
          'name': item.tagName ?? '',
          'color': item.tagColor ?? 0xFF10B981,
        };
      } else {
        hasUntagged = true;
      }
    }
    _allTags = tagMap.values.toList()
      ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    if (hasUntagged) {
      _allTags.insert(0, {'id': '', 'name': '', 'color': 0xFF9CA3AF});
    }

    _tempStores = widget.initialStores != null
        ? Set.from(widget.initialStores!)
        : widget.allStores.map((s) => s.id.toLowerCase()).toSet();
    
    _tempAuthors = widget.initialAuthors != null
        ? Set.from(widget.initialAuthors!)
        : _allAuthors.toSet();

    _tempTags = widget.initialTags != null
        ? Set.from(widget.initialTags!)
        : _allTags.map((e) => e['id'] as String).toSet();
  }

  void _resetFilter() {
    setState(() {
      _tempStores = widget.allStores.map((s) => s.id.toLowerCase()).toSet();
      _tempAuthors = _allAuthors.toSet();
      _tempTags = _allTags.map((e) => e['id'] as String).toSet();
    });
  }

  void _applyFilter() {
    final stores = _tempStores.isEmpty ? widget.allStores.map((s) => s.id.toLowerCase()).toSet() : _tempStores;
    final authors = _tempAuthors.isEmpty ? _allAuthors.toSet() : _tempAuthors;
    final tags = _tempTags.isEmpty ? _allTags.map((e) => e['id'] as String).toSet() : _tempTags;

    Navigator.of(context).pop({
      'stores': stores,
      'authors': authors,
      'tags': tags,
      'activeTab': _currentTab,
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.90),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.filter_list_rounded,
                          size: 16,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        context.l10n.filterItemsTitle,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: AppSegmentedControl<_FilterTab>(
                selectedValue: _currentTab,
                onChanged: (val) => setState(() => _currentTab = val),
                items: [
                  AppSegmentItem(value: _FilterTab.store, label: context.l10n.filterTabStore),
                  AppSegmentItem(value: _FilterTab.author, label: context.l10n.filterTabAuthor),
                  AppSegmentItem(value: _FilterTab.tag, label: context.l10n.filterTabTag),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: _buildCurrentTabContent(),
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: SpringyButton(
                      onTap: _resetFilter,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.segmentBackground,
                          borderRadius: AppRadius.mediumBorder,
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Text(
                          context.l10n.resetFilter,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SpringyButton(
                      onTap: _applyFilter,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent,
                          borderRadius: AppRadius.mediumBorder,
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.primaryShadow,
                              offset: Offset(0, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Text(
                          context.l10n.applyFilter,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCurrentTabContent() {
    switch (_currentTab) {
      case _FilterTab.store:
        return _buildStoresList();
      case _FilterTab.author:
        return _buildAuthorsList();
      case _FilterTab.tag:
        return _buildTagsList();
    }
  }

  List<Widget> _buildStoresList() {
    final isAllSelected = _tempStores.length == widget.allStores.length;
    return [
      InkWell(
        borderRadius: AppRadius.mediumBorder,
        onTap: () {
          setState(() {
            if (isAllSelected) {
              _tempStores.clear();
            } else {
              _tempStores = widget.allStores.map((s) => s.id.toLowerCase()).toSet();
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isAllSelected
                ? AppColors.primaryAccent.withValues(alpha: 0.08)
                : AppColors.background,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: isAllSelected ? AppColors.primaryAccent : AppColors.divider,
              width: isAllSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isAllSelected
                      ? AppColors.primaryAccent.withValues(alpha: 0.15)
                      : AppColors.segmentBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isAllSelected ? AppColors.primaryAccent : AppColors.divider,
                  ),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  size: 18,
                  color: isAllSelected ? AppColors.primaryShadow : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.l10n.allStores, // or context.l10n.allStores
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: isAllSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isAllSelected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
              if (isAllSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryShadow,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      ...widget.allStores.map((store) {
        final storeKey = store.id.toLowerCase();
        final isChecked = _tempStores.contains(storeKey);
        final count = widget.allItems.where((i) {
          final k = i.storeKey.trim().toLowerCase();
          return k == storeKey || ((k == 'other' || k == 'другой') && storeKey == 'other');
        }).length;
        if (count == 0) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: AppRadius.mediumBorder,
            onTap: () {
              setState(() {
                if (isChecked) {
                  _tempStores.remove(storeKey);
                } else {
                  _tempStores.add(storeKey);
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isChecked ? AppColors.primaryAccent.withValues(alpha: 0.05) : AppColors.background,
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: isChecked ? AppColors.primaryAccent.withValues(alpha: 0.3) : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.segmentBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      store.iconData,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.name,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: isChecked ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        Text(
                          context.l10n.storeItemsCount(count), // or context.l10n.storeItemsCount(count)
                          style: AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isChecked)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primaryShadow,
                      size: 22,
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildAuthorsList() {
    final isAllSelected = _tempAuthors.length == _allAuthors.length;
    return [
      InkWell(
        borderRadius: AppRadius.mediumBorder,
        onTap: () {
          setState(() {
            if (isAllSelected) {
              _tempAuthors.clear();
            } else {
              _tempAuthors = _allAuthors.toSet();
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isAllSelected
                ? AppColors.primaryAccent.withValues(alpha: 0.08)
                : AppColors.background,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: isAllSelected ? AppColors.primaryAccent : AppColors.divider,
              width: isAllSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isAllSelected
                      ? AppColors.primaryAccent.withValues(alpha: 0.15)
                      : AppColors.segmentBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isAllSelected ? AppColors.primaryAccent : AppColors.divider,
                  ),
                ),
                child: Icon(
                  Icons.group_rounded,
                  size: 18,
                  color: isAllSelected ? AppColors.primaryShadow : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.l10n.allAuthors,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: isAllSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isAllSelected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
              if (isAllSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryShadow,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      ..._allAuthors.map((author) {
        final isChecked = _tempAuthors.contains(author);
        final count = widget.allItems.where((i) => i.addedBy == author).length;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: AppRadius.mediumBorder,
            onTap: () {
              setState(() {
                if (isChecked) {
                  _tempAuthors.remove(author);
                } else {
                  _tempAuthors.add(author);
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isChecked ? AppColors.primaryAccent.withValues(alpha: 0.05) : AppColors.background,
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: isChecked ? AppColors.primaryAccent.withValues(alpha: 0.3) : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.segmentBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          author,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: isChecked ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        Text(
                          context.l10n.storeItemsCount(count),
                          style: AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isChecked)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primaryShadow,
                      size: 22,
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildTagsList() {
    final isAllSelected = _tempTags.length == _allTags.length;
    return [
      InkWell(
        borderRadius: AppRadius.mediumBorder,
        onTap: () {
          setState(() {
            if (isAllSelected) {
              _tempTags.clear();
            } else {
              _tempTags = _allTags.map((e) => e['id'] as String).toSet();
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isAllSelected
                ? AppColors.primaryAccent.withValues(alpha: 0.08)
                : AppColors.background,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: isAllSelected ? AppColors.primaryAccent : AppColors.divider,
              width: isAllSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isAllSelected
                      ? AppColors.primaryAccent.withValues(alpha: 0.15)
                      : AppColors.segmentBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isAllSelected ? AppColors.primaryAccent : AppColors.divider,
                  ),
                ),
                child: Icon(
                  Icons.local_offer_rounded,
                  size: 18,
                  color: isAllSelected ? AppColors.primaryShadow : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.l10n.allTags,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: isAllSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isAllSelected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
              if (isAllSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryShadow,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      ..._allTags.map((tag) {
        final tagId = tag['id'] as String;
        final isChecked = _tempTags.contains(tagId);
        final count = widget.allItems.where((i) => (i.tagId ?? '') == tagId).length;
        if (count == 0) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: AppRadius.mediumBorder,
            onTap: () {
              setState(() {
                if (isChecked) {
                  _tempTags.remove(tagId);
                } else {
                  _tempTags.add(tagId);
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isChecked ? AppColors.primaryAccent.withValues(alpha: 0.05) : AppColors.background,
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: isChecked ? AppColors.primaryAccent.withValues(alpha: 0.3) : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Color(tag['color'] as int).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.local_offer_outlined,
                      size: 16,
                      color: Color(tag['color'] as int),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tag['id'] == '' ? context.l10n.untagged : tag['name'] as String,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: isChecked ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        Text(
                          context.l10n.storeItemsCount(count),
                          style: AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isChecked)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primaryShadow,
                      size: 22,
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    ];
  }
}
