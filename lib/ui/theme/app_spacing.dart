import 'package:flutter/material.dart';

/// Централизованная 4px сетка отступов приложения (Notion spacing grid).
abstract class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double screenPadding = 20;

  /// Максимальная ширина одноколоночного контента на планшетах / в ландшафтной ориентации (стиль Notion).
  static const double maxContentWidth = 680.0;

  /// Проверяет, является ли экран компактным (ширина <= 360dp, например Asus X008D 720p)
  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= 360;

  /// Возвращает адаптивный отступ экрана (12dp на компактных экранах, 16dp на стандартных)
  static double getScreenPadding(BuildContext context) =>
      isCompact(context) ? 12.0 : 16.0;
}
