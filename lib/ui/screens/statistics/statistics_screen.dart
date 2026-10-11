import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/string_utils.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'widgets/notion_breakdown_section.dart';
import 'widgets/notion_budget_card.dart';
import 'widgets/notion_edit_budget_dialog.dart';
import 'widgets/notion_family_contribution.dart';
import 'widgets/notion_insights_card.dart';
import 'widgets/notion_kpi_card.dart';
import 'widgets/notion_pro_teaser_card.dart';
import 'widgets/notion_purchase_history.dart';

/// Период выборки статистики.
enum StatsPeriod {
  thisMonth,
  lastMonth,
  last7Days,
  allTime,
}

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

  String _getPeriodLabel(StatsPeriod period, BuildContext context) {
    return switch (period) {
      StatsPeriod.thisMonth => context.l10n.statsPeriodMonth,
      StatsPeriod.lastMonth => context.l10n.statsPeriodPrevMonth,
      StatsPeriod.last7Days => context.l10n.statsPeriodWeek,
      StatsPeriod.allTime => context.l10n.statsPeriodAllTime,
    };
  }

  bool _isItemInPeriod(ShoppingItem item, StatsPeriod period, DateTime now) {
    final d = item.updatedAt;
    return switch (period) {
      StatsPeriod.thisMonth => d.year == now.year && d.month == now.month,
      StatsPeriod.lastMonth => () {
          final prevMonth = DateTime(now.year, now.month - 1, 1);
          return d.year == prevMonth.year && d.month == prevMonth.month;
        }(),
      StatsPeriod.last7Days =>
        d.isAfter(now.subtract(const Duration(days: 7))),
      StatsPeriod.allTime => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final familyId = ref.watch(currentFamilyIdProvider);

    if (familyId == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: LoadingState()),
      );
    }

    final allItemsAsync = ref.watch(familyAllItemsStreamProvider(familyId));
    final listsAsync = ref.watch(shoppingListsStreamProvider(familyId));
    final allStores = ref.watch(allStoresProvider);
    final allTags = ref.watch(customTagsProvider);
    final familyAsync = ref.watch(currentFamilyProvider);
    final familyMembersAsync = ref.watch(familyMembersStreamProvider);
    final family = familyAsync.value;
    final familyMembers = familyMembersAsync.value ?? <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: allItemsAsync.when(
        loading: () => const LoadingState(),
        error: (error, stack) => ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.statsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () =>
              ref.invalidate(familyAllItemsStreamProvider(familyId)),
        ),
        data: (allItems) {
          final lists = listsAsync.value ?? <ShoppingList>[];
          final now = DateTime.now();

          // 1. Фильтрация по списку
          final listFilteredItems = _selectedListId == null
              ? allItems
              : allItems.where((i) => i.listId == _selectedListId).toList();

          // 2. Фильтрация по периоду
          final periodItems = listFilteredItems
              .where((i) => _isItemInPeriod(i, _selectedPeriod, now))
              .toList();

          // Купленные и запланированные
          final purchasedItems =
              periodItems.where((i) => i.isDone).toList()
                ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          final pendingItems = periodItems.where((i) => !i.isDone).toList();

          // KPI показатели
          final totalSpent = purchasedItems.fold<double>(
            0.0,
            (sum, item) => sum + item.estimatedTotal,
          );
          final totalPlanned = pendingItems.fold<double>(
            0.0,
            (sum, item) => sum + item.estimatedTotal,
          );
          final avgPrice = purchasedItems.isEmpty
              ? 0.0
              : totalSpent / purchasedItems.length;

          // 3. Подготовка данных магазинов (Notion breakdown)
          final storeMap = <String, double>{};
          final storeCounts = <String, int>{};
          for (final item in purchasedItems) {
            final key = item.storeKey.trim().toLowerCase();
            final canonicalKey = (key == 'другой') ? 'other' : key;
            storeMap[canonicalKey] =
                (storeMap[canonicalKey] ?? 0.0) + item.estimatedTotal;
            storeCounts[canonicalKey] =
                (storeCounts[canonicalKey] ?? 0) + 1;
          }

          final storeBreakdownItems = <NotionBreakdownItem>[];
          final handledStores = <String>{};

          for (final store in allStores) {
            final key = store.id.trim().toLowerCase();
            final canonicalKey = (key == 'другой') ? 'other' : key;
            final amount = storeMap[canonicalKey] ?? 0.0;
            if (amount > 0 && !handledStores.contains(canonicalKey)) {
              storeBreakdownItems.add(
                NotionBreakdownItem(
                  id: canonicalKey,
                  name: store.name,
                  amount: amount,
                  percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                  color: store.colorValue != null
                      ? Color(store.colorValue!)
                      : AppColors.primary,
                  subtitle: context.l10n.statsBoughtItemsCount(
                    storeCounts[canonicalKey] ?? 0,
                  ),
                  leading: Icon(
                    StoreIcons.getIcon(store.iconName),
                    size: 15,
                    color: store.colorValue != null
                        ? Color(store.colorValue!)
                        : AppColors.primary,
                  ),
                ),
              );
              handledStores.add(canonicalKey);
            }
          }

          // Для магазинов не из allStores
          for (final key in storeMap.keys) {
            if (!handledStores.contains(key)) {
              final amount = storeMap[key] ?? 0.0;
              if (amount > 0) {
                storeBreakdownItems.add(
                  NotionBreakdownItem(
                    id: key,
                    name: key == 'other' ? 'Other' : key,
                    amount: amount,
                    percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                    color: AppColors.secondary,
                    subtitle: context.l10n.statsBoughtItemsCount(
                      storeCounts[key] ?? 0,
                    ),
                    leading: const Icon(
                      Icons.storefront_outlined,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
                handledStores.add(key);
              }
            }
          }
          storeBreakdownItems.sort((a, b) => b.amount.compareTo(a.amount));

          // 4. Подготовка данных тегов / категорий (Notion breakdown)
          final allTagsMap = {for (final t in allTags) t.id: t};
          final tagMap = <String, double>{};
          final tagCounts = <String, int>{};
          final customTagInfo = <String, ItemTag>{};

          for (final item in purchasedItems) {
            final tagId = item.tagId?.trim() ?? '';
            tagMap[tagId] = (tagMap[tagId] ?? 0.0) + item.estimatedTotal;
            tagCounts[tagId] = (tagCounts[tagId] ?? 0) + 1;
            if (tagId.isNotEmpty &&
                !allTagsMap.containsKey(tagId) &&
                !customTagInfo.containsKey(tagId)) {
              customTagInfo[tagId] = ItemTag(
                id: tagId,
                name: item.tagName ?? tagId,
                colorValue: item.tagColor ?? ItemTag.presetColorValues.first,
              );
            }
          }

          final tagBreakdownItems = <NotionBreakdownItem>[];
          for (final tagId in tagMap.keys) {
            final amount = tagMap[tagId] ?? 0.0;
            if (amount <= 0) continue;

            if (tagId.isEmpty) {
              tagBreakdownItems.add(
                NotionBreakdownItem(
                  id: '',
                  name: context.l10n.untagged,
                  amount: amount,
                  percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                  color: AppColors.textTertiary,
                  subtitle: context.l10n.statsBoughtItemsCount(
                    tagCounts[''] ?? 0,
                  ),
                  leading: const Icon(
                    Icons.label_off_outlined,
                    size: 14,
                    color: AppColors.textTertiary,
                  ),
                ),
              );
            } else {
              final tag = allTagsMap[tagId] ?? customTagInfo[tagId];
              final tagName = tag?.name ?? tagId;
              final tagColor = tag?.color ?? AppColors.primary;
              tagBreakdownItems.add(
                NotionBreakdownItem(
                  id: tagId,
                  name: tagName,
                  amount: amount,
                  percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                  color: tagColor,
                  subtitle: context.l10n.statsBoughtItemsCount(
                    tagCounts[tagId] ?? 0,
                  ),
                  leading: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: tagColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }
          }
          tagBreakdownItems.sort((a, b) => b.amount.compareTo(a.amount));

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // Notion AppBar — согласован с главным экраном списков и настроек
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
                floating: false,
                pinned: false,
                automaticallyImplyLeading: false,
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1.0),
                  child: Divider(
                    height: 1.0,
                    thickness: 1.0,
                    color: AppColors.divider,
                  ),
                ),
              ),

              // Notion Панель фильтров: Селектор списка + Селектор периода
              SliverToBoxAdapter(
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

              // Основной контент страницы статистики
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // 1. БЛОК: Семейный бюджет и прогноз темпа трат
                    NotionBudgetCard(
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
                    const SizedBox(height: AppSpacing.sm),

                    // 2. БЛОК: Ключевые метрики (KPI Карточки)
                    Row(
                      children: [
                        // Траты
                        Expanded(
                          child: NotionKpiCard(
                            label: context.l10n.statsTotalSpentLabel,
                            value: formatCurrencySmart(totalSpent),
                            badgeText: context.l10n.statsBoughtItemsCount(
                              purchasedItems.length,
                            ),
                            badgeIcon: Icons.check_circle_outline_rounded,
                            badgeColor: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),

                        // В планах
                        Expanded(
                          child: NotionKpiCard(
                            label: context.l10n.statsPlannedLabel,
                            value: formatCurrencySmart(totalPlanned),
                            badgeText: context.l10n.statsPlannedItemsCount(
                              pendingItems.length,
                            ),
                            badgeIcon: Icons.access_time_rounded,
                            badgeColor: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Средний чек/товар
                    NotionKpiCard(
                      label: context.l10n.statsAvgItemPrice,
                      value: formatCurrencySmart(avgPrice),
                      badgeText: purchasedItems.isNotEmpty
                          ? '${purchasedItems.length} поз.'
                          : null,
                      badgeIcon: Icons.analytics_outlined,
                      badgeColor: AppColors.textSecondary,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 3. БЛОК: Смарт-инсайты (Notion Callout)
                    NotionInsightsCard(
                      purchasedItems: purchasedItems,
                      pendingItems: pendingItems,
                      avgPrice: avgPrice,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 4. БЛОК: Разбивка по магазинам (если есть покупки)
                    if (storeBreakdownItems.isNotEmpty) ...[
                      NotionBreakdownSection(
                        title: context.l10n.statsStoreBreakdown,
                        items: storeBreakdownItems,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // 5. БЛОК: Разбивка по тегам и категориям (если есть покупки)
                    if (tagBreakdownItems.isNotEmpty) ...[
                      NotionBreakdownSection(
                        title: context.l10n.statsTagBreakdown,
                        items: tagBreakdownItems,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // 6. БЛОК: Вклад участников семьи
                    if (purchasedItems.isNotEmpty) ...[
                      NotionFamilyContribution(
                        purchasedItems: purchasedItems,
                        familyMembers: familyMembers,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // 7. БЛОК: История покупок
                    NotionPurchaseHistory(
                      purchasedItems: purchasedItems,
                      allStores: allStores,
                      tagsMap: {...allTagsMap, ...customTagInfo},
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 8. БЛОК: Тизер Pro-возможностей (Paywall)
                    const NotionProTeaserCard(),

                    const SizedBox(height: AppSpacing.xl),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Пилл выбора списка покупок в стиле Notion
  Widget _buildListSelectorPill(
    List<ShoppingList> lists,
    BuildContext context,
  ) {
    String currentListName = context.l10n.allListsScope;
    IconData currentListIcon = Icons.folder_open_outlined;

    if (_selectedListId != null) {
      final found = lists.where((l) => l.id == _selectedListId).firstOrNull;
      if (found != null) {
        currentListName = found.name;
        currentListIcon = ListIconResolver.resolve(found.emoji);
      }
    }

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: AppColors.surface,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.outlineVariant, width: 1.0),
          ),
        ),
      ),
      child: PopupMenuButton<String>(
        tooltip: '',
        color: AppColors.surface,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.outlineVariant, width: 1.0),
        ),
        onSelected: (val) {
          setState(() {
            _selectedListId = val == _allListsId ? null : val;
          });
        },
        itemBuilder: (ctx) => [
          PopupMenuItem<String>(
            value: _allListsId,
            child: Row(
              children: [
                const Icon(
                  Icons.folder_open_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  context.l10n.allListsScope,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight: _selectedListId == null
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          for (final l in lists)
            PopupMenuItem<String>(
              value: l.id,
              child: Row(
                children: [
                  Icon(
                    ListIconResolver.resolve(l.emoji),
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.name,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontSize: 13,
                        fontWeight: _selectedListId == l.id
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                currentListIcon,
                size: 14,
                color: AppColors.textSecondary,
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
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Пилл выбора периода в стиле Notion
  Widget _buildPeriodSelectorPill(BuildContext context) {
    final currentLabel = _getPeriodLabel(_selectedPeriod, context);

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: AppColors.surface,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.outlineVariant, width: 1.0),
          ),
        ),
      ),
      child: PopupMenuButton<StatsPeriod>(
        tooltip: '',
        color: AppColors.surface,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.outlineVariant, width: 1.0),
        ),
        onSelected: (val) {
          setState(() => _selectedPeriod = val);
        },
        itemBuilder: (ctx) => [
          for (final p in StatsPeriod.values)
            PopupMenuItem<StatsPeriod>(
              value: p,
              child: Text(
                _getPeriodLabel(p, context),
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontSize: 13,
                  fontWeight: _selectedPeriod == p
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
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
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
