import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Пути к ассетам иллюстраций маскота Сэма в стиле Notion.
abstract class MascotAssets {
  MascotAssets._();

  /// Сэм приветливо машет рукой и встречает пользователя (экран авторизации/входа).
  static const String welcome = 'lib/assets/images/sam_welcome.webp';

  /// Сэм с телефоном, QR-кодом и синхронизируемыми семейными списками (Welcome слайд 1).
  static const String welcomeFamily = 'lib/assets/images/sam_welcome_family.webp';

  /// Сэм со сканером штрихкодов, тегами магазинов и облачным хранилищем (Welcome слайд 2).
  static const String welcomeCloud = 'lib/assets/images/sam_welcome_cloud.webp';

  /// Сэм с графиком семейного бюджета, чеком и покупками (Welcome слайд 3).
  static const String welcomeBudget = 'lib/assets/images/sam_welcome_budget.webp';

  /// Сэм создаёт новое семейное пространство с домиком и сердечком (вкладка «Создать» на FamilySetupScreen).
  static const String createFamily = 'lib/assets/images/sam_create_family.webp';

  /// Сэм с открытым конвертом-приглашением вступает в семью (вкладка «Присоединиться» на FamilySetupScreen).
  static const String joinFamily = 'lib/assets/images/sam_join_family.webp';

  /// Сэм заглядывает в пустой пакет (список покупок пуст).
  static const String emptyBag = 'lib/assets/images/sam_empty_bag.webp';

  /// Сэм радостно шагает с полным пакетом продуктов (все товары внутри списка куплены).
  static const String allDone = 'lib/assets/images/sam_all_done.webp';

  /// Сэм с кружкой и чек-листом, где отмечены все списки (все списки покупок завершены).
  static const String allListsDone = 'lib/assets/images/sam_all_lists_done.webp';

  /// Сэм с планшетом и карандашом (нет созданных списков покупок).
  static const String emptyLists = 'lib/assets/images/sam_empty_lists.webp';

  /// Сэм изучает пустой чек или график (нет данных в статистике).
  static const String emptyStats = 'lib/assets/images/sam_empty_stats.webp';

  /// Сэм у витрины магазина с корзинкой (список магазинов пуст).
  static const String emptyStores = 'lib/assets/images/sam_empty_stores.webp';

  /// Сэм с пустой биркой (список тегов пуст).
  static const String emptyTagsStores = 'lib/assets/images/sam_empty_tags_stores.webp';

  /// Полный список светлых ассетов маскота для валидации и предзагрузки.
  static const List<String> all = <String>[
    welcome,
    welcomeFamily,
    welcomeCloud,
    welcomeBudget,
    createFamily,
    joinFamily,
    emptyBag,
    allDone,
    allListsDone,
    emptyLists,
    emptyStats,
    emptyStores,
    emptyTagsStores,
  ];

  static const Map<String, String> _darkVariants = <String, String>{
    welcome: 'lib/assets/images/sam_welcome_dark.webp',
    welcomeFamily: 'lib/assets/images/sam_welcome_family_dark.webp',
    welcomeCloud: 'lib/assets/images/sam_welcome_cloud_dark.webp',
    welcomeBudget: 'lib/assets/images/sam_welcome_budget_dark.webp',
    createFamily: 'lib/assets/images/sam_create_family_dark.webp',
    joinFamily: 'lib/assets/images/sam_join_family_dark.webp',
    emptyBag: 'lib/assets/images/sam_empty_bag_dark.webp',
    allDone: 'lib/assets/images/sam_all_done_dark.webp',
    allListsDone: 'lib/assets/images/sam_all_lists_done_dark.webp',
    emptyLists: 'lib/assets/images/sam_empty_lists_dark.webp',
    emptyStats: 'lib/assets/images/sam_empty_stats_dark.webp',
    emptyStores: 'lib/assets/images/sam_empty_stores_dark.webp',
    emptyTagsStores: 'lib/assets/images/sam_empty_tags_stores_dark.webp',
  };

  /// Возвращает адаптированный силуэтный ассет для тёмной темы, если он предусмотрен.
  static String? darkAssetFor(String assetPath) => _darkVariants[assetPath];
}

/// Виджет отображения иллюстраций маскота с автоматической поддержкой светлой и тёмной темы.
class MascotIllustration extends StatelessWidget {
  const MascotIllustration({
    super.key,
    required this.assetPath,
    this.fallbackIcon,
    this.height = 220,
    this.width = 220,
    this.adaptiveTheme = true,
  });

  final String assetPath;
  final IconData? fallbackIcon;
  final double height;
  final double width;
  final bool adaptiveTheme;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final inkColor = colors.textPrimary;
    final darkVariant =
        colors.isDark && adaptiveTheme ? MascotAssets.darkAssetFor(assetPath) : null;
    final effectiveAssetPath = darkVariant ?? assetPath;
    final shouldTint = adaptiveTheme && darkVariant == null;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);

    final cacheWidthPx =
        width.isFinite && width > 0 ? (width * dpr).round() : null;
    final cacheHeightPx =
        height.isFinite && height > 0 ? (height * dpr).round() : null;

    return Image.asset(
      effectiveAssetPath,
      height: height,
      width: width,
      cacheWidth: cacheWidthPx,
      cacheHeight: cacheHeightPx,
      fit: BoxFit.contain,
      color: shouldTint ? inkColor : null,
      colorBlendMode: shouldTint ? BlendMode.srcIn : null,
      errorBuilder: (context, error, stackTrace) {
        if (fallbackIcon != null) {
          return Icon(
            fallbackIcon,
            size: height * 0.45,
            color: inkColor,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

enum _ConfettiShape { rect, circle, sparkle }

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.spinSpeed,
    required this.initialSpin,
    required this.tiltPhase,
    required this.gravity,
    required this.colorIndex,
    required this.shape,
  });

  final double angle;
  final double speed;
  final double size;
  final double spinSpeed;
  final double initialSpin;
  final double tiltPhase;
  final double gravity;
  final int colorIndex;
  final _ConfettiShape shape;
}

/// Праздничный вариант [MascotIllustration] с пружинистым появлением маскота
/// и геометрическим конфетти в палитре Notion.
class CelebrationMascot extends StatefulWidget {
  const CelebrationMascot({
    super.key,
    required this.assetPath,
    this.fallbackIcon,
    this.height = 220,
    this.width = 220,
    this.adaptiveTheme = true,
  });

  final String assetPath;
  final IconData? fallbackIcon;
  final double height;
  final double width;
  final bool adaptiveTheme;

  @override
  State<CelebrationMascot> createState() => _CelebrationMascotState();
}

class _CelebrationMascotState extends State<CelebrationMascot>
    with SingleTickerProviderStateMixin {
  static const int _particleCount = 28;
  static const int _confettiColorCount = 7;

  late final AnimationController _controller;
  late final Animation<double> _mascotPhase;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _hopAnimation;
  late final Animation<double> _tiltAnimation;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _mascotPhase = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.75, end: 1.07)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.07, end: 0.97)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 28,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.97, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 27,
      ),
    ]).animate(_mascotPhase);

    _hopAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 12.0, end: -10.0)
            .chain(CurveTween(curve: Curves.easeOutQuad)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -10.0, end: 0.0)
            .chain(CurveTween(curve: Curves.bounceOut)),
        weight: 55,
      ),
    ]).animate(_mascotPhase);

    _tiltAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: -0.05)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -0.05, end: 0.04)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 38,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.04, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 32,
      ),
    ]).animate(_mascotPhase);

    _particles = _generateParticles();
    _controller.forward();
  }

  List<_ConfettiParticle> _generateParticles() {
    final random = math.Random(42);
    return List<_ConfettiParticle>.generate(_particleCount, (index) {
      final isSideBurst = index % 4 == 0;
      final double angle;
      if (isSideBurst) {
        final isRight = index % 8 == 0;
        angle = isRight
            ? -math.pi * (0.04 + random.nextDouble() * 0.22)
            : -math.pi * (0.74 + random.nextDouble() * 0.22);
      } else {
        angle = -math.pi * (0.15 + random.nextDouble() * 0.70);
      }

      const shapes = _ConfettiShape.values;
      return _ConfettiParticle(
        angle: angle,
        speed: 115.0 + random.nextDouble() * 110.0,
        size: 5.5 + random.nextDouble() * 4.5,
        spinSpeed: (random.nextBool() ? 1 : -1) * (4.0 + random.nextDouble() * 5.0),
        initialSpin: random.nextDouble() * math.pi * 2.0,
        tiltPhase: random.nextDouble() * math.pi * 2.0,
        gravity: 130.0 + random.nextDouble() * 70.0,
        colorIndex: index % _confettiColorCount,
        shape: shapes[index % shapes.length],
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final confettiPalette = <Color>[
      colors.primary,
      colors.primaryAccent,
      colors.secondary,
      colors.notionYellow,
      colors.notionRed,
      colors.notionPurple,
      colors.notionBlue,
    ];
    final mascot = MascotIllustration(
      assetPath: widget.assetPath,
      fallbackIcon: widget.fallbackIcon,
      height: widget.height,
      width: widget.width,
      adaptiveTheme: widget.adaptiveTheme,
    );

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _CelebrationConfettiPainter(
                        progress: _controller.value,
                        particles: _particles,
                        palette: confettiPalette,
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, _hopAnimation.value),
                  child: Transform.rotate(
                    angle: _tiltAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: child,
                    ),
                  ),
                ),
              ],
            );
          },
          child: mascot,
        ),
      ),
    );
  }
}

class _CelebrationConfettiPainter extends CustomPainter {
  const _CelebrationConfettiPainter({
    required this.progress,
    required this.particles,
    required this.palette,
  });

  static final Path _unitSparklePath = _createUnitSparklePath();

  static Path _createUnitSparklePath() {
    const inner = 0.28;
    return Path()
      ..moveTo(0, -1.0)
      ..lineTo(inner, -inner)
      ..lineTo(1.0, 0)
      ..lineTo(inner, inner)
      ..lineTo(0, 1.0)
      ..lineTo(-inner, inner)
      ..lineTo(-1.0, 0)
      ..lineTo(-inner, -inner)
      ..close();
  }

  final double progress;
  final List<_ConfettiParticle> particles;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) {
      return;
    }

    final double opacity;
    if (progress > 0.65) {
      opacity = ((1.0 - progress) / 0.35).clamp(0.0, 1.0);
    } else if (progress < 0.06) {
      opacity = (progress / 0.06).clamp(0.0, 1.0);
    } else {
      opacity = 1.0;
    }
    if (opacity <= 0.0) {
      return;
    }

    final center = Offset(size.width / 2, size.height * 0.48);
    // Ease horizontal deceleration while applying downward gravity.
    final horizontalTravel = 1.0 - math.pow(1.0 - progress, 2.2);
    final verticalDrag = 1.0 - math.pow(1.0 - progress, 2.0);
    final paint = Paint()..style = PaintingStyle.fill;

    for (final particle in particles) {
      final vx = math.cos(particle.angle) * particle.speed;
      final vy = math.sin(particle.angle) * particle.speed;

      final dx = vx * horizontalTravel * 0.95;
      final dy =
          vy * verticalDrag * 0.85 + 0.5 * particle.gravity * progress * progress;

      final spin = particle.initialSpin + particle.spinSpeed * progress;
      final foreshortening =
          math.cos(particle.tiltPhase + particle.spinSpeed * progress * 0.8);

      final color = palette[particle.colorIndex % palette.length];
      paint.color = color.withValues(alpha: opacity * 0.9);

      canvas.save();
      canvas.translate(center.dx + dx, center.dy + dy);
      canvas.rotate(spin);

      switch (particle.shape) {
        case _ConfettiShape.rect:
          final w = math.max(1.2, particle.size * foreshortening.abs());
          final h = particle.size * 0.6;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: w, height: h),
              const Radius.circular(2.0),
            ),
            paint,
          );
        case _ConfettiShape.circle:
          canvas.drawCircle(Offset.zero, particle.size * 0.35, paint);
        case _ConfettiShape.sparkle:
          final r = particle.size * 0.62;
          canvas.scale(r);
          canvas.drawPath(_unitSparklePath, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.palette.first != palette.first;
  }
}
