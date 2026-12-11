import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/icons/rounded_bar_chart_icon.dart';
import '../../components/icons/rounded_list_icon.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_screen.dart';
import '../statistics/statistics_screen.dart';
import 'shopping_lists_overview_screen.dart';

class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  static const double _defaultNavBarPillHeight = 64.0;
  final GlobalKey _navBarPillKey = GlobalKey();
  int _currentTabIndex = 0;

  double _resolveBottomNavClearance(BuildContext overlayContext) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(overlayContext).bottom;
    final viewPaddingBottom = MediaQuery.viewPaddingOf(overlayContext).bottom;
    final safeBottom = viewPaddingBottom > 0 ? viewPaddingBottom + 6.0 : 14.0;
    final renderObject = _navBarPillKey.currentContext?.findRenderObject();
    final pillHeight = renderObject is RenderBox &&
            renderObject.hasSize &&
            renderObject.attached
        ? renderObject.size.height
        : _defaultNavBarPillHeight;
    return math.max(viewInsetsBottom, safeBottom + pillHeight);
  }

  void _onTabTapped(int index) {
    if (_currentTabIndex == index) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _currentTabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      extendBody: true,
      body: AppToastBottomAnchor(
        bottomClearanceResolver: _resolveBottomNavClearance,
        child: NotionCrossFadeIndexedStack(
          index: _currentTabIndex,
          duration: const Duration(milliseconds: 140),
          lazy: true,
          children: const [
            ShoppingListsOverviewScreen(
              key: ValueKey('overview_screen'),
            ),
            StatisticsScreen(
              key: ValueKey('statistics_screen'),
            ),
            SettingsScreen(
              key: ValueKey('settings_screen'),
              isTab: true,
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget _buildBottomNavBar(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final safeBottom = bottomInset > 0 ? bottomInset + 6.0 : 14.0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.background.withValues(alpha: 0.0),
            colors.background.withValues(alpha: 0.85),
            colors.background,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, safeBottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 380,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadius.largeBorder,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: colors.isDark ? 0.36 : 0.06,
                  ),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: colors.isDark ? 0.22 : 0.03,
                  ),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Container(
              key: _navBarPillKey,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.96),
                borderRadius: AppRadius.largeBorder,
                border: Border.all(
                  color: colors.outlineVariant,
                  width: 1,
                ),
              ),
              child: SizedBox(
                height: 54,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const tabCount = 3;
                    final tabWidth = constraints.maxWidth / tabCount;

                    return Stack(
                      children: [
                        AnimatedPositionedDirectional(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          start: _currentTabIndex * tabWidth,
                          top: 0,
                          bottom: 0,
                          width: tabWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.notionWarmGreyBg
                                  .withValues(alpha: 0.92),
                              borderRadius: AppRadius.buttonBorder,
                              border: Border.all(
                                color: colors.outlineVariant
                                    .withValues(alpha: 0.5),
                                width: 0.5,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            _buildNavBarItem(
                              index: 0,
                              label: context.l10n.tabList,
                              customIconBuilder:
                                  (context, color, isSelected) =>
                                      RoundedListIcon(
                                color: color,
                                filled: isSelected,
                                size: 21,
                              ),
                              badgeCount: 0,
                            ),
                            _buildNavBarItem(
                              index: 1,
                              label: context.l10n.tabStats,
                              customIconBuilder: (context, color, isSelected) =>
                                  RoundedBarChartIcon(
                                color: color,
                                filled: isSelected,
                                size: 21,
                              ),
                            ),
                            _buildNavBarItem(
                              index: 2,
                              label: context.l10n.tabProfile,
                              icon: Icons.person_outline_rounded,
                              activeIcon: Icons.person_rounded,
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavBarItem({
    required int index,
    required String label,
    IconData? icon,
    IconData? activeIcon,
    Widget Function(BuildContext context, Color color, bool isSelected)?
        customIconBuilder,
    int badgeCount = 0,
  }) {
    final colors = AppThemeColors.of(context);
    final isSelected = _currentTabIndex == index;
    final color = isSelected ? colors.textPrimary : colors.textTertiary;

    final iconWidget = customIconBuilder != null
        ? customIconBuilder(context, color, isSelected)
        : Icon(
            isSelected ? activeIcon : icon,
            size: 21,
            color: color,
          );

    return Expanded(
      child: Semantics(
        selected: isSelected,
        child: SpringyButton(
          semanticLabel: badgeCount > 0 ? '$label, $badgeCount' : label,
          scaleDown: 0.96,
          onTap: () => _onTabTapped(index),
          child: ColoredBox(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Badge(
                        isLabelVisible: badgeCount > 0,
                        label: Text(
                          '$badgeCount',
                          style: AppTextStyles.authFooter.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onError,
                          ),
                        ),
                        backgroundColor: colors.error,
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: Center(child: iconWidget),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 160),
                            style: AppFonts.body(
                              fontSize: 11.0,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: color,
                              letterSpacing: 0.05,
                              height: 1.15,
                            ),
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
      ),
    );
  }
}

class FunnelIcon extends StatelessWidget {
  const FunnelIcon({
    super.key,
    required this.color,
    this.size = 20,
    this.strokeWidth = 1.6,
  });

  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FunnelIconPainter(
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class _FunnelIconPainter extends CustomPainter {
  const _FunnelIconPainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.12, h * 0.20)
      ..lineTo(w * 0.88, h * 0.20)
      ..lineTo(w * 0.58, h * 0.52)
      ..lineTo(w * 0.58, h * 0.78)
      ..lineTo(w * 0.42, h * 0.88)
      ..lineTo(w * 0.42, h * 0.52)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FunnelIconPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// Высокоотзывчивый стек вкладок в стиле Notion с мягким микро-fade (dissolve).
/// Сохраняет состояние и позицию скролла посещённых вкладок без лишних перерисовок.
/// При `lazy: true` неинициализированные вкладки не монтируются до первого открытия.
class NotionCrossFadeIndexedStack extends StatefulWidget {
  const NotionCrossFadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 140),
    this.lazy = false,
  });

  final int index;
  final List<Widget> children;
  final Duration duration;
  final bool lazy;

  @override
  State<NotionCrossFadeIndexedStack> createState() =>
      _NotionCrossFadeIndexedStackState();
}

class _NotionCrossFadeIndexedStackState
    extends State<NotionCrossFadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  late final Animation<double> _reverseAnimation;
  late int _currentIndex;
  late final Set<int> _activatedIndices = <int>{widget.index};
  int? _previousIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutQuad,
    );
    _reverseAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(_animation);
    _controller.addStatusListener(_handleAnimationStatus);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        mounted &&
        _previousIndex != null) {
      setState(() {
        _previousIndex = null;
      });
    }
  }

  @override
  void didUpdateWidget(NotionCrossFadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _activatedIndices.add(widget.index);
      _previousIndex = oldWidget.index;
      _currentIndex = widget.index;
      unawaited(_controller.forward(from: 0.0));
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: List.generate(widget.children.length, (i) {
        if (widget.lazy && !_activatedIndices.contains(i)) {
          return SizedBox.shrink(key: ValueKey<String>('lazy_tab_$i'));
        }

        final isCurrent = i == _currentIndex;
        final isPrevious = i == _previousIndex;
        final Animation<double> tabOpacity = isCurrent
            ? (_previousIndex != null ? _animation : kAlwaysCompleteAnimation)
            : (isPrevious ? _reverseAnimation : kAlwaysDismissedAnimation);
        final isOffstage = !isCurrent && !isPrevious;

        return KeyedSubtree(
          key: ValueKey<int>(i),
          child: IgnorePointer(
            ignoring: !isCurrent,
            child: Offstage(
              offstage: isOffstage,
              child: TickerMode(
                enabled: isCurrent,
                child: RepaintBoundary(
                  child: FadeTransition(
                    opacity: tabOpacity,
                    child: widget.children[i],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
