import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/icons/rounded_bar_chart_icon.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../settings/settings_screen.dart';
import '../statistics/statistics_screen.dart';
import 'shopping_lists_overview_screen.dart';
import 'single_shopping_list_screen.dart';

class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  int _currentTabIndex = 0;

  void _onTabTapped(int index) {
    if (_currentTabIndex == index) {
      if (index == 0) {
        final activeShoppingList = ref.read(activeShoppingListProvider);
        if (activeShoppingList != null) {
          ref.read(activeShoppingListProvider.notifier).clear();
        }
      }
      return;
    }
    setState(() => _currentTabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final activeShoppingList = ref.watch(activeShoppingListProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Основной экран со всеми вкладками и постоянным таб-баром
        IgnorePointer(
          ignoring: activeShoppingList != null,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: NotionCrossFadeIndexedStack(
              index: _currentTabIndex,
              duration: const Duration(milliseconds: 140),
              children: const [
                ShoppingListsOverviewScreen(
                  key: ValueKey('overview_screen'),
                ),
                StatisticsScreen(),
                SettingsScreen(isTab: true),
              ],
            ),
            bottomNavigationBar: _buildBottomNavBar(context),
          ),
        ),

        // Экран выбранного списка поверх основного экрана со свайпом "назад"
        if (activeShoppingList != null)
          SingleShoppingListScreen(
            key: ValueKey('single_${activeShoppingList.id}'),
            shoppingList: activeShoppingList,
          ),
      ],
    );
  }

  Widget _buildBottomNavBar(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final safeBottom =
        bottomInset > 0 ? (bottomInset - 12.0).clamp(14.0, 24.0) : 10.0;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(
            color: AppColors.divider,
            width: 1,
          ),
        ),
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: 6,
              bottom: safeBottom,
            ),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  _buildNavBarItem(
                    index: 0,
                    label: context.l10n.tabList,
                    icon: Icons.checklist_rounded,
                    activeIcon: Icons.checklist_rounded,
                    badgeCount: 0,
                  ),
                  _buildNavBarItem(
                    index: 1,
                    label: context.l10n.tabStats,
                    customIconBuilder: (context, color, isSelected) =>
                        RoundedBarChartIcon(
                      color: color,
                      filled: isSelected,
                      size: 24,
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
    final isSelected = _currentTabIndex == index;
    final color = isSelected ? AppColors.textPrimary : AppColors.textTertiary;

    final iconWidget = customIconBuilder != null
        ? customIconBuilder(context, color, isSelected)
        : Icon(
            isSelected ? activeIcon : icon,
            size: 24,
            color: color,
          );

    return Expanded(
      child: SpringyButton(
        scaleDown: 0.96,
        onTap: () => _onTabTapped(index),
        child: ColoredBox(
          color: Colors.transparent,
          child: Center(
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
                      color: Colors.white,
                    ),
                  ),
                  backgroundColor: AppColors.error,
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: Center(child: iconWidget),
                  ),
                ),
                const SizedBox(height: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 150),
                      style: AppFonts.body(
                        fontSize: AppFontSizes.label,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: color,
                        letterSpacing: 0.1,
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
/// Сохраняет состояние и позицию скролла всех вкладок без лишних перерисовок.
class NotionCrossFadeIndexedStack extends StatefulWidget {
  const NotionCrossFadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 140),
  });

  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  State<NotionCrossFadeIndexedStack> createState() =>
      _NotionCrossFadeIndexedStackState();
}

class _NotionCrossFadeIndexedStackState
    extends State<NotionCrossFadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  late int _currentIndex;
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
  }

  @override
  void didUpdateWidget(NotionCrossFadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _previousIndex = oldWidget.index;
      _currentIndex = widget.index;
      _controller.forward(from: 0.0).then((_) {
        if (mounted) {
          setState(() {
            _previousIndex = null;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final progress = _animation.value;
        final isTransitioning =
            _previousIndex != null && _controller.isAnimating;

        return Stack(
          fit: StackFit.expand,
          children: List.generate(widget.children.length, (i) {
            final isCurrent = i == _currentIndex;
            final isPrevious = i == _previousIndex;

            if (!isCurrent && !isPrevious) {
              return Offstage(
                offstage: true,
                child: TickerMode(
                  enabled: false,
                  child: widget.children[i],
                ),
              );
            }

            if (!isTransitioning) {
              return widget.children[i];
            }

            final double opacity = isCurrent ? progress : (1.0 - progress);

            return IgnorePointer(
              ignoring: !isCurrent,
              child: Offstage(
                offstage: opacity <= 0.0,
                child: TickerMode(
                  enabled: isCurrent,
                  child: Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: widget.children[i],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
