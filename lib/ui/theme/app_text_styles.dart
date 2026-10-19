import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

export 'app_font_sizes.dart';

/// Централизованные текстовые стили приложения.
/// Все стили построены на основе `AppFonts`, `AppFontSizes` и `AppColors`.
class AppTextStyles {
  AppTextStyles._();

  // ─────────────────────────────────────────────────────────────────────────
  // AUTH & SETUP SCREENS
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовок «Добро пожаловать!» (Nunito)
  static final TextStyle authTitle = AppFonts.header(
    fontSize: AppFontSizes.authTitle,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.2,
    letterSpacing: -0.3,
  );

  /// Подзаголовок под заголовком (Nunito)
  static final TextStyle authSubtitle = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  /// Текст сегмента (EMAIL / ТЕЛЕФОН) — активный (Nunito)
  static final TextStyle authTabActive = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 0.2,
  );

  /// Текст сегмента — неактивный (Nunito)
  static final TextStyle authTabInactive = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w600,
    color: AppColors.textTertiary,
    letterSpacing: 0.2,
  );

  /// Лейбл поля ввода (Email / Password / Название) (Nunito)
  static final TextStyle authFieldLabel = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w600,
    color: AppColors.textDark,
    letterSpacing: 0.2,
  );

  /// Hint в полях ввода (Nunito)
  static final TextStyle authFieldHint = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
    color: AppColors.textTertiary,
  );

  /// Основной текст в полях ввода (Nunito)
  static final TextStyle authFieldText = AppFonts.body(
    fontSize: AppFontSizes.bodyLarge,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Лейбл основной кнопки (Nunito)
  static final TextStyle authButtonLabel = AppFonts.body(
    fontSize: AppFontSizes.titleMedium,
    fontWeight: FontWeight.w700,
    color: AppColors.onPrimary,
    letterSpacing: 0.2,
  );

  /// Текст ссылки «Зарегистрироваться» / «Войти» (Nunito)
  static final TextStyle authLink = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryShadow,
  );

  /// Текст рядом со ссылкой «Нет аккаунта?» (Nunito)
  static final TextStyle authLinkLabel = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  /// Разделитель «ИЛИ ЧЕРЕЗ» (Nunito)
  static final TextStyle authDivider = AppFonts.body(
    fontSize: AppFontSizes.caption,
    fontWeight: FontWeight.w700,
    color: AppColors.textTertiary,
    letterSpacing: 0.8,
  );

  /// Текст на социальных кнопках (Nunito)
  static final TextStyle authSocialButton = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w600,
    color: AppColors.textDark,
  );

  /// Футер — условия использования (Nunito)
  static final TextStyle authFooter = AppFonts.body(
    fontSize: AppFontSizes.badge,
    fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
    height: 1.4,
    letterSpacing: 0.1,
  );

  /// Текст ошибки (Nunito)
  static final TextStyle authError = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w500,
    color: AppColors.error,
  );

  /// Текст приглашения (pending invite) (Nunito)
  static final TextStyle authInvite = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  // ─────────────────────────────────────────────────────────────────────────
  // ОБЩИЕ СТИЛИ (для всего приложения)
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовки (Inter)
  static final TextStyle headlineLarge = AppFonts.header(
    fontSize: AppFontSizes.display,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static final TextStyle headlineMedium = AppFonts.header(
    fontSize: AppFontSizes.headline,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static final TextStyle headlineSmall = AppFonts.header(
    fontSize: AppFontSizes.title,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static final TextStyle titleLarge = AppFonts.header(
    fontSize: AppFontSizes.titleLarge,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static final TextStyle titleMedium = AppFonts.header(
    fontSize: AppFontSizes.titleMedium,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static final TextStyle titleSmall = AppFonts.header(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Основной текст (Inter)
  static final TextStyle bodyLarge = AppFonts.body(
    fontSize: AppFontSizes.titleMedium,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodyPrimary = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodySecondary = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static final TextStyle labelLarge = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static final TextStyle labelMedium = AppFonts.body(
    fontSize: AppFontSizes.label,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static final TextStyle labelSmall = AppFonts.body(
    fontSize: AppFontSizes.caption,
    fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
  );

  /// Стиль для цен и счетчиков (Inter с табличными моноширинными цифрами)
  static TextStyle price({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) =>
      AppFonts.number(
        fontSize: fontSize ?? AppFontSizes.bodySmall,
        fontWeight: fontWeight ?? FontWeight.w600,
        color: color ?? AppColors.textPrimary,
      );
}