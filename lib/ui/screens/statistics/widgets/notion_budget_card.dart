import 'package:flutter/material.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../providers/statistics_providers.dart';

/// Вычисляет прогноз трат к концу текущего месяца для выбранного периода.
/// Для завершённого прошлого месяца и периода «За всё время» прогноз не применим (`null`).
double? computeProjectedMonthlySpend({
  required double totalSpent,
  required StatsPeriod period,
  DateTime? now,
}) {
  final effectiveNow = now ?? DateTime.now();
  final daysInMonth =
      DateTime(effectiveNow.year, effectiveNow.month + 1, 0).day;
  switch (period) {
    case StatsPeriod.thisMonth:
      final currentDay = effectiveNow.day.clamp(1, daysInMonth);
      return (totalSpent / currentDay) * daysInMonth;
    case StatsPeriod.last7Days:
      return (totalSpent / 7.0) * daysInMonth;
    case StatsPeriod.lastMonth:
    case StatsPeriod.allTime:
      return null;
  }
}

/// Карточка семейного бюджета и прогноза темпа трат в стиле Notion.
class NotionBudgetCard extends StatelessWidget {
  const NotionBudgetCard({
    super.key,
    required this.monthlyBudget,
    required this.totalSpent,
    required this.onEditBudget,
    this.period = StatsPeriod.thisMonth,
    this.now,
  });

  final double? monthlyBudget;
  final double totalSpent;
  final VoidCallback onEditBudget;
  final StatsPeriod period;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final currency = AppCurrencyScope.of(context);
    final budget = monthlyBudget;

    if (budget == null || budget <= 0) {
      return Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mediumBorder,
          border: Border.all(
            color: colors.outlineVariant,
            width: 1.0,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.notionGreenBg,
                borderRadius: AppRadius.smallBorder,
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 16,
                color: colors.notionGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.statsBudgetTitle,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.statsBudgetNoBudgetPrompt,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 11.5,
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: context.l10n.statsBudgetSetAction,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
                child: Center(
                  child: InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
                  borderRadius: AppRadius.xsBorder,
                  onTap: onEditBudget,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.background,
                      borderRadius: AppRadius.xsBorder,
                      border: Border.all(
                        color: colors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 13,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.l10n.statsBudgetSetAction,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isOver = totalSpent > budget;
    final progress = (totalSpent / budget).clamp(0.0, 1.0);
    final percentage = (totalSpent / budget * 100).toInt();

    final Color barColor = isOver
        ? colors.notionRed
        : (progress >= 0.8 ? colors.notionYellow : colors.notionGreen);
    final Color barBgColor = isOver
        ? colors.notionRedBg
        : (progress >= 0.8 ? colors.notionYellowBg : colors.notionGreenBg);

    // Расчет Pacing (темп трат к концу месяца с учётом выбранного периода)
    final projected = computeProjectedMonthlySpend(
      totalSpent: totalSpent,
      period: period,
      now: now,
    );
    final isPacingOver = projected != null && projected > budget;

    return Semantics(
      container: true,
      label: '${context.l10n.statsBudgetTitle}: $percentage%',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mediumBorder,
          border: Border.all(
            color: colors.outlineVariant,
            width: 1.0,
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Шапка карточки бюджета (чистая типографика Notion + нейтральная кнопка Изменить)
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.statsBudgetTitle.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: colors.textTertiary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: context.l10n.statsBudgetEditAction,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 36,
                    ),
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      borderRadius: AppRadius.xsBorder,
                      onTap: onEditBudget,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 12,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              context.l10n.statsBudgetEditAction,
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Потрачено и процент
            Row(
              children: [
                Expanded(
                  child: Text(
                    isOver
                        ? context.l10n.statsBudgetSpentExceeded(
                            formatCurrencySmart(totalSpent, currency: currency),
                            formatCurrencySmart(budget, currency: currency),
                          )
                        : context.l10n.statsBudgetSpentOf(
                            formatCurrencySmart(totalSpent, currency: currency),
                            formatCurrencySmart(budget, currency: currency),
                          ),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                  decoration: BoxDecoration(
                    color: barBgColor,
                    borderRadius: AppRadius.xsBorder,
                  ),
                  child: Text(
                    '$percentage%',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: barColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Notion Progress Bar
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: colors.notionWarmGreyBg,
                borderRadius: AppRadius.checkboxBorder,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        width: constraints.maxWidth * progress,
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: AppRadius.checkboxBorder,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Строка статуса бюджета (Остаток или Превышение)
            Row(
              children: [
                Icon(
                  isOver
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 14,
                  color: barColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isOver
                        ? context.l10n.statsBudgetOver(
                            formatCurrencySmart(
                              totalSpent - budget,
                              currency: currency,
                            ),
                          )
                        : context.l10n.statsBudgetRemaining(
                            formatCurrencySmart(
                              budget - totalSpent,
                              currency: currency,
                            ),
                          ),
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isOver ? barColor : colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (projected != null) ...[
              const SizedBox(height: 8),

              // Notion Callout Banner (Прогноз темпа трат к концу месяца)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isPacingOver
                      ? colors.notionRedBg
                      : colors.notionGreenBg,
                  borderRadius: AppRadius.smallBorder,
                ),
                child: Row(
                  children: [
                    Icon(
                      isPacingOver
                          ? Icons.warning_amber_rounded
                          : Icons.insights_rounded,
                      size: 14,
                      color: isPacingOver
                          ? colors.notionRed
                          : colors.notionGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isPacingOver
                            ? context.l10n.statsBudgetPacingWarning(
                                formatCurrencySmart(projected, currency: currency),
                              )
                            : context.l10n.statsBudgetPacingOnTrack(
                                formatCurrencySmart(projected, currency: currency),
                              ),
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: isPacingOver
                              ? colors.notionRed
                              : colors.notionGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
