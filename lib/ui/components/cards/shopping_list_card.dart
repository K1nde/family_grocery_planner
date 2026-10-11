import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
import '../../../models/shopping_list.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Карточка списка покупок в минималистичном стиле Notion.
/// Единая анатомия с ShoppingItemTile: без устаревших разделителей и тяжелых блоков.
class ShoppingListCard extends StatelessWidget {
  const ShoppingListCard({
    super.key,
    required this.list,
    required this.totalItems,
    this.purchasedItems = 0,
    this.totalCost = 0.0,
    required this.authorAvatarIndices,
    this.isDone = false,
    this.onTap,
    this.onEdit,
    this.onRename,
    this.onDelete,
  });

  final ShoppingList list;
  final int totalItems;
  final int purchasedItems;
  final double totalCost;
  final List<int> authorAvatarIndices;
  final bool isDone;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  Widget _buildListGlyph() {
    return SizedBox(
      width: 32,
      height: 32,
      child: Center(
        child: Icon(
          isDone ? Icons.check_rounded : ListIconResolver.resolve(list.emoji),
          size: 22,
          color: isDone ? AppColors.textTertiary : AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildAvatarsStack() {
    if (authorAvatarIndices.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleAvatars = authorAvatarIndices.take(3).toList();
    const double avatarSize = 19.0;
    const double overlap = 5.0;

    final double width =
        avatarSize + (visibleAvatars.length - 1) * (avatarSize - overlap);

    return SizedBox(
      height: avatarSize,
      width: width,
      child: Stack(
        children: [
          for (int i = 0; i < visibleAvatars.length; i++)
            Positioned(
              left: i * (avatarSize - overlap),
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone ? AppColors.surfaceVariant : AppColors.surface,
                  border: Border.all(
                    color: isDone ? const Color(0xFFFAFAFA) : AppColors.surface,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    AppAvatars.getAvatarIcon(visibleAvatars[i]),
                    size: 11,
                    color: isDone
                        ? AppColors.textTertiary
                        : AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFFFAFAFA) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone
              ? AppColors.outlineVariant.withValues(alpha: 0.7)
              : AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onEdit ?? onRename,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Лаконичный Notion-глиф списка
                _buildListGlyph(),
                const SizedBox(width: 12),

                // Основная информация: Название и чипы метаданных
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Название списка
                      Text(
                        list.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontSize: 15.5,
                          fontWeight:
                              isDone ? FontWeight.w500 : FontWeight.w600,
                          color: isDone
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.textTertiary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Чипы: количество элементов/прогресс, общая стоимость и участники
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Чип количества товаров / прогресса
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isDone
                                  ? context.l10n.purchasedSummary
                                  : (purchasedItems > 0 && totalItems > 0
                                      ? context.l10n.listProgressBought(
                                          purchasedItems, totalItems)
                                      : context.l10n.itemsCount(totalItems)),
                              style: AppTextStyles.labelMedium.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDone
                                    ? AppColors.textTertiary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),

                          // Компактный бейдж общей стоимости в стиле Notion (∑ ≈ $XX.XX)
                          if (totalCost > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: isDone
                                    ? AppColors.surfaceVariant
                                        .withValues(alpha: 0.5)
                                    : AppColors.surfaceVariant
                                        .withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.functions_rounded,
                                    size: 11,
                                    color: AppColors.textTertiary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '≈ \$${totalCost.toStringAsFixed(2)}',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isDone
                                          ? AppColors.textTertiary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          if (authorAvatarIndices.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _buildAvatarsStack(),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Единая лаконичная кнопка редактирования списка в стиле Notion
                if (onEdit != null || onRename != null)
                  Tooltip(
                    message: context.l10n.editListAction,
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(7),
                          splashColor: Colors.transparent,
                          highlightColor: AppColors.surfaceVariant,
                          onTap: onEdit ?? onRename,
                          child: const Center(
                            child: Icon(
                              Icons.edit_outlined,
                              size: 16.5,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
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
