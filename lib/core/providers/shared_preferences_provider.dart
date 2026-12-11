import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Синхронно доступный экземпляр [SharedPreferences], прогретый в `main()`
/// параллельно с инициализацией Firebase. В тестах по умолчанию `null`
/// (провайдеры мягко откатываются к асинхронному `SharedPreferences.getInstance()`).
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);
