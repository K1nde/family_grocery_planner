import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../family/data/family_repository.dart';
import '../models/item_tag.dart';

/// Сервис управления пользовательскими тегами товаров (в Firestore и локально).
class TagsService {
  TagsService({
    this.familyRepository,
    this.prefs,
  });

  final FamilyRepository? familyRepository;
  SharedPreferences? prefs;

  static const String _prefKey = 'pref_custom_tags';

  Future<SharedPreferences> _getPrefs() async {
    return prefs ??= await SharedPreferences.getInstance();
  }

  /// Загружает локально сохранённые теги
  Future<List<String>> getLocalCustomTags() async {
    try {
      final p = await _getPrefs();
      final list = p.getStringList(_prefKey);
      return list ?? [];
    } catch (e) {
      debugPrint('⚠️ Error loading local tags: $e');
      return [];
    }
  }

  /// Сохраняет список тегов локально
  Future<void> saveLocalCustomTags(List<String> rawTags) async {
    try {
      final p = await _getPrefs();
      await p.setStringList(_prefKey, rawTags);
    } catch (e) {
      debugPrint('⚠️ Error saving local tags: $e');
    }
  }

  /// Добавляет новый тег
  Future<List<ItemTag>> addTag({
    required String name,
    required int colorValue,
    String? familyId,
    required List<ItemTag> currentTags,
  }) async {
    final cleanName = name.trim();
    final safeName = cleanName.length > 10 ? cleanName.substring(0, 10) : cleanName;
    if (safeName.isEmpty) return currentTags;

    // Проверяем на дубликат по имени без учета регистра
    final exists = currentTags.any(
      (t) => t.name.trim().toLowerCase() == safeName.toLowerCase(),
    );
    if (exists) return currentTags;

    final newTag = ItemTag(
      id: 'tag_${DateTime.now().millisecondsSinceEpoch}',
      name: safeName,
      colorValue: colorValue,
    );

    final updated = [...currentTags, newTag];
    await _persist(updated, familyId);
    return updated;
  }

  /// Удаляет тег по id
  Future<List<ItemTag>> deleteTag({
    required String tagId,
    String? familyId,
    required List<ItemTag> currentTags,
  }) async {
    final updated = currentTags.where((t) => t.id != tagId).toList();
    await _persist(updated, familyId);
    return updated;
  }

  /// Обновляет существующий тег (имя, цвет)
  Future<List<ItemTag>> updateTag({
    required ItemTag updatedTag,
    String? familyId,
    required List<ItemTag> currentTags,
  }) async {
    final cleanName = updatedTag.name.trim();
    final safeName = cleanName.length > 10 ? cleanName.substring(0, 10) : cleanName;

    final updated = currentTags.map((t) {
      if (t.id == updatedTag.id) {
        return updatedTag.copyWith(name: safeName);
      }
      return t;
    }).toList();

    await _persist(updated, familyId);
    return updated;
  }

  Future<void> _persist(List<ItemTag> tags, String? familyId) async {
    final rawList = tags.map((t) => t.toJson()).toList();
    await saveLocalCustomTags(rawList);

    if (familyId != null && familyId.isNotEmpty && familyRepository != null) {
      try {
        await familyRepository!.updateCustomTags(familyId, rawList);
      } catch (e) {
        debugPrint('⚠️ Error syncing tags to Firestore: $e');
      }
    }
  }
}
