import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/items/utils/product_icon_resolver.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../models/shopping_item.dart';
import '../../../components/states/empty_state.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// История совершенных покупок с группировкой по дням в стиле Notion.
class NotionPurchaseHistory extends StatefulWidget {
  const NotionPurchaseHistory({
    super.key,
    required this.purchasedItems,
    this.allStores = const [],
    this.tagsMap = const {},
    this.maxDays = 7,
  });

  final List<ShoppingItem> purchasedItems;
  final List<AppStore> allStores;
  final Map<String, ItemTag> tagsMap;
  final int maxDays;

  @override
  State<NotionPurchaseHistory> createState() => _NotionPurchaseHistoryState();
}

class _NotionPurchaseHistoryState extends State<NotionPurchaseHistory> {
  static final Map<String, DateFormat> _dayFormatCache = {};
  static const int _virtualizeThreshold = 8;

  // По умолчанию раскрываем первый (самый свежий) день
  final Set<DateTime> _expandedDays = {};
  bool _didInitExpanded = false;
  late Map<DateTime, List<ShoppingItem>> _grouped;
  late List<DateTime> _sortedDays;
  late int _visibleDayLimit;

  @override
  void initState() {
    super.initState();
    _visibleDayLimit = widget.maxDays;
    _rebuildGroups();
  }

  @override
  void didUpdateWidget(covariant NotionPurchaseHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maxDays != widget.maxDays) {
      _visibleDayLimit = widget.maxDays;
    }
    if (!identical(oldWidget.purchasedItems, widget.purchasedItems)) {
      _rebuildGroups();
    }
  }

  void _rebuildGroups() {
    final grouped = _groupByDay(widget.purchasedItems);
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    _grouped = grouped;
    _sortedDays = sortedDays;
    if (!_didInitExpanded && _sortedDays.isNotEmpty) {
      _expandedDays.add(_sortedDays.first);
      _didInitExpanded = true;
    }
  }

  Map<DateTime, List<ShoppingItem>> _groupByDay(List<ShoppingItem> items) {
    final Map<DateTime, List<ShoppingItem>> grouped = {};
    for (final item in items) {
      final d = item.updatedAt;
      final dayKey = DateTime(d.year, d.month, d.day);
      grouped.putIfAbsent(dayKey, () => []).add(item);
    }
    return grouped;
  }

  String _formatDayTitle(DateTime date, BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final locale = Localizations.localeOf(context).languageCode;

    if (date == today) {
      return context.l10n.today;
    } else if (date == yesterday) {
      return context.l10n.yesterday;
    } else {
      final formatter = _dayFormatCache.putIfAbsent(
        locale,
        () => DateFormat('d MMMM yyyy', locale),
      );
      return formatter.format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    if (widget.purchasedItems.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mediumBorder,
          border: Border.all(
            color: colors.outlineVariant,
            width: 1.0,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: EmptyState(
          imageAsset: MascotAssets.emptyStats,
          fallbackIcon: Icons.receipt_long_outlined,
          imageHeight: 188,
          title: context.l10n.noPurchaseHistory,
          message: context.l10n.noPurchaseHistoryPrompt,
        ),
      );
    }

    final visibleDays =
        _sortedDays.take(_visibleDayLimit).toList(growable: false);
    final remainingDays = _sortedDays.length - visibleDays.length;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Заголовок секции в спокойном стиле Notion
          Text(
            context.l10n.purchaseHistory.toUpperCase(),
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),

          // Список дней с покупками
          for (int i = 0; i < visibleDays.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: colors.outlineVariant,
              ),
            _buildDayGroup(
              day: visibleDays[i],
              items: _grouped[visibleDays[i]]!,
            ),
          ],

          if (remainingDays > 0) ...[
            Divider(
              height: 1,
              thickness: 1,
              color: colors.outlineVariant,
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.center,
              child: TextButton(
                key: const ValueKey('history_show_more_days_button'),
                style: TextButton.styleFrom(
                  foregroundColor: colors.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () {
                  setState(() {
                    _visibleDayLimit += widget.maxDays;
                  });
                },
                child: Text(
                  context.l10n.showMoreDaysAction(remainingDays),
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayGroup({
    required DateTime day,
    required List<ShoppingItem> items,
  }) {
    final colors = AppThemeColors.of(context);
    final isExpanded = _expandedDays.contains(day);
    final dayTotal = items.fold<double>(
      0.0,
      (sum, item) => sum + item.estimatedTotal,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Заголовок дня (кликом раскрывается/скрывается)
        InkWell(
          splashColor: Colors.transparent,
          highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
          borderRadius: AppRadius.smallBorder,
          onTap: () {
            setState(() {
              if (isExpanded) {
                _expandedDays.remove(day);
              } else {
                _expandedDays.add(day);
              }
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: isExpanded ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          _formatDayTitle(day, context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.notionWarmGreyBg,
                          borderRadius: AppRadius.xsBorder,
                        ),
                        child: Text(
                          '${items.length}',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatCurrencySmart(
                        dayTotal,
                        currency: AppCurrencyScope.of(context),
                      ),
                      style: AppTextStyles.price(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Раскрывающийся список купленных товаров (виртуализируется при больших списках)
        if (isExpanded) ...[
          Padding(
            padding: const EdgeInsets.only(left: 18, bottom: 8, top: 2),
            child: items.length <= _virtualizeThreshold
                ? Column(
                    children: [
                      for (final item in items) _buildHistoryItemRow(item),
                    ],
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.builder(
                      key: ValueKey(
                        'history_day_list_${day.millisecondsSinceEpoch}',
                      ),
                      padding: EdgeInsets.zero,
                      itemCount: items.length,
                      itemBuilder: (context, index) =>
                          _buildHistoryItemRow(items[index]),
                    ),
                  ),
          ),
        ],
      ],
    );
  }

  Widget _buildHistoryItemRow(ShoppingItem item) {
    final colors = AppThemeColors.of(context);
    final categoryInfo = ProductIconResolver.resolve(item.name);
    final catBg = colors.adaptIconBackground(
      categoryInfo.backgroundColor,
      categoryInfo.color,
    );
    final catFg = colors.adaptIconColor(categoryInfo.color);
    final tagId = item.tagId?.trim() ?? '';
    final tag = tagId.isNotEmpty ? widget.tagsMap[tagId] : null;
    final Color? resolvedTagColor =
        tag?.color ?? (item.tagColor != null ? Color(item.tagColor!) : null);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Плоский пастельный значок категории товара
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: catBg,
              borderRadius: AppRadius.xsBorder,
            ),
            child: Center(
              child: FaIcon(
                categoryInfo.icon,
                size: 11,
                color: catFg,
              ),
            ),
          ),
          const SizedBox(width: 8),

          if (resolvedTagColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: resolvedTagColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],

          // Название товара
          Expanded(
            child: Text(
              item.name,
              style: AppTextStyles.bodyPrimary.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: colors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),

          // Сумма и опциональный бейдж количества (справа без переполнения на 320dp/2.0x)
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatCurrencySmart(
                    item.estimatedTotal,
                    currency: AppCurrencyScope.of(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                if (item.quantity > 1) ...[
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.notionWarmGreyBg,
                      borderRadius: AppRadius.checkboxBorder,
                    ),
                    child: Text(
                      '${item.quantity} ${context.l10n.qtySuffix}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
