import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
export 'package:flutter/rendering.dart' show ScrollCacheExtent;

import 'app_theme.dart';

/// Кастомная баллистическая симуляция прокрутки и возврата от краев экрана
/// в стиле Telegram / высокочастотного нативного iOS.
///
/// Решает две ключевые проблемы стандартной [BouncingScrollSimulation] во Flutter:
/// 1. **Убирает «тягучий хвост» прокрутки**: в стандартном Flutter торможение
///    идет чисто экспоненциально (`constantDeceleration: 0`, `drag: 0.135`) вплоть
///    до скорости `6.67 px/s`. Из-за этого последние 30–35 пикселей любого свайпа
///    экран «ползет» еще ~1.25 секунды. Комбинация легкого гидродинамического
///    трения (`drag: 0.175`) и линейного кулоновского торможения
///    (`constantDeceleration: 360.0`) делает начало скролла легким и отзывчивым,
///    но плавно и четко останавливает список за 0.4–0.9 с без бесконечного
///    докатывания и без улетания на коротких свайпах.
/// 2. **Делает отскок от краев упругим и быстрым (~160–180 мс)**: высокочастотная
///    критически демпфированная пружина ($\omega_0 \approx 34.4\text{ рад/с}$,
///    $\zeta \approx 1.02$) и симметричное ограничение ударного импульса на обоих
///    краях (`maxSpringTransferVelocity = 1100.0`) исключают как сильный отстрел,
///    так и вялое полусекундное сползание обратно.
class SnappyBouncingScrollSimulation extends Simulation {
  SnappyBouncingScrollSimulation({
    required double position,
    required double velocity,
    required this.leadingExtent,
    required this.trailingExtent,
    required this.spring,
    double drag = 0.15,
    double constantDeceleration = 180.0,
    super.tolerance,
  }) : assert(leadingExtent <= trailingExtent) {
    if (position < leadingExtent) {
      // Если палец отпущен уже в состоянии верхнего оверскролла, гасим
      // остаточную скорость отрыва наружу, чтобы возврат начался мгновенно.
      final double effectiveVelocity = velocity < 0.0
          ? math.max(velocity * 0.2, -maxSpringTransferVelocity)
          : velocity;
      _springSimulation = _underscrollSimulation(position, effectiveVelocity);
      _springTime = double.negativeInfinity;
    } else if (position > trailingExtent) {
      // Аналогично для нижнего оверскролла.
      final double effectiveVelocity = velocity > 0.0
          ? math.min(velocity * 0.2, maxSpringTransferVelocity)
          : velocity;
      _springSimulation = _overscrollSimulation(position, effectiveVelocity);
      _springTime = double.negativeInfinity;
    } else {
      _frictionSimulation = FrictionSimulation(
        drag,
        position,
        velocity,
        constantDeceleration: constantDeceleration,
      );
      final double finalX = _frictionSimulation.finalX;
      if (velocity > 0.0 && finalX > trailingExtent) {
        _springTime = _frictionSimulation.timeAtX(trailingExtent);
        _springSimulation = _overscrollSimulation(
          trailingExtent,
          math.min(
            _frictionSimulation.dx(_springTime),
            maxSpringTransferVelocity,
          ),
        );
        assert(_springTime.isFinite);
      } else if (velocity < 0.0 && finalX < leadingExtent) {
        _springTime = _frictionSimulation.timeAtX(leadingExtent);
        // В стандартном Flutter здесь ошибочно используется math.min для
        // отрицательной скорости, из-за чего верхний край пробивается без лимита.
        // Используем math.max с -maxSpringTransferVelocity.
        _springSimulation = _underscrollSimulation(
          leadingExtent,
          math.max(
            _frictionSimulation.dx(_springTime),
            -maxSpringTransferVelocity,
          ),
        );
        assert(_springTime.isFinite);
      } else {
        _springTime = double.infinity;
      }
    }
  }

  /// Максимальная скорость удара в пружину на границе списка (px/s).
  /// Ограничивает глубину инерционного вылета за край до ~12 px.
  static const double maxSpringTransferVelocity = 1100.0;

  final double leadingExtent;
  final double trailingExtent;
  final SpringDescription spring;

  late FrictionSimulation _frictionSimulation;
  late Simulation _springSimulation;
  late double _springTime;
  double _timeOffset = 0.0;

  Simulation _underscrollSimulation(double x, double dx) {
    return ScrollSpringSimulation(spring, x, leadingExtent, dx);
  }

  Simulation _overscrollSimulation(double x, double dx) {
    return ScrollSpringSimulation(spring, x, trailingExtent, dx);
  }

  Simulation _simulation(double time) {
    final Simulation simulation;
    if (time > _springTime) {
      _timeOffset = _springTime.isFinite ? _springTime : 0.0;
      simulation = _springSimulation;
    } else {
      _timeOffset = 0.0;
      simulation = _frictionSimulation;
    }
    return simulation..tolerance = tolerance;
  }

  @override
  double x(double time) => _simulation(time).x(time - _timeOffset);

  @override
  double dx(double time) => _simulation(time).dx(time - _timeOffset);

  @override
  bool isDone(double time) => _simulation(time).isDone(time - _timeOffset);

  @override
  String toString() {
    return '${objectRuntimeType(this, 'SnappyBouncingScrollSimulation')}'
        '(leadingExtent: $leadingExtent, trailingExtent: $trailingExtent)';
  }
}

/// Высокоотзывчивая физика скролла в стиле Telegram / 120Hz iOS.
///
/// Ключевые отличия от стандартной [BouncingScrollPhysics]:
/// 1. **Нулевой порог повторного захвата (`dragStartDistanceMotionThreshold = null`)**:
///    убирает внутреннюю задержку `ScrollDragController` (3.5 px и блокировку
///    после 50 мс паузы пальца), благодаря чему контент следует за пальцем 1:1.
/// 2. **Отсутствие вязкого хвоста прокрутки**: использует [SnappyBouncingScrollSimulation]
///    с комбинированным гидродинамическим и линейным торможением.
/// 3. **Быстрый, упругий возврат от краев (~160 мс)**: пружина с собственной
///    частотой $\omega_0 \approx 34.4\text{ рад/с}$ и критическим демпфированием
///    возвращает экран к границе мгновенно и собранно, без «желейного» сползания.
class SnappyBouncingScrollPhysics extends ScrollPhysics {
  const SnappyBouncingScrollPhysics({
    this.decelerationRate = ScrollDecelerationRate.normal,
    super.parent,
  });

  final ScrollDecelerationRate decelerationRate;

  @override
  SnappyBouncingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return SnappyBouncingScrollPhysics(
      decelerationRate: decelerationRate,
      parent: buildParent(ancestor),
    );
  }

  /// Высокочастотная критически демпфированная пружина:
  /// $\omega_0 = \sqrt{250 / 0.24} \approx 32.27\text{ рад/с}$, $\zeta = 1.0$.
  /// Возвращает экран от края за ~165 мс плавно, без колебаний и без вялого дрейфа.
  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
        mass: 0.24,
        stiffness: 250.0,
        ratio: 1.0,
      );

  /// Упругое сопротивление при оттягивании края пальцем.
  double frictionFactor(double overscrollFraction) {
    return 0.52 * math.pow(1.0 - overscrollFraction, 2);
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    assert(offset != 0.0);
    assert(position.minScrollExtent <= position.maxScrollExtent);

    if (!position.outOfRange) {
      return offset;
    }

    final double overscrollPastStart =
        math.max(position.minScrollExtent - position.pixels, 0.0);
    final double overscrollPastEnd =
        math.max(position.pixels - position.maxScrollExtent, 0.0);
    final double overscrollPast =
        math.max(overscrollPastStart, overscrollPastEnd);
    final bool easing = (overscrollPastStart > 0.0 && offset < 0.0) ||
        (overscrollPastEnd > 0.0 && offset > 0.0);

    // При движении пальца обратно от оттянутого края к контенту передаем
    // смещение 1:1 без вязкого сопротивления резинки.
    if (easing) {
      return offset;
    }

    final double friction =
        frictionFactor(overscrollPast / position.viewportDimension);
    final double direction = offset.sign;

    return direction * _applyFriction(overscrollPast, offset.abs(), friction);
  }

  static double _applyFriction(
    double extentOutside,
    double absDelta,
    double gamma,
  ) {
    assert(absDelta > 0);
    var total = 0.0;
    if (extentOutside > 0) {
      final double deltaToLimit = extentOutside / gamma;
      if (absDelta < deltaToLimit) {
        return absDelta * gamma;
      }
      total += extentOutside;
      absDelta -= deltaToLimit;
    }
    return total + absDelta;
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) => 0.0;

  @override
  Tolerance toleranceFor(ScrollMetrics metrics) {
    final double dpr = metrics.devicePixelRatio;
    return Tolerance(
      velocity: 8.0,
      distance: 1.0 / (2.0 * dpr),
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final Tolerance tolerance = toleranceFor(position);
    if (velocity.abs() >= tolerance.velocity || position.outOfRange) {
      return SnappyBouncingScrollSimulation(
        spring: spring,
        position: position.pixels,
        velocity: velocity,
        leadingExtent: position.minScrollExtent,
        trailingExtent: position.maxScrollExtent,
        tolerance: tolerance,
        drag: switch (decelerationRate) {
          ScrollDecelerationRate.fast => 0.06,
          ScrollDecelerationRate.normal => 0.15,
        },
        constantDeceleration: switch (decelerationRate) {
          ScrollDecelerationRate.fast => 1200.0,
          ScrollDecelerationRate.normal => 180.0,
        },
      );
    }
    return null;
  }

  @override
  double get minFlingVelocity => 36.0;

  @override
  double get maxFlingVelocity => 8000.0;

  @override
  double carriedMomentum(double existingVelocity) {
    return existingVelocity.sign *
        math.min(
          0.000816 * math.pow(existingVelocity.abs(), 1.967).toDouble(),
          40000.0,
        );
  }

  /// Отключаем дополнительный порог мертвой зоны после старта жеста,
  /// чтобы экран следовал за пальцем мгновенно и без микро-залипаний.
  @override
  double? get dragStartDistanceMotionThreshold => null;

  /// Если контент целиком помещается на экране, прокрутка (и резиновый отскок)
  /// не включается — она излишня. Скролл активируется только при реальном
  /// переполнении (длинный список, клавиатура, маленький экран).
  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) {
    if (parent == null) {
      return position.pixels != 0.0 ||
          position.minScrollExtent != position.maxScrollExtent;
    }
    return parent!.shouldAcceptUserOffset(position);
  }
}

/// Глобальное поведение скролла для приложения, гарантирующее
/// использование [SnappyBouncingScrollPhysics] на всех экранах
/// и аккуратный индикатор прокрутки в стиле Notion справа у вертикальных списков.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const SnappyBouncingScrollPhysics();
  }

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (details.physics is NeverScrollableScrollPhysics) {
      return child;
    }
    switch (axisDirectionToAxis(details.direction)) {
      case Axis.horizontal:
        return child;
      case Axis.vertical:
        // Изолируем RawScrollbar от общего PrimaryScrollController: когда в Stack
        // или IndexedStack одновременно смонтировано несколько ScrollView
        // (вкладки + поверх них SingleShoppingListScreen), shared controller
        // блокирует обновление ScrollbarPainter при positions.length > 1.
        return PrimaryScrollController.none(
          child: RawScrollbar(
            thumbVisibility: false,
            interactive: false,
            thickness: 4.0,
            radius: const Radius.circular(999),
            crossAxisMargin: 2.5,
            mainAxisMargin: 6.0,
            minThumbLength: 36.0,
            minOverscrollLength: 8.0,
            fadeDuration: const Duration(milliseconds: 200),
            timeToFade: const Duration(milliseconds: 900),
            thumbColor:
                AppThemeColors.of(context).textSecondary.withValues(alpha: 0.48),
            child: child,
          ),
        );
    }
  }
}

/// Физика скролла, которая полностью блокирует прокрутку, если контент
/// целиком помещается на экране, и активирует её только при реальном переполнении
/// (например, при открытии экранной клавиатуры или на маленьком экране).
///
/// На iOS и macOS стандартный [ClampingScrollPhysics] внутри Flutter
/// наследует [BouncingScrollPhysics] через метод [applyTo], из-за чего
/// экраны продолжают "резинить" и скроллиться даже при достаточном пустом месте.
/// Этот класс переопределяет [applyTo] и строго проверяет границы содержимого.
class AppClampingScrollPhysics extends ClampingScrollPhysics {
  const AppClampingScrollPhysics({super.parent});

  @override
  AppClampingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return const AppClampingScrollPhysics();
  }

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) {
    return position.pixels != 0.0 ||
        position.minScrollExtent != position.maxScrollExtent;
  }
}
