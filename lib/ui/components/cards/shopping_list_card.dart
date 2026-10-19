import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/string_utils.dart';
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
    this.isFirst = true,
    this.isLast = true,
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
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  Widget _buildListGlyph() {
    final accentColor = ListIconResolver.resolveColor(list.emoji);
    final bgColor = ListIconResolver.resolveBackgroundColor(list.emoji);

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: isDone ? AppColors.surfaceVariant : bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Icon(
          isDone ? Icons.check_rounded : ListIconResolver.resolve(list.emoji),
          size: 19,
          color: isDone ? AppColors.textTertiary : accentColor,
        ),
      ),
    );
  }

  Widget _buildAvatarsStack() {
    if (authorAvatarIndices.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleAvatars = authorAvatarIndices.take(3).toList();
    const double avatarSize = 20.0;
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
                  color: isDone
                      ? AppColors.surfaceVariant
                      : AppAvatars.getAvatarBackgroundColor(visibleAvatars[i]),
                  border: Border.all(
                    color: isDone ? const Color(0xFFFAFAFA) : AppColors.surface,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    AppAvatars.getAvatarIcon(visibleAvatars[i]),
                    size: 11.5,
                    color: isDone
                        ? AppColors.textTertiary
                        : AppAvatars.getAvatarColor(visibleAvatars[i]),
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
    final bool hasProgress = !isDone && purchasedItems > 0 && totalItems > 0;
    final double progress =
        totalItems > 0 ? (purchasedItems / totalItems).clamp(0.0, 1.0) : 0.0;

    final borderRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(14) : Radius.zero,
      bottom: isLast ? const Radius.circular(14) : Radius.zero,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFFFAFAFA) : AppColors.surface,
        borderRadius: borderRadius,
        border: Border(
          top: isFirst
              ? BorderSide(
                  color: isDone
                      ? AppColors.outlineVariant.withValues(alpha: 0.7)
                      : AppColors.outlineVariant,
                  width: 1.0,
                )
              : BorderSide.none,
          bottom: BorderSide(
            color: isDone
                ? AppColors.outlineVariant.withValues(alpha: 0.7)
                : AppColors.outlineVariant,
            width: 1.0,
          ),
          left: BorderSide(
            color: isDone
                ? AppColors.outlineVariant.withValues(alpha: 0.7)
                : AppColors.outlineVariant,
            width: 1.0,
          ),
          right: BorderSide(
            color: isDone
                ? AppColors.outlineVariant.withValues(alpha: 0.7)
                : AppColors.outlineVariant,
            width: 1.0,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          onLongPress: onEdit ?? onRename,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Пастельный Notion-глиф списка (без лишних обводок)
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
                          fontSize: 16,
                          fontWeight:
                              isDone ? FontWeight.w500 : FontWeight.w600,
                          color: isDone
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.textTertiary,
                          height: 1.3,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // Чипы: количество элементов/прогресс, общая стоимость и участники
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Чип количества товаров / прогресса в каноничной палитре Notion
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.5,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: isDone
                                  ? AppColors.surfaceVariant
                                  : (hasProgress
                                      ? const Color(0xFFEDF3EC)
                                      : const Color(0xFFF1F1EF)),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              isDone
                                  ? context.l10n.purchasedSummary
                                  : (hasProgress
                                      ? context.l10n.listProgressBought(
                                          purchasedItems, totalItems)
                                      : context.l10n.itemsCount(totalItems)),
                              style: AppTextStyles.labelMedium.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDone
                                    ? AppColors.textTertiary
                                    : (hasProgress
                                        ? const Color(0xFF448361)
                                        : const Color(0xFF787774)),
                              ),
                            ),
                          ),

                          // Лаконичный чип общей стоимости в стиле Notion ($XX.XX)
                          if (totalCost > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.5,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: isDone
                                    ? AppColors.surfaceVariant
                                        .withValues(alpha: 0.5)
                                    : const Color(0xFFF1F1EF),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                formatUsd(totalCost),
                                style: AppTextStyles.price(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDone
                                      ? AppColors.textTertiary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],

                          if (authorAvatarIndices.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _buildAvatarsStack(),
                          ],
                        ],
                      ),

                      // Тонкий минималистичный прогресс-бар Notion
                      if (!isDone && totalItems > 0 && purchasedItems > 0) ...[
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: SizedBox(
                            height: 3,
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: const Color(0xFFF1F1EF),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primaryAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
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
