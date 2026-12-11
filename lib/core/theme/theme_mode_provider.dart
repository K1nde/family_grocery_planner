import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import '../providers/shared_preferences_provider.dart';

/// Ключ хранения выбранного режима темы в [SharedPreferences].
const String themeModePrefKey = 'app_theme_mode';

/// Управляет режимом оформления приложения (`system`, `light`, `dark`)
/// с сохранением выбора между запусками.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  int _generation = 0;

  @override
  ThemeMode build() {
    final preloaded = ref.read(sharedPreferencesProvider);
    if (preloaded != null) {
      _generation++;
      final saved = preloaded.getString(themeModePrefKey);
      if (saved != null) {
        return _parseThemeMode(saved);
      }
      return ThemeMode.system;
    }
    unawaited(_load());
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(themeModePrefKey);
      if (generation != _generation || saved == null) return;
      final loaded = _parseThemeMode(saved);
      if (state != loaded) {
        state = loaded;
      }
    } catch (e, stack) {
      AppLogger.warning(
        'Failed to load saved theme mode preference',
        tag: 'ThemeModeNotifier',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _generation++;
    if (state != mode) {
      state = mode;
    }
    try {
      final prefs =
          ref.read(sharedPreferencesProvider) ??
          await SharedPreferences.getInstance();
      await prefs.setString(themeModePrefKey, _serializeThemeMode(mode));
    } catch (e, stack) {
      AppLogger.warning(
        'Failed to persist theme mode preference',
        tag: 'ThemeModeNotifier',
        error: e,
        stackTrace: stack,
      );
    }
  }

  static ThemeMode _parseThemeMode(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String _serializeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
