import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_control_states.dart';
import 'app_fonts.dart';
import 'app_radius.dart';
import 'app_spacing.dart';

/// Тематическое расширение Notion-цветов для поддержки светлой и тёмной палитр.
///
/// Использование: `AppThemeColors.of(context)`.
/// Пока приложение зафиксировано на `ThemeMode.light` (в `lib/app/app.dart` и
/// `UIUserInterfaceStyle=Light` в `ios/Runner/Info.plist`), палитра [dark] служит
/// подготовленной инфраструктурой до завершения полной миграции экранов со
/// статических констант [AppColors].
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.surfaceCompleted,
    required this.segmentBackground,
    required this.outline,
    required this.outlineVariant,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.strikethrough,
    required this.notionWarmGrey,
    required this.notionWarmGreyBg,
    required this.notionGreen,
    required this.notionGreenBg,
    required this.notionBlue,
    required this.notionBlueBg,
    required this.notionPurple,
    required this.notionPurpleBg,
    required this.notionYellow,
    required this.notionYellowBg,
    required this.notionRed,
    required this.notionRedBg,
    required this.notionPink,
    required this.notionPinkBg,
    required this.notionBrown,
    required this.notionBrownBg,
  });

  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color surfaceCompleted;
  final Color segmentBackground;
  final Color outline;
  final Color outlineVariant;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color strikethrough;
  final Color notionWarmGrey;
  final Color notionWarmGreyBg;
  final Color notionGreen;
  final Color notionGreenBg;
  final Color notionBlue;
  final Color notionBlueBg;
  final Color notionPurple;
  final Color notionPurpleBg;
  final Color notionYellow;
  final Color notionYellowBg;
  final Color notionRed;
  final Color notionRedBg;
  final Color notionPink;
  final Color notionPinkBg;
  final Color notionBrown;
  final Color notionBrownBg;

  static const AppThemeColors light = AppThemeColors(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceVariant: AppColors.surfaceVariant,
    surfaceCompleted: AppColors.surfaceCompleted,
    segmentBackground: AppColors.segmentBackground,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    strikethrough: AppColors.strikethrough,
    notionWarmGrey: AppColors.notionWarmGrey,
    notionWarmGreyBg: AppColors.notionWarmGreyBg,
    notionGreen: AppColors.notionGreen,
    notionGreenBg: AppColors.notionGreenBg,
    notionBlue: AppColors.notionBlue,
    notionBlueBg: AppColors.notionBlueBg,
    notionPurple: AppColors.notionPurple,
    notionPurpleBg: AppColors.notionPurpleBg,
    notionYellow: AppColors.notionYellow,
    notionYellowBg: AppColors.notionYellowBg,
    notionRed: AppColors.notionRed,
    notionRedBg: AppColors.notionRedBg,
    notionPink: AppColors.notionPink,
    notionPinkBg: AppColors.notionPinkBg,
    notionBrown: AppColors.notionBrown,
    notionBrownBg: AppColors.notionBrownBg,
  );

  static const AppThemeColors dark = AppThemeColors(
    background: Color(0xFF191919),
    surface: Color(0xFF202020),
    surfaceVariant: Color(0xFF2C2C2B),
    surfaceCompleted: Color(0xFF252525),
    segmentBackground: Color(0xFF2A2A29),
    outline: Color(0xFF3F3F3E),
    outlineVariant: Color(0xFF30302F),
    textPrimary: Color(0xFFE6E6E5),
    textSecondary: Color(0xFFADA9A3),
    textTertiary: Color(0xFF96938E), // WCAG AA >= 4.5:1 на #191919 и #202020
    strikethrough: Color(0xFF6B6A66),
    notionWarmGrey: Color(0xFF9B9A97),
    notionWarmGreyBg: Color(0xFF2F2F2E),
    notionGreen: Color(0xFF6BB389),
    notionGreenBg: Color(0xFF1F3328),
    notionBlue: Color(0xFF62A8D1),
    notionBlueBg: Color(0xFF1D2E3B),
    notionPurple: Color(0xFFB38BD4),
    notionPurpleBg: Color(0xFF2D2436),
    notionYellow: Color(0xFFE0AB4E),
    notionYellowBg: Color(0xFF362D1D),
    notionRed: Color(0xFFE86F6A),
    notionRedBg: Color(0xFF3B2121),
    notionPink: Color(0xFFDE76AE),
    notionPinkBg: Color(0xFF38222F),
    notionBrown: Color(0xFFC48F76),
    notionBrownBg: Color(0xFF332722),
  );

  static AppThemeColors of(BuildContext context) =>
      Theme.of(context).extension<AppThemeColors>() ?? light;

  @override
  AppThemeColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? surfaceCompleted,
    Color? segmentBackground,
    Color? outline,
    Color? outlineVariant,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? strikethrough,
    Color? notionWarmGrey,
    Color? notionWarmGreyBg,
    Color? notionGreen,
    Color? notionGreenBg,
    Color? notionBlue,
    Color? notionBlueBg,
    Color? notionPurple,
    Color? notionPurpleBg,
    Color? notionYellow,
    Color? notionYellowBg,
    Color? notionRed,
    Color? notionRedBg,
    Color? notionPink,
    Color? notionPinkBg,
    Color? notionBrown,
    Color? notionBrownBg,
  }) {
    return AppThemeColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      surfaceCompleted: surfaceCompleted ?? this.surfaceCompleted,
      segmentBackground: segmentBackground ?? this.segmentBackground,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      strikethrough: strikethrough ?? this.strikethrough,
      notionWarmGrey: notionWarmGrey ?? this.notionWarmGrey,
      notionWarmGreyBg: notionWarmGreyBg ?? this.notionWarmGreyBg,
      notionGreen: notionGreen ?? this.notionGreen,
      notionGreenBg: notionGreenBg ?? this.notionGreenBg,
      notionBlue: notionBlue ?? this.notionBlue,
      notionBlueBg: notionBlueBg ?? this.notionBlueBg,
      notionPurple: notionPurple ?? this.notionPurple,
      notionPurpleBg: notionPurpleBg ?? this.notionPurpleBg,
      notionYellow: notionYellow ?? this.notionYellow,
      notionYellowBg: notionYellowBg ?? this.notionYellowBg,
      notionRed: notionRed ?? this.notionRed,
      notionRedBg: notionRedBg ?? this.notionRedBg,
      notionPink: notionPink ?? this.notionPink,
      notionPinkBg: notionPinkBg ?? this.notionPinkBg,
      notionBrown: notionBrown ?? this.notionBrown,
      notionBrownBg: notionBrownBg ?? this.notionBrownBg,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      surfaceCompleted:
          Color.lerp(surfaceCompleted, other.surfaceCompleted, t)!,
      segmentBackground:
          Color.lerp(segmentBackground, other.segmentBackground, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      strikethrough: Color.lerp(strikethrough, other.strikethrough, t)!,
      notionWarmGrey: Color.lerp(notionWarmGrey, other.notionWarmGrey, t)!,
      notionWarmGreyBg:
          Color.lerp(notionWarmGreyBg, other.notionWarmGreyBg, t)!,
      notionGreen: Color.lerp(notionGreen, other.notionGreen, t)!,
      notionGreenBg: Color.lerp(notionGreenBg, other.notionGreenBg, t)!,
      notionBlue: Color.lerp(notionBlue, other.notionBlue, t)!,
      notionBlueBg: Color.lerp(notionBlueBg, other.notionBlueBg, t)!,
      notionPurple: Color.lerp(notionPurple, other.notionPurple, t)!,
      notionPurpleBg: Color.lerp(notionPurpleBg, other.notionPurpleBg, t)!,
      notionYellow: Color.lerp(notionYellow, other.notionYellow, t)!,
      notionYellowBg: Color.lerp(notionYellowBg, other.notionYellowBg, t)!,
      notionRed: Color.lerp(notionRed, other.notionRed, t)!,
      notionRedBg: Color.lerp(notionRedBg, other.notionRedBg, t)!,
      notionPink: Color.lerp(notionPink, other.notionPink, t)!,
      notionPinkBg: Color.lerp(notionPinkBg, other.notionPinkBg, t)!,
      notionBrown: Color.lerp(notionBrown, other.notionBrown, t)!,
      notionBrownBg: Color.lerp(notionBrownBg, other.notionBrownBg, t)!,
    );
  }
}

/// Темы оформления приложения.
///
/// Светлая тема ([light]) активна по умолчанию. Тёмная тема ([dark])
/// подготовлена через [AppThemeColors], но не включается автоматически
/// (в `lib/app/app.dart` выставлен `themeMode: ThemeMode.light`, а в
/// `ios/Runner/Info.plist` — `UIUserInterfaceStyle=Light`) до завершения
/// переноса всех экранов и иллюстраций на `AppThemeColors.of(context)`.
abstract class AppTheme {
  static ThemeData get light =>
      _build(brightness: Brightness.light, palette: AppThemeColors.light);

  static ThemeData get dark =>
      _build(brightness: Brightness.dark, palette: AppThemeColors.dark);

  static ThemeData _build({
    required Brightness brightness,
    required AppThemeColors palette,
  }) {
    final isLight = brightness == Brightness.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer:
          isLight ? AppColors.primaryContainer : palette.notionGreenBg,
      onSecondary: AppColors.onSecondary,
      secondaryContainer:
          isLight ? AppColors.secondaryContainer : palette.notionBlueBg,
      onSecondaryContainer:
          isLight ? AppColors.onSecondaryContainer : palette.notionBlue,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: isLight ? AppColors.errorContainer : palette.notionRedBg,
      onErrorContainer:
          isLight ? AppColors.onErrorContainer : palette.notionRed,
      surface: palette.background,
      onSurface: isLight ? AppColors.onSurface : palette.textPrimary,
      outline: palette.outline,
    );

    final textTheme = TextTheme(
      // Заголовки (через AppFonts.header)
      displayLarge: AppFonts.header(fontSize: 45, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      displayMedium: AppFonts.header(fontSize: 36, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      displaySmall: AppFonts.header(fontSize: 28, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      headlineLarge: AppFonts.header(fontSize: 25, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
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
      brightness: brightness,
      fontFamily: AppFonts.bodyFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      splashColor: Colors.transparent,
      textTheme: GoogleFonts.interTextTheme(textTheme),
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        toolbarHeight: 44.0,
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
        filled: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.md,
        ),
        border: UnderlineInputBorder(
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: palette.textPrimary, width: 1.4),
        ),
        disabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: isLight ? AppColors.disabledBorder : palette.outlineVariant,
          ),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.error, width: 1.6),
        ),
        hintStyle: AppFonts.body(color: palette.textTertiary),
        helperStyle: AppFonts.body(fontSize: 12, color: palette.textSecondary),
        errorStyle: AppFonts.body(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.error,
        ),
        errorMaxLines: 2,
        prefixIconColor: WidgetStateColor.resolveWith(
          (states) => AppControlStates.resolveInputIconColor(
            states,
            palette: palette,
          ),
        ),
        suffixIconColor: WidgetStateColor.resolveWith(
          (states) => AppControlStates.resolveInputIconColor(
            states,
            palette: palette,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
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
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mediumBorder,
        ),
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: AppFonts.body(color: colorScheme.onInverseSurface),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.background,
        modalBackgroundColor: palette.background,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        ),
      ),
      cardTheme: const CardThemeData(elevation: 0),
      dialogTheme: const DialogThemeData(elevation: 0),
      dividerTheme: DividerThemeData(
        color: palette.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll<bool>(false),
        trackVisibility: const WidgetStatePropertyAll<bool>(false),
        interactive: false,
        thickness: const WidgetStatePropertyAll<double>(4.0),
        radius: const Radius.circular(999),
        crossAxisMargin: 2.5,
        mainAxisMargin: 6.0,
        minThumbLength: 36.0,
        thumbColor: WidgetStatePropertyAll<Color>(
          palette.textSecondary.withValues(alpha: 0.48),
        ),
      ),
    );
  }
}