import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';

class _LanguageOption {
  const _LanguageOption({
    required this.code,
    required this.title,
    required this.description,
    required this.badgeText,
    required this.icon,
  });

  /// null означает системный язык
  final String? code;
  final String title;
  final String description;
  final String? badgeText;
  final IconData? icon;
}

/// Модальная шторка выбора языка интерфейса в стиле StoreSelector.
void showLanguagePickerSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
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

          return Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.language_rounded,
                                size: 20,
                                color: AppColors.primaryShadow,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              context.l10n.language,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.divider),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: options.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final option = options[index];
                        final isSelected = option.code == currentCode;

                        return InkWell(
                          borderRadius: AppRadius.mediumBorder,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            ref.read(localeProvider.notifier).setLocale(
                                  option.code != null
                                      ? Locale(option.code!)
                                      : null,
                                );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.08)
                                  : AppColors.background,
                              borderRadius: AppRadius.mediumBorder,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryAccent
                                    : AppColors.divider,
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primaryAccent
                                            .withValues(alpha: 0.15)
                                        : AppColors.segmentBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primaryAccent
                                          : AppColors.divider,
                                    ),
                                  ),
                                  child: option.icon != null
                                      ? Icon(
                                          option.icon,
                                          size: 18,
                                          color: isSelected
                                              ? AppColors.primaryShadow
                                              : AppColors.textSecondary,
                                        )
                                      : Text(
                                          option.badgeText ?? '',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: isSelected
                                                ? AppColors.primaryShadow
                                                : AppColors.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        option.title,
                                        style:
                                            AppTextStyles.bodyPrimary.copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        option.description,
                                        style: AppTextStyles.bodySecondary
                                            .copyWith(
                                          color: AppColors.textTertiary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primaryShadow,
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
