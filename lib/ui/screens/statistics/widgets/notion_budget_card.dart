import 'package:flutter/material.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Карточка семейного бюджета и прогноза темпа трат в стиле Notion.
class NotionBudgetCard extends StatelessWidget {
  const NotionBudgetCard({
    super.key,
    required this.monthlyBudget,
    required this.totalSpent,
    required this.onEditBudget,
  });

  final double? monthlyBudget;
  final double totalSpent;
  final VoidCallback onEditBudget;

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrencyScope.of(context);
    final budget = monthlyBudget;

    if (budget == null || budget <= 0) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.outlineVariant,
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
                color: AppColors.notionGreenBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 16,
                color: AppColors.notionGreen,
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
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.statsBudgetNoBudgetPrompt,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textTertiary,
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
                  highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                  onTap: onEditBudget,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.add_rounded,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.l10n.statsBudgetSetAction,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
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
        ? AppColors.notionRed
        : (progress >= 0.8 ? AppColors.notionYellow : AppColors.notionGreen);
    final Color barBgColor = isOver
        ? AppColors.notionRedBg
        : (progress >= 0.8 ? AppColors.notionYellowBg : AppColors.notionGreenBg);

    // Расчет Pacing (темп трат к концу месяца)
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final currentDay = now.day.clamp(1, daysInMonth);
    final dailyRate = totalSpent / currentDay;
    final projected = dailyRate * daysInMonth;
    final isPacingOver = projected > budget;

    return Semantics(
      container: true,
      label: '${context.l10n.statsBudgetTitle}: $percentage%',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.outlineVariant,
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
                Text(
                  context.l10n.statsBudgetTitle.toUpperCase(),
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textTertiary,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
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
                      borderRadius: BorderRadius.circular(6),
                      onTap: onEditBudget,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.edit_outlined,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              context.l10n.statsBudgetEditAction,
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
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
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                  decoration: BoxDecoration(
                    color: barBgColor,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '$percentage%',
                    style: TextStyle(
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
                color: AppColors.notionWarmGreyBg,
                borderRadius: BorderRadius.circular(3),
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
                          borderRadius: BorderRadius.circular(3),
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
                Text(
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
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOver ? barColor : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Notion Callout Banner (Прогноз темпа трат к концу месяца)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isPacingOver
                    ? AppColors.notionRedBg
                    : AppColors.notionGreenBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isPacingOver
                        ? Icons.warning_amber_rounded
                        : Icons.insights_rounded,
                    size: 14,
                    color: isPacingOver
                        ? AppColors.notionRed
                        : AppColors.notionGreen,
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
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: isPacingOver
                            ? AppColors.notionRed
                            : AppColors.notionGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
