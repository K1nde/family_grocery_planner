import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Управляет горизонтальным перетаскиванием и ленивым пружинным возвратом
/// для свайпаемых карточек без вызова `setState` на каждом кадре.
class SwipeDragController {
  SwipeDragController({
    this.triggerThreshold = 80.0,
    this.maxDrag = 140.0,
    this.duration = const Duration(milliseconds: 200),
  });

  final double triggerThreshold;
  final double maxDrag;
  final Duration duration;

  final ValueNotifier<double> extent = ValueNotifier<double>(0.0);

  AnimationController? _controller;
  Animation<double>? _animation;
  bool _hasTriggeredHaptic = false;

  /// Возвращает `true`, если контроллер анимации уже был лениво создан.
  bool get hasAllocatedController => _controller != null;

  AnimationController _ensureController(TickerProvider vsync) {
    return _controller ??= AnimationController(
      vsync: vsync,
      duration: duration,
    )..addListener(_onAnimationTick);
  }

  void _onAnimationTick() {
    final anim = _animation;
    if (anim != null) {
      extent.value = anim.value;
    }
  }

  /// Останавливает текущую анимацию возврата при новом касании.
  void handleDragStart() {
    _controller?.stop();
    _hasTriggeredHaptic = false;
  }

  /// Обновляет смещение без перестройки дочернего виджета.
  void handleDragUpdate(
    double delta, {
    bool allowRight = true,
    bool allowLeft = true,
    bool hapticFeedback = true,
  }) {
    var next = extent.value + delta;
    if (!allowRight && next > 0.0) {
      next = 0.0;
    }
    if (!allowLeft && next < 0.0) {
      next = 0.0;
    }

    if (hapticFeedback) {
      final isOverThreshold =
          (allowRight && next >= triggerThreshold) ||
          (allowLeft && next <= -triggerThreshold);
      if (isOverThreshold && !_hasTriggeredHaptic) {
        HapticFeedback.mediumImpact();
        _hasTriggeredHaptic = true;
      } else if (!isOverThreshold && _hasTriggeredHaptic) {
        _hasTriggeredHaptic = false;
      }
    }

    if (next > maxDrag) {
      next = maxDrag + (next - maxDrag) * 0.2;
    } else if (next < -maxDrag) {
      next = -maxDrag + (next + maxDrag) * 0.2;
    }

    if (extent.value != next) {
      extent.value = next;
    }
  }

  /// Запускает действие (если порог достигнут) и плавно возвращает карточку.
  void handleDragEnd({
    required TickerProvider vsync,
    required bool Function() isMounted,
    VoidCallback? onRightTriggered,
    VoidCallback? onLeftTriggered,
    bool hapticOnTrigger = true,
  }) {
    _hasTriggeredHaptic = false;
    final current = extent.value;

    VoidCallback? onComplete;
    if (onRightTriggered != null && current >= triggerThreshold) {
      onComplete = () {
        if (hapticOnTrigger) {
          HapticFeedback.lightImpact();
        }
        onRightTriggered();
      };
    } else if (onLeftTriggered != null && current <= -triggerThreshold) {
      onComplete = () {
        if (hapticOnTrigger) {
          HapticFeedback.lightImpact();
        }
        onLeftTriggered();
      };
    }

    if (current == 0.0) {
      if (onComplete != null && isMounted()) {
        onComplete();
      }
      return;
    }

    final controller = _ensureController(vsync);
    _animation = Tween<double>(begin: current, end: 0.0).animate(
      CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
    );
    controller.forward(from: 0.0).then((_) {
      if (isMounted() && onComplete != null) {
        onComplete();
      }
    });
  }

  void dispose() {
    _controller?.removeListener(_onAnimationTick);
    _controller?.dispose();
    _controller = null;
    extent.dispose();
  }
}
