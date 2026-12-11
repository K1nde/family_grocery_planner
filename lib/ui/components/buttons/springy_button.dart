import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Обертка для кнопок с пружинящей тактильной анимацией нажатия (Spring / Bounce)
class SpringyButton extends StatefulWidget {
  const SpringyButton({
    super.key,
    required this.child,
    this.onTap,
    this.onPressedChanged,
    this.scaleDown = 0.94,
    this.duration = const Duration(milliseconds: 70),
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.onHoverChanged,
    this.mouseCursor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onPressedChanged;
  final double scaleDown;
  final Duration duration;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<bool>? onFocusChange;
  final ValueChanged<bool>? onHoverChanged;
  final MouseCursor? mouseCursor;

  @override
  State<SpringyButton> createState() => _SpringyButtonState();
}

class _SpringyButtonState extends State<SpringyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  FocusNode? _internalFocusNode;
  FocusNode? _boundFocusNode;
  bool _didTapDown = false;

  FocusNode? get _effectiveFocusNode {
    if (widget.focusNode != null) return widget.focusNode;
    if (widget.onFocusChange != null) {
      return _internalFocusNode ??= FocusNode(debugLabel: 'SpringyButton');
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      reverseDuration: widget.duration,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: widget.scaleDown).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _syncFocusNodeListener();
  }

  @override
  void didUpdateWidget(covariant SpringyButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode && widget.focusNode != null) {
      _detachFocusListener();
      _internalFocusNode?.dispose();
      _internalFocusNode = null;
    }
    if (oldWidget.onTap != null && widget.onTap == null) {
      _didTapDown = false;
      widget.onPressedChanged?.call(false);
    }
    _syncFocusNodeListener();
  }

  void _syncFocusNodeListener() {
    final target = (widget.onTap != null && widget.onFocusChange != null)
        ? _effectiveFocusNode
        : null;
    if (identical(_boundFocusNode, target)) return;
    _detachFocusListener();
    if (target != null) {
      target.addListener(_handleFocusNodeChanged);
      _boundFocusNode = target;
    }
  }

  void _detachFocusListener() {
    _boundFocusNode?.removeListener(_handleFocusNodeChanged);
    _boundFocusNode = null;
  }

  void _handleFocusNodeChanged() {
    final node = _boundFocusNode;
    if (node == null) return;
    widget.onFocusChange?.call(node.hasFocus);
  }

  @override
  void dispose() {
    _detachFocusListener();
    _internalFocusNode?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.onTap == null) return;
    _didTapDown = true;
    widget.onPressedChanged?.call(true);
    unawaited(_controller.forward());
    unawaited(HapticFeedback.lightImpact());
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.onTap == null) return;
    widget.onPressedChanged?.call(false);
    unawaited(_controller.reverse());
  }

  void _onTapCancel() {
    if (widget.onTap == null) return;
    _didTapDown = false;
    widget.onPressedChanged?.call(false);
    unawaited(_controller.reverse());
  }

  void _handleTap() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    final wasPointerTap = _didTapDown;
    _didTapDown = false;
    if (!wasPointerTap) {
      unawaited(HapticFeedback.lightImpact());
    }
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onTap != null;
    if (!isEnabled) {
      return Semantics(
        button: true,
        enabled: false,
        label: widget.semanticLabel,
        child: widget.child,
      );
    }

    Widget body = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );

    if (widget.onHoverChanged != null) {
      body = MouseRegion(
        opaque: false,
        onEnter: (_) => widget.onHoverChanged?.call(true),
        onExit: (_) => widget.onHoverChanged?.call(false),
        child: body,
      );
    }

    return Semantics(
      button: true,
      enabled: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        focusNode: _effectiveFocusNode,
        autofocus: widget.autofocus,
        mouseCursor: widget.mouseCursor ?? SystemMouseCursors.click,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleTap();
              return null;
            },
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              _handleTap();
              return null;
            },
          ),
        },
        child: body,
      ),
    );
  }
}
