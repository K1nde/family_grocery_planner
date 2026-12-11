import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/shared_preferences_provider.dart';

const kWelcomeSeenPrefKey = 'pref_welcome_seen';

/// Хранит флаг того, видел ли пользователь экран приветствия до авторизации.
/// `null` означает, что значение ещё загружается из `SharedPreferences`.
class WelcomeSeenNotifier extends Notifier<bool?> {
  int _generation = 0;

  @override
  bool? build() {
    final preloaded = ref.read(sharedPreferencesProvider);
    if (preloaded != null) {
      return preloaded.getBool(kWelcomeSeenPrefKey) ?? false;
    }
    _load();
    return null;
  }

  Future<void> _load() async {
    final loadGen = _generation;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _generation != loadGen) return;
      state = prefs.getBool(kWelcomeSeenPrefKey) ?? false;
    } catch (_) {
      if (!ref.mounted || _generation != loadGen) return;
      state = false;
    }
  }

  Future<void> markSeen() async {
    _generation++;
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kWelcomeSeenPrefKey, true);
    } catch (_) {
      // Игнорируем ошибку записи, чтобы не блокировать переход к авторизации.
    }
  }

  Future<void> reset() async {
    _generation++;
    state = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(kWelcomeSeenPrefKey);
    } catch (_) {
      // Игнорируем ошибку очистки.
    }
  }
}

final welcomeSeenProvider = NotifierProvider<WelcomeSeenNotifier, bool?>(
  WelcomeSeenNotifier.new,
);
