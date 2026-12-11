import 'package:flutter/material.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Блок смарт-инсайтов и аналитических подсказок в стиле Notion Callout.
class NotionInsightsCard extends StatelessWidget {
  const NotionInsightsCard({
    super.key,
    required this.purchasedItems,
    required this.pendingItems,
    required this.avgPrice,
  });

  final List<ShoppingItem> purchasedItems;
  final List<ShoppingItem> pendingItems;
  final double avgPrice;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final currency = AppCurrencyScope.of(context);
    // 1. Поиск топ-3 самых дорогих купленных товаров
    final sortedByPrice = List<ShoppingItem>.from(purchasedItems)
      ..sort((a, b) => b.estimatedTotal.compareTo(a.estimatedTotal));
    final topPurchases = sortedByPrice
        .where((i) => i.estimatedTotal > 0)
        .take(3)
        .toList();

    // 2. Расчет суммы в планах
    final totalPlanned = pendingItems.fold<double>(
      0.0,
      (sum, item) => sum + item.estimatedTotal,
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок карточки с одним пастельным значком Notion Callout
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: colors.notionYellowBg,
                  borderRadius: AppRadius.xsBorder,
                ),
                child: Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 15,
                  color: colors.notionYellow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.statsInsightsTitle.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Список инсайтов (спокойные минималистичные буллеты Notion)
          if (topPurchases.isNotEmpty) ...[
            _buildInsightRow(
              colors: colors,
              icon: Icons.star_border_rounded,
              text: context.l10n.statsTopItemsInsight(
                topPurchases
                    .map(
                      (item) =>
                          '${item.name} (${formatCurrencySmart(item.estimatedTotal, currency: currency)})',
                    )
                    .join(', '),
              ),
            ),
            const SizedBox(height: 7),
          ],

          if (pendingItems.isNotEmpty) ...[
            _buildInsightRow(
              colors: colors,
              icon: Icons.schedule_rounded,
              text: context.l10n.statsPlannedVsSpentInsight(
                pendingItems.length,
                formatCurrencySmart(totalPlanned, currency: currency),
              ),
            ),
            const SizedBox(height: 7),
          ],

          if (avgPrice > 0) ...[
            _buildInsightRow(
              colors: colors,
              icon: Icons.calculate_outlined,
              text: context.l10n.statsAverageReceiptInsight(
                formatCurrencySmart(avgPrice, currency: currency),
              ),
            ),
            const SizedBox(height: 7),
          ],

          _buildInsightRow(
            colors: colors,
            icon: Icons.check_circle_outline_rounded,
            text: context.l10n.statsSavingsInsight,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightRow({
    required AppThemeColors colors,
    required IconData icon,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2.5),
          child: Icon(
            icon,
            size: 13.5,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodyPrimary.copyWith(
              fontSize: 12.5,
              height: 1.35,
              color: colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
