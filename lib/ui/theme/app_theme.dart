import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import 'app_colors.dart';
import 'app_control_states.dart';
import 'app_fonts.dart';
import 'app_radius.dart';
import 'app_spacing.dart';

/// Тематическое расширение Notion-цветов для светлой и тёмной палитр.
///
/// Использование: `AppThemeColors.of(context)` или `context.colors`.
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primaryDark,
    required this.primaryAccent,
    required this.primaryShadow,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.surfaceCompleted,
    required this.segmentBackground,
    required this.onBackground,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.divider,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDark,
    required this.strikethrough,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.warning,
    required this.info,
    required this.success,
    required this.walmartBackground,
    required this.walmartForeground,
    required this.krogerBackground,
    required this.krogerForeground,
    required this.otherBackground,
    required this.otherForeground,
    required this.disabledBackground,
    required this.disabledForeground,
    required this.disabledBorder,
    required this.disabledText,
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
    required this.notionTeal,
    required this.notionTealBg,
    required this.notionOrange,
    required this.notionOrangeBg,
    required this.scannerSurface,
    required this.primaryHovered,
    required this.primaryPressed,
    required this.obsidianHovered,
    required this.obsidianPressed,
    required this.secondaryHovered,
    required this.secondaryPressed,
    required this.destructiveHovered,
    required this.destructivePressed,
    required this.textButtonHovered,
    required this.textButtonPressed,
    required this.errorHovered,
    required this.errorPressed,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color primaryDark;
  final Color primaryAccent;
  final Color primaryShadow;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color surfaceCompleted;
  final Color segmentBackground;
  final Color onBackground;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color divider;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDark;
  final Color strikethrough;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color warning;
  final Color info;
  final Color success;
  final Color walmartBackground;
  final Color walmartForeground;
  final Color krogerBackground;
  final Color krogerForeground;
  final Color otherBackground;
  final Color otherForeground;
  final Color disabledBackground;
  final Color disabledForeground;
  final Color disabledBorder;
  final Color disabledText;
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
  final Color notionTeal;
  final Color notionTealBg;
  final Color notionOrange;
  final Color notionOrangeBg;
  final Color scannerSurface;
  final Color primaryHovered;
  final Color primaryPressed;
  final Color obsidianHovered;
  final Color obsidianPressed;
  final Color secondaryHovered;
  final Color secondaryPressed;
  final Color destructiveHovered;
  final Color destructivePressed;
  final Color textButtonHovered;
  final Color textButtonPressed;
  final Color errorHovered;
  final Color errorPressed;

  bool get isDark => background.computeLuminance() < 0.2;

  /// Тонкая рамка для иконочных бейджей в стиле Notion Dark / Linear.
  Color get iconBadgeBorder =>
      isDark ? const Color(0xFF383836) : Colors.transparent;

  /// Сохраняет натуральный оттенок иконки в тёмной теме без выбеливания:
  /// плавно поднимает светлоту в HSL и ограничивает кислотную насыщенность.
  Color adaptIconColor(Color lightColor) {
    if (!isDark) return lightColor;
    final hsl = HSLColor.fromColor(lightColor);
    final saturation = hsl.saturation <= 0.08
        ? hsl.saturation
        : hsl.saturation.clamp(0.24, 0.58);
    final lightness = hsl.lightness < 0.56
        ? (hsl.lightness + 0.22).clamp(0.58, 0.66)
        : hsl.lightness.clamp(0.58, 0.68);
    return hsl.withSaturation(saturation).withLightness(lightness).toColor();
  }

  /// Спокойный тёмно-нейтральный фон иконочного бейджа (~9% оттенка поверх `surfaceVariant`).
  Color adaptIconBackground(Color lightBg, Color lightAccent) {
    if (!isDark) return lightBg;
    return Color.alphaBlend(
      lightAccent.withValues(alpha: 0.09),
      surfaceVariant,
    );
  }

  /// Тонкая 1px рамка для разделения бейджа от тёмной карточки.
  Border? adaptIconBorder([Color? accent]) {
    if (!isDark) return null;
    final borderColor = accent != null
        ? Color.alphaBlend(accent.withValues(alpha: 0.14), outlineVariant)
        : iconBadgeBorder;
    return Border.all(color: borderColor, width: 1.0);
  }

  /// Высококонтрастный основной акцентный цвет текста и иконок на тонированных
  /// плашках и чипах (WCAG AA >= 4.5:1 в Light и Dark темах).
  Color get primaryText => isDark ? primaryAccent : primaryDark;

  /// Возвращает адаптированные под тему цвета тега (текст, фон и рамка).
  ({Color foreground, Color background, Color border}) resolveTagColors(
    Color base, {
    bool isSelected = false,
  }) {
    if (!isDark) {
      final fg = base;
      final bg = base.withValues(alpha: isSelected ? 0.22 : 0.14);
      final borderColor = isSelected ? fg : fg.withValues(alpha: 0.25);
      return (foreground: fg, background: bg, border: borderColor);
    }
    final hsl = HSLColor.fromColor(base);
    final saturation = hsl.saturation <= 0.08
        ? hsl.saturation
        : hsl.saturation.clamp(0.32, 0.68);
    final lightness = hsl.lightness.clamp(0.72, 0.80);
    final fg = hsl.withSaturation(saturation).withLightness(lightness).toColor();
    final bg = Color.alphaBlend(
      fg.withValues(alpha: isSelected ? 0.16 : 0.10),
      surfaceVariant,
    );
    final borderColor = isSelected ? fg : fg.withValues(alpha: 0.32);
    return (foreground: fg, background: bg, border: borderColor);
  }

  static const AppThemeColors light = AppThemeColors(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    primaryDark: AppColors.primaryDark,
    primaryAccent: AppColors.primaryAccent,
    primaryShadow: AppColors.primaryShadow,
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceVariant: AppColors.surfaceVariant,
    surfaceCompleted: AppColors.surfaceCompleted,
    segmentBackground: AppColors.segmentBackground,
    onBackground: AppColors.onBackground,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    divider: AppColors.divider,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    textDark: AppColors.textDark,
    strikethrough: AppColors.strikethrough,
    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    warning: AppColors.warning,
    info: AppColors.info,
    success: AppColors.success,
    walmartBackground: AppColors.walmartBackground,
    walmartForeground: AppColors.walmartForeground,
    krogerBackground: AppColors.krogerBackground,
    krogerForeground: AppColors.krogerForeground,
    otherBackground: AppColors.otherBackground,
    otherForeground: AppColors.otherForeground,
    disabledBackground: AppColors.disabledBackground,
    disabledForeground: AppColors.disabledForeground,
    disabledBorder: AppColors.disabledBorder,
    disabledText: AppColors.disabledText,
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
    notionTeal: AppColors.notionTeal,
    notionTealBg: AppColors.notionTealBg,
    notionOrange: AppColors.notionOrange,
    notionOrangeBg: AppColors.notionOrangeBg,
    scannerSurface: AppColors.scannerSurface,
    primaryHovered: AppColors.primaryHovered,
    primaryPressed: AppColors.primaryPressed,
    obsidianHovered: AppColors.obsidianHovered,
    obsidianPressed: AppColors.obsidianPressed,
    secondaryHovered: AppColors.secondaryHovered,
    secondaryPressed: AppColors.secondaryPressed,
    destructiveHovered: AppColors.destructiveHovered,
    destructivePressed: AppColors.destructivePressed,
    textButtonHovered: AppColors.textButtonHovered,
    textButtonPressed: AppColors.textButtonPressed,
    errorHovered: AppColors.errorHovered,
    errorPressed: AppColors.errorPressed,
  );

  static const AppThemeColors dark = AppThemeColors(
    primary: Color(0xFF4A7C59),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF1F3328),
    onPrimaryContainer: Color(0xFFA7DFBE),
    primaryDark: Color(0xFF6BB389),
    primaryAccent: Color(0xFF6BB389),
    primaryShadow: Color(0xFF81C79E),
    secondary: Color(0xFF62A8D1),
    onSecondary: Color(0xFF0E1B24),
    secondaryContainer: Color(0xFF1D2E3B),
    onSecondaryContainer: Color(0xFFB5DCF2),
    background: Color(0xFF191919),
    surface: Color(0xFF202020),
    surfaceVariant: Color(0xFF2C2C2B),
    surfaceCompleted: Color(0xFF252525),
    segmentBackground: Color(0xFF2A2A29),
    onBackground: Color(0xFFE6E6E5),
    onSurface: Color(0xFFE6E6E5),
    onSurfaceVariant: Color(0xFFBDBAB4),
    outline: Color(0xFF3F3F3E),
    outlineVariant: Color(0xFF30302F),
    divider: Color(0xFF30302F),
    border: Color(0xFF3F3F3E),
    textPrimary: Color(0xFFE6E6E5),
    textSecondary: Color(0xFFADA9A3),
    textTertiary: Color(0xFF96938E), // WCAG AA >= 4.5:1 на #191919 и #202020
    textDark: Color(0xFFD6D6D4),
    strikethrough: Color(0xFF6B6A66),
    error: Color(0xFFF0716C),
    onError: Color(0xFF1F0908),
    errorContainer: Color(0xFF3B2121),
    onErrorContainer: Color(0xFFF9B4B1),
    warning: Color(0xFFE0AB4E),
    info: Color(0xFF62A8D1),
    success: Color(0xFF4ADE80),
    walmartBackground: Color(0xFF1B2B3A),
    walmartForeground: Color(0xFF79B8F2),
    krogerBackground: Color(0xFF1D273B),
    krogerForeground: Color(0xFF8CAEF0),
    otherBackground: Color(0xFF2B2B2A),
    otherForeground: Color(0xFFB5B4B0),
    disabledBackground: Color(0xFF2A2A29),
    disabledForeground: Color(0xFF6F6E6A),
    disabledBorder: Color(0xFF363634),
    disabledText: Color(0xFF7B7A76),
    notionWarmGrey: Color(0xFFA09F9B),
    notionWarmGreyBg: Color(0xFF2A2A29),
    notionGreen: Color(0xFF68A885),
    notionGreenBg: Color(0xFF272B29),
    notionBlue: Color(0xFF639EC2),
    notionBlueBg: Color(0xFF262A2D),
    notionPurple: Color(0xFFA485C4),
    notionPurpleBg: Color(0xFF2A282D),
    notionYellow: Color(0xFFCFA054),
    notionYellowBg: Color(0xFF2D2B26),
    notionRed: Color(0xFFD96E6A),
    notionRedBg: Color(0xFF2E2727),
    notionPink: Color(0xFFCE72A2),
    notionPinkBg: Color(0xFF2D272B),
    notionBrown: Color(0xFFBA8B73),
    notionBrownBg: Color(0xFF2C2927),
    notionTeal: Color(0xFF5CA8A5),
    notionTealBg: Color(0xFF262B2B),
    notionOrange: Color(0xFFD98E48),
    notionOrangeBg: Color(0xFF2E2925),
    scannerSurface: Color(0xFF141618),
    primaryHovered: Color(0xFF568B66),
    primaryPressed: Color(0xFF3F6C4D),
    obsidianHovered: Color(0xFFD5D5D3),
    obsidianPressed: Color(0xFFC2C2BF),
    secondaryHovered: Color(0xFF263B4D),
    secondaryPressed: Color(0xFF2E475C),
    destructiveHovered: Color(0xFFE35B56),
    destructivePressed: Color(0xFFD14A45),
    textButtonHovered: Color(0x1A6BB389),
    textButtonPressed: Color(0x2E6BB389),
    errorHovered: Color(0xFF472727),
    errorPressed: Color(0xFF522D2D),
  );

  static AppThemeColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppThemeColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppThemeColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? primaryDark,
    Color? primaryAccent,
    Color? primaryShadow,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? surfaceCompleted,
    Color? segmentBackground,
    Color? onBackground,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? outline,
    Color? outlineVariant,
    Color? divider,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textDark,
    Color? strikethrough,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? warning,
    Color? info,
    Color? success,
    Color? walmartBackground,
    Color? walmartForeground,
    Color? krogerBackground,
    Color? krogerForeground,
    Color? otherBackground,
    Color? otherForeground,
    Color? disabledBackground,
    Color? disabledForeground,
    Color? disabledBorder,
    Color? disabledText,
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
    Color? notionTeal,
    Color? notionTealBg,
    Color? notionOrange,
    Color? notionOrangeBg,
    Color? scannerSurface,
    Color? primaryHovered,
    Color? primaryPressed,
    Color? obsidianHovered,
    Color? obsidianPressed,
    Color? secondaryHovered,
    Color? secondaryPressed,
    Color? destructiveHovered,
    Color? destructivePressed,
    Color? textButtonHovered,
    Color? textButtonPressed,
    Color? errorHovered,
    Color? errorPressed,
  }) {
    return AppThemeColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      primaryShadow: primaryShadow ?? this.primaryShadow,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      surfaceCompleted: surfaceCompleted ?? this.surfaceCompleted,
      segmentBackground: segmentBackground ?? this.segmentBackground,
      onBackground: onBackground ?? this.onBackground,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textDark: textDark ?? this.textDark,
      strikethrough: strikethrough ?? this.strikethrough,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      success: success ?? this.success,
      walmartBackground: walmartBackground ?? this.walmartBackground,
      walmartForeground: walmartForeground ?? this.walmartForeground,
      krogerBackground: krogerBackground ?? this.krogerBackground,
      krogerForeground: krogerForeground ?? this.krogerForeground,
      otherBackground: otherBackground ?? this.otherBackground,
      otherForeground: otherForeground ?? this.otherForeground,
      disabledBackground: disabledBackground ?? this.disabledBackground,
      disabledForeground: disabledForeground ?? this.disabledForeground,
      disabledBorder: disabledBorder ?? this.disabledBorder,
      disabledText: disabledText ?? this.disabledText,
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
      notionTeal: notionTeal ?? this.notionTeal,
      notionTealBg: notionTealBg ?? this.notionTealBg,
      notionOrange: notionOrange ?? this.notionOrange,
      notionOrangeBg: notionOrangeBg ?? this.notionOrangeBg,
      scannerSurface: scannerSurface ?? this.scannerSurface,
      primaryHovered: primaryHovered ?? this.primaryHovered,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      obsidianHovered: obsidianHovered ?? this.obsidianHovered,
      obsidianPressed: obsidianPressed ?? this.obsidianPressed,
      secondaryHovered: secondaryHovered ?? this.secondaryHovered,
      secondaryPressed: secondaryPressed ?? this.secondaryPressed,
      destructiveHovered: destructiveHovered ?? this.destructiveHovered,
      destructivePressed: destructivePressed ?? this.destructivePressed,
      textButtonHovered: textButtonHovered ?? this.textButtonHovered,
      textButtonPressed: textButtonPressed ?? this.textButtonPressed,
      errorHovered: errorHovered ?? this.errorHovered,
      errorPressed: errorPressed ?? this.errorPressed,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      primaryShadow: Color.lerp(primaryShadow, other.primaryShadow, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      secondaryContainer:
          Color.lerp(secondaryContainer, other.secondaryContainer, t)!,
      onSecondaryContainer:
          Color.lerp(onSecondaryContainer, other.onSecondaryContainer, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      surfaceCompleted:
          Color.lerp(surfaceCompleted, other.surfaceCompleted, t)!,
      segmentBackground:
          Color.lerp(segmentBackground, other.segmentBackground, t)!,
      onBackground: Color.lerp(onBackground, other.onBackground, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant:
          Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      textDark: Color.lerp(textDark, other.textDark, t)!,
      strikethrough: Color.lerp(strikethrough, other.strikethrough, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      onErrorContainer:
          Color.lerp(onErrorContainer, other.onErrorContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      success: Color.lerp(success, other.success, t)!,
      walmartBackground:
          Color.lerp(walmartBackground, other.walmartBackground, t)!,
      walmartForeground:
          Color.lerp(walmartForeground, other.walmartForeground, t)!,
      krogerBackground:
          Color.lerp(krogerBackground, other.krogerBackground, t)!,
      krogerForeground:
          Color.lerp(krogerForeground, other.krogerForeground, t)!,
      otherBackground: Color.lerp(otherBackground, other.otherBackground, t)!,
      otherForeground: Color.lerp(otherForeground, other.otherForeground, t)!,
      disabledBackground:
          Color.lerp(disabledBackground, other.disabledBackground, t)!,
      disabledForeground:
          Color.lerp(disabledForeground, other.disabledForeground, t)!,
      disabledBorder: Color.lerp(disabledBorder, other.disabledBorder, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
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
      notionTeal: Color.lerp(notionTeal, other.notionTeal, t)!,
      notionTealBg: Color.lerp(notionTealBg, other.notionTealBg, t)!,
      notionOrange: Color.lerp(notionOrange, other.notionOrange, t)!,
      notionOrangeBg: Color.lerp(notionOrangeBg, other.notionOrangeBg, t)!,
      scannerSurface: Color.lerp(scannerSurface, other.scannerSurface, t)!,
      primaryHovered: Color.lerp(primaryHovered, other.primaryHovered, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      obsidianHovered: Color.lerp(obsidianHovered, other.obsidianHovered, t)!,
      obsidianPressed: Color.lerp(obsidianPressed, other.obsidianPressed, t)!,
      secondaryHovered:
          Color.lerp(secondaryHovered, other.secondaryHovered, t)!,
      secondaryPressed:
          Color.lerp(secondaryPressed, other.secondaryPressed, t)!,
      destructiveHovered:
          Color.lerp(destructiveHovered, other.destructiveHovered, t)!,
      destructivePressed:
          Color.lerp(destructivePressed, other.destructivePressed, t)!,
      textButtonHovered:
          Color.lerp(textButtonHovered, other.textButtonHovered, t)!,
      textButtonPressed:
          Color.lerp(textButtonPressed, other.textButtonPressed, t)!,
      errorHovered: Color.lerp(errorHovered, other.errorHovered, t)!,
      errorPressed: Color.lerp(errorPressed, other.errorPressed, t)!,
    );
  }
}

extension AppThemeColorsContext on BuildContext {
  AppThemeColors get colors => AppThemeColors.of(this);
}

/// Темы оформления приложения (светлая и тёмная палитры Notion).
abstract class AppTheme {
  static final ThemeData light =
      _build(brightness: Brightness.light, palette: AppThemeColors.light);

  static final ThemeData dark =
      _build(brightness: Brightness.dark, palette: AppThemeColors.dark);

  static ThemeData _build({
    required Brightness brightness,
    required AppThemeColors palette,
  }) {
    final isLight = brightness == Brightness.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: palette.primary,
      brightness: brightness,
    ).copyWith(
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.primaryContainer,
      onPrimaryContainer: palette.onPrimaryContainer,
      secondary: palette.secondary,
      onSecondary: palette.onSecondary,
      secondaryContainer: palette.secondaryContainer,
      onSecondaryContainer: palette.onSecondaryContainer,
      error: palette.error,
      onError: palette.onError,
      errorContainer: palette.errorContainer,
      onErrorContainer: palette.onErrorContainer,
      surface: palette.background,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.onSurfaceVariant,
      outline: palette.outline,
    );

    final textTheme = TextTheme(
      // Заголовки (Inter)
      displayLarge: AppFonts.header(fontSize: 45, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      displayMedium: AppFonts.header(fontSize: 36, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      displaySmall: AppFonts.header(fontSize: 28, fontWeight: FontWeight.w400, color: colorScheme.onSurface),
      headlineLarge: AppFonts.header(fontSize: 25, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
      headlineMedium: AppFonts.header(fontSize: AppFontSizes.display, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
      headlineSmall: AppFonts.header(fontSize: AppFontSizes.authTitle, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      titleLarge: AppFonts.header(fontSize: AppFontSizes.headline, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      titleMedium: AppFonts.header(fontSize: AppFontSizes.titleMedium, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      titleSmall: AppFonts.header(fontSize: AppFontSizes.body, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
      // Основной текст и кнопки (Inter)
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
      splashFactory: NoSplash.splashFactory,
      highlightColor: palette.textSecondary.withValues(alpha: 0.06),
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[palette],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: 44.0,
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: colorScheme.onSurface,
        systemOverlayStyle:
            isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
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
          borderSide: BorderSide(color: palette.disabledBorder),
        ),
        errorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: palette.error, width: 1.2),
        ),
        focusedErrorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: palette.error, width: 1.6),
        ),
        hintStyle: AppFonts.body(color: palette.textTertiary),
        helperStyle: AppFonts.body(fontSize: 12, color: palette.textSecondary),
        errorStyle: AppFonts.body(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: palette.error,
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
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.smallBorder,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.smallBorder,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.smallBorder,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          highlightColor: palette.textSecondary.withValues(alpha: 0.06),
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
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.buttonBorder,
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
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.large),
          ),
        ),
      ),
      cardTheme: const CardThemeData(elevation: 0),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: palette.surface,
      ),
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
        radius: const Radius.circular(AppRadius.pill),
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
