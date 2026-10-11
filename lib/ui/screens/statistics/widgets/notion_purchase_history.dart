import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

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
  // По умолчанию раскрываем первый (самый свежий) день
  final Set<DateTime> _expandedDays = {};
  bool _didInitExpanded = false;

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
      return DateFormat('d MMMM yyyy', locale).format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.purchasedItems.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.outlineVariant,
            width: 1.0,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 32,
                color: AppColors.textTertiary,
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.noPurchaseHistory,
                style: AppTextStyles.titleMedium.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.noPurchaseHistoryPrompt,
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 12,
                  color: AppColors.textTertiary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final grouped = _groupByDay(widget.purchasedItems);
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final visibleDays = days.take(widget.maxDays).toList();

    if (!_didInitExpanded && visibleDays.isNotEmpty) {
      _expandedDays.add(visibleDays.first);
      _didInitExpanded = true;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Заголовок
          Text(
            context.l10n.purchaseHistory,
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),

          // Список дней с покупками
          for (int i = 0; i < visibleDays.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
            _buildDayGroup(
              day: visibleDays[i],
              items: grouped[visibleDays[i]]!,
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
          highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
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
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _formatDayTitle(day, context),
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '(${items.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary,
                  ),
                ),
                const Spacer(),
                Text(
                  formatCurrencySmart(dayTotal),
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Раскрывающийся список купленных товаров
        if (isExpanded) ...[
          Padding(
            padding: const EdgeInsets.only(left: 22, bottom: 8, top: 2),
            child: Column(
              children: [
                for (final item in items)
                  Builder(
                    builder: (context) {
                      final tagId = item.tagId?.trim() ?? '';
                      final tag = tagId.isNotEmpty ? widget.tagsMap[tagId] : null;
                      final Color? resolvedTagColor = tag?.color ??
                          (item.tagColor != null ? Color(item.tagColor!) : null);
                      final Color markerColor = resolvedTagColor ??
                          AppColors.textTertiary.withValues(alpha: 0.35);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3.5),
                        child: Row(
                          children: [
                            // Точка категории (цвет тега) или нейтральный кружок (если без тега)
                            Container(
                              width: 5.5,
                              height: 5.5,
                              decoration: BoxDecoration(
                                color: markerColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),

                        // Название товара
                        Expanded(
                          child: Text(
                            item.name,
                            style: AppTextStyles.bodyPrimary.copyWith(
                              fontSize: 12.5,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),

                        // Количество
                        if (item.quantity > 1) ...[
                          Text(
                            '${item.quantity} шт.',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textTertiary,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],

                        // Сумма
                        Text(
                          formatCurrencySmart(item.estimatedTotal),
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
