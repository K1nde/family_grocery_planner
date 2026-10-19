import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_font_sizes.dart';

export 'app_font_sizes.dart';

/// Централизованное управление шрифтами приложения в аутентичном Notion-стиле.
/// В качестве единой гарнитуры используется Inter.
abstract class AppFonts {
  AppFonts._();

  /// Шрифт заголовков по умолчанию (Inter)
  static String? get headerFamily => GoogleFonts.inter().fontFamily;

  /// Шрифт основного текста по умолчанию (Inter)
  static String? get bodyFamily => GoogleFonts.inter().fontFamily;

  /// Построитель стиля для заголовков (Inter)
  static TextStyle header({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return GoogleFonts.inter(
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
    return GoogleFonts.inter(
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
    return GoogleFonts.inter(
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
