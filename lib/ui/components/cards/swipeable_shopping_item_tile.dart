import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../models/shopping_item.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../fields/store_selector.dart';
import 'shopping_item_tile.dart';

class SwipeableShoppingItemTile extends StatefulWidget {
  const SwipeableShoppingItemTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
    required this.onTap,
    this.authorIcon,
  });

  final ShoppingItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final IconData? authorIcon;

  @override
  State<SwipeableShoppingItemTile> createState() =>
      _SwipeableShoppingItemTileState();
}

class _SwipeableShoppingItemTileState extends State<SwipeableShoppingItemTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  double _dragExtent = 0.0;
  bool _hasTriggeredHaptic = false;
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
      
      final bool isOverThreshold = _dragExtent.abs() >= _triggerThreshold;
      if (isOverThreshold && !_hasTriggeredHaptic) {
        HapticFeedback.mediumImpact();
        _hasTriggeredHaptic = true;
      } else if (!isOverThreshold && _hasTriggeredHaptic) {
        _hasTriggeredHaptic = false;
      }

      if (_dragExtent > _maxDrag) {
        _dragExtent = _maxDrag + (_dragExtent - _maxDrag) * 0.2;
      } else if (_dragExtent < -_maxDrag) {
        _dragExtent = -_maxDrag + (_dragExtent + _maxDrag) * 0.2;
      }
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _hasTriggeredHaptic = false;
    if (_dragExtent >= _triggerThreshold) {
      _animateBack(() {
        HapticFeedback.lightImpact();
        widget.onToggle();
      });
    } else if (_dragExtent <= -_triggerThreshold) {
      _animateBack(() {
        HapticFeedback.lightImpact();
        widget.onDelete();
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

  StoreType _storeKeyToType(String key) => switch (key.toLowerCase()) {
    'walmart' => StoreType.walmart,
    'kroger' => StoreType.kroger,
    _ => StoreType.other,
  };

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isDone = item.isDone;
    final isRightSwipe = _dragExtent > 1.0;
    final isLeftSwipe = _dragExtent < -1.0;

    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Фоновая кнопка действия с красивым скруглением и тенью
          Positioned.fill(
            child: isRightSwipe
                ? Container(
                    alignment: Alignment.centerLeft,
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    decoration: BoxDecoration(
                      color:
                          isDone ? AppColors.secondary : AppColors.primaryAccent,
                      borderRadius: AppRadius.mediumBorder,
                      boxShadow: [
                        BoxShadow(
                          color: isDone
                              ? AppColors.secondaryShadow
                              : AppColors.primaryShadow,
                          offset: const Offset(0, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDone
                              ? Icons.replay_rounded
                              : Icons.check_circle_outline_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isDone
                              ? context.l10n.toBuyAction
                              : context.l10n.purchasedSummary,
                          style: AppTextStyles.authButtonLabel,
                        ),
                      ],
                    ),
                  )
                : isLeftSwipe
                    ? Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          borderRadius: AppRadius.mediumBorder,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.errorShadow,
                              offset: Offset(0, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              context.l10n.deleteAction,
                              style: AppTextStyles.authButtonLabel,
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
          ),

          // Сдвигаемая карточка товара с собственным скруглением и тенью
          Transform.translate(
            offset: Offset(_dragExtent, 0),
            child: ShoppingItemTile(
              name: item.name,
              store: _storeKeyToType(item.storeKey),
              storeName: item.storeKey,
              tagName: item.tagName,
              tagColor: item.tagColor,
              quantity: item.quantity,
              estimatedPrice: item.estimatedPrice,
              note: item.note,
              status: isDone
                  ? ShoppingItemStatus.purchased
                  : ShoppingItemStatus.planned,
              addedBy: item.addedBy,
              authorIcon: widget.authorIcon ??
                  AppAvatars.getAvatarIcon(item.authorAvatarIndex),
              imageUrl: item.imageUrl,
              onTap: widget.onTap,
            ),
          ),
        ],
      ),
    );
  }
}
