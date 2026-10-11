import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class _LanguageOption {
  const _LanguageOption({
    required this.code,
    required this.title,
    required this.description,
    required this.badgeText,
    required this.icon,
  });

  final String? code;
  final String title;
  final String description;
  final String? badgeText;
  final IconData? icon;
}

/// Плавающее модальное окно выбора языка приложения в стиле Notion.
void showLanguagePickerSheet(BuildContext context, WidgetRef ref) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'LanguagePickerDialog',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogCtx, anim1, anim2) {
      return Consumer(
        builder: (context, ref, _) {
          final currentLocale = ref.watch(localeProvider);
          final currentCode = currentLocale?.languageCode;

          final options = [
            _LanguageOption(
              code: null,
              title: context.l10n.systemLanguage,
              description: context.l10n.systemLanguageDescription,
              badgeText: null,
              icon: Icons.smartphone_rounded,
            ),
            _LanguageOption(
              code: 'ru',
              title: context.l10n.russian,
              description: context.l10n.russianLanguageDescription,
              badgeText: 'RU',
              icon: null,
            ),
            _LanguageOption(
              code: 'en',
              title: context.l10n.english,
              description: context.l10n.englishLanguageDescription,
              badgeText: 'EN',
              icon: null,
            ),
          ];

          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: MediaQuery.of(dialogCtx).size.width * 0.88,
                constraints: const BoxConstraints(maxWidth: 350),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Заголовок и кнопка закрытия
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                  width: 1.0,
                                ),
                              ),
                              child: const Icon(
                                Icons.language_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              context.l10n.language,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: () => Navigator.of(dialogCtx).pop(),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, thickness: 1, color: AppColors.divider),
                    const SizedBox(height: 8),

                    // Список вариантов языка
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: options.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.divider,
                      ),
                      itemBuilder: (context, index) {
                        final option = options[index];
                        final isSelected = option.code == currentCode;

                        return InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            Navigator.of(dialogCtx).pop();
                            ref.read(localeProvider.notifier).setLocale(
                                  option.code != null
                                      ? Locale(option.code!)
                                      : null,
                                );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                // Иконка или бейдж языка
                                Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primary.withValues(alpha: 0.1)
                                        : AppColors.background,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.outlineVariant,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: option.icon != null
                                      ? Icon(
                                          option.icon,
                                          size: 16,
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                        )
                                      : Text(
                                          option.badgeText ?? '',
                                          style: AppTextStyles.labelSmall.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        option.title,
                                        style: AppTextStyles.bodyPrimary.copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          fontSize: 13.5,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        option.description,
                                        style: AppTextStyles.bodySecondary.copyWith(
                                          color: AppColors.textSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_rounded,
                                    color: AppColors.primary,
                                    size: 18,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
    transitionBuilder: (ctx, anim1, anim2, child) {
      return ScaleTransition(
        scale: CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
        ),
        child: FadeTransition(
          opacity: anim1,
          child: child,
        ),
      );
    },
  );
}
