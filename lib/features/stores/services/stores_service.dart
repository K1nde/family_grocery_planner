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

  Future<SharedPreferences> _getPrefs() async {
    return prefs ??= await SharedPreferences.getInstance();
  }

  /// Сериализует кастомный магазин в строку для хранения в SharedPreferences / Firestore
  static String serializeStore(AppStore store) {
    if ((store.iconName == null || store.iconName == 'storefront') &&
        (store.customImagePath == null || store.customImagePath!.isEmpty)) {
      return store.name;
    }
    return jsonEncode({
      'name': store.name,
      'icon': store.iconName ?? 'storefront',
      if (store.customImagePath != null && store.customImagePath!.isNotEmpty)
        'imagePath': store.customImagePath,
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
        if (name.isNotEmpty) {
          return AppStore.custom(
            name,
            iconName: icon,
            customImagePath: imagePath,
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

  /// Возвращает полный список магазинов для семьи (стандартные + кастомные)
  List<AppStore> resolveAllStores({Family? family, List<String>? localCustomStores}) {
    final customStoresMap = <String, AppStore>{};

    // 1. Добавляем из семьи (если есть)
    if (family != null && family.customStores.isNotEmpty) {
      for (final s in family.customStores) {
        final clean = s.trim();
        if (clean.isNotEmpty) {
          final store = deserializeStore(clean);
          if (!_isStandardStoreName(store.name)) {
            customStoresMap[store.name.toLowerCase()] = store;
          }
        }
      }
    }

    // 2. Добавляем из локального хранилища
    if (localCustomStores != null) {
      for (final s in localCustomStores) {
        final clean = s.trim();
        if (clean.isNotEmpty) {
          final store = deserializeStore(clean);
          if (!_isStandardStoreName(store.name)) {
            customStoresMap[store.name.toLowerCase()] = store;
          }
        }
      }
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
    final cleanOld = oldName.trim().toLowerCase();
    final cleanNew = newName.trim();
    if (cleanNew.isEmpty) return currentCustomStores;

    final updated = currentCustomStores.map((s) {
      final store = deserializeStore(s);
      if (store.name.trim().toLowerCase() == cleanOld) {
        final updatedStore = AppStore.custom(
          cleanNew,
          iconName: newIconName ?? store.iconName,
          customImagePath: newCustomImagePath ?? store.customImagePath,
        );
        return serializeStore(updatedStore);
      }
      return s;
    }).toList();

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
