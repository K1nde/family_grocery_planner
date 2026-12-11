import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

OverlayEntry? _activeToastEntry;
Timer? _activeToastTimer;

/// Uniform gap between a floating toast/undo pill and the top edge of the
/// anchored bottom bar (floating navigation bar or quick-add dock).
const double kAppToastBottomGap = AppSpacing.md;

typedef AppToastBottomClearanceResolver = double Function(
  BuildContext overlayContext,
);

/// Supplies the distance from the bottom of the screen to the top edge of
/// the current screen's bottom floating bar (nav bar or quick-add dock) so
/// [showAppSnackBar] places toasts at a uniform [kAppToastBottomGap] above it.
class AppToastBottomAnchor extends InheritedWidget {
  const AppToastBottomAnchor({
    super.key,
    required this.bottomClearanceResolver,
    required super.child,
  });

  final AppToastBottomClearanceResolver bottomClearanceResolver;

  static AppToastBottomAnchor? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppToastBottomAnchor>();
  }

  @override
  bool updateShouldNotify(AppToastBottomAnchor oldWidget) =>
      bottomClearanceResolver != oldWidget.bottomClearanceResolver;
}

void _dismissActiveToast() {
  _activeToastTimer?.cancel();
  _activeToastTimer = null;
  _activeToastEntry?.remove();
  _activeToastEntry = null;
}

/// Shows a compact floating Notion-style toast pill.
///
/// When both [actionLabel] and [onPressed] are provided, renders an Undo pill
/// with a countdown progress bar. Otherwise renders an informational or error
/// toast with `Semantics(liveRegion: true)`.
void showAppSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onPressed,
  double? bottomOffset,
  AppToastBottomClearanceResolver? bottomClearanceResolver,
  Duration? duration,
  bool isError = false,
}) {
  final trimmedMessage = message.trim();
  if (trimmedMessage.isEmpty) {
    return;
  }

  final overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
  if (overlay == null) {
    return;
  }

  final resolvedClearance = bottomClearanceResolver ??
      AppToastBottomAnchor.maybeOf(context)?.bottomClearanceResolver;

  final hasAction = actionLabel != null && onPressed != null;
  final effectiveDuration = duration ??
      (hasAction
          ? const Duration(milliseconds: 4500)
          : isError
              ? const Duration(milliseconds: 4000)
              : const Duration(milliseconds: 2800));

  _dismissActiveToast();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) {
      final viewInsetsBottom = MediaQuery.viewInsetsOf(overlayContext).bottom;
      final viewPaddingBottom = MediaQuery.viewPaddingOf(overlayContext).bottom;
      final effectiveSafeBottom = math.max(viewInsetsBottom, viewPaddingBottom);
      final double bottom;
      if (bottomOffset != null) {
        bottom = bottomOffset + effectiveSafeBottom;
      } else if (resolvedClearance != null) {
        bottom = resolvedClearance(overlayContext) + kAppToastBottomGap;
      } else {
        bottom = 90.0 + effectiveSafeBottom;
      }
      return Positioned(
        left: 16,
        right: 16,
        bottom: bottom,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _NotionToast(
              message: trimmedMessage,
              actionLabel: hasAction ? actionLabel : null,
              duration: effectiveDuration,
              isError: isError,
              onAction: hasAction
                  ? () {
                      if (_activeToastEntry == entry) {
                        _dismissActiveToast();
                      } else {
                        entry.remove();
                      }
                      onPressed();
                    }
                  : null,
              onDismissed: () {
                if (_activeToastEntry == entry) {
                  _dismissActiveToast();
                } else {
                  entry.remove();
                }
              },
              onDisposed: () {
                if (_activeToastEntry == entry) {
                  _activeToastTimer?.cancel();
                  _activeToastTimer = null;
                  _activeToastEntry = null;
                }
              },
            ),
          ),
        ),
      );
    },
  );

  _activeToastEntry = entry;
  overlay.insert(entry);
  _activeToastTimer = Timer(effectiveDuration, () {
    if (_activeToastEntry == entry) {
      _dismissActiveToast();
    }
  });
}

class _NotionToast extends StatefulWidget {
  const _NotionToast({
    required this.message,
    required this.duration,
    required this.isError,
    required this.onDismissed,
    required this.onDisposed,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final Duration duration;
  final bool isError;
  final VoidCallback? onAction;
  final VoidCallback onDismissed;
  final VoidCallback onDisposed;

  bool get hasAction => actionLabel != null && onAction != null;

  @override
  State<_NotionToast> createState() => _NotionToastState();
}

class _NotionToastState extends State<_NotionToast>
    with TickerProviderStateMixin {
  final Key _dismissKey = UniqueKey();
  late final AnimationController _controller;
  AnimationController? _countdownController;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    if (widget.hasAction) {
      _countdownController = AnimationController(
        vsync: this,
        duration: widget.duration,
      )..forward();
    }
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _countdownController?.dispose();
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final borderColor = widget.isError
        ? colors.error.withValues(alpha: 0.4)
        : colors.outlineVariant;

    final cardContent = Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.buttonBorder,
        border: Border.all(
          color: borderColor,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: colors.isDark ? 0.28 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.buttonBorder,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 1,
              ),
              child: Row(
                children: [
                  if (!widget.hasAction) ...[
                    Icon(
                      widget.isError
                          ? Icons.error_outline_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: widget.isError
                          ? colors.error
                          : colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: Text(
                      widget.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (widget.hasAction) ...[
                    const SizedBox(width: AppSpacing.sm + 2),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: AppRadius.smallBorder,
                        splashColor: Colors.transparent,
                        highlightColor:
                            colors.primary.withValues(alpha: 0.12),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onAction?.call();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: AppRadius.smallBorder,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.undo_rounded,
                                size: 15,
                                color: colors.onPrimaryContainer,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                widget.actionLabel!,
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_countdownController case final countdown?)
              SizedBox(
                height: 3,
                child: ColoredBox(
                  color: colors.primaryAccent.withValues(alpha: 0.14),
                  child: AnimatedBuilder(
                    animation: countdown,
                    builder: (context, _) {
                      final remaining =
                          (1.0 - countdown.value).clamp(0.0, 1.0);
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          key: const ValueKey('undo_toast_progress_bar'),
                          widthFactor: remaining,
                          child: ColoredBox(
                            color: colors.isDark
                                ? colors.primaryAccent
                                : colors.primary,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return Semantics(
      liveRegion: true,
      container: true,
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: Dismissible(
            key: _dismissKey,
            direction: DismissDirection.horizontal,
            onDismissed: (_) => widget.onDismissed(),
            child: Material(
              color: Colors.transparent,
              child: widget.hasAction
                  ? cardContent
                  : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onDismissed,
                      child: cardContent,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
