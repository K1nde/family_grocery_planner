import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/family/data/family_repository.dart';
import '../../features/family/presentation/providers/family_providers.dart';
import '../../models/family.dart';
import '../providers/shared_preferences_provider.dart';
import 'app_currency.dart';

const String currencyPrefKey = 'app_selected_currency';

/// Предоставляет текущую семью для синхронизации валюты с Firestore.
/// Переопределяется в тестах.
final familyCurrencyFamilyProvider = Provider<Family?>((ref) {
  if (Firebase.apps.isEmpty) return null;
  return ref.watch(currentFamilyProvider).value;
});

/// Предоставляет репозиторий семьи для сохранения выбранной валюты в Firestore.
/// Переопределяется в тестах.
final familyCurrencyRepositoryProvider = Provider<FamilyRepository?>((ref) {
  if (Firebase.apps.isEmpty) return null;
  return ref.watch(familyRepositoryProvider);
});

/// Провайдер выбранной валюты (синхронизируется через `families/{id}.currency`
/// с локальным офлайн-кэшем в `SharedPreferences`).
final currencyProvider = NotifierProvider<CurrencyNotifier, AppCurrency>(
  CurrencyNotifier.new,
);

/// Управляет выбором, синхронизацией на уровне семьи и локальным кэшем валюты.
class CurrencyNotifier extends Notifier<AppCurrency> {
  bool _hasExplicitChange = false;
  int _loadGeneration = 0;

  @override
  AppCurrency build() {
    _hasExplicitChange = false;
    final family = ref.watch(familyCurrencyFamilyProvider);
    final familyCurrencyCode = family?.currency?.trim();
    if (familyCurrencyCode != null && familyCurrencyCode.isNotEmpty) {
      _loadGeneration++;
      final resolved = AppCurrency.fromCode(familyCurrencyCode);
      unawaited(_cacheLocalCurrency(resolved));
      return resolved;
    }

    final preloaded = ref.read(sharedPreferencesProvider);
    if (preloaded != null) {
      final code = preloaded.getString(currencyPrefKey);
      if (code != null && code.isNotEmpty) {
        return AppCurrency.fromCode(code);
      }
      return AppCurrency.usd;
    }

    _loadSavedCurrency();
    return AppCurrency.usd;
  }

  Future<void> _loadSavedCurrency() async {
    final generation = ++_loadGeneration;
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(currencyPrefKey);
      if (generation != _loadGeneration || _hasExplicitChange) return;
      final currentFamilyCurrency =
          ref.read(familyCurrencyFamilyProvider)?.currency?.trim();
      if (currentFamilyCurrency != null && currentFamilyCurrency.isNotEmpty) {
        return;
      }
      if (code != null && code.isNotEmpty) {
        state = AppCurrency.fromCode(code);
      }
    } catch (_) {
      // Игнорируем ошибку чтения SharedPreferences или завершения контейнера.
    }
  }

  Future<void> _cacheLocalCurrency(AppCurrency currency) async {
    try {
      final prefs =
          ref.read(sharedPreferencesProvider) ??
          await SharedPreferences.getInstance();
      await prefs.setString(currencyPrefKey, currency.code);
    } catch (_) {
      // Игнорируем ошибку сохранения в SharedPreferences.
    }
  }

  Future<void> setCurrency(AppCurrency currency) async {
    _hasExplicitChange = true;
    _loadGeneration++;
    state = currency;
    await _cacheLocalCurrency(currency);

    final family = ref.read(familyCurrencyFamilyProvider);
    final repo = ref.read(familyCurrencyRepositoryProvider);
    if (family != null && repo != null) {
      try {
        await repo.updateCurrency(family.id, currency.code);
      } catch (_) {
        // Ошибки сети не блокируют локальный отклик; синхронизация повторится при сети.
      }
    }
  }
}

/// Распространяет выбранную валюту вниз по дереву виджетов
/// для Stateless/Stateful виджетов без прямой зависимости от ProviderScope.
class AppCurrencyScope extends InheritedWidget {
  const AppCurrencyScope({
    super.key,
    required this.currency,
    required super.child,
  });

  final AppCurrency currency;

  static AppCurrency of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<AppCurrencyScope>()
            ?.currency ??
        AppCurrency.usd;
  }

  @override
  bool updateShouldNotify(AppCurrencyScope oldWidget) =>
      currency != oldWidget.currency;
}
