import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/app_currency.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Открывает центрированное плавающее окно выбора валюты в стиле Notion,
/// где все 8 валют видны сразу без прокрутки и лишних примеров цифр.
void showCurrencyPickerSheet(
  BuildContext context,
  WidgetRef ref,
) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'CurrencyPickerModal',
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
      final mediaSize = MediaQuery.of(dialogCtx).size;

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
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => Navigator.of(dialogCtx).pop(),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.currencyPickerNote,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Единый список из 8 валют в рамке Notion
                    Flexible(
                      child: SingleChildScrollView(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0;
                                    i < AppCurrency.values.length;
                                    i++) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: AppColors.divider,
                                    ),
                                  _buildCurrencyOptionRow(
                                    context: context,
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

Widget _buildCurrencyOptionRow({
  required BuildContext context,
  required BuildContext dialogCtx,
  required WidgetRef ref,
  required AppCurrency currency,
  required bool isSelected,
}) {
  return Material(
    color: isSelected
        ? AppColors.primary.withValues(alpha: 0.06)
        : Colors.transparent,
    child: InkWell(
      splashColor: Colors.transparent,
      highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        Navigator.of(dialogCtx).pop();
        ref.read(currencyProvider.notifier).setCurrency(currency);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 26,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : const Color(0xFFF1F1EF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    currency.symbol,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: currency.symbol.length > 2 ? 10.5 : 13.5,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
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
                    color:
                        isSelected ? AppColors.primary : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (currency.symbol != currency.code) ...[
                const SizedBox(width: 8),
                Text(
                  currency.code,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
              if (isSelected) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.check_rounded,
                  color: AppColors.primary,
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
