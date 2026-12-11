import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../models/shopping_list.dart';
import '../../../components/cards/swipeable_shopping_list_card.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../providers/shopping_list_providers.dart';

/// Инлайн-строка быстрого добавления нового списка в потоке документа (Notion style).
class OverviewNewListRow extends StatelessWidget {
  const OverviewNewListRow({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        6,
        AppSpacing.screenPadding,
        8,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.mediumBorder,
          splashColor: Colors.transparent,
          highlightColor: colors.outlineVariant.withValues(alpha: 0.35),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.65),
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: colors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: AppRadius.smallBorder,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.l10n.createListTitle,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Переиспользуемый Sliver-список карточек покупок (активных или завершённых).
class OverviewListsSliver extends StatelessWidget {
  const OverviewListsSliver({
    super.key,
    required this.lists,
    required this.summariesByListId,
    required this.isDone,
    required this.topPadding,
    required this.bottomPadding,
    required this.onToggle,
    required this.onDelete,
    required this.onSelect,
    required this.onEdit,
    this.onArchive,
  });

  final List<ShoppingList> lists;
  final Map<String, ShoppingListCardSummary> summariesByListId;
  final bool isDone;
  final double topPadding;
  final double bottomPadding;
  final void Function(ShoppingList list) onToggle;
  final void Function(ShoppingList list)? onArchive;
  final void Function(ShoppingList list) onDelete;
  final void Function(ShoppingList list) onSelect;
  final void Function(ShoppingList list) onEdit;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        topPadding,
        AppSpacing.screenPadding,
        bottomPadding,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final list = lists[index];
            final summary =
                summariesByListId[list.id] ?? ShoppingListCardSummary.empty;

            return RepaintBoundary(
              child: SwipeableShoppingListCard(
                key: ValueKey(list.id),
                list: list,
                totalItems: summary.totalItems,
                purchasedItems: summary.purchasedItems,
                totalCost: summary.totalCost,
                authorAvatarIndices: summary.authorAvatarIndices,
                isDone: isDone,
                isFirst: index == 0,
                isLast: index == lists.length - 1,
                onToggle: () => onToggle(list),
                onArchive:
                    onArchive != null ? () => onArchive!(list) : null,
                onDelete: () => onDelete(list),
                onTap: () => onSelect(list),
                onEdit: () => onEdit(list),
              ),
            );
          },
          childCount: lists.length,
        ),
      ),
    );
  }
}

/// Секция перехода в Архив списков.
class OverviewArchiveBanner extends StatelessWidget {
  const OverviewArchiveBanner({
    super.key,
    required this.archivedCount,
    required this.onTap,
  });

  final int archivedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        14,
        AppSpacing.screenPadding,
        24,
      ),
      child: InkWell(
        borderRadius: AppRadius.buttonBorder,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.buttonBorder,
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.archive_outlined,
                size: 18,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.l10n.archivedListsCount(archivedCount),
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
