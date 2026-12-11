import 'package:flutter/material.dart';

import 'app_font_sizes.dart';

export 'app_font_sizes.dart';

/// Централизованное управление шрифтами приложения в аутентичном Notion-стиле.
/// Используется локально бандленный шрифт `Inter` из `assets/fonts/`.
abstract class AppFonts {
  AppFonts._();

  /// Имя бандленного семейства шрифтов (`pubspec.yaml -> flutter.fonts`).
  static const String fontFamily = 'Inter';

  /// Шрифт заголовков по умолчанию (Inter)
  static String get headerFamily => fontFamily;

  /// Шрифт основного текста по умолчанию (Inter)
  static String get bodyFamily => fontFamily;

  /// Построитель стиля для заголовков (Inter)
  static TextStyle header({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize ?? AppFontSizes.titleLarge,
      fontWeight: fontWeight ?? FontWeight.w600,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? -0.3,
      decoration: decoration,
    );
  }

  /// Построитель стиля для основного текста (Inter)
  static TextStyle body({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize ?? AppFontSizes.body,
      fontWeight: fontWeight ?? FontWeight.w400,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }

  /// Построитель стиля для цен и числовых счетчиков с моноширинными (табличными) цифрами
  static TextStyle number({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize ?? AppFontSizes.bodySmall,
      fontWeight: fontWeight ?? FontWeight.w600,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? -0.2,
      decoration: decoration,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
