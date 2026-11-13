import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Элемент списка настроек со свайпом влево для удаления в стиле Notion,
/// полностью повторяющий физику и тактильный отклик списка товаров приложения.
class SwipeableSettingsTile extends StatefulWidget {
  const SwipeableSettingsTile({
    super.key,
    required this.child,
    required this.onDelete,
    this.isFirst = false,
    this.isLast = false,
    this.borderRadius = 12.0,
  });

  final Widget child;
  final VoidCallback onDelete;
  final bool isFirst;
  final bool isLast;
  final double borderRadius;

  @override
  State<SwipeableSettingsTile> createState() => _SwipeableSettingsTileState();
}

class _SwipeableSettingsTileState extends State<SwipeableSettingsTile>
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

      // Разрешаем смахивание только влево (для удаления)
      if (_dragExtent > 0) {
        _dragExtent = 0;
      }

      final bool isOverThreshold = _dragExtent <= -_triggerThreshold;
      if (isOverThreshold && !_hasTriggeredHaptic) {
        HapticFeedback.mediumImpact();
        _hasTriggeredHaptic = true;
      } else if (!isOverThreshold && _hasTriggeredHaptic) {
        _hasTriggeredHaptic = false;
      }

      if (_dragExtent < -_maxDrag) {
        _dragExtent = -_maxDrag + (_dragExtent + _maxDrag) * 0.2;
      }
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _hasTriggeredHaptic = false;
    if (_dragExtent <= -_triggerThreshold) {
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

  @override
  Widget build(BuildContext context) {
    final topRadius =
        widget.isFirst ? Radius.circular(widget.borderRadius) : Radius.zero;
    final bottomRadius =
        widget.isLast ? Radius.circular(widget.borderRadius) : Radius.zero;
    final borderRadii =
        BorderRadius.vertical(top: topRadius, bottom: bottomRadius);

    final tileContent = Material(
      color: AppColors.surface,
      borderRadius: borderRadii,
      child: widget.child,
    );

    if (_dragExtent == 0.0) {
      return GestureDetector(
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: tileContent,
      );
    }

    final isLeftSwipe = _dragExtent < -1.0;

    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Подложка действия удаления (красный фон с корзиной и надписью)
          Positioned.fill(
            child: isLeftSwipe
                ? Container(
                    alignment: Alignment.centerRight,
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDEBEC),
                      borderRadius: borderRadii,
                      border: Border.all(
                        color: const Color(0xFFD44C47).withValues(alpha: 0.25),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          context.l10n.deleteAction,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFD44C47),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFD44C47),
                          size: 20,
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Сдвигаемый элемент поверх подложки
          Transform.translate(
            offset: Offset(_dragExtent, 0),
            child: tileContent,
          ),
        ],
      ),
    );
  }
}
