import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../models/family.dart';
import '../../family/presentation/providers/family_providers.dart';
import '../../items/providers/items_providers.dart';
import '../models/item_tag.dart';
import '../services/tags_service.dart';

/// Провайдер экземпляра сервиса тегов
final tagsServiceProvider = Provider<TagsService>((ref) {
  final syncEnabled = ref.watch(familySyncEnabledProvider);
  final familyRepo = syncEnabled ? ref.watch(familyRepositoryProvider) : null;
  return TagsService(familyRepository: familyRepo);
});

@immutable
class FamilyTagsSlice {
  const FamilyTagsSlice({
    required this.hasFamilyData,
    required this.canSeedDefaults,
    required this.customTags,
  });

  final bool hasFamilyData;
  final bool canSeedDefaults;
  final List<String> customTags;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyTagsSlice &&
          runtimeType == other.runtimeType &&
          hasFamilyData == other.hasFamilyData &&
          canSeedDefaults == other.canSeedDefaults &&
          listEquals(customTags, other.customTags);

  @override
  int get hashCode =>
      Object.hash(hasFamilyData, canSeedDefaults, Object.hashAll(customTags));
}

FamilyTagsSlice selectFamilyTagsSlice(AsyncValue<Family?> familyAsync) {
  final family = familyAsync.value;
  final isFamilyLoading = familyAsync.isLoading && !familyAsync.hasValue;
  return FamilyTagsSlice(
    hasFamilyData: family != null,
    canSeedDefaults: !isFamilyLoading && family != null,
    customTags: family?.customTags ?? const <String>[],
  );
}

/// Нотификатор управления пользовательскими тегами семьи
class CustomTagsNotifier extends Notifier<List<ItemTag>> {
  int _initGeneration = 0;

  @override
  List<ItemTag> build() {
    final syncEnabled = ref.watch(familySyncEnabledProvider);
    final slice = syncEnabled
        ? ref.watch(currentFamilyProvider.select(selectFamilyTagsSlice))
        : const FamilyTagsSlice(
            hasFamilyData: false,
            canSeedDefaults: true,
            customTags: <String>[],
          );
    final parsed = <ItemTag>[];
    for (final raw in slice.customTags) {
      final tag = ItemTag.fromRaw(raw);
      if (tag != null) parsed.add(tag);
    }
    _init(
      parsed,
      hasFamilyData: slice.hasFamilyData,
      canSeedDefaults: slice.canSeedDefaults,
    );
    return parsed;
  }

  List<ItemTag> _deduplicateTagsById(Iterable<ItemTag> tags) {
    final mapById = <String, ItemTag>{};
    for (final t in tags) {
      if (t.id.isNotEmpty) {
        mapById[t.id] = t;
      }
    }
    return mapById.values.toList();
  }

  Future<void> _init(
    List<ItemTag> familyTags, {
    required bool hasFamilyData,
    required bool canSeedDefaults,
  }) async {
    final generation = ++_initGeneration;
    final service = ref.read(tagsServiceProvider);

    if (hasFamilyData) {
      final authoritative = _deduplicateTagsById(familyTags);
      if (authoritative.isNotEmpty) {
        await service.saveLocalCustomTags(
          authoritative.map((t) => t.toJson()).toList(),
        );
        if (!ref.mounted || generation != _initGeneration) return;
        state = authoritative;
        return;
      }

      final alreadySeeded = await service.hasSeededDefaultTags();
      if (!ref.mounted || generation != _initGeneration) return;
      if (!alreadySeeded && canSeedDefaults) {
        final seeded = await service.seedDefaultTags(
          locale: ref.read(localeProvider),
          familyId: _resolveFamilyId(),
        );
        if (!ref.mounted || generation != _initGeneration) return;
        state = seeded;
        return;
      }

      await service.saveLocalCustomTags(const <String>[]);
      if (!ref.mounted || generation != _initGeneration) return;
      state = const <ItemTag>[];
      return;
    }

    final localRaw = await service.getLocalCustomTags();
    if (!ref.mounted || generation != _initGeneration) return;

    final mapById = <String, ItemTag>{};
    for (final raw in localRaw) {
      final tag = ItemTag.fromRaw(raw);
      if (tag != null && tag.id.isNotEmpty) {
        mapById[tag.id] = tag;
      }
    }

    if (mapById.isEmpty && canSeedDefaults) {
      final alreadySeeded = await service.hasSeededDefaultTags();
      if (!ref.mounted || generation != _initGeneration) return;
      if (!alreadySeeded) {
        final seeded = await service.seedDefaultTags(
          locale: ref.read(localeProvider),
          familyId: _resolveFamilyId(),
        );
        if (!ref.mounted || generation != _initGeneration) return;
        state = seeded;
        return;
      }
    } else if (mapById.isNotEmpty) {
      await service.markDefaultTagsSeeded();
      if (!ref.mounted || generation != _initGeneration) return;
    }

    state = mapById.values.toList();
  }

  String? _resolveFamilyId() {
    if (!ref.read(familySyncEnabledProvider)) return null;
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
    if (!ref.mounted) return true;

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
    if (!ref.mounted) return;

    state = updated;
  }

  /// Обновляет тег
  Future<void> updateTag(ItemTag updatedTag) async {
    _initGeneration++;
    final service = ref.read(tagsServiceProvider);
    final familyId = _resolveFamilyId();
    final itemsRepo =
        ref.read(familySyncEnabledProvider) ? ref.read(itemsRepositoryProvider) : null;

    final updated = await service.updateTag(
      updatedTag: updatedTag,
      familyId: familyId,
      currentTags: state,
    );

    if (ref.mounted) {
      state = updated;
    }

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

/// Кэшированная карта тегов по `id` для O(1) доступа без линейного перебора списка.
final tagsByIdProvider = Provider<Map<String, ItemTag>>((ref) {
  final tags = ref.watch(customTagsProvider);
  return Map<String, ItemTag>.unmodifiable({
    for (final tag in tags) tag.id: tag,
  });
});
