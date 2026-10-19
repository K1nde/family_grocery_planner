import 'package:flutter/material.dart';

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
                color: const Color(0xFFEDF3EC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 16,
                color: Color(0xFF448361),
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
            InkWell(
              splashColor: Colors.transparent,
              highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              onTap: onEditBudget,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
          ],
        ),
      );
    }

    final isOver = totalSpent > budget;
    final progress = (totalSpent / budget).clamp(0.0, 1.0);
    final percentage = (totalSpent / budget * 100).toInt();

    final Color barColor = isOver
        ? const Color(0xFFD44C47)
        : (progress >= 0.8 ? const Color(0xFFCB912F) : const Color(0xFF448361));
    final Color barBgColor = isOver
        ? const Color(0xFFFDEBEC)
        : (progress >= 0.8 ? const Color(0xFFFBF3DB) : const Color(0xFFEDF3EC));

    // Расчет Pacing (темп трат к концу месяца)
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final currentDay = now.day.clamp(1, daysInMonth);
    final dailyRate = totalSpent / currentDay;
    final projected = dailyRate * daysInMonth;
    final isPacingOver = projected > budget;

    return Container(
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
              InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                onTap: onEditBudget,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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
                          formatCurrencySmart(totalSpent),
                          formatCurrencySmart(budget),
                        )
                      : context.l10n.statsBudgetSpentOf(
                          formatCurrencySmart(totalSpent),
                          formatCurrencySmart(budget),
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
                padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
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
              color: const Color(0xFFF1F1EF),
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
                        formatCurrencySmart(totalSpent - budget),
                      )
                    : context.l10n.statsBudgetRemaining(
                        formatCurrencySmart(budget - totalSpent),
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
                  ? const Color(0xFFFDEBEC)
                  : const Color(0xFFEDF3EC),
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
                      ? const Color(0xFFD44C47)
                      : const Color(0xFF448361),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPacingOver
                        ? context.l10n.statsBudgetPacingWarning(
                            formatCurrencySmart(projected),
                          )
                        : context.l10n.statsBudgetPacingOnTrack(
                            formatCurrencySmart(projected),
                          ),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: isPacingOver
                          ? const Color(0xFFD44C47)
                          : const Color(0xFF448361),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
