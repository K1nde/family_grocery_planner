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
  });

  final Widget child;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onPressedChanged;
  final double scaleDown;
  final Duration duration;

  @override
  State<SpringyButton> createState() => _SpringyButtonState();
}

class _SpringyButtonState extends State<SpringyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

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
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.onTap == null) return;
    widget.onPressedChanged?.call(true);
    _controller.forward();
    HapticFeedback.lightImpact();
  }

  Future<void> _onTapUp(TapUpDetails details) async {
    if (widget.onTap == null) return;
    if (_controller.value < 0.6) {
      await _controller.forward();
    }
    await _controller.reverse();
    if (mounted) {
      widget.onPressedChanged?.call(false);
    }
    widget.onTap?.call();
  }

  void _onTapCancel() {
    if (widget.onTap == null) return;
    widget.onPressedChanged?.call(false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) {
      return widget.child;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
