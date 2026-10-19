import 'package:flutter/material.dart';

import '../../../../core/utils/string_utils.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Элемент разбивки для отображения в секции Notion.
class NotionBreakdownItem {
  const NotionBreakdownItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.percentage,
    required this.color,
    this.subtitle,
    this.leading,
  });

  final String id;
  final String name;
  final double amount;
  final double percentage; // 0.0 - 1.0
  final Color color;
  final String? subtitle;
  final Widget? leading;
}

/// Секция горизонтального распределения расходов (магазины, теги) в стиле Notion.
class NotionBreakdownSection extends StatelessWidget {
  const NotionBreakdownSection({
    super.key,
    required this.title,
    required this.items,
    this.maxVisibleItems = 6,
  });

  final String title;
  final List<NotionBreakdownItem> items;
  final int maxVisibleItems;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleItems = items.take(maxVisibleItems).toList();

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
          // Заголовок секции (чистая типографика Notion без лишних иконок)
          Text(
            title,
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          // Список полос распределения
          for (int i = 0; i < visibleItems.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildRow(visibleItems[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(NotionBreakdownItem item) {
    final percentText = '${(item.percentage * 100).toStringAsFixed(0)}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (item.leading != null) ...[
              item.leading!,
              const SizedBox(width: 8),
            ] else ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],

            Expanded(
              child: Text(
                item.name,
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),

            // Сумма
            Text(
              formatCurrencySmart(item.amount),
              style: AppTextStyles.labelMedium.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),

            // Спокойная нейтральная процентная плашка
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F1EF),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                percentText,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF787774),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),

        // Тонкий Notion прогресс-бар в цвете магазина/тега
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 5.5,
            child: Stack(
              children: [
                Container(
                  color: const Color(0xFFF1F1EF),
                ),
                FractionallySizedBox(
                  widthFactor: item.percentage.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
