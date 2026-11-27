import 'package:flutter/material.dart';

import '../../../../core/currency/app_currency.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Данные участника семьи для блока аналитики
class _MemberStat {
  const _MemberStat({
    required this.identifier,
    required this.displayName,
    required this.avatarIndex,
    required this.amount,
    required this.count,
    required this.percentage,
  });

  final String identifier;
  final String displayName;
  final int avatarIndex;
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

  int _resolveMemberAvatarIndex(
    String identifier,
    String displayName,
    int? fallbackItemAvatarIndex,
  ) {
    for (final member in familyMembers) {
      final uid = member['uid'] as String? ?? '';
      final email = member['email'] as String? ?? '';
      final name = member['displayName'] as String?;

      if (identifier == uid || identifier == email || identifier == name) {
        final rawAvatar = member['avatarIndex'];
        if (rawAvatar is int) {
          return rawAvatar;
        }
      }
    }
    if (fallbackItemAvatarIndex != null) {
      return fallbackItemAvatarIndex;
    }
    return displayName.hashCode.abs() % AppAvatars.presets.length;
  }

  @override
  Widget build(BuildContext context) {
    if (purchasedItems.isEmpty) return const SizedBox.shrink();

    // 1. Агрегация по добавленному автору
    final authorTotals = <String, double>{};
    final authorCounts = <String, int>{};
    final authorAvatars = <String, int>{};
    double grandTotal = 0.0;

    for (final item in purchasedItems) {
      final key = item.addedBy.trim();
      authorTotals[key] = (authorTotals[key] ?? 0.0) + item.estimatedTotal;
      authorCounts[key] = (authorCounts[key] ?? 0) + 1;
      if (item.authorAvatarIndex != null && !authorAvatars.containsKey(key)) {
        authorAvatars[key] = item.authorAvatarIndex!;
      }
      grandTotal += item.estimatedTotal;
    }

    final stats = authorTotals.keys.map((key) {
      final amount = authorTotals[key] ?? 0.0;
      final count = authorCounts[key] ?? 0;
      final percentage = grandTotal > 0 ? (amount / grandTotal) : 0.0;
      final displayName = _resolveMemberName(key);
      return _MemberStat(
        identifier: key,
        displayName: displayName,
        avatarIndex: _resolveMemberAvatarIndex(
          key,
          displayName,
          authorAvatars[key],
        ),
        amount: amount,
        count: count,
        percentage: percentage,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    if (stats.isEmpty) return const SizedBox.shrink();

    final currency = AppCurrencyScope.of(context);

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
          // Заголовок секции в спокойном стиле Notion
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.notionWarmGreyBg,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '${stats.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Список авторов покупок
          for (int i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildMemberRow(stats[i], context, currency),
          ],
        ],
      ),
    );
  }

  Widget _buildMemberRow(
    _MemberStat stat,
    BuildContext context,
    AppCurrency currency,
  ) {
    final avatarColor = AppAvatars.getAvatarColor(stat.avatarIndex);
    final avatarBg = AppAvatars.getAvatarBackgroundColor(stat.avatarIndex);
    final formattedAmount = formatCurrencySmart(stat.amount, currency: currency);

    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${stat.displayName}: $formattedAmount, ${context.l10n.statsFamilyContributionItems(stat.count)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Плоская пастельная аватарка участника в стиле Notion
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: avatarBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: AppAvatarGlyph(
                    avatarIndex: stat.avatarIndex,
                    size: 20,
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

              // Спокойный нейтральный счётчик позиций
              Text(
                context.l10n.statsFamilyContributionItems(stat.count),
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(width: 8),

              // Сумма
              Text(
                formattedAmount,
                style: AppTextStyles.labelMedium.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Тонкий горизонтальный progress bar в персональном цвете участника без GPU ClipRRect
          Container(
            height: 5,
            width: double.infinity,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: AppColors.notionWarmGreyBg,
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              widthFactor: stat.percentage.clamp(0.0, 1.0),
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: avatarColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
