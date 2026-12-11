import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/providers/item_suggestions_provider.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Блок быстрого 1-тап добавления частых покупок семьи (Notion-чипы).
class FrequentPurchasesSection extends ConsumerWidget {
  const FrequentPurchasesSection({
    super.key,
    required this.familyId,
    required this.onAddSuggestion,
    this.existingItemNames = const <String>{},
    this.addingKeys = const <String>{},
    this.maxItems = 8,
  });

  final String familyId;
  final Future<void> Function(ItemSuggestion suggestion) onAddSuggestion;
  final Set<String> existingItemNames;
  final Set<String> addingKeys;
  final int maxItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allSuggestions = ref.watch(familyItemSuggestionsProvider(familyId));
    final suggestions = allSuggestions
        .where(
          (item) => !existingItemNames.contains(item.name.trim().toLowerCase()),
        )
        .take(maxItems)
        .toList(growable: false);

    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = AppThemeColors.of(context);

    return Container(
      key: const ValueKey('frequent_purchases_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.frequentPurchasesSectionTitle.toUpperCase(),
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.textSecondary,
              letterSpacing: 0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            context.l10n.frequentPurchasesSubtitle,
            style: AppTextStyles.bodySecondary.copyWith(
              fontSize: 12,
              color: colors.textTertiary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final suggestion in suggestions)
                _FrequentPurchaseChip(
                  suggestion: suggestion,
                  isAdding: addingKeys.contains(
                    suggestion.name.trim().toLowerCase(),
                  ),
                  onTap: () => onAddSuggestion(suggestion),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FrequentPurchaseChip extends StatelessWidget {
  const _FrequentPurchaseChip({
    required this.suggestion,
    required this.isAdding,
    required this.onTap,
  });

  final ItemSuggestion suggestion;
  final bool isAdding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final categoryInfo = suggestion.categoryInfo;
    final iconColor = colors.adaptIconColor(categoryInfo.color);
    final iconBg = colors.adaptIconBackground(
      categoryInfo.backgroundColor,
      categoryInfo.color,
    );

    return SpringyButton(
      key: ValueKey('frequent_chip_${suggestion.name.trim().toLowerCase()}'),
      semanticLabel: suggestion.name,
      scaleDown: 0.96,
      onTap: isAdding ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: AppRadius.smallBorder,
          border: Border.all(
            color: colors.outlineVariant,
            width: 1.0,
          ),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: AppRadius.xsBorder,
                ),
                child: Center(
                  child: FaIcon(
                    categoryInfo.icon,
                    size: 11,
                    color: iconColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  suggestion.name,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              if (isAdding)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: colors.primary,
                  ),
                )
              else
                Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: colors.isDark ? colors.primaryAccent : colors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
