import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../chips/store_badge.dart';
import '../fields/store_selector.dart';

enum ShoppingItemStatus {
  planned,
  purchased,
}

class ShoppingItemTile extends StatelessWidget {
  const ShoppingItemTile({
    super.key,
    required this.name,
    required this.store,
    required this.quantity,
    required this.status,
    this.estimatedPrice,
    this.note,
    this.addedBy,
    this.purchasedBy,
    this.onTap,
  });

  final String name;
  final StoreType store;
  final int quantity;
  final double? estimatedPrice;
  final String? note;
  final ShoppingItemStatus status;
  final String? addedBy;
  final String? purchasedBy;
  final VoidCallback? onTap;

  String _formatUsd(double value) {
    return '\$${value.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final isPurchased = status == ShoppingItemStatus.purchased;

    final price = estimatedPrice;
    final lineTotal = price == null ? null : price * quantity;

    final metaStyle = AppTextStyles.bodySecondary.copyWith(
      color: isPurchased ? AppColors.textTertiary : AppColors.textSecondary,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: isPurchased ? AppColors.divider.withValues(alpha: 0.6) : AppColors.divider,
        ),
        boxShadow: isPurchased
            ? const [
                BoxShadow(
                  color: AppColors.divider,
                  offset: Offset(0, 1),
                  blurRadius: 0,
                ),
              ]
            : const [
                BoxShadow(
                  color: AppColors.divider,
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.mediumBorder,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: isPurchased ? FontWeight.w500 : FontWeight.w700,
                          decoration:
                              isPurchased ? TextDecoration.lineThrough : null,
                          color: isPurchased
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (price != null)
                      Text(
                        _formatUsd(lineTotal ?? price),
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isPurchased
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                          decoration:
                              isPurchased ? TextDecoration.lineThrough : null,
                        ),
                      ),
                  ],
                ),
                if (note != null && note!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    note!,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: isPurchased
                          ? AppColors.textTertiary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StoreBadge(store: store, muted: isPurchased),
                    // Количество со значком
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 14,
                          color: isPurchased
                              ? AppColors.textTertiary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text('$quantity шт.', style: metaStyle),
                      ],
                    ),
                    // Кто добавил
                    if (addedBy != null && addedBy!.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: isPurchased
                                ? AppColors.textTertiary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            addedBy!,
                            style: metaStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}