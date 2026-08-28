import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Централизованные текстовые стили приложения.
/// Шрифты: Comfortaa — для всех заголовков, Nunito — для всего остального текста.
class AppTextStyles {
  AppTextStyles._();

  // ────────────────────────────────────────────────────────────────────────
  // AUTH SCREEN
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовок «Добро пожаловать!» (Comfortaa)
  static final TextStyle authTitle = GoogleFonts.comfortaa(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF1A1A1A),
    height: 1.2,
    letterSpacing: -0.3,
  );

  /// Подзаголовок под заголовком (Nunito)
  static final TextStyle authSubtitle = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF6B7280),
    height: 1.4,
  );

  /// Текст сегмента (EMAIL / ТЕЛЕФОН) — активный (Nunito)
  static final TextStyle authTabActive = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF1A1A1A),
    letterSpacing: 0.2,
  );

  /// Текст сегмента — неактивный (Nunito)
  static final TextStyle authTabInactive = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF9CA3AF),
    letterSpacing: 0.2,
  );

  /// Лейбл поля ввода (Email / Password) (Nunito)
  static final TextStyle authFieldLabel = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF4B5563),
    letterSpacing: 0.2,
  );

  /// Hint в полях ввода (Nunito)
  static final TextStyle authFieldHint = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF9CA3AF),
  );

  /// Основной текст в полях ввода (Nunito)
  static final TextStyle authFieldText = GoogleFonts.nunito(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF1A1A1A),
  );

  /// Лейбл основной кнопки «Войти» (Nunito)
  static final TextStyle authButtonLabel = GoogleFonts.nunito(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 0.2,
  );

  /// Текст ссылки «Зарегистрироваться» / «Войти» (Nunito)
  static final TextStyle authLink = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF439F01),
  );

  /// Текст рядом со ссылкой «Нет аккаунта?» (Nunito)
  static final TextStyle authLinkLabel = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF6B7280),
  );

  /// Разделитель «ИЛИ ЧЕРЕЗ» (Nunito)
  static final TextStyle authDivider = GoogleFonts.nunito(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF9CA3AF),
    letterSpacing: 0.8,
  );

  /// Текст на социальных кнопках (Nunito)
  static final TextStyle authSocialButton = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF374151),
  );

  /// Футер — условия использования (Nunito)
  static final TextStyle authFooter = GoogleFonts.nunito(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF9CA3AF),
    height: 1.4,
    letterSpacing: 0.1,
  );

  /// Текст ошибки сервера (Nunito)
  static final TextStyle authError = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: const Color(0xFFEF4444),
  );

  /// Текст приглашения (pending invite) (Nunito)
  static final TextStyle authInvite = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF1A1A1A),
    height: 1.4,
  );

  // ─────────────────────────────────────────────────────────────────────────
  // ОБЩИЕ СТИЛИ (для всего приложения)
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовки (Comfortaa)
  static final TextStyle headlineLarge = GoogleFonts.comfortaa(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle headlineMedium = GoogleFonts.comfortaa(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle headlineSmall = GoogleFonts.comfortaa(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle titleLarge = GoogleFonts.comfortaa(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle titleMedium = GoogleFonts.comfortaa(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle titleSmall = GoogleFonts.comfortaa(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF1A1A1A),
  );

  /// Основной текст (Nunito)
  static final TextStyle bodyLarge = GoogleFonts.nunito(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle bodyPrimary = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle bodySecondary = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: const Color(0xFF6B7280),
  );

  static final TextStyle labelLarge = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF1A1A1A),
  );

  static final TextStyle labelMedium = GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF6B7280),
  );

  static final TextStyle labelSmall = GoogleFonts.nunito(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF9CA3AF),
  );
}