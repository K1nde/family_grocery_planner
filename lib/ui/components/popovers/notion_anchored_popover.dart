import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Элемент выпадающего меню в стиле Notion.
class NotionDropdownMenuItem<T> {
  const NotionDropdownMenuItem({
    required this.value,
    required this.title,
    this.icon,
    this.leading,
    this.count,
    this.isSelected = false,
  });

  final T value;
  final String title;
  final IconData? icon;
  final Widget? leading;
  final int? count;
  final bool isSelected;
}

/// Выпадающее меню в стиле Notion с аккуратными строками, иконками и индикатором выбора.
class NotionDropdownMenu<T> extends StatelessWidget {
  const NotionDropdownMenu({
    super.key,
    required this.items,
    required this.onSelected,
  });

  final List<NotionDropdownMenuItem<T>> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items) _buildRow(context, item),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, NotionDropdownMenuItem<T> item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).pop();
          onSelected(item.value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              if (item.leading != null) ...[
                item.leading!,
                const SizedBox(width: 8),
              ] else if (item.icon != null) ...[
                Icon(
                  item.icon,
                  size: 15,
                  color: item.isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item.title,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight:
                        item.isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: item.isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '(${item.count})',
                  style: AppTextStyles.bodySecondary.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (item.isSelected) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Показывает заякоренный поповер в стиле Notion под элементом с [anchorKey],
/// используя точно такую же плавную микроанимацию Fade + ScaleTransition (0.95 -> 1.0, 140ms),
/// как у кнопки фильтров.
Future<T?> showNotionAnchoredPopover<T>({
  required BuildContext context,
  required GlobalKey anchorKey,
  required WidgetBuilder builder,
  double width = 220.0,
  double? maxHeight,
  String barrierLabel = 'Popover',
}) {
  final renderBox =
      anchorKey.currentContext?.findRenderObject() as RenderBox?;
  final buttonOffset =
      renderBox?.localToGlobal(Offset.zero) ?? const Offset(16, 100);
  final buttonSize = renderBox?.size ?? const Size(100, 32);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: barrierLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 140),
    transitionBuilder: (ctx, anim1, anim2, child) {
      return FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          alignment: Alignment.topLeft,
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, anim1, anim2) {
      final mediaQuery = MediaQuery.of(ctx);
      final screenWidth = mediaQuery.size.width;
      final screenHeight = mediaQuery.size.height;
      final left = math.max(
        12.0,
        math.min(buttonOffset.dx, screenWidth - width - 12.0),
      );
      final top = buttonOffset.dy + buttonSize.height + 4;
      final effectiveMaxHeight =
          maxHeight ?? math.max(160.0, screenHeight - top - 32.0);

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(ctx).pop(),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            width: math.min(width, screenWidth - 24.0),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxHeight: effectiveMaxHeight),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: builder(ctx),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Удобная функция показа выпадающего списка элементов [NotionDropdownMenuItem]
/// с анимацией и позиционированием Notion Anchored Popover.
Future<T?> showNotionDropdownPopover<T>({
  required BuildContext context,
  required GlobalKey anchorKey,
  required List<NotionDropdownMenuItem<T>> items,
  required ValueChanged<T> onSelected,
  double width = 200.0,
  double? maxHeight,
  String barrierLabel = 'Menu',
}) {
  return showNotionAnchoredPopover<T>(
    context: context,
    anchorKey: anchorKey,
    width: width,
    maxHeight: maxHeight,
    barrierLabel: barrierLabel,
    builder: (popoverCtx) => NotionDropdownMenu<T>(
      items: items,
      onSelected: onSelected,
    ),
  );
}
