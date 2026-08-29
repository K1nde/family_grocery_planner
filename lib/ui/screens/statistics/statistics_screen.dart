import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../components/app_top_bar.dart';
import '../../components/cards/app_card.dart';
import '../../components/cards/budget_summary_card.dart';
import '../../components/chips/store_badge.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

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

  Map<StoreType, double> _calculateStoreTotals(List<ShoppingItem> items) {
    final totals = {
      for (final store in StoreType.values) store: 0.0,
    };

    for (final item in items) {
      if (item.isDone) continue;
      final price = item.estimatedPrice;
      if (price == null) continue;
      final storeType = _storeKeyToType(item.storeKey);
      totals[storeType] = (totals[storeType] ?? 0.0) + price * item.quantity;
    }

    return totals;
  }

  double _calculateTotal(Map<StoreType, double> storeTotals) {
    return storeTotals.values.fold(0.0, (sum, value) => sum + value);
  }

  double _calculatePurchasedTotal(List<ShoppingItem> items) {
    double sum = 0.0;
    for (final item in items) {
      if (item.isDone && item.estimatedPrice != null) {
        sum += item.estimatedPrice! * item.quantity;
      }
    }
    return sum;
  }

  int _countItemsWithoutPrice(List<ShoppingItem> items) {
    return items.where((item) => !item.isDone && item.estimatedPrice == null).length;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listId = ref.watch(currentListIdProvider);

    if (listId == null) {
      return Scaffold(
        appBar: AppTopBar(title: context.l10n.tabStats, showBackButton: false),
        body: const LoadingState(),
      );
    }

    final itemsAsync = ref.watch(itemsStreamProvider(listId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: itemsAsync.when(
        loading: () => const LoadingState(),
        error: (error, stack) => ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.statsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () => ref.invalidate(itemsStreamProvider(listId)),
        ),
        data: (items) {
          if (items.isEmpty) {
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                SliverAppBar(
                  title: Text(
                    context.l10n.tabStats,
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
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.bar_chart_rounded,
                    title: context.l10n.emptyShoppingListTitle,
                    message: context.l10n.emptyShoppingListPrompt,
                  ),
                ),
              ],
            );
          }

          final storeTotals = _calculateStoreTotals(items);
          final plannedTotal = _calculateTotal(storeTotals);
          final purchasedTotal = _calculatePurchasedTotal(items);
          final itemsWithoutPrice = _countItemsWithoutPrice(items);

          final totalCount = items.length;
          final purchasedCount = items.where((i) => i.isDone).length;
          final plannedCount = totalCount - purchasedCount;
          final progress = totalCount > 0 ? (purchasedCount / totalCount) : 0.0;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverAppBar(
                title: Text(
                  context.l10n.tabStats,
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
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Основная сводка бюджета
                    BudgetSummaryCard(
                      total: plannedTotal,
                      storeTotals: storeTotals,
                      itemsWithoutPrice: itemsWithoutPrice,
                    ),

                const SizedBox(height: AppSpacing.lg),

                // Прогресс выполнения списка
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n.budgetAndExpenses,
                            style: AppTextStyles.titleMedium,
                          ),
                          Text(
                            '${(progress * 100).toInt()}%',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: AppColors.primaryShadow,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: AppRadius.pillBorder,
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: AppColors.divider,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primaryAccent,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: context.l10n.purchasedSummary,
                              value: '$purchasedCount ${context.l10n.qtySuffix}',
                              subValue: formatUsd(purchasedTotal),
                              color: AppColors.primaryShadow,
                              icon: Icons.check_circle_outline,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _StatTile(
                              label: context.l10n.plannedSummary,
                              value: '$plannedCount ${context.l10n.qtySuffix}',
                              subValue: formatUsd(plannedTotal),
                              color: AppColors.secondary,
                              icon: Icons.pending_actions_outlined,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Детализация по магазинам
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.byStore,
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (final store in StoreType.values) ...[
                        _StoreDetailRow(
                          store: store,
                          items: items
                              .where((i) => _storeKeyToType(i.storeKey) == store)
                              .toList(),
                          storeTotal: storeTotals[store] ?? 0.0,
                        ),
                        if (store != StoreType.values.last)
                          const Divider(height: AppSpacing.md),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.md),
              ]),
            ),
          ),
        ],
      );
    },
  ),
);
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.subValue,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final String subValue;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTextStyles.headlineSmall,
          ),
          Text(
            subValue,
            style: AppTextStyles.bodySecondary.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreDetailRow extends StatelessWidget {
  const _StoreDetailRow({
    required this.store,
    required this.items,
    required this.storeTotal,
  });

  final StoreType store;
  final List<ShoppingItem> items;
  final double storeTotal;

  @override
  Widget build(BuildContext context) {
    final pendingItems = items.where((i) => !i.isDone).toList();
    final purchasedItems = items.where((i) => i.isDone).toList();

    return Row(
      children: [
        StoreBadge(store: store),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.storeStatsBreakdown(
                  pendingItems.length,
                  purchasedItems.length,
                ),
                style: AppTextStyles.bodySecondary,
              ),
            ],
          ),
        ),
        Text(
          formatUsd(storeTotal),
          style: AppTextStyles.titleSmall.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
