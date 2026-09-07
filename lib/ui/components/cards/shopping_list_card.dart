import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../models/shopping_list.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

/// Карточка списка покупок, визуально повторяющая карточку товара (ShoppingItemTile).
class ShoppingListCard extends StatelessWidget {
  const ShoppingListCard({
    super.key,
    required this.list,
    required this.totalItems,
    required this.authorAvatarIndices,
    this.isDone = false,
    this.onTap,
    this.onRename,
    this.onDelete,
  });

  final ShoppingList list;
  final int totalItems;
  final List<int> authorAvatarIndices;
  final bool isDone;
  final VoidCallback? onTap;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  Widget _buildLeftIconBlock() {
    return Container(
      color: isDone ? const Color(0xFFF3F4F6) : const Color(0xFFF8FAFC),
      padding: const EdgeInsets.all(6),
      child: Center(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDone
                ? const Color(0xFFEFF6FF).withValues(alpha: 0.5)
                : const Color(0xFFEFF6FF),
            shape: BoxShape.circle,
            boxShadow: isDone
                ? null
                : [
                    BoxShadow(
                      color: AppColors.primaryAccent.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: Center(
            child: Icon(
              isDone
                  ? Icons.check_circle_rounded
                  : Icons.format_list_bulleted_rounded,
              size: 20,
              color: isDone ? AppColors.primaryShadow : AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarsStack() {
    if (authorAvatarIndices.isEmpty) {
      return const SizedBox.shrink();
    }

    // Показываем до 3 аватаров с наложением
    final visibleAvatars = authorAvatarIndices.take(3).toList();
    const double avatarSize = 22.0;
    const double overlap = 7.0;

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
                  color: isDone ? const Color(0xFFF9FAFB) : AppColors.background,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    AppAvatars.getAvatarIcon(visibleAvatars[i]),
                    size: 13,
                    color: isDone
                        ? AppColors.textTertiary
                        : AppColors.primaryDark,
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
    final bottomEdgeColor =
        isDone ? AppColors.primaryShadow : AppColors.secondaryShadow;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 74,
        maxHeight: 96,
      ),
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFFF9FAFB) : AppColors.background,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: isDone
              ? AppColors.divider.withValues(alpha: 0.7)
              : AppColors.divider,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: bottomEdgeColor,
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.mediumBorder,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Левый блок с иконкой
              SizedBox(
                width: 76,
                child: _buildLeftIconBlock(),
              ),

              // Вертикальная разделительная линия
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: isDone
                    ? AppColors.divider.withValues(alpha: 0.7)
                    : AppColors.divider,
              ),

              // Правый блок с описанием списка
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Верхняя строка: Название списка и меню опций
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  list.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontWeight: isDone
                                        ? FontWeight.w600
                                        : FontWeight.w700,
                                    color: isDone
                                        ? const Color(0xFF8891A0)
                                        : const Color(0xFF0A0F1D),
                                    fontSize: 15,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              if (onRename != null || onDelete != null)
                                SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: PopupMenuButton<String>(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.more_vert_rounded,
                                      size: 18,
                                      color: AppColors.textTertiary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: const BorderSide(
                                          color: AppColors.divider),
                                    ),
                                    onSelected: (value) {
                                      if (value == 'rename') {
                                        onRename?.call();
                                      } else if (value == 'delete') {
                                        onDelete?.call();
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      if (onRename != null)
                                        PopupMenuItem(
                                          value: 'rename',
                                          height: 38,
                                          child: Row(
                                            children: [
                                              const Icon(Icons.edit_outlined,
                                                  size: 16,
                                                  color: Color(0xFF334155)),
                                              const SizedBox(width: 8),
                                              Text(
                                                context.l10n.renameListAction,
                                                style: AppTextStyles
                                                    .bodyPrimary
                                                    .copyWith(fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (onDelete != null)
                                        PopupMenuItem(
                                          value: 'delete',
                                          height: 38,
                                          child: Row(
                                            children: [
                                              const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 16,
                                                  color: Color(0xFFDC2626)),
                                              const SizedBox(width: 8),
                                              Text(
                                                context.l10n.deleteListAction,
                                                style: AppTextStyles
                                                    .bodyPrimary
                                                    .copyWith(
                                                  color:
                                                      const Color(0xFFDC2626),
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),

                          // Нижняя строка: аватары участников и количество товаров
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              _buildAvatarsStack(),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDone
                                      ? const Color(0xFFE2E8F0)
                                          .withValues(alpha: 0.5)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  context.l10n.itemsCount(totalItems),
                                  style: AppTextStyles.labelSmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isDone
                                        ? AppColors.textTertiary
                                        : AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
