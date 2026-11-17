import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../components/app_top_bar.dart';
import '../../components/popovers/notion_anchored_popover.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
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
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: LoadingState()),
      );
    }

    final allItemsAsync = ref.watch(familyAllItemsStreamProvider(familyId));
    final listsAsync = ref.watch(shoppingListsStreamProvider(familyId));
    final allStores = ref.watch(allStoresProvider);
    final storeRenames = ref.watch(storeRenamesProvider);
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
            final syncedStore = resolveSyncedStoreKey(
              item.storeKey,
              storeRenames,
              allStores,
            );
            final key = syncedStore.trim().toLowerCase();
            final canonicalKey = (key == 'другой') ? 'other' : key;
            storeMap[canonicalKey] =
                (storeMap[canonicalKey] ?? 0.0) + item.estimatedTotal;
            storeCounts[canonicalKey] =
                (storeCounts[canonicalKey] ?? 0) + 1;
          }

          final storeBreakdownItems = <NotionBreakdownItem>[];
          final handledStores = <String>{};

          for (final store in allStores) {
            final key = store.name.trim().toLowerCase();
            final canonicalKey = (key == 'другой') ? 'other' : key;
            final amount = storeMap[canonicalKey] ?? 0.0;
            if (amount > 0 && !handledStores.contains(canonicalKey)) {
              final Color storeColor = store.colorValue != null
                  ? Color(store.colorValue!)
                  : switch (canonicalKey) {
                      'walmart' => const Color(0xFF337EA9),
                      'kroger' => const Color(0xFF9065B0),
                      'other' => const Color(0xFFCB912F),
                      _ => const Color(0xFF448361),
                    };
              storeBreakdownItems.add(
                NotionBreakdownItem(
                  id: canonicalKey,
                  name: store.name,
                  amount: amount,
                  percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                  color: storeColor,
                  subtitle: context.l10n.statsBoughtItemsCount(
                    storeCounts[canonicalKey] ?? 0,
                  ),
                  leading: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: storeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      StoreIcons.getIcon(store.iconName),
                      size: 13,
                      color: storeColor,
                    ),
                  ),
                ),
              );
              handledStores.add(canonicalKey);
            }
          }

          // Для магазинов не из allStores (включая "Без магазина", "Другой" и пользовательские)
          for (final key in storeMap.keys) {
            if (!handledStores.contains(key)) {
              final amount = storeMap[key] ?? 0.0;
              if (amount > 0) {
                if (key.isEmpty) {
                  // По аналогии с "Без тега": "Без магазина"
                  const noStoreColor = Color(0xFF787774);
                  storeBreakdownItems.add(
                    NotionBreakdownItem(
                      id: '',
                      name: context.l10n.noStoreLabel,
                      amount: amount,
                      percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                      color: noStoreColor,
                      subtitle: context.l10n.statsBoughtItemsCount(
                        storeCounts[''] ?? 0,
                      ),
                      leading: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F1EF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          size: 13,
                          color: noStoreColor,
                        ),
                      ),
                    ),
                  );
                } else {
                  final isOther = key == 'other';
                  final storeName = isOther ? context.l10n.storeOther : key;
                  final storeColor = isOther
                      ? const Color(0xFFCB912F)
                      : const Color(0xFF448361);
                  final bgColor = isOther
                      ? const Color(0xFFFBF3DB)
                      : storeColor.withValues(alpha: 0.12);

                  storeBreakdownItems.add(
                    NotionBreakdownItem(
                      id: key,
                      name: storeName,
                      amount: amount,
                      percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                      color: storeColor,
                      subtitle: context.l10n.statsBoughtItemsCount(
                        storeCounts[key] ?? 0,
                      ),
                      leading: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          Icons.storefront_outlined,
                          size: 13,
                          color: storeColor,
                        ),
                      ),
                    ),
                  );
                }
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
              const untaggedColor = Color(0xFF787774);
              tagBreakdownItems.add(
                NotionBreakdownItem(
                  id: '',
                  name: context.l10n.untagged,
                  amount: amount,
                  percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
                  color: untaggedColor,
                  subtitle: context.l10n.statsBoughtItemsCount(
                    tagCounts[''] ?? 0,
                  ),
                  leading: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F1EF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.label_off_outlined,
                      size: 13,
                      color: untaggedColor,
                    ),
                  ),
                ),
              );
            } else {
              final tag = allTagsMap[tagId] ?? customTagInfo[tagId];
              final tagName = tag?.name ?? tagId;
              final tagColor = tag?.color ?? const Color(0xFF448361);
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
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: tagColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.label_outline_rounded,
                      size: 13,
                      color: tagColor,
                    ),
                  ),
                ),
              );
            }
          }
          tagBreakdownItems.sort((a, b) => b.amount.compareTo(a.amount));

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
              // Notion AppBar — согласован с главным экраном списков и настроек
              AppTopBar.wrapSliver(
                context,
                SliverAppBar(
                  toolbarHeight: AppTopBar.toolbarHeightFor(context),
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
                              value: formatCurrencySmart(totalSpent),
                              badgeText: context.l10n.statsBoughtItemsCount(
                                purchasedItems.length,
                              ),
                              badgeIcon: Icons.check_circle_outline_rounded,
                              badgeColor: const Color(0xFF448361),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // В планах (Notion Blue)
                          Expanded(
                            child: NotionKpiCard(
                              label: context.l10n.statsPlannedLabel,
                              value: formatCurrencySmart(totalPlanned),
                              badgeText: context.l10n.statsPlannedItemsCount(
                                pendingItems.length,
                              ),
                              badgeIcon: Icons.access_time_rounded,
                              badgeColor: const Color(0xFF337EA9),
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
                        value: formatCurrencySmart(avgPrice),
                        badgeText: purchasedItems.isNotEmpty
                            ? context.l10n.itemsCount(purchasedItems.length)
                            : null,
                        badgeIcon: Icons.analytics_outlined,
                        badgeColor: const Color(0xFF787774),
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
                        tagsMap: {...allTagsMap, ...customTagInfo},
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 8. БЛОК: Тизер Pro-возможностей (Paywall)
                    const RepaintBoundary(
                      child: NotionProTeaserCard(),
                    ),

                    const SizedBox(height: AppSpacing.xl),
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
            color: const Color(0xFFF1F1EF),
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Icon(
            Icons.folder_open_outlined,
            size: 12,
            color: Color(0xFF787774),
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
