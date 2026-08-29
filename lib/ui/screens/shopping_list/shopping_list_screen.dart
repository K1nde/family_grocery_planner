import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/swipeable_shopping_item_tile.dart';
import '../../components/chips/store_badge.dart';
import '../../components/dialogs/clear_purchased_dialog.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../item_form/item_form_screen.dart';
import '../settings/settings_screen.dart';
import '../statistics/statistics_screen.dart';

class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  int _currentTabIndex = 0;
  late final PageController _pageController;
  Set<StoreType> _selectedStores = {...StoreType.values};

  bool get _isFiltered => _selectedStores.length < StoreType.values.length;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentTabIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    if (_currentTabIndex == index) return;
    setState(() => _currentTabIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  // ---------------------------------------------------------------------------
  // Маппинг между UI и моделью
  // ---------------------------------------------------------------------------

  StoreType _storeKeyToType(String key) {
    switch (key) {
      case 'kroger':
        return StoreType.kroger;
      case 'other':
        return StoreType.other;
      case 'walmart':
      default:
        return StoreType.walmart;
    }
  }

  String _storeTypeToKey(StoreType type) {
    switch (type) {
      case StoreType.kroger:
        return 'kroger';
      case StoreType.other:
        return 'other';
      case StoreType.walmart:
        return 'walmart';
    }
  }

  List<ShoppingItem> _getVisibleItems(List<ShoppingItem> items) {
    final filtered = !_isFiltered
        ? List.of(items)
        : items
            .where((item) =>
                _selectedStores.contains(_storeKeyToType(item.storeKey)))
            .toList();

    filtered.sort((a, b) {
      if (a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return filtered;
  }

  int _countFor(List<ShoppingItem> items, StoreType? store) {
    if (store == null) return items.length;
    return items.where((item) => _storeKeyToType(item.storeKey) == store).length;
  }

  // ---------------------------------------------------------------------------
  // Действия
  // ---------------------------------------------------------------------------

  Future<void> _toggleItem(ShoppingItem item) async {
    final listId = ref.read(currentListIdProvider);
    if (listId == null) return;

    final repo = ref.read(itemsRepositoryProvider);
    ref.invalidate(itemsStreamProvider(listId));

    try {
      await repo.toggleDone(item);
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  Future<void> _addItem() async {
    final listId = ref.read(currentListIdProvider);
    if (listId == null) return;

    final result = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (_) => const ItemFormScreen(),
      ),
    );

    if (result == null) return;

    final repo = ref.read(itemsRepositoryProvider);
    final familyId = ref.read(currentFamilyIdProvider);
    final userProfile = ref.read(authStateProvider).value;

    final authorName = (userProfile?.displayName != null &&
            userProfile!.displayName!.isNotEmpty)
        ? userProfile.displayName!
        : (userProfile?.email.isNotEmpty == true
            ? userProfile!.email.split('@').first
            : 'User');

    final newItem = ShoppingItem(
      id: '',
      listId: listId,
      familyId: familyId ?? '',
      name: result['name'] as String,
      brand: null,
      size: null,
      quantity: result['quantity'] as int,
      storeKey: _storeTypeToKey(result['store'] as StoreType),
      estimatedPrice: result['price'] as double?,
      currency: 'USD',
      note: result['note'] as String?,
      isDone: false,
      addedBy: authorName,
      updatedAt: DateTime.now(),
    );

    try {
      await repo.addItem(newItem);
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
  }

  Future<void> _editItem(ShoppingItem item) async {
    final result = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(item: item),
      ),
    );

    if (result == null) return;

    final repo = ref.read(itemsRepositoryProvider);

    final updatedItem = ShoppingItem(
      id: item.id,
      listId: item.listId,
      familyId: item.familyId,
      name: result['name'] as String,
      brand: item.brand,
      size: item.size,
      quantity: result['quantity'] as int,
      storeKey: _storeTypeToKey(result['store'] as StoreType),
      estimatedPrice: result['price'] as double?,
      currency: item.currency,
      note: result['note'] as String?,
      isDone: item.isDone,
      addedBy: item.addedBy,
      updatedAt: DateTime.now(),
    );

    try {
      await repo.updateItem(updatedItem);
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateItemFailed);
      }
    }
  }

  Future<void> _clearPurchased(List<ShoppingItem> items) async {
    final purchasedItems = items.where((item) => item.isDone).toList();

    if (purchasedItems.isEmpty) {
      return;
    }

    final confirmed = await showClearPurchasedDialog(
      context,
      purchasedCount: purchasedItems.length,
    );

    if (confirmed == true) {
      final repo = ref.read(itemsRepositoryProvider);
      try {
        final listId = ref.read(currentListIdProvider) ?? '';
        for (final item in purchasedItems) {
          await repo.deleteItem(
            item.id,
            familyId: item.familyId.isNotEmpty ? item.familyId : listId,
          );
        }
      } catch (e) {
        // handled
      }
    }
  }

  Future<void> _showFilterDialog(
    BuildContext context,
    List<ShoppingItem> allItems,
  ) async {
    Set<StoreType> tempSelected = Set<StoreType>.from(_selectedStores);

    final result = await showDialog<Set<StoreType>>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final isAllSelected = tempSelected.length == StoreType.values.length;

            return AlertDialog(
              backgroundColor: AppColors.background,
              surfaceTintColor: Colors.transparent,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.largeBorder,
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              actionsPadding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const FunnelIcon(
                      size: 16,
                      strokeWidth: 1.6,
                      color: AppColors.primaryShadow,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.filterByStore,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Все магазины
                    InkWell(
                      borderRadius: AppRadius.mediumBorder,
                      onTap: () {
                        setDialogState(() {
                          if (isAllSelected) {
                            tempSelected.clear();
                          } else {
                            tempSelected = Set<StoreType>.from(StoreType.values);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Text(
                                    context.l10n.allStores,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.divider.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${allItems.length}',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Transform.scale(
                              scale: 0.85,
                              child: Switch.adaptive(
                                value: isAllSelected,
                                activeTrackColor: AppColors.primaryAccent,
                                activeThumbColor: Colors.white,
                                onChanged: (val) {
                                  setDialogState(() {
                                    if (val) {
                                      tempSelected =
                                          Set<StoreType>.from(StoreType.values);
                                    } else {
                                      tempSelected.clear();
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(color: AppColors.divider, height: 8),
                    // Каждый отдельный магазин
                    ...StoreType.values.map((store) {
                      final isChecked = tempSelected.contains(store);
                      final count = _countFor(allItems, store);

                      return InkWell(
                        borderRadius: AppRadius.mediumBorder,
                        onTap: () {
                          setDialogState(() {
                            if (isChecked) {
                              tempSelected.remove(store);
                            } else {
                              tempSelected.add(store);
                            }
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 1,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              StoreBadge(store: store),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.divider.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$count',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Transform.scale(
                                scale: 0.85,
                                child: Switch.adaptive(
                                  value: isChecked,
                                  activeTrackColor: AppColors.primaryAccent,
                                  activeThumbColor: Colors.white,
                                  onChanged: (val) {
                                    setDialogState(() {
                                      if (val) {
                                        tempSelected.add(store);
                                      } else {
                                        tempSelected.remove(store);
                                      }
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              actions: [
                SpringyButton(
                  onTap: () {
                    setDialogState(() {
                      tempSelected = Set<StoreType>.from(StoreType.values);
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      context.l10n.resetFilter,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                SpringyButton(
                  onTap: () {
                    final finalSelection = tempSelected.isEmpty
                        ? Set<StoreType>.from(StoreType.values)
                        : tempSelected;
                    Navigator.of(dialogCtx).pop(finalSelection);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent,
                      borderRadius: AppRadius.mediumBorder,
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.primaryShadow,
                          offset: Offset(0, 4),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Text(
                      context.l10n.applyFilter,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        _selectedStores = result.isEmpty
            ? Set<StoreType>.from(StoreType.values)
            : result;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final listId = ref.watch(currentListIdProvider);
    final items = listId != null
        ? (ref.watch(itemsStreamProvider(listId)).value ?? <ShoppingItem>[])
        : <ShoppingItem>[];
    final activeItemsCount = items.where((item) => !item.isDone).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildShoppingListTab(),
          const StatisticsScreen(),
          const SettingsScreen(isTab: true),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context, activeItemsCount),
    );
  }

  Widget _buildBottomNavBar(BuildContext context, int activeItemsCount) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(
            color: AppColors.divider,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              _buildNavBarItem(
                index: 0,
                label: context.l10n.tabList,
                icon: Icons.shopping_cart_outlined,
                activeIcon: Icons.shopping_cart_rounded,
                badgeCount: activeItemsCount,
              ),
              _buildNavBarItem(
                index: 1,
                label: context.l10n.tabStats,
                icon: Icons.bar_chart_outlined,
                activeIcon: Icons.bar_chart_rounded,
              ),
              _buildNavBarItem(
                index: 2,
                label: context.l10n.tabProfile,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavBarItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    int badgeCount = 0,
  }) {
    final isSelected = _currentTabIndex == index;
    final color = isSelected ? AppColors.primaryShadow : AppColors.textTertiary;

    return Expanded(
      child: SpringyButton(
        scaleDown: 0.90,
        onTap: () => _onTabTapped(index),
        child: Container(
          color: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badgeCount > 0,
                label: Text(
                  '$badgeCount',
                  style: AppTextStyles.authFooter.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 10,
                  ),
                ),
                backgroundColor: AppColors.error,
                child: AnimatedScale(
                  scale: isSelected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    size: 24,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: (isSelected
                        ? AppTextStyles.authTabActive
                        : AppTextStyles.authTabInactive)
                    .copyWith(
                  color: color,
                  fontSize: 12,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShoppingListTab() {
    final listId = ref.watch(currentListIdProvider);

    if (listId == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: LoadingState(),
      );
    }

    final itemsAsync = ref.watch(itemsStreamProvider(listId));

    return itemsAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: LoadingState(),
      ),
      error: (error, stack) => Scaffold(
        backgroundColor: AppColors.background,
        body: ErrorState(
          message: 'Error loading items',
          onRetry: () => ref.invalidate(itemsStreamProvider(listId)),
        ),
      ),
      data: (items) => _buildShoppingListContent(items),
    );
  }

  Widget _buildShoppingListContent(List<ShoppingItem> items) {
    final family = ref.watch(currentFamilyProvider).value;
    final familyName = family?.name ?? context.l10n.myFamily;

    final visibleItems = _getVisibleItems(items);
    final pendingItems = visibleItems.where((item) => !item.isDone).toList();
    final purchasedItems = visibleItems.where((item) => item.isDone).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // Динамическая шапка edge-to-edge
                SliverAppBar(
                  title: Text(
                    context.l10n.shoppingList,
                    style: AppTextStyles.headlineSmall,
                  ),
                  centerTitle: true,
                  backgroundColor: AppColors.background,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  floating: true,
                  snap: true,
                  bottom: const PreferredSize(
                    preferredSize: Size.fromHeight(1.0),
                    child: Divider(
                      height: 1.0,
                      thickness: 1.0,
                      color: AppColors.divider,
                    ),
                  ),
                ),

                // Название семьи и квадратная кнопка фильтра под шапкой
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      12,
                      AppSpacing.screenPadding,
                      8,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.family_restroom_outlined,
                          size: 22,
                          color: AppColors.primaryShadow,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.yourFamily,
                                style: AppTextStyles.labelSmall,
                              ),
                              Text(
                                familyName,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        // Квадратная кнопка фильтра с закругленными углами и анимацией
                        SpringyButton(
                          scaleDown: 0.88,
                          onTap: () => _showFilterDialog(context, items),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: _isFiltered
                                  ? AppColors.primaryAccent.withValues(alpha: 0.12)
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _isFiltered
                                    ? AppColors.primaryShadow
                                    : AppColors.divider,
                                width: 1.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.divider,
                                  offset: Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Center(
                              child: FunnelIcon(
                                size: 19,
                                strokeWidth: 1.6,
                                color: _isFiltered
                                    ? AppColors.primaryShadow
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Если список пуст
                if (visibleItems.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _isFiltered
                        ? EmptyState(
                            icon: Icons.filter_alt_off_outlined,
                            title: context.l10n.noFilterResultsTitle,
                            message: context.l10n.noFilterResultsPrompt,
                          )
                        : EmptyState(
                            icon: Icons.shopping_cart_outlined,
                            title: context.l10n.emptyShoppingListTitle,
                            message: context.l10n.emptyShoppingListPrompt,
                          ),
                  )
                else ...[
                  // ──────────────────────────────────────────────
                  // ЗОНА 1: НУЖНО КУПИТЬ
                  // ──────────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        16,
                        AppSpacing.screenPadding,
                        8,
                      ),
                      child: Text(
                        '${context.l10n.toBuySection} (${pendingItems.length})',
                        style: AppTextStyles.authFieldLabel.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),

                  if (pendingItems.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          4,
                          AppSpacing.screenPadding,
                          12,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.1),
                            borderRadius: AppRadius.mediumBorder,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.task_alt_rounded,
                                color: AppColors.success,
                                size: 22,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  context.l10n.allPurchasedDone,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = pendingItems[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: _buildDismissibleItemTile(item),
                            );
                          },
                          childCount: pendingItems.length,
                        ),
                      ),
                    ),

                  // ──────────────────────────────────────────────
                  // ЗОНА 2: КУПЛЕНО
                  // ──────────────────────────────────────────────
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
                          children: [
                            Text(
                              '${context.l10n.purchasedSection} (${purchasedItems.length})',
                              style: AppTextStyles.authFieldLabel.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => _clearPurchased(items),
                              child: Text(
                                context.l10n.clearPurchased,
                                style: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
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
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = purchasedItems[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: _buildDismissibleItemTile(item),
                            );
                          },
                          childCount: purchasedItems.length,
                        ),
                      ),
                    ),
                  ],

                  // Отступ снизу для плавающей кнопки
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 80),
                  ),
                ],
              ],
            ),
          ),

          // Плавающая кнопка добавления товара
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
      ),
    );
  }

  Widget _buildDismissibleItemTile(ShoppingItem item) {
    return SwipeableShoppingItemTile(
      key: ValueKey(item.id),
      item: item,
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
          final currentFamilyId = ref.read(currentListIdProvider) ?? '';
          await repo.deleteItem(
            item.id,
            familyId:
                item.familyId.isNotEmpty ? item.familyId : currentFamilyId,
          );
        }
      },
      onTap: () => _editItem(item),
    );
  }
}

class FunnelIcon extends StatelessWidget {
  const FunnelIcon({
    super.key,
    required this.color,
    this.size = 20,
    this.strokeWidth = 1.6,
  });

  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FunnelIconPainter(
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class _FunnelIconPainter extends CustomPainter {
  const _FunnelIconPainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.12, h * 0.20)
      ..lineTo(w * 0.88, h * 0.20)
      ..lineTo(w * 0.58, h * 0.52)
      ..lineTo(w * 0.58, h * 0.78)
      ..lineTo(w * 0.42, h * 0.88)
      ..lineTo(w * 0.42, h * 0.52)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FunnelIconPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}