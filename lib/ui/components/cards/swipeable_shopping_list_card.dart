import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../models/shopping_list.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import 'shopping_list_card.dart';
import 'swipe_drag_controller.dart';

class SwipeableShoppingListCard extends StatefulWidget {
  const SwipeableShoppingListCard({
    super.key,
    required this.list,
    required this.totalItems,
    this.purchasedItems = 0,
    this.totalCost = 0.0,
    required this.authorAvatarIndices,
    required this.isDone,
    this.isFirst = true,
    this.isLast = true,
    required this.onToggle,
    required this.onDelete,
    this.onArchive,
    required this.onTap,
    this.onEdit,
    this.onRename,
    this.onChangeIcon,
    this.rightSwipeLabel,
  });

  final ShoppingList list;
  final int totalItems;
  final int purchasedItems;
  final double totalCost;
  final List<int> authorAvatarIndices;
  final bool isDone;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onArchive;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRename;
  final VoidCallback? onChangeIcon;
  final String? rightSwipeLabel;

  @override
  State<SwipeableShoppingListCard> createState() =>
      _SwipeableShoppingListCardState();
}

class _SwipeableShoppingListCardState extends State<SwipeableShoppingListCard>
    with SingleTickerProviderStateMixin {
  final SwipeDragController _drag = SwipeDragController();

  @visibleForTesting
  bool get hasAllocatedAnimationController => _drag.hasAllocatedController;

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _drag.handleDragStart();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    _drag.handleDragUpdate(
      details.primaryDelta ?? 0.0,
      hapticFeedback: false,
    );
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _drag.handleDragEnd(
      vsync: this,
      isMounted: () => mounted,
      onRightTriggered: widget.onToggle,
      onLeftTriggered: () {
        if (widget.isDone && widget.onArchive != null) {
          widget.onArchive!();
        } else {
          widget.onDelete();
        }
      },
      hapticOnTrigger: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final isDone = widget.isDone;
    final showArchive = isDone && widget.onArchive != null;

    final effectiveRightSwipeLabel = widget.rightSwipeLabel ??
        (isDone
            ? context.l10n.toBuyAction
            : context.l10n.purchasedSummary);
    final effectiveLeftSwipeLabel = showArchive
        ? context.l10n.archiveAction
        : context.l10n.deleteAction;
    final customActions = <CustomSemanticsAction, VoidCallback>{
      CustomSemanticsAction(label: effectiveRightSwipeLabel): widget.onToggle,
      CustomSemanticsAction(label: effectiveLeftSwipeLabel):
          showArchive ? widget.onArchive! : widget.onDelete,
    };

    final card = ShoppingListCard(
      list: widget.list,
      totalItems: widget.totalItems,
      purchasedItems: widget.purchasedItems,
      totalCost: widget.totalCost,
      authorAvatarIndices: widget.authorAvatarIndices,
      isDone: isDone,
      isFirst: widget.isFirst,
      isLast: widget.isLast,
      onTap: widget.onTap,
      onEdit: widget.onEdit ?? widget.onRename,
      onDelete: widget.onDelete,
    );

    final borderRadius = BorderRadius.vertical(
      top: widget.isFirst ? const Radius.circular(AppRadius.large) : Radius.zero,
      bottom:
          widget.isLast ? const Radius.circular(AppRadius.large) : Radius.zero,
    );

    return Semantics(
      customSemanticsActions: customActions,
      child: GestureDetector(
        onHorizontalDragStart: _onHorizontalDragStart,
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: ValueListenableBuilder<double>(
          valueListenable: _drag.extent,
          child: card,
          builder: (context, dragExtent, child) {
            final isRightSwipe = dragExtent > 1.0;
            final isLeftSwipe = dragExtent < -1.0;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Background action button
                Positioned.fill(
                  child: isRightSwipe
                      ? Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: isDone
                                ? colors.notionBlueBg
                                : colors.notionGreenBg,
                            borderRadius: borderRadius,
                            border: Border.all(
                              color: isDone
                                  ? colors.notionBlue.withValues(alpha: 0.25)
                                  : colors.notionGreen.withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDone
                                    ? Icons.replay_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: isDone
                                    ? colors.notionBlue
                                    : colors.notionGreen,
                                size: 22,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                effectiveRightSwipeLabel,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDone
                                      ? colors.notionBlue
                                      : colors.notionGreen,
                                ),
                              ),
                            ],
                          ),
                        )
                      : isLeftSwipe
                          ? Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              decoration: BoxDecoration(
                                color: showArchive
                                    ? colors.notionWarmGreyBg
                                    : colors.notionRedBg,
                                borderRadius: borderRadius,
                                border: Border.all(
                                  color: showArchive
                                      ? colors.outlineVariant
                                      : colors.notionRed.withValues(alpha: 0.25),
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    effectiveLeftSwipeLabel,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: showArchive
                                          ? colors.textPrimary
                                          : colors.notionRed,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Icon(
                                    showArchive
                                        ? Icons.archive_outlined
                                        : Icons.delete_outline_rounded,
                                    color: showArchive
                                        ? colors.textPrimary
                                        : colors.notionRed,
                                    size: 22,
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                ),

                // Sliding list card without rebuilding child
                Transform.translate(
                  offset: Offset(dragExtent, 0),
                  child: child,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
