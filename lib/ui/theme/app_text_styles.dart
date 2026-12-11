import 'package:flutter/material.dart';

import 'app_fonts.dart';

export 'app_font_sizes.dart';

/// Централизованные текстовые стили приложения (Inter).
/// Все базовые стили наследуют цвет от `Theme.of(context)` / `AppThemeColors.of(context)`.
class AppTextStyles {
  AppTextStyles._();

  // ─────────────────────────────────────────────────────────────────────────
  // AUTH & SETUP SCREENS
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовок «Добро пожаловать!» (Inter)
  static final TextStyle authTitle = AppFonts.header(
    fontSize: AppFontSizes.authTitle,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.3,
  );

  /// Подзаголовок под заголовком (Inter)
  static final TextStyle authSubtitle = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  /// Текст сегмента (EMAIL / ТЕЛЕФОН) — активный (Inter)
  static final TextStyle authTabActive = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );

  /// Текст сегмента — неактивный (Inter)
  static final TextStyle authTabInactive = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  /// Лейбл поля ввода (Email / Password / Название) (Inter)
  static final TextStyle authFieldLabel = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  /// Hint в полях ввода (Inter)
  static final TextStyle authFieldHint = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
  );

  /// Основной текст в полях ввода (Inter)
  static final TextStyle authFieldText = AppFonts.body(
    fontSize: AppFontSizes.bodyLarge,
    fontWeight: FontWeight.w500,
  );

  /// Лейбл основной кнопки (Inter)
  static final TextStyle authButtonLabel = AppFonts.body(
    fontSize: AppFontSizes.titleMedium,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );

  /// Текст ссылки «Зарегистрироваться» / «Войти» (Inter)
  static final TextStyle authLink = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w700,
  );

  /// Текст рядом со ссылкой «Нет аккаунта?» (Inter)
  static final TextStyle authLinkLabel = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w500,
  );

  /// Разделитель «ИЛИ ЧЕРЕЗ» (Inter)
  static final TextStyle authDivider = AppFonts.body(
    fontSize: AppFontSizes.caption,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  /// Текст на социальных кнопках (Inter)
  static final TextStyle authSocialButton = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w600,
  );

  /// Футер — условия использования (Inter)
  static final TextStyle authFooter = AppFonts.body(
    fontSize: AppFontSizes.badge,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.1,
  );

  /// Текст ошибки (Inter)
  static final TextStyle authError = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w500,
  );

  /// Текст приглашения (pending invite) (Inter)
  static final TextStyle authInvite = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  // ─────────────────────────────────────────────────────────────────────────
  // ОБЩИЕ СТИЛИ (для всего приложения)
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовки (Inter)
  static final TextStyle headlineLarge = AppFonts.header(
    fontSize: AppFontSizes.display,
    fontWeight: FontWeight.w700,
  );

  static final TextStyle headlineMedium = AppFonts.header(
    fontSize: AppFontSizes.headline,
    fontWeight: FontWeight.w700,
  );

  static final TextStyle headlineSmall = AppFonts.header(
    fontSize: AppFontSizes.title,
    fontWeight: FontWeight.w700,
  );

  static final TextStyle titleLarge = AppFonts.header(
    fontSize: AppFontSizes.titleLarge,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle titleMedium = AppFonts.header(
    fontSize: AppFontSizes.titleMedium,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle titleSmall = AppFonts.header(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w600,
  );

  /// Основной текст (Inter)
  static final TextStyle bodyLarge = AppFonts.body(
    fontSize: AppFontSizes.titleMedium,
    fontWeight: FontWeight.w400,
  );

  static final TextStyle bodyPrimary = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
  );

  static final TextStyle bodySecondary = AppFonts.body(
    fontSize: AppFontSizes.bodySmall,
    fontWeight: FontWeight.w400,
  );

  static final TextStyle labelLarge = AppFonts.body(
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle labelMedium = AppFonts.body(
    fontSize: AppFontSizes.label,
    fontWeight: FontWeight.w500,
  );

  static final TextStyle labelSmall = AppFonts.body(
    fontSize: AppFontSizes.caption,
    fontWeight: FontWeight.w500,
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
        color: color,
      );
}
