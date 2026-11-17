import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

OverlayEntry? _activeUndoEntry;
Timer? _activeUndoTimer;

void _dismissActiveUndoToast() {
  _activeUndoTimer?.cancel();
  _activeUndoTimer = null;
  _activeUndoEntry?.remove();
  _activeUndoEntry = null;
}

/// Shows a compact floating Notion-style Undo pill when [actionLabel] and
/// [onPressed] are provided. Plain informational snackbars remain disabled.
void showAppSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onPressed,
  double? bottomOffset,
  Duration duration = const Duration(milliseconds: 4500),
}) {
  if (actionLabel == null || onPressed == null) {
    return;
  }

  final overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
  if (overlay == null) {
    return;
  }

  _dismissActiveUndoToast();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) {
      final viewInsetsBottom = MediaQuery.viewInsetsOf(overlayContext).bottom;
      return Positioned(
        left: 16,
        right: 16,
        bottom: (bottomOffset ?? 90.0) + viewInsetsBottom,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _NotionUndoToast(
              message: message,
              actionLabel: actionLabel,
              duration: duration,
              onUndo: () {
                if (_activeUndoEntry == entry) {
                  _dismissActiveUndoToast();
                } else {
                  entry.remove();
                }
                onPressed();
              },
              onDismissed: () {
                if (_activeUndoEntry == entry) {
                  _dismissActiveUndoToast();
                } else {
                  entry.remove();
                }
              },
              onDisposed: () {
                if (_activeUndoEntry == entry) {
                  _activeUndoTimer?.cancel();
                  _activeUndoTimer = null;
                  _activeUndoEntry = null;
                }
              },
            ),
          ),
        ),
      );
    },
  );

  _activeUndoEntry = entry;
  overlay.insert(entry);
  _activeUndoTimer = Timer(duration, () {
    if (_activeUndoEntry == entry) {
      _dismissActiveUndoToast();
    }
  });
}

class _NotionUndoToast extends StatefulWidget {
  const _NotionUndoToast({
    required this.message,
    required this.actionLabel,
    required this.duration,
    required this.onUndo,
    required this.onDismissed,
    required this.onDisposed,
  });

  final String message;
  final String actionLabel;
  final Duration duration;
  final VoidCallback onUndo;
  final VoidCallback onDismissed;
  final VoidCallback onDisposed;

  @override
  State<_NotionUndoToast> createState() => _NotionUndoToastState();
}

class _NotionUndoToastState extends State<_NotionUndoToast>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _countdownController;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _countdownController = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..forward();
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
    _countdownController.dispose();
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: Dismissible(
          key: UniqueKey(),
          direction: DismissDirection.horizontal,
          onDismissed: (_) => widget.onDismissed(),
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9.5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySecondary.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              splashColor: Colors.transparent,
                              highlightColor:
                                  AppColors.primary.withValues(alpha: 0.12),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.onUndo();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.undo_rounded,
                                      size: 15,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      widget.actionLabel,
                                      style:
                                          AppTextStyles.labelMedium.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 3,
                      child: ColoredBox(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        child: AnimatedBuilder(
                          animation: _countdownController,
                          builder: (context, _) {
                            final remaining =
                                (1.0 - _countdownController.value)
                                    .clamp(0.0, 1.0);
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                key: const ValueKey('undo_toast_progress_bar'),
                                widthFactor: remaining,
                                child: const ColoredBox(
                                  color: AppColors.primary,
                                  child: SizedBox.expand(),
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
            ),
          ),
        ),
      ),
    );
  }
}
