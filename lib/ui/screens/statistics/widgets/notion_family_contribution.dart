import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Данные участника семьи для блока аналитики
class _MemberStat {
  const _MemberStat({
    required this.identifier,
    required this.displayName,
    required this.amount,
    required this.count,
    required this.percentage,
  });

  final String identifier;
  final String displayName;
  final double amount;
  final int count;
  final double percentage;
}

/// Блок вклада участников семьи в общие траты в стиле Notion.
class NotionFamilyContribution extends StatelessWidget {
  const NotionFamilyContribution({
    super.key,
    required this.purchasedItems,
    this.familyMembers = const [],
  });

  final List<ShoppingItem> purchasedItems;
  final List<Map<String, dynamic>> familyMembers;

  String _resolveMemberName(String identifier) {
    for (final member in familyMembers) {
      final uid = member['uid'] as String? ?? '';
      final email = member['email'] as String? ?? '';
      final displayName = member['displayName'] as String?;

      if (identifier == uid || identifier == email || identifier == displayName) {
        if (displayName != null && displayName.trim().isNotEmpty) {
          return displayName;
        }
        if (email.isNotEmpty) {
          return email.split('@').first;
        }
      }
    }
    return identifier.isEmpty ? '—' : identifier;
  }

  @override
  Widget build(BuildContext context) {
    if (purchasedItems.isEmpty) return const SizedBox.shrink();

    // 1. Агрегация по добавленному автору
    final authorTotals = <String, double>{};
    final authorCounts = <String, int>{};
    double grandTotal = 0.0;

    for (final item in purchasedItems) {
      final key = item.addedBy.trim();
      authorTotals[key] = (authorTotals[key] ?? 0.0) + item.estimatedTotal;
      authorCounts[key] = (authorCounts[key] ?? 0) + 1;
      grandTotal += item.estimatedTotal;
    }

    final stats = authorTotals.keys.map((key) {
      final amount = authorTotals[key] ?? 0.0;
      final count = authorCounts[key] ?? 0;
      final percentage = grandTotal > 0 ? (amount / grandTotal) : 0.0;
      return _MemberStat(
        identifier: key,
        displayName: _resolveMemberName(key),
        amount: amount,
        count: count,
        percentage: percentage,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    if (stats.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Заголовок секции
          Row(
            children: [
              Text(
                context.l10n.statsFamilyContributionTitle.toUpperCase(),
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Text(
                '${stats.length}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Список авторов покупок
          for (int i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildMemberRow(stats[i], context),
          ],
        ],
      ),
    );
  }

  Widget _buildMemberRow(_MemberStat stat, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // Аватарка или инициал
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Center(
                child: Text(
                  stat.displayName.isNotEmpty
                      ? stat.displayName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Имя участника
            Expanded(
              child: Text(
                stat.displayName,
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

            // Количество позиций
            Text(
              context.l10n.statsFamilyContributionItems(stat.count),
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(width: 10),

            // Сумма
            Text(
              formatCurrencySmart(stat.amount),
              style: AppTextStyles.labelMedium.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),

        // Тонкий горизонтальный progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: stat.percentage.clamp(0.0, 1.0),
            minHeight: 4,
            backgroundColor: AppColors.outlineVariant,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ],
    );
  }
}
