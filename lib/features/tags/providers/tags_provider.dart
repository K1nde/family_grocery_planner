import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../family/presentation/providers/family_providers.dart';
import '../../items/providers/items_providers.dart';
import '../models/item_tag.dart';
import '../services/tags_service.dart';

bool get _isFirebaseInitialized => Firebase.apps.isNotEmpty;

/// Провайдер экземпляра сервиса тегов
final tagsServiceProvider = Provider<TagsService>((ref) {
  final familyRepo =
      _isFirebaseInitialized ? ref.watch(familyRepositoryProvider) : null;
  return TagsService(familyRepository: familyRepo);
});

/// Нотификатор управления пользовательскими тегами семьи
class CustomTagsNotifier extends Notifier<List<ItemTag>> {
  int _initGeneration = 0;

  @override
  List<ItemTag> build() {
    final familyAsync =
        _isFirebaseInitialized ? ref.watch(currentFamilyProvider) : null;
    final family = familyAsync?.value;
    final isFamilyLoading = _isFirebaseInitialized &&
        (familyAsync == null ||
            (familyAsync.isLoading && !familyAsync.hasValue));
    final canSeedDefaults =
        !_isFirebaseInitialized || (!isFamilyLoading && family != null);
    final familyTagsRaw = family?.customTags ?? [];
    final parsed = <ItemTag>[];
    for (final raw in familyTagsRaw) {
      final tag = ItemTag.fromRaw(raw);
      if (tag != null) parsed.add(tag);
    }
    _init(parsed, canSeedDefaults: canSeedDefaults);
    return parsed;
  }

  Future<void> _init(
    List<ItemTag> familyTags, {
    required bool canSeedDefaults,
  }) async {
    final generation = ++_initGeneration;
    final service = ref.read(tagsServiceProvider);
    final localRaw = await service.getLocalCustomTags();
    if (generation != _initGeneration) return;

    final mapById = <String, ItemTag>{};
    for (final raw in localRaw) {
      final tag = ItemTag.fromRaw(raw);
      if (tag != null && tag.id.isNotEmpty) {
        mapById[tag.id] = tag;
      }
    }
    for (final t in familyTags) {
      if (t.id.isNotEmpty) {
        mapById.putIfAbsent(t.id, () => t);
      }
    }

    if (mapById.isEmpty && canSeedDefaults) {
      final alreadySeeded = await service.hasSeededDefaultTags();
      if (generation != _initGeneration) return;
      if (!alreadySeeded) {
        final seeded = await service.seedDefaultTags(
          locale: ref.read(localeProvider),
          familyId: _resolveFamilyId(),
        );
        if (generation != _initGeneration) return;
        state = seeded;
        return;
      }
    } else if (mapById.isNotEmpty) {
      await service.markDefaultTagsSeeded();
      if (generation != _initGeneration) return;
    }

    state = mapById.values.toList();
  }

  String? _resolveFamilyId() {
    if (!_isFirebaseInitialized) return null;
    final family = ref.read(currentFamilyProvider).value;
    final activeListFamilyId = ref.read(activeShoppingListProvider)?.familyId;
    return family?.id ??
        ref.read(currentFamilyIdProvider) ??
        (activeListFamilyId != null && activeListFamilyId.isNotEmpty
            ? activeListFamilyId
            : null);
  }

  /// Добавляет новый тег
  Future<bool> addTag(String name, int colorValue) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;

    _initGeneration++;
    final service = ref.read(tagsServiceProvider);
    final familyId = _resolveFamilyId();

    final updated = await service.addTag(
      name: cleanName,
      colorValue: colorValue,
      familyId: familyId,
      currentTags: state,
    );

    state = updated;
    return true;
  }

  /// Удаляет тег по id
  Future<void> deleteTag(String tagId) async {
    _initGeneration++;
    final service = ref.read(tagsServiceProvider);
    final familyId = _resolveFamilyId();

    final updated = await service.deleteTag(
      tagId: tagId,
      familyId: familyId,
      currentTags: state,
    );

    state = updated;
  }

  /// Обновляет тег
  Future<void> updateTag(ItemTag updatedTag) async {
    _initGeneration++;
    final service = ref.read(tagsServiceProvider);
    final familyId = _resolveFamilyId();
    final itemsRepo =
        _isFirebaseInitialized ? ref.read(itemsRepositoryProvider) : null;

    final updated = await service.updateTag(
      updatedTag: updatedTag,
      familyId: familyId,
      currentTags: state,
    );

    state = updated;

    if (itemsRepo != null && familyId != null && familyId.isNotEmpty) {
      final syncedTag =
          updated.where((t) => t.id == updatedTag.id).firstOrNull ?? updatedTag;
      try {
        await itemsRepo.updateItemsTag(
          familyId: familyId,
          tagId: syncedTag.id,
          newName: syncedTag.name,
          newColor: syncedTag.colorValue,
        );
      } catch (_) {}
    }
  }
}

/// Провайдер списка пользовательских тегов
final customTagsProvider =
    NotifierProvider<CustomTagsNotifier, List<ItemTag>>(CustomTagsNotifier.new);
