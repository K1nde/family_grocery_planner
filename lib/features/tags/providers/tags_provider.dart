import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/providers/family_providers.dart';
import '../models/item_tag.dart';
import '../services/tags_service.dart';

/// Провайдер экземпляра сервиса тегов
final tagsServiceProvider = Provider<TagsService>((ref) {
  final familyRepo = ref.watch(familyRepositoryProvider);
  return TagsService(familyRepository: familyRepo);
});

/// Нотификатор управления пользовательскими тегами семьи
class CustomTagsNotifier extends Notifier<List<ItemTag>> {
  @override
  List<ItemTag> build() {
    final family = ref.watch(currentFamilyProvider).value;
    final familyTagsRaw = family?.customTags ?? [];
    final parsed = <ItemTag>[];
    for (final raw in familyTagsRaw) {
      final tag = ItemTag.fromRaw(raw);
      if (tag != null) parsed.add(tag);
    }
    _init(parsed);
    return parsed;
  }

  Future<void> _init(List<ItemTag> familyTags) async {
    final service = ref.read(tagsServiceProvider);
    final localRaw = await service.getLocalCustomTags();

    final map = <String, ItemTag>{};
    for (final t in familyTags) {
      final key = t.name.trim().toLowerCase();
      if (key.isNotEmpty) map[key] = t;
    }
    for (final raw in localRaw) {
      final tag = ItemTag.fromRaw(raw);
      if (tag != null) {
        final key = tag.name.trim().toLowerCase();
        if (key.isNotEmpty && !map.containsKey(key)) {
          map[key] = tag;
        }
      }
    }
    state = map.values.toList();
  }

  /// Добавляет новый тег
  Future<bool> addTag(String name, int colorValue) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;

    final service = ref.read(tagsServiceProvider);
    final family = ref.read(currentFamilyProvider).value;
    final familyId = family?.id;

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
    final service = ref.read(tagsServiceProvider);
    final family = ref.read(currentFamilyProvider).value;
    final familyId = family?.id;

    final updated = await service.deleteTag(
      tagId: tagId,
      familyId: familyId,
      currentTags: state,
    );

    state = updated;
  }

  /// Обновляет тег
  Future<void> updateTag(ItemTag updatedTag) async {
    final service = ref.read(tagsServiceProvider);
    final family = ref.read(currentFamilyProvider).value;
    final familyId = family?.id;

    final updated = await service.updateTag(
      updatedTag: updatedTag,
      familyId: familyId,
      currentTags: state,
    );

    state = updated;
  }
}

/// Провайдер списка пользовательских тегов
final customTagsProvider =
    NotifierProvider<CustomTagsNotifier, List<ItemTag>>(CustomTagsNotifier.new);
