import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/logging/app_logger.dart';

import '../../../l10n/app_localizations.dart';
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
  static const String _seededPrefKey = 'pref_tags_seeded';
  static const String _localePrefKey = 'app_selected_locale';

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

  /// Возвращает набор предустановленных стартовых тегов для текущей локали.
  static List<ItemTag> buildDefaultTags({
    Locale? locale,
    String? savedLocaleCode,
  }) {
    final l10n = lookupAppLocalizations(
      resolveEffectiveLocale(
        selectedLocale: locale,
        savedLocaleCode: savedLocaleCode,
      ),
    );
    return [
      ItemTag(
        id: 'preset_urgent',
        name: l10n.defaultTagUrgent,
        colorValue: 0xFFD44C47,
      ),
      ItemTag(
        id: 'preset_dairy',
        name: l10n.defaultTagDairy,
        colorValue: 0xFF337EA9,
      ),
      ItemTag(
        id: 'preset_produce',
        name: l10n.defaultTagProduce,
        colorValue: 0xFF448361,
      ),
      ItemTag(
        id: 'preset_bakery',
        name: l10n.defaultTagBakery,
        colorValue: 0xFFCB912F,
      ),
      ItemTag(
        id: 'preset_home',
        name: l10n.defaultTagHome,
        colorValue: 0xFF9065B0,
      ),
    ];
  }

  /// Проверяет, выполнялась ли уже первичная инициализация стартовых тегов.
  Future<bool> hasSeededDefaultTags() async {
    try {
      final p = await _getPrefs();
      return p.getBool(_seededPrefKey) == true || p.containsKey(_prefKey);
    } catch (_) {
      return false;
    }
  }

  /// Помечает, что стартовые теги уже были инициализированы.
  Future<void> markDefaultTagsSeeded() async {
    try {
      final p = await _getPrefs();
      await p.setBool(_seededPrefKey, true);
    } catch (_) {}
  }

  /// Инициализирует стартовые теги с учётом локали один раз и сохраняет их.
  Future<List<ItemTag>> seedDefaultTags({
    Locale? locale,
    String? familyId,
  }) async {
    String? savedLocaleCode;
    try {
      final p = await _getPrefs();
      savedLocaleCode = p.getString(_localePrefKey);
    } catch (_) {}

    final defaults = buildDefaultTags(
      locale: locale,
      savedLocaleCode: savedLocaleCode,
    );
    await _persist(defaults, familyId);
    return defaults;
  }

  /// Загружает локально сохранённые теги
  Future<List<String>> getLocalCustomTags() async {
    try {
      final p = await _getPrefs();
      final list = p.getStringList(_prefKey);
      return list ?? [];
    } catch (e) {
      AppLogger.warning(
        'Error loading local tags',
        tag: 'TagsService',
        error: e,
      );
      return [];
    }
  }

  /// Сохраняет список тегов локально и фиксирует флаг инициализации
  Future<void> saveLocalCustomTags(List<String> rawTags) async {
    try {
      final p = await _getPrefs();
      await p.setStringList(_prefKey, rawTags);
      await p.setBool(_seededPrefKey, true);
    } catch (e) {
      AppLogger.warning(
        'Error saving local tags',
        tag: 'TagsService',
        error: e,
      );
    }
  }

  /// Очищает локальный кеш пользовательских тегов (при выходе из аккаунта).
  Future<void> clearLocalCache() async {
    try {
      final p = await _getPrefs();
      await p.remove(_prefKey);
      await p.remove(_seededPrefKey);
    } catch (e) {
      AppLogger.warning(
        'Error clearing local tags',
        tag: 'TagsService',
        error: e,
      );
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
    final safeName = cleanName.length > 8 ? cleanName.substring(0, 8) : cleanName;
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
    final safeName = cleanName.length > 8 ? cleanName.substring(0, 8) : cleanName;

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
        AppLogger.warning(
          'Error syncing tags to Firestore',
          tag: 'TagsService',
          error: e,
        );
      }
    }
  }
}
