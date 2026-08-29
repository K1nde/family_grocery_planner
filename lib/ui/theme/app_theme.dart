import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';
import 'app_radius.dart';
import 'app_spacing.dart';

abstract class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: isDark ? const Color(0xFF161918) : AppColors.background,
      onSurface: isDark ? const Color(0xFFE8EAE8) : AppColors.onSurface,
      outline: AppColors.outline,
    );

    final textTheme = TextTheme(
      // Заголовки (через AppFonts.header)
      displayLarge: AppFonts.header(fontSize: 57, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      displayMedium: AppFonts.header(fontSize: 45, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      displaySmall: AppFonts.header(fontSize: 36, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      headlineLarge: AppFonts.header(fontSize: 32, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
      headlineMedium: AppFonts.header(fontSize: AppFontSizes.display, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
      headlineSmall: AppFonts.header(fontSize: AppFontSizes.authTitle, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      titleLarge: AppFonts.header(fontSize: AppFontSizes.headline, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      titleMedium: AppFonts.header(fontSize: AppFontSizes.titleMedium, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      titleSmall: AppFonts.header(fontSize: AppFontSizes.body, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      // Основной текст и кнопки (через AppFonts.body)
      bodyLarge: AppFonts.body(fontSize: AppFontSizes.titleMedium, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      bodyMedium: AppFonts.body(fontSize: AppFontSizes.body, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      bodySmall: AppFonts.body(fontSize: AppFontSizes.label, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      labelLarge: AppFonts.body(fontSize: AppFontSizes.body, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      labelMedium: AppFonts.body(fontSize: AppFontSizes.label, fontWeight: FontWeight.w500, color: colorScheme.onSurface),
      labelSmall: AppFonts.body(fontSize: AppFontSizes.caption, fontWeight: FontWeight.w500, color: colorScheme.onSurface),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.bodyFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF121413) : AppColors.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: AppFonts.header(
          fontSize: AppFontSizes.titleLarge,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorder,
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorder,
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorder,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorder,
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorder,
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        helperStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        errorStyle: const TextStyle(color: AppColors.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mediumBorder,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mediumBorder,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mediumBorder,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mediumBorder,
        ),
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(color: colorScheme.onInverseSurface),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
      ),
    );
  }
}