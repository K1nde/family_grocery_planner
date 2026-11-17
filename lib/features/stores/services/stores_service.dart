import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  static const String _renamesPrefKey = 'pref_store_renames';

  Future<SharedPreferences> _getPrefs() async {
    return prefs ??= await SharedPreferences.getInstance();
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

  /// Сохраняет кастомные магазины локально в SharedPreferences
  Future<void> saveLocalCustomStores(List<String> stores) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setStringList(_prefKey, stores);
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

  /// Возвращает полный список магазинов для семьи (стандартные + кастомные)
  List<AppStore> resolveAllStores({Family? family, List<String>? localCustomStores}) {
    final localStoresList = <AppStore>[];
    final localLowerNames = <String>{};
    final allLocalAliases = <String>{};

    if (localCustomStores != null) {
      for (final s in localCustomStores) {
        final clean = s.trim();
        if (clean.isNotEmpty) {
          final store = deserializeStore(clean);
          if (!_isStandardStoreName(store.name)) {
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
          if (!_isStandardStoreName(store.name)) {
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

    final result = <AppStore>[
      ...AppStore.defaultStores,
      ...customStoresMap.values,
    ];

    return result;
  }

  /// Добавляет новый кастомный магазин
  Future<List<String>> addCustomStore(
    String name, {
    String? iconName,
    String? customImagePath,
    String? familyId,
    List<String> currentCustomStores = const [],
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return currentCustomStores;

    // Проверяем, не является ли стандартным
    if (_isStandardStoreName(cleanName)) {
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
        debugPrint('⚠️ [StoresService] Failed to sync custom stores to Firestore: $e');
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
        debugPrint('⚠️ [StoresService] Failed to sync custom stores deletion: $e');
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
          customImagePath: newCustomImagePath ?? store.customImagePath,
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
        debugPrint('⚠️ [StoresService] Failed to sync custom stores rename: $e');
      }
    }

    return updated;
  }

  static bool _isStandardStoreName(String name) {
    final lower = name.trim().toLowerCase();
    return lower == 'walmart' ||
        lower == 'kroger' ||
        lower == 'other' ||
        lower == 'другой';
  }
}
