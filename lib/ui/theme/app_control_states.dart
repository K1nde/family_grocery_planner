import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Единый набор интерактивных состояний для кнопок и полей ввода.
enum AppControlState {
  normal,
  hovered,
  focused,
  pressed,
  disabled,
  error,
  loading,
}

/// Утилиты разрешения визуальных состояний элементов управления.
abstract final class AppControlStates {
  /// Возвращает приоритетное состояние контрола на основе [WidgetState].
  ///
  /// Приоритет: `loading` > `disabled` > `error` > `pressed` > `hovered` > `focused` > `normal`.
  static AppControlState resolveControlState(
    Set<WidgetState> states, {
    bool isLoading = false,
    bool hasError = false,
  }) {
    if (isLoading) return AppControlState.loading;
    if (states.contains(WidgetState.disabled)) return AppControlState.disabled;
    if (hasError || states.contains(WidgetState.error)) {
      return AppControlState.error;
    }
    if (states.contains(WidgetState.pressed)) return AppControlState.pressed;
    if (states.contains(WidgetState.hovered)) return AppControlState.hovered;
    if (states.contains(WidgetState.focused)) return AppControlState.focused;
    return AppControlState.normal;
  }

  /// Цвет иконок (префикса/суффикса) внутри поля ввода в зависимости от состояния.
  static Color resolveInputIconColor(
    Set<WidgetState> states, {
    AppThemeColors? palette,
  }) {
    if (states.contains(WidgetState.disabled)) {
      return palette?.disabledForeground ?? AppColors.disabledForeground;
    }
    if (states.contains(WidgetState.error)) {
      return palette?.error ?? AppColors.error;
    }
    if (states.contains(WidgetState.focused)) {
      return palette?.textPrimary ?? AppColors.textPrimary;
    }
    if (states.contains(WidgetState.hovered)) {
      return palette?.textSecondary ?? AppColors.textSecondary;
    }
    return palette?.textTertiary ?? AppColors.textTertiary;
  }

  /// Строит подчёркивание для поля ввода в стиле Notion.
  static InputBorder resolveUnderlineBorder({
    required Color color,
    double width = 1.0,
  }) {
    return UnderlineInputBorder(
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
