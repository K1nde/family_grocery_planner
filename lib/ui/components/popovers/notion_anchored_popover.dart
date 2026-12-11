import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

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

class _NotionPopoverScope extends InheritedWidget {
  const _NotionPopoverScope({
    required this.closeWithResult,
    required super.child,
  });

  final void Function(Object? result) closeWithResult;

  static _NotionPopoverScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_NotionPopoverScope>();
  }

  @override
  bool updateShouldNotify(_NotionPopoverScope oldWidget) => false;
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
    final colors = AppThemeColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
        onTap: () {
          HapticFeedback.selectionClick();
          final scope = _NotionPopoverScope.maybeOf(context);
          if (scope != null) {
            scope.closeWithResult(item.value);
          } else {
            Navigator.of(context).pop(item.value);
          }
          onSelected(item.value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 9),
          child: Row(
            children: [
              if (item.leading != null) ...[
                item.leading!,
                const SizedBox(width: AppSpacing.sm),
              ] else if (item.icon != null) ...[
                Icon(
                  item.icon,
                  size: 15,
                  color: item.isSelected
                      ? colors.primaryAccent
                      : colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  item.title,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight:
                        item.isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: item.isSelected
                        ? colors.primaryAccent
                        : colors.textPrimary,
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
                    color: colors.textTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (item.isSelected) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: colors.primaryAccent,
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
/// используя плавную микроанимацию Fade + ScaleTransition (0.95 -> 1.0, 140ms).
///
/// При наличии [Overlay] рендерится через [OverlayEntry] без создания [ModalRoute],
/// чтобы верхнее замутнение и стиль статус-бара не сбрасывались при открытии.
Future<T?> showNotionAnchoredPopover<T>({
  required BuildContext context,
  required GlobalKey anchorKey,
  required WidgetBuilder builder,
  double width = 220.0,
  double? maxHeight,
  String? barrierLabel,
}) {
  final overlayState = Overlay.maybeOf(context, rootOverlay: true);
  final renderBox =
      anchorKey.currentContext?.findRenderObject() as RenderBox?;
  final hasRenderBox = renderBox != null && renderBox.hasSize;
  final buttonOffset =
      hasRenderBox ? renderBox.localToGlobal(Offset.zero) : const Offset(16, 100);
  final buttonSize = hasRenderBox ? renderBox.size : const Size(100, 32);

  if (overlayState != null) {
    final completer = Completer<T?>();
    T? selectedResult;
    late final OverlayEntry entry;
    final popoverKey = GlobalKey<_NotionAnchoredOverlayWidgetState>();

    void removeEntry() {
      if (entry.mounted) {
        entry.remove();
      }
      if (!completer.isCompleted) {
        completer.complete(selectedResult);
      }
    }

    void closePopover([T? result]) {
      selectedResult = result;
      final state = popoverKey.currentState;
      if (state != null) {
        unawaited(state.dismiss());
      } else {
        removeEntry();
      }
    }

    entry = OverlayEntry(
      builder: (ctx) => _NotionAnchoredOverlayWidget(
        key: popoverKey,
        anchorKey: anchorKey,
        anchorOffset: buttonOffset,
        anchorSize: buttonSize,
        width: width,
        maxHeightLimit: maxHeight,
        barrierColor: Colors.transparent,
        onDismiss: removeEntry,
        contentBuilder: (contentCtx, overlayMaxHeight) {
          final colors = AppThemeColors.of(contentCtx);
          final effectiveMaxHeight = maxHeight != null
              ? math.min(maxHeight, overlayMaxHeight)
              : overlayMaxHeight;
          return _NotionPopoverScope(
            closeWithResult: (Object? value) => closePopover(value as T?),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxHeight: effectiveMaxHeight),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: AppRadius.buttonBorder,
                  border: Border.all(
                    color: colors.outlineVariant,
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: colors.isDark ? 0.36 : 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: builder(contentCtx),
              ),
            ),
          );
        },
      ),
    );

    overlayState.insert(entry);
    return completer.future;
  }

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel:
        barrierLabel ?? MaterialLocalizations.of(context).modalBarrierDismissLabel,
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

      final colors = AppThemeColors.of(ctx);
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
                  color: colors.surface,
                  borderRadius: AppRadius.buttonBorder,
                  border: Border.all(
                    color: colors.outlineVariant,
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: colors.isDark ? 0.36 : 0.12),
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
  String? barrierLabel,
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

/// Билдер содержимого поповера с возможностью программного закрытия.
typedef NotionPopoverBuilder = Widget Function(
  BuildContext context,
  double maxHeight,
  VoidCallback close,
);

/// Отображает заякоренный поповер через [OverlayEntry], не создавая новый маршрут
/// Navigator (ModalRoute).
///
/// Это критически важно для инлайн-полей ввода (например, SmartActionDock):
/// клавиатура НЕ скрывается, фокус в поле ввода НЕ сбрасывается, и док не прыгает
/// вверх-вниз при открытии и закрытии поповера.
Future<void> showNotionAnchoredOverlay({
  required BuildContext context,
  required GlobalKey anchorKey,
  required NotionPopoverBuilder builder,
  double width = 236.0,
  Color barrierColor = Colors.transparent,
  bool alignRight = false,
}) async {
  final overlayState = Overlay.maybeOf(context, rootOverlay: true);
  if (overlayState == null) return;

  final renderBox =
      anchorKey.currentContext?.findRenderObject() as RenderBox?;
  if (renderBox == null || !renderBox.hasSize) return;

  final anchorOffset = renderBox.localToGlobal(Offset.zero);
  final anchorSize = renderBox.size;

  final completer = Completer<void>();
  late final OverlayEntry entry;
  final popoverKey = GlobalKey<_NotionAnchoredOverlayWidgetState>();

  void removeEntry() {
    if (entry.mounted) {
      entry.remove();
    }
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  entry = OverlayEntry(
    builder: (ctx) => _NotionAnchoredOverlayWidget(
      key: popoverKey,
      anchorKey: anchorKey,
      anchorOffset: anchorOffset,
      anchorSize: anchorSize,
      width: width,
      barrierColor: barrierColor,
      alignRight: alignRight,
      maxHeightLimit: 320.0,
      onDismiss: removeEntry,
      contentBuilder: (contentCtx, maxHeight) => builder(
        contentCtx,
        maxHeight,
        () => popoverKey.currentState?.dismiss() ?? removeEntry(),
      ),
    ),
  );

  overlayState.insert(entry);
  await completer.future;
}

class _NotionAnchoredOverlayWidget extends StatefulWidget {
  const _NotionAnchoredOverlayWidget({
    super.key,
    required this.anchorKey,
    required this.anchorOffset,
    required this.anchorSize,
    required this.width,
    required this.barrierColor,
    required this.onDismiss,
    required this.contentBuilder,
    this.alignRight = false,
    this.maxHeightLimit,
  });

  final GlobalKey anchorKey;
  final Offset anchorOffset;
  final Size anchorSize;
  final double width;
  final Color barrierColor;
  final VoidCallback onDismiss;
  final Widget Function(BuildContext context, double maxHeight) contentBuilder;
  final bool alignRight;
  final double? maxHeightLimit;

  @override
  State<_NotionAnchoredOverlayWidget> createState() =>
      _NotionAnchoredOverlayWidgetState();
}

class _NotionAnchoredOverlayWidgetState
    extends State<_NotionAnchoredOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> dismiss() async {
    if (_isClosing) return;
    _isClosing = true;
    if (mounted) {
      await _controller.reverse();
    }
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    final topPadding = mediaQuery.padding.top;
    final bottomInset = mediaQuery.viewInsets.bottom;
    final bottomPadding = mediaQuery.padding.bottom;

    // Динамически получаем актуальные координаты якоря, если контекст смонтирован
    final renderBox =
        widget.anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final hasRenderBox =
        renderBox != null && renderBox.hasSize && renderBox.attached;
    final anchorOffset =
        hasRenderBox ? renderBox.localToGlobal(Offset.zero) : widget.anchorOffset;
    final anchorSize =
        hasRenderBox ? renderBox.size : widget.anchorSize;

    final anchorDy = anchorOffset.dy;
    final anchorDx = anchorOffset.dx;
    final anchorHeight = anchorSize.height;

    // Свободное пространство сверху над якорем (с учетом статус-бара/выреза)
    final availableAbove = math.max(0.0, anchorDy - topPadding - 12.0);
    // Видимая нижняя граница (над клавиатурой или над нижней безопасной зоной)
    final visibleBottom =
        screenHeight - math.max(bottomInset, bottomPadding) - 12.0;
    // Свободное пространство снизу под якорем
    final availableBelow =
        math.max(0.0, visibleBottom - (anchorDy + anchorHeight));

    // Открываем вверх, если снизу мало места (< 220 px) и сверху больше места
    final openUpward = availableBelow < 220.0 && availableAbove > availableBelow;

    final popoverWidth = math.min(widget.width, screenWidth - 24.0);
    final rawLeft = widget.alignRight
        ? anchorDx + anchorSize.width - popoverWidth
        : anchorDx;
    final left = math.max(
      12.0,
      math.min(rawLeft, screenWidth - popoverWidth - 12.0),
    );

    // Центр масштабирования при появлении: исходит от чипа
    final chipCenterX = anchorDx + anchorSize.width / 2;
    final alignmentX =
        ((chipCenterX - left) / popoverWidth).clamp(0.0, 1.0);
    final scaleAlignment = Alignment(
      alignmentX * 2 - 1,
      openUpward ? 1.0 : -1.0,
    );

    final double maxHeight;
    final double? top;
    final double? bottom;

    if (openUpward) {
      final unconstrainedMax = math.max(160.0, availableAbove);
      maxHeight = widget.maxHeightLimit != null
          ? math.min(widget.maxHeightLimit!, unconstrainedMax)
          : unconstrainedMax;
      bottom = screenHeight - anchorDy + 6.0;
      top = null;
    } else {
      final unconstrainedMax = math.max(160.0, availableBelow);
      maxHeight = widget.maxHeightLimit != null
          ? math.min(widget.maxHeightLimit!, unconstrainedMax)
          : unconstrainedMax;
      top = anchorDy + anchorHeight + 6.0;
      bottom = null;
    }

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) dismiss();
        },
        child: Stack(
          children: [
            // Барьер кликов мимо поповера
            Positioned.fill(
              child: Semantics(
                button: true,
                label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: dismiss,
                  child: Container(color: widget.barrierColor),
                ),
              ),
            ),
            // Карточка поповера (Positioned теперь непосредственный ребенок Stack)
            Positioned(
              left: left,
              top: top,
              bottom: bottom,
              width: popoverWidth,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  alignment: scaleAlignment,
                  scale: _scaleAnimation,
                  child: widget.contentBuilder(context, maxHeight),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

