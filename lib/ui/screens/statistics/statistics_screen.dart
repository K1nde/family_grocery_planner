import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/app_currency.dart';
import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/string_utils.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../models/shopping_list.dart';
import '../../components/app_top_bar.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/popovers/notion_anchored_popover.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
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
    final colors = AppThemeColors.of(context);
    return entries.map((entry) {
      final name = entry.isNoStore
          ? context.l10n.noStoreLabel
          : (entry.isOther ? context.l10n.storeOther : (entry.customName ?? entry.id));
      final iconData = entry.iconName != null
          ? StoreIcons.getIcon(entry.iconName!)
          : Icons.storefront_outlined;
      final iconBg = colors.adaptIconBackground(
        entry.iconBackgroundColor,
        entry.color,
      );
      final iconFg = colors.adaptIconColor(entry.color);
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
            color: iconBg,
            borderRadius: AppRadius.xsBorder,
          ),
          child: Icon(
            iconData,
            size: 13,
            color: iconFg,
          ),
        ),
      );
    }).toList();
  }

  List<NotionBreakdownItem> _buildTagBreakdownItems(
    BuildContext context,
    List<TagBreakdownEntry> entries,
  ) {
    final colors = AppThemeColors.of(context);
    return entries.map((entry) {
      final name =
          entry.isUntagged ? context.l10n.untagged : (entry.customName ?? entry.id);
      final iconBg = entry.isUntagged
          ? colors.notionWarmGreyBg
          : (colors.isDark
              ? colors.adaptIconBackground(entry.color, entry.color)
              : entry.color.withValues(alpha: 0.12));
      final iconFg = entry.isUntagged
          ? colors.textTertiary
          : colors.adaptIconColor(entry.color);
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
            color: iconBg,
            borderRadius: AppRadius.xsBorder,
          ),
          child: Icon(
            entry.isUntagged
                ? Icons.label_off_outlined
                : Icons.label_outline_rounded,
            size: 13,
            color: iconFg,
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final familyId = ref.watch(currentFamilyIdProvider);

    if (familyId == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const Center(child: LoadingState()),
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
    final lists = ref.watch(
      shoppingListsStreamProvider(familyId)
          .select((async) => async.value ?? const <ShoppingList>[]),
    );
    final allStores = ref.watch(allStoresProvider);
    final monthlyBudget = ref.watch(
      currentFamilyProvider.select((async) => async.value?.monthlyBudget),
    );
    final familyMembers = ref.watch(
      familyMembersStreamProvider
          .select((async) => async.value ?? const <Map<String, dynamic>>[]),
    );

    return Scaffold(
      backgroundColor: colors.background,
      body: summaryAsync.when(
        loading: () => const LoadingState(),
        error: (error, stack) => ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.statsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () {
            ref.invalidate(familyPendingItemsStreamProvider(familyId));
            ref.invalidate(
              familyTransactionsStreamProvider((
                familyId: familyId,
                period: _selectedPeriod,
              )),
            );
          },
        ),
        data: (summary) {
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
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        // Селектор списков
                        _buildListSelectorPill(lists, context),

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
                        monthlyBudget: monthlyBudget,
                        totalSpent: totalSpent,
                        period: _selectedPeriod,
                        onEditBudget: () {
                          NotionEditBudgetDialog.show(
                            context: context,
                            initialBudget: monthlyBudget,
                            onSave: (newBudget) async {
                              try {
                                await ref
                                    .read(familyRepositoryProvider)
                                    .updateMonthlyBudget(familyId, newBudget);
                              } catch (e, stack) {
                                AppLogger.warning(
                                  'Failed to update monthly budget',
                                  tag: 'Statistics',
                                  error: e,
                                  stackTrace: stack,
                                );
                                if (!context.mounted) return;
                                showAppSnackBar(
                                  context,
                                  context.l10n.updateBudgetFailed,
                                  isError: true,
                                );
                              }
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
                              badgeColor: colors.notionGreen,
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
                              badgeColor: colors.notionBlue,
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
                        badgeText: summary.pricedPurchasedCount > 0
                            ? context.l10n.itemsCount(summary.pricedPurchasedCount)
                            : null,
                        badgeIcon: Icons.analytics_outlined,
                        badgeColor: colors.textTertiary,
                      ),
                    ),

                    if (summary.hasMixedCurrencies) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _MixedCurrencyNoticeBanner(summary: summary),
                    ],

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

  List<NotionDropdownMenuItem<String>> _buildListDropdownItems(
    BuildContext context,
    List<ShoppingList> lists,
  ) {
    final colors = AppThemeColors.of(context);
    return <NotionDropdownMenuItem<String>>[
      NotionDropdownMenuItem<String>(
        value: _allListsId,
        title: context.l10n.allListsScope,
        leading: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: colors.notionWarmGreyBg,
            borderRadius: AppRadius.xsBorder,
          ),
          child: Icon(
            Icons.folder_open_outlined,
            size: 12,
            color: colors.notionWarmGrey,
          ),
        ),
        isSelected: _selectedListId == null,
      ),
      for (final l in lists)
        NotionDropdownMenuItem<String>(
          value: l.id,
          title: l.name,
          leading: Builder(
            builder: (_) {
              final iconColor = ListIconResolver.resolveColor(l.emoji);
              final bgColor = colors.adaptIconBackground(
                ListIconResolver.resolveBackgroundColor(l.emoji),
                iconColor,
              );
              final fgColor = colors.adaptIconColor(iconColor);
              return Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: AppRadius.xsBorder,
                ),
                child: Icon(
                  ListIconResolver.resolve(l.emoji),
                  size: 12,
                  color: fgColor,
                ),
              );
            },
          ),
          isSelected: _selectedListId == l.id,
        ),
    ];
  }

  /// Спокойный фильтр-пилл выбора списка покупок в стиле Notion
  Widget _buildListSelectorPill(
    List<ShoppingList> lists,
    BuildContext context,
  ) {
    final colors = AppThemeColors.of(context);
    String currentListName = context.l10n.allListsScope;
    IconData currentListIcon = Icons.folder_open_outlined;
    Color currentListColor = colors.textSecondary;

    if (_selectedListId != null) {
      final found = lists.where((l) => l.id == _selectedListId).firstOrNull;
      if (found != null) {
        currentListName = found.name;
        currentListIcon = ListIconResolver.resolve(found.emoji);
        currentListColor =
            colors.adaptIconColor(ListIconResolver.resolveColor(found.emoji));
      }
    }

    return Container(
      key: _listSelectorKey,
      constraints: const BoxConstraints(minHeight: 32),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.smallBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.smallBorder,
          splashColor: Colors.transparent,
          highlightColor: colors.outlineVariant.withValues(alpha: 0.2),
          onTap: () {
            HapticFeedback.selectionClick();
            showNotionDropdownPopover<String>(
              context: context,
              anchorKey: _listSelectorKey,
              items: _buildListDropdownItems(context, lists),
              width: 220,
              onSelected: (val) {
                setState(() {
                  _selectedListId = val == _allListsId ? null : val;
                });
              },
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  currentListIcon,
                  size: 14,
                  color: currentListColor,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(
                      currentListName,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 15,
                  color: colors.textSecondary,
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
    final colors = AppThemeColors.of(context);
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
      constraints: const BoxConstraints(minHeight: 32),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.smallBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.smallBorder,
          splashColor: Colors.transparent,
          highlightColor: colors.outlineVariant.withValues(alpha: 0.2),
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    currentLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 15,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MixedCurrencyNoticeBanner extends StatelessWidget {
  const _MixedCurrencyNoticeBanner({required this.summary});

  final StatisticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    final positiveSpent = <MapEntry<String, double>>[
      for (final entry in summary.spentByCurrency.entries)
        if (entry.value > 0) entry,
    ];
    final sourceEntries = positiveSpent.length > 1
        ? positiveSpent
        : <MapEntry<String, double>>[
            for (final code in <String>{
              ...summary.spentByCurrency.keys,
              ...summary.plannedByCurrency.keys,
            })
              if ((summary.spentByCurrency[code] ??
                      summary.plannedByCurrency[code] ??
                      0.0) >
                  0)
                MapEntry(
                  code,
                  summary.spentByCurrency[code] ??
                      summary.plannedByCurrency[code] ??
                      0.0,
                ),
          ];
    sourceEntries.sort((a, b) => b.value.compareTo(a.value));

    final breakdown = sourceEntries
        .map(
          (entry) => formatCurrencySmart(
            entry.value,
            currency: AppCurrency.fromCode(entry.key),
            locale: localeTag,
          ),
        )
        .join(' · ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.currency_exchange_outlined,
                size: 16,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                context.l10n.statsMixedCurrenciesNotice(breakdown),
                style: AppTextStyles.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
