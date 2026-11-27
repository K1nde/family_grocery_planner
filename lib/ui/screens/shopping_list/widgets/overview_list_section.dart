import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/author_resolver.dart';
import '../../../../models/shopping_item.dart';
import '../../../../models/shopping_list.dart';
import '../../../../models/user_profile.dart';
import '../../../components/cards/swipeable_shopping_list_card.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';

/// Инлайн-строка быстрого добавления нового списка в потоке документа (Notion style).
class OverviewNewListRow extends StatelessWidget {
  const OverviewNewListRow({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.transparent,
          highlightColor: AppColors.outlineVariant.withValues(alpha: 0.35),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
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
                      color: AppColors.textSecondary,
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
    required this.itemsByListId,
    required this.currentUser,
    required this.familyMembers,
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
  final Map<String, List<ShoppingItem>> itemsByListId;
  final UserProfile? currentUser;
  final List<Map<String, dynamic>> familyMembers;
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
            final listItems =
                itemsByListId[list.id] ?? const <ShoppingItem>[];
            final totalItems = listItems.length;
            final purchasedItems = listItems.where((i) => i.isDone).length;
            double totalCost = 0.0;
            for (final item in listItems) {
              totalCost += item.estimatedTotal;
            }
            final authorAvatars = listItems
                .map(
                  (item) => resolveItemAuthorAvatarIndex(
                    item: item,
                    currentUser: currentUser,
                    familyMembers: familyMembers,
                  ),
                )
                .toSet()
                .toList();

            return RepaintBoundary(
              child: SwipeableShoppingListCard(
                key: ValueKey(list.id),
                list: list,
                totalItems: totalItems,
                purchasedItems: purchasedItems,
                totalCost: totalCost,
                authorAvatarIndices: authorAvatars,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        14,
        AppSpacing.screenPadding,
        24,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.archive_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.l10n.archivedListsCount(archivedCount),
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
