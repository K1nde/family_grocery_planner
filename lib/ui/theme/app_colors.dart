import 'package:flutter/material.dart';

abstract class AppColors {
  AppColors._();

  // Primary & Buttons
  static const Color primary = Color(0xFF4A7C59);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFD9F2E5);
  static const Color onPrimaryContainer = Color(0xFF0B3C25);
  static const Color primaryDark = Color(0xFF355E42);
  
  // Custom CTA Brand Accent & Button Shadows
  static const Color primaryAccent = Color(0xFF639A74);
  static const Color primaryShadow = Color(0xFF2C4C3B);
  static const Color secondaryShadow = Color(0xFF2C557D);
  static const Color errorShadow = Color(0xFF991B1B);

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
  static const Color textTertiary = Color(0xFF6E6D6A); // WCAG AA 4.9:1 на #F8F8F6 (было #9B9A97, 2.65:1)
  static const Color textDark = Color(0xFF374151);

  // Borders & dividers
  static const Color divider = Color(0xFFEBEBEA);
  static const Color border = Color(0xFFD1D5DB);

  // States
  static const Color error = Color(0xFFDC2626); // WCAG AA 4.54:1 на #F8F8F6 (было #EF4444, 3.54:1)
  static const Color success = Color(0xFF10B981);
}