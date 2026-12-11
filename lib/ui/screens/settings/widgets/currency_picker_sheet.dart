import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/app_currency.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/family/data/family_repository.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Открывает центрированное плавающее окно выбора валюты в стиле Notion,
/// где все 8 валют видны сразу без прокрутки и лишних примеров цифр.
void showCurrencyPickerSheet(
  BuildContext context,
  WidgetRef ref,
) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 140),
    transitionBuilder: (ctx, anim1, anim2, child) {
      return FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          alignment: Alignment.center,
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogCtx, anim1, anim2) {
      final mediaSize = MediaQuery.sizeOf(dialogCtx);
      final colors = AppThemeColors.of(dialogCtx);

      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: mediaSize.width * 0.88,
            constraints: BoxConstraints(
              maxWidth: 350,
              maxHeight: mediaSize.height * 0.82,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: colors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: colors.isDark ? 0.36 : 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              14,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Consumer(
              builder: (context, ref, _) {
                final currentCurrency = ref.watch(currencyProvider);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Шапка модального окна
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.currencySettingTitle,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: colors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: context.l10n.closeButton,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: colors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.l10n.currencyPickerNote,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12,
                        color: colors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Единый список из 8 валют в рамке Notion
                    Flexible(
                      child: SingleChildScrollView(
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.background,
                            borderRadius: AppRadius.buttonBorder,
                            border: Border.all(
                              color: colors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: AppRadius.buttonBorder,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0;
                                    i < AppCurrency.values.length;
                                    i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: colors.divider,
                                    ),
                                  _buildCurrencyOptionRow(
                                    context: context,
                                    colors: colors,
                                    dialogCtx: dialogCtx,
                                    ref: ref,
                                    currency: AppCurrency.values[i],
                                    isSelected: AppCurrency.values[i] ==
                                        currentCurrency,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _applyCurrencyChange({
  required CurrencyNotifier notifier,
  required FamilyRepository? repo,
  required String? familyId,
  required AppCurrency currency,
  required bool resetBudget,
}) async {
  await notifier.setCurrency(currency);
  if (resetBudget && repo != null && familyId != null && familyId.isNotEmpty) {
    try {
      await repo.updateMonthlyBudget(familyId, null);
    } catch (e, stack) {
      AppLogger.warning(
        'Failed to reset monthly budget after currency switch',
        tag: 'CurrencyPicker',
        error: e,
        stackTrace: stack,
      );
    }
  }
}

void _handleCurrencyOptionTap({
  required BuildContext context,
  required BuildContext dialogCtx,
  required WidgetRef ref,
  required AppCurrency currency,
}) {
  unawaited(HapticFeedback.selectionClick());
  final currentCurrency = ref.read(currencyProvider);
  final family = ref.read(familyCurrencyFamilyProvider);
  final repo = ref.read(familyCurrencyRepositoryProvider);
  final notifier = ref.read(currencyProvider.notifier);
  final budget = family?.monthlyBudget;
  final shouldWarnBudget =
      currency != currentCurrency &&
      family != null &&
      budget != null &&
      budget > 0;

  Navigator.of(dialogCtx).pop();
  if (!shouldWarnBudget || !context.mounted) {
    unawaited(notifier.setCurrency(currency));
    return;
  }

  unawaited(
    _showCurrencyBudgetWarningDialog(
      context: context,
      currentCurrency: currentCurrency,
      targetCurrency: currency,
      budget: budget,
      onConfirm: ({required bool resetBudget}) {
        unawaited(
          _applyCurrencyChange(
            notifier: notifier,
            repo: repo,
            familyId: family.id,
            currency: currency,
            resetBudget: resetBudget,
          ),
        );
      },
    ),
  );
}

Future<void> _showCurrencyBudgetWarningDialog({
  required BuildContext context,
  required AppCurrency currentCurrency,
  required AppCurrency targetCurrency,
  required double budget,
  required void Function({required bool resetBudget}) onConfirm,
}) {
  final colors = AppThemeColors.of(context);
  final localeTag = Localizations.localeOf(context).toLanguageTag();
  final formattedBudget = formatCurrencySmart(
    budget,
    currency: currentCurrency,
    locale: localeTag,
  );
  final activeColor = colors.isDark ? colors.primaryAccent : colors.primary;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 140),
    transitionBuilder: (ctx, anim1, anim2, child) {
      return FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          alignment: Alignment.center,
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
    pageBuilder: (confirmCtx, _, _) {
      final l10n = confirmCtx.l10n;
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Material(
                color: colors.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.mediumBorder,
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.currencyChangeBudgetDialogTitle,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.currencyChangeBudgetDialogMessage(
                          formattedBudget,
                          targetCurrency.pillLabel,
                        ),
                        style: AppTextStyles.bodyPrimary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Material(
                        color: activeColor,
                        borderRadius: AppRadius.buttonBorder,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: Colors.white.withValues(alpha: 0.12),
                          onTap: () {
                            Navigator.of(confirmCtx).pop();
                            onConfirm(resetBudget: true);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 2,
                            ),
                            child: Text(
                              l10n.currencyChangeResetBudgetAction,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.labelLarge.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Material(
                        color: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.buttonBorder,
                          side: BorderSide(color: colors.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: colors.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                          onTap: () {
                            Navigator.of(confirmCtx).pop();
                            onConfirm(resetBudget: false);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 2,
                            ),
                            child: Text(
                              l10n.currencyChangeKeepBudgetAction,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.labelLarge.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Material(
                        color: Colors.transparent,
                        borderRadius: AppRadius.buttonBorder,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: colors.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                          onTap: () => Navigator.of(confirmCtx).pop(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Text(
                              l10n.cancel,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.labelLarge.copyWith(
                                color: colors.textSecondary,
                              ),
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
      );
    },
  );
}

Widget _buildCurrencyOptionRow({
  required BuildContext context,
  required AppThemeColors colors,
  required BuildContext dialogCtx,
  required WidgetRef ref,
  required AppCurrency currency,
  required bool isSelected,
}) {
  final activeColor = colors.isDark ? colors.primaryAccent : colors.primary;
  return Material(
    color: isSelected
        ? activeColor.withValues(alpha: 0.08)
        : Colors.transparent,
    child: InkWell(
      splashColor: Colors.transparent,
      highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
      onTap: () => _handleCurrencyOptionTap(
        context: context,
        dialogCtx: dialogCtx,
        ref: ref,
        currency: currency,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 9),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 26,
                decoration: BoxDecoration(
                  color: isSelected
                      ? activeColor.withValues(alpha: 0.14)
                      : colors.notionWarmGreyBg,
                  borderRadius: AppRadius.xsBorder,
                ),
                child: Center(
                  child: Text(
                    currency.symbol,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: currency.symbol.length > 2 ? 10.5 : 13.5,
                      color: isSelected
                          ? activeColor
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  currency.localizedName(context.l10n),
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? activeColor : colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (currency.symbol != currency.code) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  currency.code,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: colors.textTertiary,
                  ),
                ),
              ],
              if (isSelected) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.check_rounded,
                  color: activeColor,
                  size: 16,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
