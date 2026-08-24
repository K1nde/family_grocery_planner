import 'package:flutter/material.dart';

/// Централизованные текстовые стили приложения.
/// Использование: `AppTextStyles.authTitle` вместо inline `TextStyle(...)`.
class AppTextStyles {
  AppTextStyles._();

  // ────────────────────────────────────────────────────────────────────────
  // AUTH SCREEN
  // ─────────────────────────────────────────────────────────────────────────

  /// Заголовок «Добро пожаловать!»
  static const TextStyle authTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: Color(0xFF1A1A1A),
    height: 1.2,
    letterSpacing: -0.3,
  );

  /// Подзаголовок под заголовком
  static const TextStyle authSubtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Color(0xFF6B7280),
    height: 1.4,
  );

  /// Текст сегмента (EMAIL / ТЕЛЕФОН) — активный
  static const TextStyle authTabActive = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: Color(0xFF1A1A1A),
    letterSpacing: 0.5,
  );

  /// Текст сегмента — неактивный
  static const TextStyle authTabInactive = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: Color(0xFF9CA3AF),
    letterSpacing: 0.5,
  );

  /// Лейбл поля ввода (Email / Password)
  static const TextStyle authFieldLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Color(0xFF6B7280),
    letterSpacing: 0.3,
  );

  /// Hint в полях ввода
  static const TextStyle authFieldHint = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Color(0xFF9CA3AF),
  );

  /// Основной текст в полях ввода
  static const TextStyle authFieldText = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: Color(0xFF1A1A1A),
  );

  /// Лейбл основной кнопки «Войти»
  static const TextStyle authButtonLabel = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    letterSpacing: 0.2,
  );

  /// Текст ссылки «Зарегистрироваться» / «Войти»
  static const TextStyle authLink = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Color(0xFF439F01),
  );

  /// Текст рядом со ссылкой «Нет аккаунта?»
  static const TextStyle authLinkLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Color(0xFF6B7280),
  );

  /// Разделитель «ИЛИ ЧЕРЕЗ»
  static const TextStyle authDivider = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: Color(0xFF9CA3AF),
    letterSpacing: 0.8,
  );

  /// Текст на социальных кнопках
  static const TextStyle authSocialButton = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Color(0xFF374151),
  );

  /// Футер — условия использования
  static const TextStyle authFooter = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w400,
    color: Color(0xFF9CA3AF),
    height: 1.4,
    letterSpacing: 0.1,
  );

  /// Текст ошибки сервера
  static const TextStyle authError = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Color(0xFFEF4444),
  );

  /// Текст приглашения (pending invite)
  static const TextStyle authInvite = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Color(0xFF1A1A1A),
    height: 1.4,
  );

  // ─────────────────────────────────────────────────────────────────────────
  // ОБЩИЕ СТИЛИ (можно расширять)
  // ─────────────────────────────────────────────────────────────────────────

  static const TextStyle bodyPrimary = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Color(0xFF1A1A1A),
  );

  static const TextStyle bodySecondary = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Color(0xFF6B7280),
  );
}