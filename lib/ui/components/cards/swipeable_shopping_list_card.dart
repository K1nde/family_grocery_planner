import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../models/shopping_list.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'shopping_list_card.dart';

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

  @override
  State<SwipeableShoppingListCard> createState() =>
      _SwipeableShoppingListCardState();
}

class _SwipeableShoppingListCardState extends State<SwipeableShoppingListCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  double _dragExtent = 0.0;
  static const double _triggerThreshold = 80.0;
  static const double _maxDrag = 140.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        setState(() {
          _dragExtent = _animation.value;
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragExtent += details.primaryDelta ?? 0.0;
      if (_dragExtent > _maxDrag) {
        _dragExtent = _maxDrag + (_dragExtent - _maxDrag) * 0.2;
      } else if (_dragExtent < -_maxDrag) {
        _dragExtent = -_maxDrag + (_dragExtent + _maxDrag) * 0.2;
      }
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_dragExtent >= _triggerThreshold) {
      _animateBack(() {
        widget.onToggle();
      });
    } else if (_dragExtent <= -_triggerThreshold) {
      _animateBack(() {
        if (widget.isDone && widget.onArchive != null) {
          widget.onArchive!();
        } else {
          widget.onDelete();
        }
      });
    } else {
      _animateBack(null);
    }
  }

  void _animateBack(VoidCallback? onComplete) {
    _animation = Tween<double>(begin: _dragExtent, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward(from: 0.0).then((_) {
      if (mounted && onComplete != null) {
        onComplete();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDone = widget.isDone;
    final isRightSwipe = _dragExtent > 1.0;
    final isLeftSwipe = _dragExtent < -1.0;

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

    if (_dragExtent == 0.0) {
      return GestureDetector(
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: card,
      );
    }

    final borderRadius = BorderRadius.vertical(
      top: widget.isFirst ? const Radius.circular(14) : Radius.zero,
      bottom: widget.isLast ? const Radius.circular(14) : Radius.zero,
    );

    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background action button
          Positioned.fill(
            child: isRightSwipe
                ? Container(
                    alignment: Alignment.centerLeft,
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: isDone
                          ? const Color(0xFFE7F3F8)
                          : const Color(0xFFEDF3EC),
                      borderRadius: borderRadius,
                      border: Border.all(
                        color: isDone
                            ? const Color(0xFF337EA9).withValues(alpha: 0.25)
                            : const Color(0xFF448361).withValues(alpha: 0.25),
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
                              ? const Color(0xFF337EA9)
                              : const Color(0xFF448361),
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isDone
                              ? context.l10n.toBuyAction
                              : context.l10n.purchasedSummary,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDone
                                ? const Color(0xFF337EA9)
                                : const Color(0xFF448361),
                          ),
                        ),
                      ],
                    ),
                  )
                : isLeftSwipe
                    ? Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFFF1F1EF)
                              : const Color(0xFFFDEBEC),
                          borderRadius: borderRadius,
                          border: Border.all(
                            color: isDone
                                ? AppColors.outlineVariant
                                : const Color(0xFFD44C47)
                                    .withValues(alpha: 0.25),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              isDone
                                  ? context.l10n.archiveAction
                                  : context.l10n.deleteAction,
                              style: AppTextStyles.bodyPrimary.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDone
                                    ? AppColors.textPrimary
                                    : const Color(0xFFD44C47),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isDone
                                  ? Icons.archive_outlined
                                  : Icons.delete_outline_rounded,
                              color: isDone
                                  ? AppColors.textPrimary
                                  : const Color(0xFFD44C47),
                              size: 22,
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
          ),

          // Sliding list card
          Transform.translate(
            offset: Offset(_dragExtent, 0),
            child: card,
          ),
        ],
      ),
    );
  }
}
