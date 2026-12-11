import 'package:flutter/material.dart';

import '../../../../core/currency/app_currency.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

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
class NotionFamilyContribution extends StatefulWidget {
  const NotionFamilyContribution({
    super.key,
    required this.purchasedItems,
    this.familyMembers = const [],
  });

  final List<ShoppingItem> purchasedItems;
  final List<Map<String, dynamic>> familyMembers;

  @override
  State<NotionFamilyContribution> createState() =>
      _NotionFamilyContributionState();
}

class _NotionFamilyContributionState extends State<NotionFamilyContribution> {
  List<_MemberStat> _stats = const [];

  @override
  void initState() {
    super.initState();
    _recomputeStats();
  }

  @override
  void didUpdateWidget(covariant NotionFamilyContribution oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.purchasedItems, widget.purchasedItems) ||
        !identical(oldWidget.familyMembers, widget.familyMembers)) {
      _recomputeStats();
    }
  }

  Map<String, Map<String, dynamic>> _buildMemberLookup() {
    final lookup = <String, Map<String, dynamic>>{};
    for (final member in widget.familyMembers) {
      final uid = member['uid'] as String? ?? '';
      final email = member['email'] as String? ?? '';
      final displayName = member['displayName'] as String? ?? '';
      if (uid.isNotEmpty) lookup.putIfAbsent(uid, () => member);
      if (email.isNotEmpty) lookup.putIfAbsent(email, () => member);
      if (displayName.isNotEmpty) lookup.putIfAbsent(displayName, () => member);
    }
    return lookup;
  }

  String _resolveMemberName(
    String identifier,
    Map<String, Map<String, dynamic>> lookup,
  ) {
    final member = lookup[identifier];
    if (member != null) {
      final displayName = member['displayName'] as String?;
      if (displayName != null && displayName.trim().isNotEmpty) {
        return displayName;
      }
      final email = member['email'] as String? ?? '';
      if (email.isNotEmpty) {
        return email.split('@').first;
      }
    }
    return identifier.isEmpty ? '—' : identifier;
  }

  int _resolveMemberAvatarIndex(
    String identifier,
    String displayName,
    int? fallbackItemAvatarIndex,
    Map<String, Map<String, dynamic>> lookup,
  ) {
    final member = lookup[identifier];
    if (member != null) {
      final rawAvatar = member['avatarIndex'];
      if (rawAvatar is int) {
        return rawAvatar;
      }
    }
    if (fallbackItemAvatarIndex != null) {
      return fallbackItemAvatarIndex;
    }
    return displayName.hashCode.abs() % AppAvatars.presets.length;
  }

  void _recomputeStats() {
    if (widget.purchasedItems.isEmpty) {
      _stats = const [];
      return;
    }

    final memberLookup = _buildMemberLookup();
    final authorTotals = <String, double>{};
    final authorCounts = <String, int>{};
    final authorAvatars = <String, int>{};
    double grandTotal = 0.0;

    for (final item in widget.purchasedItems) {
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
      final displayName = _resolveMemberName(key, memberLookup);
      return _MemberStat(
        identifier: key,
        displayName: displayName,
        avatarIndex: _resolveMemberAvatarIndex(
          key,
          displayName,
          authorAvatars[key],
          memberLookup,
        ),
        amount: amount,
        count: count,
        percentage: percentage,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    _stats = stats;
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    if (stats.isEmpty) return const SizedBox.shrink();

    final colors = AppThemeColors.of(context);
    final currency = AppCurrencyScope.of(context);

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Заголовок секции в спокойном стиле Notion
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.statsFamilyContributionTitle.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.notionWarmGreyBg,
                  borderRadius: AppRadius.xsBorder,
                ),
                child: Text(
                  '${stats.length}',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.textTertiary,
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
    final colors = AppThemeColors.of(context);
    final brightness = Theme.of(context).brightness;
    final avatarColor =
        AppAvatars.getAvatarColor(stat.avatarIndex, brightness: brightness);
    final avatarBg = AppAvatars.getAvatarBackgroundColor(
      stat.avatarIndex,
      brightness: brightness,
    );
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
                  borderRadius: AppRadius.xsBorder,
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
                    color: colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),

              // Спокойный нейтральный счётчик позиций + сумма
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formattedAmount,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      context.l10n.statsFamilyContributionItems(stat.count),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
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
              color: colors.notionWarmGreyBg,
              borderRadius: AppRadius.checkboxBorder,
            ),
            child: FractionallySizedBox(
              widthFactor: stat.percentage.clamp(0.0, 1.0),
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: avatarColor,
                  borderRadius: AppRadius.checkboxBorder,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
