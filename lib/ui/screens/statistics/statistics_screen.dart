import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/string_utils.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../models/shopping_list.dart';
import '../../components/app_top_bar.dart';
import '../../components/popovers/notion_anchored_popover.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'providers/statistics_providers.dart';
import 'widgets/notion_breakdown_section.dart';
import 'widgets/notion_budget_card.dart';
import 'widgets/notion_edit_budget_dialog.dart';
import 'widgets/notion_family_contribution.dart';
import 'widgets/notion_insights_card.dart';
import 'widgets/notion_kpi_card.dart';
import 'widgets/notion_pro_teaser_card.dart';
import 'widgets/notion_purchase_history.dart';

export 'providers/statistics_providers.dart' show StatsPeriod;

/// Экран статистики и аналитики семейных расходов в стиле Notion.
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  static const String _allListsId = '__all_lists__';

  String? _selectedListId; // null = Все списки семьи
  StatsPeriod _selectedPeriod = StatsPeriod.thisMonth;
  final GlobalKey _listSelectorKey = GlobalKey();
  final GlobalKey _periodSelectorKey = GlobalKey();

  String _getPeriodLabel(StatsPeriod period, BuildContext context) {
    return switch (period) {
      StatsPeriod.thisMonth => context.l10n.statsPeriodMonth,
      StatsPeriod.lastMonth => context.l10n.statsPeriodPrevMonth,
      StatsPeriod.last7Days => context.l10n.statsPeriodWeek,
      StatsPeriod.allTime => context.l10n.statsPeriodAllTime,
    };
  }

  List<NotionBreakdownItem> _buildStoreBreakdownItems(
    BuildContext context,
    List<StoreBreakdownEntry> entries,
  ) {
    return entries.map((entry) {
      final name = entry.isNoStore
          ? context.l10n.noStoreLabel
          : (entry.isOther ? context.l10n.storeOther : (entry.customName ?? entry.id));
      final iconData = entry.iconName != null
          ? StoreIcons.getIcon(entry.iconName!)
          : Icons.storefront_outlined;
      return NotionBreakdownItem(
        id: entry.id,
        name: name,
        amount: entry.amount,
        percentage: entry.percentage,
        color: entry.color,
        subtitle: context.l10n.statsBoughtItemsCount(entry.count),
        leading: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: entry.iconBackgroundColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            iconData,
            size: 13,
            color: entry.color,
          ),
        ),
      );
    }).toList();
  }

  List<NotionBreakdownItem> _buildTagBreakdownItems(
    BuildContext context,
    List<TagBreakdownEntry> entries,
  ) {
    return entries.map((entry) {
      final name =
          entry.isUntagged ? context.l10n.untagged : (entry.customName ?? entry.id);
      return NotionBreakdownItem(
        id: entry.id,
        name: name,
        amount: entry.amount,
        percentage: entry.percentage,
        color: entry.color,
        subtitle: context.l10n.statsBoughtItemsCount(entry.count),
        leading: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: entry.isUntagged
                ? AppColors.notionWarmGreyBg
                : entry.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            entry.isUntagged
                ? Icons.label_off_outlined
                : Icons.label_outline_rounded,
            size: 13,
            color: entry.color,
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final familyId = ref.watch(currentFamilyIdProvider);

    if (familyId == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: LoadingState()),
      );
    }

    final summaryAsync = ref.watch(
      statisticsSummaryProvider((
        familyId: familyId,
        selectedListId: _selectedListId,
        period: _selectedPeriod,
      )),
    );
    final currency = ref.watch(currencyProvider);
    final listsAsync = ref.watch(shoppingListsStreamProvider(familyId));
    final allStores = ref.watch(allStoresProvider);
    final familyAsync = ref.watch(currentFamilyProvider);
    final familyMembersAsync = ref.watch(familyMembersStreamProvider);
    final family = familyAsync.value;
    final familyMembers = familyMembersAsync.value ?? <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: summaryAsync.when(
        loading: () => const LoadingState(),
        error: (error, stack) => ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.statsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () =>
              ref.invalidate(familyAllItemsStreamProvider(familyId)),
        ),
        data: (summary) {
          final lists = listsAsync.value ?? <ShoppingList>[];
          final purchasedItems = summary.purchasedItems;
          final pendingItems = summary.pendingItems;
          final totalSpent = summary.totalSpent;
          final totalPlanned = summary.totalPlanned;
          final avgPrice = summary.avgPrice;
          final storeBreakdownItems = _buildStoreBreakdownItems(
            context,
            summary.storeBreakdowns,
          );
          final tagBreakdownItems = _buildTagBreakdownItems(
            context,
            summary.tagBreakdowns,
          );

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: CustomScrollView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
            physics: const SnappyBouncingScrollPhysics(),
            slivers: [
              NotionSliverHeader(
                title: context.l10n.tabStats,
              ),

              // Notion Панель фильтров: Селектор списка + Селектор периода
              SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      12,
                      AppSpacing.screenPadding,
                      6,
                    ),
                    child: Row(
                      children: [
                        // Селектор списков
                        _buildListSelectorPill(lists, context),
                        const SizedBox(width: 8),

                        // Селектор периода
                        _buildPeriodSelectorPill(context),
                      ],
                    ),
                  ),
                ),
              ),

              // Основной контент страницы статистики
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // 1. БЛОК: Семейный бюджет и прогноз темпа трат
                    RepaintBoundary(
                      child: NotionBudgetCard(
                        monthlyBudget: family?.monthlyBudget,
                        totalSpent: totalSpent,
                        onEditBudget: () {
                          NotionEditBudgetDialog.show(
                            context: context,
                            initialBudget: family?.monthlyBudget,
                            onSave: (newBudget) {
                              ref
                                  .read(familyRepositoryProvider)
                                  .updateMonthlyBudget(familyId, newBudget);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // 2. БЛОК: Ключевые метрики (KPI Карточки)
                    RepaintBoundary(
                      child: Row(
                        children: [
                          // Траты (Notion Green)
                          Expanded(
                            child: NotionKpiCard(
                              label: context.l10n.statsTotalSpentLabel,
                              value: formatCurrencySmart(
                                totalSpent,
                                currency: currency,
                              ),
                              badgeText: context.l10n.statsBoughtItemsCount(
                                purchasedItems.length,
                              ),
                              badgeIcon: Icons.check_circle_outline_rounded,
                              badgeColor: AppColors.notionGreen,
                            ),
                          ),
                          const SizedBox(width: 8),

                          // В планах (Notion Blue)
                          Expanded(
                            child: NotionKpiCard(
                              label: context.l10n.statsPlannedLabel,
                              value: formatCurrencySmart(
                                totalPlanned,
                                currency: currency,
                              ),
                              badgeText: context.l10n.statsPlannedItemsCount(
                                pendingItems.length,
                              ),
                              badgeIcon: Icons.access_time_rounded,
                              badgeColor: AppColors.notionBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Средний чек/товар (Notion Warm Stone)
                    RepaintBoundary(
                      child: NotionKpiCard(
                        label: context.l10n.statsAvgItemPrice,
                        value: formatCurrencySmart(
                          avgPrice,
                          currency: currency,
                        ),
                        badgeText: purchasedItems.isNotEmpty
                            ? context.l10n.itemsCount(purchasedItems.length)
                            : null,
                        badgeIcon: Icons.analytics_outlined,
                        badgeColor: AppColors.textTertiary,
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 3. БЛОК: Смарт-инсайты (Notion Callout)
                    RepaintBoundary(
                      child: NotionInsightsCard(
                        purchasedItems: purchasedItems,
                        pendingItems: pendingItems,
                        avgPrice: avgPrice,
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 4. БЛОК: Разбивка по магазинам (если есть покупки)
                    if (storeBreakdownItems.isNotEmpty) ...[
                      RepaintBoundary(
                        child: NotionBreakdownSection(
                          title: context.l10n.statsStoreBreakdown,
                          items: storeBreakdownItems,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // 5. БЛОК: Разбивка по тегам и категориям (если есть покупки)
                    if (tagBreakdownItems.isNotEmpty) ...[
                      RepaintBoundary(
                        child: NotionBreakdownSection(
                          title: context.l10n.statsTagBreakdown,
                          items: tagBreakdownItems,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // 6. БЛОК: Вклад участников семьи
                    if (purchasedItems.isNotEmpty) ...[
                      RepaintBoundary(
                        child: NotionFamilyContribution(
                          purchasedItems: purchasedItems,
                          familyMembers: familyMembers,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // 7. БЛОК: История покупок
                    RepaintBoundary(
                      child: NotionPurchaseHistory(
                        purchasedItems: purchasedItems,
                        allStores: allStores,
                        tagsMap: summary.combinedTagsMap,
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 8. БЛОК: Тизер Pro-возможностей (Paywall)
                    const RepaintBoundary(
                      child: NotionProTeaserCard(),
                    ),

                    const SizedBox(height: 96),
                  ]),
                ),
              ),
            ],
          ),
        ),
      );
    },
  ),
);
  }

  /// Спокойный фильтр-пилл выбора списка покупок в стиле Notion
  Widget _buildListSelectorPill(
    List<ShoppingList> lists,
    BuildContext context,
  ) {
    String currentListName = context.l10n.allListsScope;
    IconData currentListIcon = Icons.folder_open_outlined;
    Color currentListColor = AppColors.textSecondary;

    if (_selectedListId != null) {
      final found = lists.where((l) => l.id == _selectedListId).firstOrNull;
      if (found != null) {
        currentListName = found.name;
        currentListIcon = ListIconResolver.resolve(found.emoji);
        currentListColor = ListIconResolver.resolveColor(found.emoji);
      }
    }

    final items = <NotionDropdownMenuItem<String>>[
      NotionDropdownMenuItem<String>(
        value: _allListsId,
        title: context.l10n.allListsScope,
        leading: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: AppColors.notionWarmGreyBg,
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Icon(
            Icons.folder_open_outlined,
            size: 12,
            color: AppColors.notionWarmGrey,
          ),
        ),
        isSelected: _selectedListId == null,
      ),
      for (final l in lists)
        NotionDropdownMenuItem<String>(
          value: l.id,
          title: l.name,
          leading: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: ListIconResolver.resolveBackgroundColor(l.emoji),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              ListIconResolver.resolve(l.emoji),
              size: 12,
              color: ListIconResolver.resolveColor(l.emoji),
            ),
          ),
          isSelected: _selectedListId == l.id,
        ),
    ];

    return Container(
      key: _listSelectorKey,
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          splashColor: Colors.transparent,
          highlightColor: AppColors.outlineVariant.withValues(alpha: 0.2),
          onTap: () {
            HapticFeedback.selectionClick();
            showNotionDropdownPopover<String>(
              context: context,
              anchorKey: _listSelectorKey,
              items: items,
              width: 220,
              onSelected: (val) {
                setState(() {
                  _selectedListId = val == _allListsId ? null : val;
                });
              },
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  currentListIcon,
                  size: 14,
                  color: currentListColor,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    currentListName,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Спокойный фильтр-пилл выбора периода в стиле Notion
  Widget _buildPeriodSelectorPill(BuildContext context) {
    final currentLabel = _getPeriodLabel(_selectedPeriod, context);

    final items = <NotionDropdownMenuItem<StatsPeriod>>[
      for (final p in StatsPeriod.values)
        NotionDropdownMenuItem<StatsPeriod>(
          value: p,
          title: _getPeriodLabel(p, context),
          icon: Icons.calendar_today_outlined,
          isSelected: _selectedPeriod == p,
        ),
    ];

    return Container(
      key: _periodSelectorKey,
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          splashColor: Colors.transparent,
          highlightColor: AppColors.outlineVariant.withValues(alpha: 0.2),
          onTap: () {
            HapticFeedback.selectionClick();
            showNotionDropdownPopover<StatsPeriod>(
              context: context,
              anchorKey: _periodSelectorKey,
              items: items,
              width: 190,
              onSelected: (val) {
                setState(() => _selectedPeriod = val);
              },
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  currentLabel,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
