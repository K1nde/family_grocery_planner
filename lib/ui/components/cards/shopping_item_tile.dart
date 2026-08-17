import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../chips/store_badge.dart';
import '../fields/store_selector.dart';
import 'app_card.dart';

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
    this.purchasedBy,
    this.onTap,
    this.onStatusChanged,
    this.onDelete,
  });

  final String name;
  final StoreType store;
  final int quantity;
  final double? estimatedPrice;
  final String? note;
  final ShoppingItemStatus status;
  final String? purchasedBy;
  final VoidCallback? onTap;
  final ValueChanged<bool?>? onStatusChanged;
  final VoidCallback? onDelete;

  String _formatUsd(double value) {
    return '\$${value.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPurchased = status == ShoppingItemStatus.purchased;

    final price = estimatedPrice;
    final lineTotal = price == null ? null : price * quantity;

    final metaStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: 'Mark $name as purchased',
            checked: isPurchased,
            child: Checkbox(
              value: isPurchased,
              onChanged: onStatusChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    decoration:
                        isPurchased ? TextDecoration.lineThrough : null,
                    color: isPurchased
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                  ),
                ),
                if (note != null && note!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    note!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StoreBadge(store: store),
                    Text('Qty $quantity', style: metaStyle),
                    if (price != null)
                      Text(_formatUsd(price), style: metaStyle),
                    if (lineTotal != null)
                      Text('Total ${_formatUsd(lineTotal)}', style: metaStyle),
                    if (purchasedBy != null && purchasedBy!.isNotEmpty)
                      Text('Purchased by $purchasedBy', style: metaStyle),
                  ],
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Delete item',
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}