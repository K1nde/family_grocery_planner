import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/providers/item_suggestions_provider.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_fonts.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_scroll_physics.dart';
import '../../../theme/app_text_styles.dart';

/// Виджет горизонтальной ленты подсказок товаров на основе истории покупок семьи.
class ItemFormSuggestionsSection extends StatelessWidget {
  const ItemFormSuggestionsSection({
    super.key,
    required this.suggestions,
    required this.onSelect,
    this.currentQuery = '',
  });

  final List<ItemSuggestion> suggestions;
  final ValueChanged<ItemSuggestion> onSelect;
  final String currentQuery;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) return const SizedBox.shrink();

    // Фильтруем подсказки, если пользователь уже начал вводить название
    final trimmedQuery = currentQuery.trim().toLowerCase();
    final visibleSuggestions = trimmedQuery.isEmpty
        ? suggestions.take(16).toList()
        : suggestions
            .where((s) => s.name.toLowerCase().contains(trimmedQuery))
            .take(16)
            .toList();

    if (visibleSuggestions.isEmpty) return const SizedBox.shrink();

    final title = context.l10n.frequentlyBoughtLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 14,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 5),
              Text(
                title,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 150,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const SnappyBouncingScrollPhysics(),
            scrollCacheExtent: const ScrollCacheExtent.pixels(300.0),
            clipBehavior: Clip.none,
            itemCount: visibleSuggestions.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisExtent: 156,
              mainAxisSpacing: 8,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              final suggestion = visibleSuggestions[index];
              return RepaintBoundary(
                child: _SuggestionChip(
                  suggestion: suggestion,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelect(suggestion);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({
    required this.suggestion,
    required this.onTap,
  });

  final ItemSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpringyButton(
      scaleDown: 0.95,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: suggestion.categoryInfo.backgroundColor,
          borderRadius: AppRadius.mediumBorder,
          border: Border.all(
            color: suggestion.categoryInfo.color.withValues(alpha: 0.35),
            width: 1.0,
          ),
          
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              child: FaIcon(
                suggestion.categoryInfo.icon,
                size: 12,
                color: suggestion.categoryInfo.color,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                suggestion.name,
                style: AppFonts.body(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (suggestion.estimatedPrice != null &&
                suggestion.estimatedPrice! > 0) ...[
              const SizedBox(width: 4),
              Text(
                suggestion.estimatedPrice! % 1 == 0
                    ? '\$${suggestion.estimatedPrice!.toInt()}'
                    : '\$${suggestion.estimatedPrice!.toStringAsFixed(1)}',
                style: AppFonts.body(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryShadow,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
