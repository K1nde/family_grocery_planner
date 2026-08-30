import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../components/app_top_bar.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/app_card.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Гармоничное и адаптивное форматирование денежных сумм
String formatCurrencySmart(double value, {bool compact = false}) {
  if (value.isNaN || value.isInfinite) return '\$0';
  if (value >= 1000000) {
    final millions = value / 1000000;
    return '\$${millions.toStringAsFixed(millions >= 10 ? 1 : 2)}M';
  }
  if (value >= 100000 || compact) {
    if (value >= 1000) {
      final thousands = value / 1000;
      return '\$${thousands.toStringAsFixed(thousands >= 100 ? 0 : 1)}k';
    }
  }
  if (value >= 10000) {
    final formatter = NumberFormat('#,##0', 'en_US');
    return '\$${formatter.format(value.round())}';
  }
  if (value >= 1000) {
    if (value % 1 == 0) {
      final formatter = NumberFormat('#,##0', 'en_US');
      return '\$${formatter.format(value.round())}';
    } else {
      final formatter = NumberFormat('#,##0.00', 'en_US');
      return '\$${formatter.format(value)}';
    }
  }
  if (value % 1 == 0) {
    return '\$${value.toInt()}';
  }
  return '\$${value.toStringAsFixed(2)}';
}

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listId = ref.watch(currentListIdProvider);

    if (listId == null) {
      return Scaffold(
        appBar: AppTopBar(title: context.l10n.tabStats, showBackButton: false),
        body: const LoadingState(),
      );
    }

    final itemsAsync = ref.watch(itemsStreamProvider(listId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: itemsAsync.when(
        loading: () => const LoadingState(),
        error: (error, stack) => ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.statsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () => ref.invalidate(itemsStreamProvider(listId)),
        ),
        data: (items) {
          final now = DateTime.now();
          final purchasedItems = items.where((i) => i.isDone).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          // Текущий месяц
          final currentMonthPurchases = purchasedItems.where((i) {
            return i.updatedAt.year == now.year && i.updatedAt.month == now.month;
          }).toList();

          final currentMonthSpent = currentMonthPurchases.fold<double>(
            0.0,
            (sum, item) => sum + item.estimatedTotal,
          );

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverAppBar(
                title: Text(
                  context.l10n.tabStats,
                  style: AppTextStyles.headlineSmall,
                ),
                centerTitle: true,
                backgroundColor: AppColors.background,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                floating: true,
                snap: true,
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1.0),
                  child: Divider(
                    height: 1.0,
                    thickness: 1.0,
                    color: AppColors.divider,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // 1. БЛОК: Траты в этом месяце
                    _MonthExpensesCard(
                      totalSpent: currentMonthSpent,
                      purchasedCount: currentMonthPurchases.length,
                      now: now,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 2. БЛОК: Динамика расходов
                    _ExpenseDynamicsCard(
                      purchasedItems: purchasedItems,
                      now: now,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 3. БЛОК: Категории покупок
                    _PurchaseCategoriesCard(
                      currentMonthPurchases: currentMonthPurchases.isNotEmpty
                          ? currentMonthPurchases
                          : purchasedItems,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // 4. БЛОК: История покупок
                    _PurchaseHistoryCard(
                      purchasedItems: purchasedItems,
                    ),

                    const SizedBox(height: AppSpacing.xl),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. БЛОК: ТРАТЫ В ЭТОМ МЕСЯЦЕ
// ─────────────────────────────────────────────────────────────────────────────

class _MonthExpensesCard extends StatelessWidget {
  const _MonthExpensesCard({
    required this.totalSpent,
    required this.purchasedCount,
    required this.now,
  });

  final double totalSpent;
  final int purchasedCount;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final monthName = DateFormat('LLLL yyyy', locale).format(now);
    final capitalizedMonth = monthName.isNotEmpty
        ? '${monthName[0].toUpperCase()}${monthName.substring(1)}'
        : monthName;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.monthExpenses,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.segmentBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  capitalizedMonth,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatCurrencySmart(totalSpent),
                    style: AppTextStyles.headlineMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.primaryShadow.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: AppColors.primaryShadow,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.itemsPurchasedCount(purchasedCount),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: AppColors.primaryShadow,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. БЛОК: ДИНАМИКА РАСХОДОВ (ШКАЛА СЛЕВА + ЛИНЕЙНЫЙ ГРАФИК 6 МЕСЯЦЕВ)
// ─────────────────────────────────────────────────────────────────────────────

class _ExpenseDynamicsCard extends StatefulWidget {
  const _ExpenseDynamicsCard({
    required this.purchasedItems,
    required this.now,
  });

  final List<ShoppingItem> purchasedItems;
  final DateTime now;

  @override
  State<_ExpenseDynamicsCard> createState() => _ExpenseDynamicsCardState();
}

class _ExpenseDynamicsCardState extends State<_ExpenseDynamicsCard> {
  int _selectedIndex = 5;
  static const double _yAxisWidth = 42.0;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;

    final List<_MonthPoint> points = [];
    for (int i = 5; i >= 0; i--) {
      final monthDate = DateTime(widget.now.year, widget.now.month - i, 1);
      final monthItems = widget.purchasedItems.where((item) {
        return item.updatedAt.year == monthDate.year &&
            item.updatedAt.month == monthDate.month;
      }).toList();

      final spent = monthItems.fold<double>(
        0.0,
        (sum, item) => sum + item.estimatedTotal,
      );

      final shortLabel = DateFormat('MMM', locale).format(monthDate);
      final capitalizedShort = shortLabel.isNotEmpty
          ? '${shortLabel[0].toUpperCase()}${shortLabel.substring(1)}'
          : shortLabel;

      points.add(
        _MonthPoint(
          date: monthDate,
          label: capitalizedShort,
          spent: spent,
        ),
      );
    }

    final maxSpent = points.fold<double>(
      0.0,
      (max, m) => m.spent > max ? m.spent : max,
    );
    final effectiveMax = maxSpent > 0 ? (maxSpent * 1.25).ceilToDouble() : 100.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.expenseDynamics,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                context.l10n.last6Months,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 145,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final chartAreaWidth = constraints.maxWidth - _yAxisWidth;
                    final localX = details.localPosition.dx - _yAxisWidth;
                    if (localX < 0) return;

                    final colWidth = chartAreaWidth / points.length;
                    final index =
                        (localX / colWidth).floor().clamp(0, points.length - 1);
                    setState(() {
                      _selectedIndex = index;
                    });
                  },
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                    painter: _SmoothLineChartPainter(
                      points: points,
                      selectedIndex: _selectedIndex,
                      effectiveMax: effectiveMax,
                      yAxisWidth: _yAxisWidth,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: _yAxisWidth),
            child: Row(
              children: points.asMap().entries.map((entry) {
                final idx = entry.key;
                final p = entry.value;
                final isSelected = idx == _selectedIndex;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedIndex = idx),
                    child: Center(
                      child: Text(
                        p.label,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                          color: isSelected
                              ? AppColors.primaryShadow
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthPoint {
  const _MonthPoint({
    required this.date,
    required this.label,
    required this.spent,
  });

  final DateTime date;
  final String label;
  final double spent;
}

class _SmoothLineChartPainter extends CustomPainter {
  const _SmoothLineChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.effectiveMax,
    required this.yAxisWidth,
  });

  final List<_MonthPoint> points;
  final int selectedIndex;
  final double effectiveMax;
  final double yAxisWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final double paddingBottom = 10;
    final double paddingTop = 26;
    final double chartHeight = size.height - paddingTop - paddingBottom;
    final double chartWidth = size.width - yAxisWidth;
    final double colWidth = chartWidth / points.length;

    final gridPaint = Paint()
      ..color = AppColors.divider.withValues(alpha: 0.65)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final yValues = [effectiveMax, effectiveMax / 2, 0.0];

    for (int i = 0; i <= 2; i++) {
      final y = paddingTop + (chartHeight / 2) * i;
      canvas.drawLine(Offset(yAxisWidth, y), Offset(size.width, y), gridPaint);

      final val = yValues[i];
      final valStr = formatCurrencySmart(val, compact: true);
      final textSpan = TextSpan(
        text: valStr,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textTertiary,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: ui.TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(yAxisWidth - textPainter.width - 6, y - textPainter.height / 2),
      );
    }

    final List<Offset> offsets = [];
    for (int i = 0; i < points.length; i++) {
      final x = yAxisWidth + (i + 0.5) * colWidth;
      final ratio = (points[i].spent / effectiveMax).clamp(0.0, 1.0);
      final y = paddingTop + chartHeight - (ratio * chartHeight);
      offsets.add(Offset(x, y));
    }

    final colGuidePaint = Paint()
      ..color = AppColors.divider.withValues(alpha: 0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < offsets.length; i++) {
      final x = offsets[i].dx;
      canvas.drawLine(Offset(x, paddingTop), Offset(x, paddingTop + chartHeight), colGuidePaint);
    }

    final path = Path()..moveTo(offsets[0].dx, offsets[0].dy);
    final fillPath = Path()..moveTo(offsets[0].dx, offsets[0].dy);

    for (int i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final controlX = (p0.dx + p1.dx) / 2;

      path.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
      fillPath.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
    }

    fillPath.lineTo(offsets.last.dx, paddingTop + chartHeight);
    fillPath.lineTo(offsets.first.dx, paddingTop + chartHeight);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primaryAccent.withValues(alpha: 0.30),
          AppColors.primaryAccent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(yAxisWidth, paddingTop, chartWidth, chartHeight));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.primaryShadow
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    for (int i = 0; i < offsets.length; i++) {
      final offset = offsets[i];
      final isSelected = i == selectedIndex;

      final dotPaint = Paint()
        ..color = isSelected ? AppColors.primaryShadow : Colors.white
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = AppColors.primaryShadow
        ..strokeWidth = isSelected ? 2.5 : 1.8
        ..style = PaintingStyle.stroke;

      canvas.drawCircle(offset, isSelected ? 5.5 : 3.5, dotPaint);
      canvas.drawCircle(offset, isSelected ? 5.5 : 3.5, borderPaint);

      if (isSelected) {
        final guidePaint = Paint()
          ..color = AppColors.primaryShadow.withValues(alpha: 0.45)
          ..strokeWidth = 1.2;
        canvas.drawLine(
          Offset(offset.dx, offset.dy + 7),
          Offset(offset.dx, paddingTop + chartHeight),
          guidePaint,
        );

        final spentStr = formatCurrencySmart(points[i].spent);
        final textSpan = TextSpan(
          text: spentStr,
          style: AppTextStyles.labelSmall.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        );
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: ui.TextDirection.ltr,
        )..layout();

        final bubbleWidth = textPainter.width + 12;
        final bubbleHeight = textPainter.height + 6;
        final bubbleX = (offset.dx - bubbleWidth / 2).clamp(0.0, size.width - bubbleWidth);
        final bubbleY = (offset.dy - bubbleHeight - 6).clamp(0.0, size.height - bubbleHeight);

        final bubbleRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(bubbleX, bubbleY, bubbleWidth, bubbleHeight),
          const Radius.circular(6),
        );

        final bubblePaint = Paint()..color = AppColors.primaryShadow;
        canvas.drawRRect(bubbleRect, bubblePaint);

        textPainter.paint(
          canvas,
          Offset(bubbleX + 6, bubbleY + 3),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothLineChartPainter oldDelegate) =>
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.points != points ||
      oldDelegate.effectiveMax != effectiveMax;
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. БЛОК: КАТЕГОРИИ ПОКУПОК
// ─────────────────────────────────────────────────────────────────────────────

class _PurchaseCategoriesCard extends StatelessWidget {
  const _PurchaseCategoriesCard({
    required this.currentMonthPurchases,
  });

  final List<ShoppingItem> currentMonthPurchases;

  _CategoryInfo _categorizeItem(ShoppingItem item, BuildContext context) {
    final nameLower = item.name.toLowerCase();

    if (nameLower.contains('сок') ||
        nameLower.contains('вод') ||
        nameLower.contains('чай') ||
        nameLower.contains('кофе') ||
        nameLower.contains('молок') ||
        nameLower.contains('drink') ||
        nameLower.contains('water') ||
        nameLower.contains('tea') ||
        nameLower.contains('coffee') ||
        nameLower.contains('juice') ||
        nameLower.contains('milk')) {
      return _CategoryInfo(
        name: context.l10n.categoryBeverages,
        color: const Color(0xFF3E6F9E),
      );
    }

    if (nameLower.contains('мыл') ||
        nameLower.contains('порош') ||
        nameLower.contains('салфет') ||
        nameLower.contains('чист') ||
        nameLower.contains('soap') ||
        nameLower.contains('clean') ||
        nameLower.contains('paper') ||
        nameLower.contains('wash')) {
      return _CategoryInfo(
        name: context.l10n.categoryHousehold,
        color: const Color(0xFFF59E0B),
      );
    }

    if (item.storeKey == 'walmart' || item.storeKey == 'kroger') {
      return _CategoryInfo(
        name: context.l10n.categoryGroceries,
        color: AppColors.primaryAccent,
      );
    }

    return _CategoryInfo(
      name: context.l10n.categoryOther,
      color: const Color(0xFF8B5CF6),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, _CategoryData> categoryMap = {};

    for (final item in currentMonthPurchases) {
      final info = _categorizeItem(item, context);
      final current = categoryMap[info.name] ??
          _CategoryData(
            name: info.name,
            color: info.color,
            total: 0.0,
            count: 0,
          );

      categoryMap[info.name] = current.copyWith(
        total: current.total + item.estimatedTotal,
        count: current.count + 1,
      );
    }

    final categories = categoryMap.values.toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    final totalSpent = categories.fold<double>(
      0.0,
      (sum, c) => sum + c.total,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.purchaseCategories,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                context.l10n.categoriesSubtitle,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  context.l10n.noPurchasesThisMonth,
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 95,
                  height: 95,
                  child: CustomPaint(
                    painter: _CleanDonutChartPainter(
                      categories: categories,
                      total: totalSpent,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: categories.map((cat) {
                      final percentage = totalSpent > 0
                          ? ((cat.total / totalSpent) * 100).toStringAsFixed(0)
                          : '0';

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3.5),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: cat.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.name,
                                style: AppTextStyles.bodySecondary.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$percentage%',
                              style: AppTextStyles.bodyPrimary.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryInfo {
  const _CategoryInfo({
    required this.name,
    required this.color,
  });

  final String name;
  final Color color;
}

class _CategoryData {
  const _CategoryData({
    required this.name,
    required this.color,
    required this.total,
    required this.count,
  });

  final String name;
  final Color color;
  final double total;
  final int count;

  _CategoryData copyWith({
    String? name,
    Color? color,
    double? total,
    int? count,
  }) {
    return _CategoryData(
      name: name ?? this.name,
      color: color ?? this.color,
      total: total ?? this.total,
      count: count ?? this.count,
    );
  }
}

class _CleanDonutChartPainter extends CustomPainter {
  const _CleanDonutChartPainter({
    required this.categories,
    required this.total,
  });

  final List<_CategoryData> categories;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 18.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    if (total == 0 || categories.isEmpty) {
      paint.color = AppColors.segmentBackground;
      canvas.drawCircle(center, radius - strokeWidth / 2, paint);
      return;
    }

    double startAngle = -math.pi / 2;

    for (final cat in categories) {
      final sweepAngle = (cat.total / total) * 2 * math.pi;
      paint.color = cat.color;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle - 0.05,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _CleanDonutChartPainter oldDelegate) => true;
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. БЛОК: ИСТОРИЯ ПОКУПОК
// ─────────────────────────────────────────────────────────────────────────────

class _PurchaseHistoryCard extends StatelessWidget {
  const _PurchaseHistoryCard({
    required this.purchasedItems,
  });

  final List<ShoppingItem> purchasedItems;

  Map<DateTime, List<ShoppingItem>> _groupByDay(List<ShoppingItem> items) {
    final Map<DateTime, List<ShoppingItem>> grouped = {};
    for (final item in items) {
      final d = item.updatedAt;
      final dayKey = DateTime(d.year, d.month, d.day);
      grouped.putIfAbsent(dayKey, () => []).add(item);
    }
    return grouped;
  }

  String _formatDayTitle(DateTime date, BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final locale = Localizations.localeOf(context).languageCode;

    if (date == today) {
      return context.l10n.today;
    } else if (date == yesterday) {
      return context.l10n.yesterday;
    } else {
      return DateFormat('d MMMM yyyy', locale).format(date);
    }
  }

  void _showAllEntriesModal(BuildContext context) {
    final grouped = _groupByDay(purchasedItems);
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n.fullHistoryTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: days.length,
                  separatorBuilder: (context, index) => const Divider(
                    height: 12,
                    color: AppColors.divider,
                  ),
                  itemBuilder: (context, dayIndex) {
                    final day = days[dayIndex];
                    final dayItems = grouped[day]!;
                    final dayTotal = dayItems.fold<double>(
                      0.0,
                      (sum, item) => sum + item.estimatedTotal,
                    );

                    return _InteractiveDayRow(
                      dayTitle: _formatDayTitle(day, context),
                      dayTotal: dayTotal,
                      items: dayItems,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupByDay(purchasedItems);
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final visibleDays = days.take(4).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.l10n.purchaseHistory,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (purchasedItems.isNotEmpty)
                SpringyButton(
                  onTap: () => _showAllEntriesModal(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.15),
                      borderRadius: AppRadius.mediumBorder,
                      border: Border.all(
                        color: AppColors.primaryShadow.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.l10n.allEntries,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryShadow,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: AppColors.primaryShadow,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (purchasedItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 38,
                      color: AppColors.textTertiary.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.noPurchaseHistory,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.noPurchaseHistoryPrompt,
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: visibleDays.length,
              separatorBuilder: (context, index) => const Divider(
                height: 12,
                color: AppColors.divider,
              ),
              itemBuilder: (context, index) {
                final day = visibleDays[index];
                final dayItems = grouped[day]!;
                final dayTotal = dayItems.fold<double>(
                  0.0,
                  (sum, item) => sum + item.estimatedTotal,
                );

                return _InteractiveDayRow(
                  dayTitle: _formatDayTitle(day, context),
                  dayTotal: dayTotal,
                  items: dayItems,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _InteractiveDayRow extends StatefulWidget {
  const _InteractiveDayRow({
    required this.dayTitle,
    required this.dayTotal,
    required this.items,
  });

  final String dayTitle;
  final double dayTotal;
  final List<ShoppingItem> items;

  @override
  State<_InteractiveDayRow> createState() => _InteractiveDayRowState();
}

class _InteractiveDayRowState extends State<_InteractiveDayRow> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.primaryShadow,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: widget.dayTitle,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: ' (${context.l10n.itemsCountShort(widget.items.length)})',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatCurrencySmart(widget.dayTotal),
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: _isExpanded ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            if (_isExpanded) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.segmentBackground.withValues(alpha: 0.6),
                  borderRadius: AppRadius.mediumBorder,
                ),
                child: Column(
                  children: widget.items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryShadow,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.name,
                              style: AppTextStyles.bodySecondary.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (item.quantity > 1)
                            Text(
                              '${item.quantity} шт.  ',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textTertiary,
                                fontSize: 11,
                              ),
                            ),
                          const SizedBox(width: 4),
                          Text(
                            formatCurrencySmart(item.estimatedTotal),
                            style: AppTextStyles.labelSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
