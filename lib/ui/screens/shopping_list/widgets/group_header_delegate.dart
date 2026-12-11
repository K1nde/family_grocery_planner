import 'package:flutter/material.dart';

import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Режим группировки товаров в списке покупок.
enum GroupingMode { none, tag, store }

/// Делегат заголовка группы товаров (по магазину или тегу) в стиле Notion.
class GroupHeaderDelegate extends SliverPersistentHeaderDelegate {
  GroupHeaderDelegate({
    required this.title,
    this.dotColor,
    required this.itemCount,
  });

  final String title;
  final Color? dotColor;
  final int itemCount;

  @override
  double get minExtent => 38.0;

  @override
  double get maxExtent => 38.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = AppThemeColors.of(context);
    return Container(
      color: colors.background,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
        vertical: 8.0,
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          if (dotColor != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context).clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.35,
              ),
              style: AppTextStyles.bodyPrimary.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '($itemCount)',
            textScaler: MediaQuery.textScalerOf(context).clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.35,
            ),
            style: AppTextStyles.bodySecondary.copyWith(
              color: colors.textTertiary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant GroupHeaderDelegate oldDelegate) {
    return title != oldDelegate.title ||
        dotColor != oldDelegate.dotColor ||
        itemCount != oldDelegate.itemCount;
  }
}
