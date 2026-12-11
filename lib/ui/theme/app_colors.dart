import 'package:flutter/material.dart';

abstract class AppColors {
  AppColors._();

  // Primary & Buttons
  static const Color primary = Color(0xFF4A7C59);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFD9F2E5);
  static const Color onPrimaryContainer = Color(0xFF0B3C25);
  static const Color primaryDark = Color(0xFF355E42);
  
  // Custom CTA Brand Accent & Dark Green Ink
  static const Color primaryAccent = Color(0xFF639A74);
  static const Color primaryShadow = Color(0xFF2C4C3B);

  // Secondary
  static const Color secondary = Color(0xFF3E6F9E);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFE3EEF7);
  static const Color onSecondaryContainer = Color(0xFF0D3450);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF8F8F6); // Исправлено (было 0xF6F7F9FF)
  static const Color surface = Color(0xFFFFFFFF);
  static const Color segmentBackground = Color(0xFFEAECEF);

  // Surfaces on-colors
  static const Color onBackground = Color(0xFF1B1C1B);
  static const Color onSurface = Color(0xFF1B1C1B);
  static const Color surfaceVariant = Color(0xFFF1F3F2);
  static const Color onSurfaceVariant = Color(0xFF374151);
  static const Color outline = Color(0xFFD7DAD8);
  static const Color outlineVariant = Color(0xFFEBEBEA);

  // Semantic
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFDECEA);
  static const Color onErrorContainer = Color(0xFF7A1C16);
  static const Color warning = Color(0xFFB45309);
  static const Color info = Color(0xFF1D4ED8);

  // Store colors
  static const Color walmartBackground = Color(0xFFE6F1FB);
  static const Color walmartForeground = Color(0xFF0B5AA5);
  static const Color krogerBackground = Color(0xFFE8EEF8);
  static const Color krogerForeground = Color(0xFF0D3E80);
  static const Color otherBackground = Color(0xFFF0F1F2);
  static const Color otherForeground = Color(0xFF4B5563);

  // Disabled
  static const Color disabledBackground = Color(0xFFE7E9E8);
  static const Color disabledForeground = Color(0xFF9AA09D);

  // Text
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF646464);
  static const Color textTertiary = Color(0xFF686764); // WCAG AA >= 4.79:1..5.66:1 на всех светлых фонах (#FFFFFF/#FAFAFA/#F8F8F6/#F1F1EF/#EAECEF)
  static const Color textDark = Color(0xFF374151);

  // Borders & dividers
  static const Color divider = Color(0xFFEBEBEA);
  static const Color border = Color(0xFFD1D5DB);

  // Notion Surfaces & Muted Elements
  static const Color surfaceCompleted = Color(0xFFFAFAFA);
  static const Color strikethrough = Color(0xFFB4B3AE);
  static const Color notionWarmGrey = Color(0xFF686764);
  static const Color notionWarmGreyBg = Color(0xFFF1F1EF);

  // Notion Semantic Pastel Pairs (Foreground & Background — WCAG AA >= 4.5:1)
  static const Color notionGreen = Color(0xFF356B4E);
  static const Color notionGreenBg = Color(0xFFEDF3EC);
  static const Color notionBlue = Color(0xFF24668C);
  static const Color notionBlueBg = Color(0xFFE7F3F8);
  static const Color notionPurple = Color(0xFF744D92);
  static const Color notionPurpleBg = Color(0xFFF4F0F7);
  static const Color notionYellow = Color(0xFF8A6012);
  static const Color notionYellowBg = Color(0xFFFBF3DB);
  static const Color notionRed = Color(0xFFB83834);
  static const Color notionRedBg = Color(0xFFFDEBEC);
  static const Color notionPink = Color(0xFFA63774);
  static const Color notionPinkBg = Color(0xFFF9F0F5);
  static const Color notionBrown = Color(0xFF82523D);
  static const Color notionBrownBg = Color(0xFFF4EEEE);
  static const Color notionTeal = Color(0xFF246B69);
  static const Color notionTealBg = Color(0xFFE8F4F3);
  static const Color notionOrange = Color(0xFFA65306);
  static const Color notionOrangeBg = Color(0xFFFAEBDD);
  static const Color scannerSurface = Color(0xFF1E2022);

  // States
  static const Color error = Color(0xFFDC2626); // WCAG AA 4.54:1 на #F8F8F6 (было #EF4444, 3.54:1)
  static const Color success = Color(0xFF10B981);

  // Interactive Control States (Buttons & Inputs)
  static const Color primaryHovered = Color(0xFF427050);
  static const Color primaryPressed = Color(0xFF365E43);
  static const Color obsidianHovered = Color(0xFF222221);
  static const Color obsidianPressed = Color(0xFF30302E);
  static const Color secondaryHovered = Color(0xFFD6E6F4);
  static const Color secondaryPressed = Color(0xFFC5DCF0);
  static const Color destructiveHovered = Color(0xFFC81E1E);
  static const Color destructivePressed = Color(0xFFB91C1C);
  static const Color textButtonHovered = Color(0x0D4A7C59);
  static const Color textButtonPressed = Color(0x1A4A7C59);
  static const Color disabledBorder = Color(0xFFE0E2E1);
  static const Color disabledText = Color(0xFF8C918E);
  static const Color errorHovered = Color(0xFFFCE5E3);
  static const Color errorPressed = Color(0xFFFADBD8);
}