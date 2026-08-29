import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_font_sizes.dart';

export 'app_font_sizes.dart';

/// Централизованное управление шрифтами приложения.
/// Чтобы изменить шрифт во всем приложении, достаточно изменить его здесь.
abstract class AppFonts {
  AppFonts._();

  /// Шрифт заголовков по умолчанию
  static String? get headerFamily => GoogleFonts.comfortaa().fontFamily;

  /// Шрифт основного текста по умолчанию
  static String? get bodyFamily => GoogleFonts.nunito().fontFamily;

  /// Построитель стиля для заголовков (Comfortaa)
  static TextStyle header({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return GoogleFonts.comfortaa(
      fontSize: fontSize ?? AppFontSizes.title,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }

  /// Построитель стиля для основного текста (Nunito)
  static TextStyle body({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return GoogleFonts.nunito(
      fontSize: fontSize ?? AppFontSizes.body,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }
}
