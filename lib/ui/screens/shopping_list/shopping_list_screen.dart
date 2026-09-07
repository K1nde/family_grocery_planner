import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/icons/rounded_bar_chart_icon.dart';
import '../../theme/app_colors.dart';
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
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentTabIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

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
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildShoppingListTab(),
          const StatisticsScreen(),
          const SettingsScreen(isTab: true),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget _buildShoppingListTab() {
    final activeShoppingList = ref.watch(activeShoppingListProvider);
    if (activeShoppingList != null) {
      return SingleShoppingListScreen(shoppingList: activeShoppingList);
    }
    return const ShoppingListsOverviewScreen();
  }

  Widget _buildBottomNavBar(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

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
      child: Padding(
        padding: EdgeInsets.only(
          top: 6,
          bottom: bottomInset > 0 ? math.max(6.0, bottomInset - 16.0) : 6.0,
        ),
        child: Row(
          children: [
            _buildNavBarItem(
              index: 0,
              label: context.l10n.tabList,
              icon: Icons.shopping_cart_outlined,
              activeIcon: Icons.shopping_cart_rounded,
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
    final color = isSelected ? AppColors.primaryShadow : AppColors.textTertiary;

    final iconWidget = customIconBuilder != null
        ? customIconBuilder(context, color, isSelected)
        : Icon(
            isSelected ? activeIcon : icon,
            size: 24,
            color: color,
          );

    return Expanded(
      child: SpringyButton(
        scaleDown: 0.90,
        onTap: () => _onTabTapped(index),
        child: Container(
          color: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                child: AnimatedScale(
                  scale: isSelected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: iconWidget,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: (isSelected
                        ? AppTextStyles.authTabActive
                        : AppTextStyles.authTabInactive)
                    .copyWith(
                  color: color,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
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
