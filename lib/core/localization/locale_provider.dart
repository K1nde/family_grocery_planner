import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import '../providers/shared_preferences_provider.dart';

const String _localePrefKey = 'app_selected_locale';

/// Провайдер для управления текущей локалью приложения.
/// null означает использование системного языка устройства.
final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(
  LocaleNotifier.new,
);

class LocaleNotifier extends Notifier<Locale?> {
  int _generation = 0;

  @override
  Locale? build() {
    final preloaded = ref.read(sharedPreferencesProvider);
    if (preloaded != null) {
      _generation++;
      final code = preloaded.getString(_localePrefKey);
      if (code != null && code.isNotEmpty) {
        return Locale(code);
      }
      return null;
    }
    _loadSavedLocale();
    return null;
  }

  Future<void> _loadSavedLocale() async {
    final generation = ++_generation;
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_localePrefKey);
      if (generation != _generation) return;
      if (code != null && code.isNotEmpty) {
        state = Locale(code);
      }
    } catch (e, stack) {
      AppLogger.warning(
        'Failed to load saved locale preference',
        tag: 'LocaleNotifier',
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> setLocale(Locale? locale) async {
    _generation++;
    state = locale;
    try {
      final prefs =
          ref.read(sharedPreferencesProvider) ??
          await SharedPreferences.getInstance();
      if (locale == null) {
        await prefs.remove(_localePrefKey);
      } else {
        await prefs.setString(_localePrefKey, locale.languageCode);
      }
    } catch (e, stack) {
      AppLogger.warning(
        'Failed to persist locale preference',
        tag: 'LocaleNotifier',
        error: e,
        stackTrace: stack,
      );
    }
  }
}
