import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../theme/app_spacing.dart';
import '../chips/store_badge.dart';
import '../fields/store_selector.dart';
import 'app_card.dart';

String formatUsd(double value) {
  return '\$${value.toStringAsFixed(2)}';
}

class BudgetSummaryCard extends StatelessWidget {
  const BudgetSummaryCard({
    super.key,
    required this.total,
    required this.storeTotals,
    this.itemsWithoutPrice = 0,
  });

  final double total;
  final Map<StoreType, double> storeTotals;
  final int itemsWithoutPrice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.estimatedTotal,
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatUsd(total),
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final store in StoreType.values)
            Padding(
              padding: EdgeInsets.only(
                bottom: store == StoreType.other ? 0 : AppSpacing.sm,
              ),
              child: Row(
                children: [
                  StoreBadge(store: store),
                  const Spacer(),
                  Text(
                    formatUsd(storeTotals[store] ?? 0),
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          if (itemsWithoutPrice > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l10n.itemsWithoutPriceCount(itemsWithoutPrice),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}