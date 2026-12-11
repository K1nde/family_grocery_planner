import 'dart:convert';
import 'dart:ui' show Locale, PlatformDispatcher;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/logging/app_logger.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/family.dart';
import '../../family/data/family_repository.dart';
import '../models/app_store.dart';

/// Сервис управления магазинами (стандартными и пользовательскими).
class StoresService {
  StoresService({
    this.familyRepository,
    this.prefs,
  });

  final FamilyRepository? familyRepository;
  SharedPreferences? prefs;

  static const String _prefKey = 'pref_custom_stores';
  static const String _seededPrefKey = 'pref_stores_seeded';
  static const String _renamesPrefKey = 'pref_store_renames';
  static const String _localePrefKey = 'app_selected_locale';

  /// Базовый список предустановленных магазинов (EN).
  static const List<String> defaultStoreNames = [
    'Walmart',
    'Kroger',
    'Target',
    'Costco',
    'Aldi',
    'Publix',
    'Safeway',
  ];

  Future<SharedPreferences> _getPrefs() async {
    return prefs ??= await SharedPreferences.getInstance();
  }

  /// Определяет эффективную локаль (выбранная в приложении -> сохранённая -> системная).
  static Locale resolveEffectiveLocale({
    Locale? selectedLocale,
    String? savedLocaleCode,
  }) {
    final code = selectedLocale?.languageCode ??
        (savedLocaleCode != null && savedLocaleCode.isNotEmpty
            ? savedLocaleCode
            : PlatformDispatcher.instance.locale.languageCode);
    return Locale(code == 'ru' ? 'ru' : 'en');
  }

  /// Возвращает предустановленный список крупных сетей для указанной локали.
  static List<String> buildDefaultStoreNames({
    Locale? locale,
    String? savedLocaleCode,
  }) {
    final effective = resolveEffectiveLocale(
      selectedLocale: locale,
      savedLocaleCode: savedLocaleCode,
    );
    final l10n = lookupAppLocalizations(effective);
    if (effective.languageCode == 'ru') {
      return [
        l10n.defaultStoreMagnit,
        l10n.defaultStoreLenta,
        l10n.defaultStoreVkusVill,
        l10n.defaultStoreAuchan,
        l10n.defaultStoreDixy,
        l10n.defaultStoreOkey,
      ];
    }
    return [
      l10n.defaultStoreWalmart,
      l10n.defaultStoreKroger,
      l10n.defaultStoreTarget,
      l10n.defaultStoreCostco,
      l10n.defaultStoreAldi,
      l10n.defaultStorePublix,
      l10n.defaultStoreSafeway,
    ];
  }

  /// Асинхронно разрешает предустановленные магазины с учётом сохранённого языка.
  Future<List<String>> resolveDefaultStoreNames({Locale? locale}) async {
    String? savedLocaleCode;
    if (locale == null) {
      try {
        final prefs = await _getPrefs();
        savedLocaleCode = prefs.getString(_localePrefKey);
      } catch (_) {}
    }
    return buildDefaultStoreNames(
      locale: locale,
      savedLocaleCode: savedLocaleCode,
    );
  }

  /// Сериализует кастомный магазин в строку для хранения в SharedPreferences / Firestore
  static String serializeStore(AppStore store) {
    if ((store.iconName == null || store.iconName == 'storefront') &&
        (store.customImagePath == null || store.customImagePath!.isEmpty) &&
        store.aliases.isEmpty) {
      return store.name;
    }
    return jsonEncode({
      'name': store.name,
      'icon': store.iconName ?? 'storefront',
      if (store.customImagePath != null && store.customImagePath!.isNotEmpty)
        'imagePath': store.customImagePath,
      if (store.aliases.isNotEmpty) 'aliases': store.aliases,
    });
  }

  /// Десериализует кастомный магазин из строки
  static AppStore deserializeStore(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final map = jsonDecode(trimmed) as Map<String, dynamic>;
        final name = map['name'] as String? ?? '';
        final icon = map['icon'] as String? ?? 'storefront';
        final imagePath = map['imagePath'] as String?;
        final rawAliases = map['aliases'];
        final aliases = rawAliases is List
            ? rawAliases.map((e) => e.toString()).toList()
            : const <String>[];
        if (name.isNotEmpty) {
          return AppStore.custom(
            name,
            iconName: icon,
            customImagePath: imagePath,
            aliases: aliases,
          );
        }
      } catch (_) {}
    }
    return AppStore.custom(trimmed);
  }

  /// Извлекает чистое имя магазина из сырой строки
  static String extractStoreName(String raw) {
    return deserializeStore(raw).name;
  }

  /// Загружает локально сохраненные кастомные магазины
  Future<List<String>> getLocalCustomStores() async {
    try {
      final prefs = await _getPrefs();
      final list = prefs.getStringList(_prefKey);
      if (list != null) {
        return list.where((s) => s.trim().isNotEmpty).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Проверяет, выполнялась ли уже первичная инициализация предустановленных магазинов.
  Future<bool> hasSeededDefaultStores() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_seededPrefKey) == true || prefs.containsKey(_prefKey);
    } catch (_) {
      return false;
    }
  }

  /// Помечает, что предустановленные магазины уже были инициализированы.
  Future<void> markDefaultStoresSeeded() async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_seededPrefKey, true);
    } catch (_) {}
  }

  /// Инициализирует список магазинов предустановленными значениями с учётом языка один раз.
  Future<List<String>> seedDefaultStores({
    Locale? locale,
    String? familyId,
  }) async {
    final seeded = await resolveDefaultStoreNames(locale: locale);
    await saveLocalCustomStores(seeded);

    final repo = familyRepository;
    if (familyId != null && familyId.isNotEmpty && repo != null) {
      try {
        await repo.updateCustomStores(familyId, seeded);
      } catch (e) {
        AppLogger.warning(
          'Failed to sync seeded stores to Firestore',
          tag: 'StoresService',
          error: e,
        );
      }
    }

    return seeded;
  }

  /// Сохраняет магазины локально в SharedPreferences и фиксирует флаг инициализации.
  Future<void> saveLocalCustomStores(List<String> stores) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setStringList(_prefKey, stores);
      await prefs.setBool(_seededPrefKey, true);
    } catch (_) {}
  }

  /// Загружает сохранённую карту переименований магазинов (`oldLower -> newName`).
  Future<Map<String, String>> getLocalStoreRenames() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_renamesPrefKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final result = <String, String>{};
        for (final entry in decoded.entries) {
          final k = entry.key.toString().trim().toLowerCase();
          final v = entry.value.toString().trim();
          if (k.isNotEmpty && v.isNotEmpty) {
            result[k] = v;
          }
        }
        return result;
      }
    } catch (_) {}
    return const {};
  }

  /// Сохраняет карту переименований магазинов локально в SharedPreferences.
  Future<void> saveLocalStoreRenames(Map<String, String> renames) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_renamesPrefKey, jsonEncode(renames));
    } catch (_) {}
  }

  /// Очищает локальный кеш магазинов и переименований (при выходе из аккаунта).
  Future<void> clearLocalCache() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_prefKey);
      await prefs.remove(_seededPrefKey);
      await prefs.remove(_renamesPrefKey);
    } catch (_) {}
  }

  /// Возвращает единый список магазинов для семьи.
  List<AppStore> resolveAllStores({Family? family, List<String>? localCustomStores}) {
    final localStoresList = <AppStore>[];
    final localLowerNames = <String>{};
    final allLocalAliases = <String>{};

    if (localCustomStores != null) {
      for (final s in localCustomStores) {
        final clean = s.trim();
        if (clean.isNotEmpty) {
          final store = deserializeStore(clean);
          if (!_isReservedStoreName(store.name)) {
            localStoresList.add(store);
            localLowerNames.add(store.name.toLowerCase());
            allLocalAliases.addAll(store.aliases);
          }
        }
      }
    }

    final customStoresMap = <String, AppStore>{};
    final extraAliasesForLocal = <String, Set<String>>{};

    // 1. Добавляем из семьи (если есть), пропуская переименованные локально версии
    if (family != null && family.customStores.isNotEmpty) {
      for (final s in family.customStores) {
        final clean = s.trim();
        if (clean.isNotEmpty) {
          final store = deserializeStore(clean);
          if (!_isReservedStoreName(store.name)) {
            final lower = store.name.toLowerCase();
            if (localLowerNames.contains(lower)) {
              extraAliasesForLocal
                  .putIfAbsent(lower, () => <String>{})
                  .addAll(store.aliases);
              continue;
            }
            if (allLocalAliases.contains(lower)) {
              for (final localStore in localStoresList) {
                if (localStore.aliases.contains(lower)) {
                  extraAliasesForLocal
                      .putIfAbsent(localStore.name.toLowerCase(), () => <String>{})
                      ..add(lower)
                      ..addAll(store.aliases);
                }
              }
              continue;
            }
            customStoresMap[lower] = store;
          }
        }
      }
    }

    // 2. Добавляем из локального хранилища с объединением алиасов
    for (final store in localStoresList) {
      final lower = store.name.toLowerCase();
      final mergedAliases = <String>{
        ...store.aliases,
        ...?extraAliasesForLocal[lower],
      };
      final existing = customStoresMap[lower];
      if (existing != null) {
        mergedAliases.addAll(existing.aliases);
      }
      final updatedStore = mergedAliases.length == store.aliases.length
          ? store
          : AppStore.custom(
              store.name,
              id: store.id,
              iconName: store.iconName,
              customImagePath: store.customImagePath,
              colorValue: store.colorValue,
              aliases: mergedAliases.toList(),
            );
      customStoresMap[lower] = updatedStore;
    }

    return customStoresMap.values.toList();
  }

  /// Добавляет новый магазин
  Future<List<String>> addCustomStore(
    String name, {
    String? iconName,
    String? customImagePath,
    String? familyId,
    List<String> currentCustomStores = const [],
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return currentCustomStores;

    // Запрещаем системные зарезервированные ключи
    if (_isReservedStoreName(cleanName)) {
      return currentCustomStores;
    }

    // Проверяем на дубликаты (без учета регистра)
    final exists = currentCustomStores.any(
      (s) => extractStoreName(s).toLowerCase() == cleanName.toLowerCase(),
    );
    if (exists) return currentCustomStores;

    final storeObj = AppStore.custom(
      cleanName,
      iconName: iconName,
      customImagePath: customImagePath,
    );
    final serialized = serializeStore(storeObj);
    final updated = List<String>.from(currentCustomStores)..add(serialized);

    // Если раньше этот магазин был переименован, убираем старое переименование
    final lowerName = cleanName.toLowerCase();
    final persistedRenames = await getLocalStoreRenames();
    if (persistedRenames.containsKey(lowerName)) {
      final nextRenames = Map<String, String>.from(persistedRenames)
        ..remove(lowerName);
      await saveLocalStoreRenames(nextRenames);
    }

    // Сохраняем локально
    await saveLocalCustomStores(updated);

    // Синхронизируем с Firestore
    final repo = familyRepository;
    if (familyId != null && familyId.isNotEmpty && repo != null) {
      try {
        await repo.updateCustomStores(familyId, updated);
      } catch (e) {
        AppLogger.warning(
          'Failed to sync custom stores to Firestore',
          tag: 'StoresService',
          error: e,
        );
      }
    }

    return updated;
  }

  /// Удаляет кастомный магазин
  Future<List<String>> deleteCustomStore(
    String name, {
    String? familyId,
    List<String> currentCustomStores = const [],
  }) async {
    final cleanName = name.trim().toLowerCase();
    final updated = currentCustomStores
        .where((s) => extractStoreName(s).toLowerCase() != cleanName)
        .toList();

    // Сохраняем локально
    await saveLocalCustomStores(updated);

    // Синхронизируем с Firestore
    final repo = familyRepository;
    if (familyId != null && familyId.isNotEmpty && repo != null) {
      try {
        await repo.updateCustomStores(familyId, updated);
      } catch (e) {
        AppLogger.warning(
          'Failed to sync custom stores deletion',
          tag: 'StoresService',
          error: e,
        );
      }
    }

    return updated;
  }

  /// Переименовывает кастомный магазин или обновляет его иконку/фото
  Future<List<String>> renameCustomStore({
    required String oldName,
    required String newName,
    String? newIconName,
    String? newCustomImagePath,
    bool clearCustomImage = false,
    String? familyId,
    List<String> currentCustomStores = const [],
  }) async {
    final cleanOld = extractStoreName(oldName).trim().toLowerCase();
    final cleanNew = extractStoreName(newName).trim();
    if (cleanNew.isEmpty) return currentCustomStores;
    final cleanNewLower = cleanNew.toLowerCase();

    final localStores = await getLocalCustomStores();
    final mergedRaw = <String>[...currentCustomStores];
    final existingNames = currentCustomStores
        .map((s) => deserializeStore(s).name.trim().toLowerCase())
        .toSet();
    for (final s in localStores) {
      final parsed = deserializeStore(s);
      final lower = parsed.name.trim().toLowerCase();
      if (lower.isNotEmpty && !existingNames.contains(lower)) {
        mergedRaw.add(s);
        existingNames.add(lower);
      }
    }

    final accumulatedAliases = <String>{cleanOld};
    var found = false;

    final updated = mergedRaw.map((s) {
      final store = deserializeStore(s);
      final storeLower = store.name.trim().toLowerCase();
      if (storeLower == cleanOld || store.aliases.contains(cleanOld)) {
        found = true;
        final nextAliases = <String>{
          ...store.aliases,
          storeLower,
          cleanOld,
        }..removeWhere((a) => a.isEmpty || a == cleanNewLower);
        accumulatedAliases.addAll(nextAliases);
        final updatedStore = AppStore.custom(
          cleanNew,
          iconName: newIconName ?? store.iconName,
          customImagePath: clearCustomImage
              ? null
              : (newCustomImagePath ?? store.customImagePath),
          colorValue: store.colorValue,
          aliases: nextAliases.toList(),
        );
        return serializeStore(updatedStore);
      }
      return s;
    }).toList();

    if (!found) {
      final createdStore = AppStore.custom(
        cleanNew,
        iconName: newIconName,
        customImagePath: newCustomImagePath,
        aliases: cleanOld.isNotEmpty && cleanOld != cleanNewLower
            ? [cleanOld]
            : const [],
      );
      updated.add(serializeStore(createdStore));
    }

    if (cleanOld != cleanNewLower) {
      final persistedRenames =
          Map<String, String>.from(await getLocalStoreRenames());
      for (final entry in persistedRenames.entries.toList()) {
        if (entry.value.trim().toLowerCase() == cleanOld) {
          if (entry.key == cleanNewLower) {
            persistedRenames.remove(entry.key);
          } else {
            persistedRenames[entry.key] = cleanNew;
          }
        }
      }
      persistedRenames.remove(cleanNewLower);
      for (final alias in accumulatedAliases) {
        if (alias.isNotEmpty && alias != cleanNewLower) {
          persistedRenames[alias] = cleanNew;
        }
      }
      await saveLocalStoreRenames(persistedRenames);
    }

    await saveLocalCustomStores(updated);

    final repo = familyRepository;
    if (familyId != null && familyId.isNotEmpty && repo != null) {
      try {
        await repo.updateCustomStores(familyId, updated);
      } catch (e) {
        AppLogger.warning(
          'Failed to sync custom stores rename',
          tag: 'StoresService',
          error: e,
        );
      }
    }

    return updated;
  }

  static bool _isReservedStoreName(String name) {
    final lower = name.trim().toLowerCase();
    return lower == 'other' ||
        lower == 'другой' ||
        lower == 'without_store';
  }
}
