import 'package:flutter/material.dart';

abstract class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF4CAF50); // Green from the design 
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFD9F2E5);
  static const Color onPrimaryContainer = Color(0xFF0B3C25);
  static const Color primaryDark = Color(0xFF388E3C);

  // Secondary
  static const Color secondary = Color(0xFF3E6F9E);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFE3EEF7);
  static const Color onSecondaryContainer = Color(0xFF0D3450);
  // Backgrounds
  static const Color background = Color(0xF6F7F9FF);
  static const Color surface = Color(0xFFFFFFFF);

  // Surfaces
  static const Color onBackground = Color(0xFF1B1C1B);
  static const Color onSurface = Color(0xFF1B1C1B);
  static const Color surfaceVariant = Color(0xFFF1F3F2);
  static const Color onSurfaceVariant = Color(0xFF5A5D5B);
  static const Color outline = Color(0xFFD7DAD8);
  static const Color outlineVariant = Color(0xFFE3E6E4);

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
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);

    // Borders & dividers
  static const Color divider = Color(0xFFE5E7EB);
  static const Color border = Color(0xFFD1D5DB);

  // States
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);

}