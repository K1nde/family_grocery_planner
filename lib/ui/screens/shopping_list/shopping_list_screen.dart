import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../components/cards/shopping_item_tile.dart';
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
  StoreType? _storeFilter;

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

  ShoppingItemStatus _isDoneToStatus(bool isDone) {
    return isDone ? ShoppingItemStatus.purchased : ShoppingItemStatus.planned;
  }

  List<ShoppingItem> _getVisibleItems(List<ShoppingItem> items) {
    final filtered = _storeFilter == null
        ? List.of(items)
        : items.where((item) => _storeKeyToType(item.storeKey) == _storeFilter).toList();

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
        showAppSnackBar(context, 'Не удалось обновить статус');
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
        showAppSnackBar(context, 'Не удалось добавить товар');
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
        showAppSnackBar(context, 'Не удалось обновить товар');
      }
    }
  }

  Future<void> _clearPurchased(List<ShoppingItem> items) async {
    final purchasedItems = items.where((item) => item.isDone).toList();

    if (purchasedItems.isEmpty) {
      showAppSnackBar(context, context.l10n.noPurchasedToClear);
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
        if (mounted) {
          showAppSnackBar(context, context.l10n.purchasedClearedSuccess);
        }
      } catch (e) {
        if (mounted) {
          showAppSnackBar(context, 'Не удалось очистить товары');
        }
      }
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
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _buildShoppingListTab(),
          const StatisticsScreen(),
          const SettingsScreen(isTab: true),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(
            top: BorderSide(
              color: AppColors.divider,
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTabIndex,
          onTap: (index) => setState(() => _currentTabIndex = index),
          backgroundColor: AppColors.background,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primaryShadow,
          unselectedItemColor: AppColors.textTertiary,
          selectedLabelStyle: AppTextStyles.authTabActive,
          unselectedLabelStyle: AppTextStyles.authTabInactive,
          items: [
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: activeItemsCount > 0,
                label: Text(
                  '$activeItemsCount',
                  style: AppTextStyles.authFooter.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                backgroundColor: AppColors.error,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: activeItemsCount > 0,
                label: Text(
                  '$activeItemsCount',
                  style: AppTextStyles.authFooter.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                backgroundColor: AppColors.error,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              label: context.l10n.tabList,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.bar_chart_outlined),
              activeIcon: const Icon(Icons.bar_chart_outlined),
              label: context.l10n.tabStats,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline_rounded),
              activeIcon: const Icon(Icons.person_outline_rounded),
              label: context.l10n.tabProfile,
            ),
          ],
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
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  // Динамическая шапка с единым стилем из AppTextStyles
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
                        AppSpacing.sm,
                        AppSpacing.screenPadding,
                        AppSpacing.xs,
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

                          // Квадратная кнопка фильтра с закругленными углами и кастомной воронкой
                          PopupMenuButton<StoreType?>(
                            initialValue: _storeFilter,
                            tooltip: context.l10n.filterStoresTooltip,
                            offset: const Offset(0, 44),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.largeBorder,
                            ),
                            onSelected: (store) {
                              setState(() {
                                _storeFilter = store;
                              });
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: null,
                                child: Row(
                                  children: [
                                    Icon(
                                      _storeFilter == null
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked,
                                      size: 18,
                                      color: _storeFilter == null
                                          ? AppColors.primaryShadow
                                          : AppColors.textTertiary,
                                    ),
                                    const SizedBox(width: 10),
                                    Text('${context.l10n.allStores} (${_countFor(items, null)})'),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(),
                              ...StoreType.values.map(
                                (store) => PopupMenuItem(
                                  value: store,
                                  child: Row(
                                    children: [
                                      Icon(
                                        _storeFilter == store
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked,
                                        size: 18,
                                        color: _storeFilter == store
                                            ? AppColors.primaryShadow
                                            : AppColors.textTertiary,
                                      ),
                                      const SizedBox(width: 10),
                                      Text('${store.label} (${_countFor(items, store)})'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _storeFilter != null
                                      ? AppColors.primaryShadow
                                      : AppColors.divider,
                                  width: 1.2,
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
                                  strokeWidth: 1.8,
                                  color: _storeFilter != null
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
                      child: EmptyState(
                        icon: Icons.shopping_cart_outlined,
                        title: context.l10n.emptyShoppingListTitle,
                        message: _storeFilter == null
                            ? context.l10n.emptyShoppingListPrompt
                            : '${context.l10n.noInternetError} ${_storeFilter?.label}.',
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
                          AppSpacing.md,
                          AppSpacing.screenPadding,
                          AppSpacing.xs,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screenPadding,
                            vertical: AppSpacing.md,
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
                          vertical: AppSpacing.xs,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = pendingItems[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                            AppSpacing.lg,
                            AppSpacing.screenPadding,
                            AppSpacing.xs,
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
                          vertical: AppSpacing.xs,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = purchasedItems[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: _buildDismissibleItemTile(item),
                              );
                            },
                            childCount: purchasedItems.length,
                          ),
                        ),
                      ),
                    ],

                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpacing.sm),
                    ),
                  ],
                ],
              ),
            ),

            // Единая нижняя кнопка добавления товара
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.xs,
                AppSpacing.screenPadding,
                AppSpacing.sm,
              ),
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
                child: ElevatedButton(
                  onPressed: _addItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryAccent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.mediumBorder,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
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
          ],
        ),
      ),
    );
  }

  Widget _buildDismissibleItemTile(ShoppingItem item) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: item.isDone ? AppColors.secondary : AppColors.success,
          borderRadius: AppRadius.mediumBorder,
        ),
        child: Row(
          children: [
            Icon(
              item.isDone
                  ? Icons.replay_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              item.isDone ? context.l10n.toBuyAction : context.l10n.purchasedSummary,
              style: AppTextStyles.authButtonLabel,
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: const BoxDecoration(
          color: AppColors.error,
          borderRadius: AppRadius.mediumBorder,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              context.l10n.deleteAction,
              style: AppTextStyles.authButtonLabel,
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.delete_outline_rounded,
              color: Colors.white,
              size: 24,
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _toggleItem(item);
          return false;
        } else if (direction == DismissDirection.endToStart) {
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
              familyId: item.familyId.isNotEmpty ? item.familyId : currentFamilyId,
            );
            if (mounted) {
              showAppSnackBar(context, context.l10n.itemDeletedSuccess);
            }
            return true;
          }
          return false;
        }
        return false;
      },
      child: ShoppingItemTile(
        name: item.name,
        store: _storeKeyToType(item.storeKey),
        quantity: item.quantity,
        estimatedPrice: item.estimatedPrice,
        note: item.note,
        status: _isDoneToStatus(item.isDone),
        addedBy: item.addedBy,
        onTap: () => _editItem(item),
      ),
    );
  }
}

class FunnelIcon extends StatelessWidget {
  const FunnelIcon({
    super.key,
    required this.color,
    this.size = 20,
    this.strokeWidth = 2.0,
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

    final path = Path();
    final w = size.width;
    final h = size.height;

    path.moveTo(w * 0.08, h * 0.22);
    path.lineTo(w * 0.92, h * 0.22);
    path.lineTo(w * 0.58, h * 0.54);
    path.lineTo(w * 0.58, h * 0.78);
    path.lineTo(w * 0.42, h * 0.88);
    path.lineTo(w * 0.42, h * 0.54);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FunnelIconPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}