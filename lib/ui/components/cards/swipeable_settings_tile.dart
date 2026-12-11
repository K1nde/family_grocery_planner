import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import 'swipe_drag_controller.dart';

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
    // Разрешаем смахивание только влево (для удаления)
    _drag.handleDragUpdate(
      details.primaryDelta ?? 0.0,
      allowRight: false,
      allowLeft: true,
    );
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _drag.handleDragEnd(
      vsync: this,
      isMounted: () => mounted,
      onLeftTriggered: widget.onDelete,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final topRadius =
        widget.isFirst ? Radius.circular(widget.borderRadius) : Radius.zero;
    final bottomRadius =
        widget.isLast ? Radius.circular(widget.borderRadius) : Radius.zero;
    final borderRadii =
        BorderRadius.vertical(top: topRadius, bottom: bottomRadius);

    final tileContent = Material(
      color: colors.surface,
      borderRadius: borderRadii,
      child: widget.child,
    );

    final deleteLabel = context.l10n.deleteAction;
    final customActions = <CustomSemanticsAction, VoidCallback>{
      CustomSemanticsAction(label: deleteLabel): widget.onDelete,
    };

    return Semantics(
      customSemanticsActions: customActions,
      child: GestureDetector(
        onHorizontalDragStart: _onHorizontalDragStart,
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: ValueListenableBuilder<double>(
          valueListenable: _drag.extent,
          child: tileContent,
          builder: (context, dragExtent, child) {
            final isLeftSwipe = dragExtent < -1.0;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Подложка действия удаления (красный фон с корзиной и надписью)
                Positioned.fill(
                  child: isLeftSwipe
                      ? Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: colors.notionRedBg,
                            borderRadius: borderRadii,
                            border: Border.all(
                              color: colors.notionRed.withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                deleteLabel,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colors.notionRed,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Icon(
                                Icons.delete_outline_rounded,
                                color: colors.notionRed,
                                size: 20,
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                // Сдвигаемый элемент поверх подложки без перестройки дочернего виджета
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
