import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/features/tags/services/tags_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TagsService Starter Tags Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('buildDefaultTags(ru) возвращает 5 русских тегов не длиннее 8 символов', () {
      final tags = TagsService.buildDefaultTags(locale: const Locale('ru'));
      expect(tags.length, 5);
      expect(
        tags.map((t) => t.name).toList(),
        ['Срочно', 'Молочка', 'Овощи', 'Выпечка', 'Дом'],
      );
      for (final tag in tags) {
        expect(tag.name.length, lessThanOrEqualTo(8));
      }
    });

    test('buildDefaultTags(en) возвращает 5 английских тегов не длиннее 8 символов', () {
      final tags = TagsService.buildDefaultTags(locale: const Locale('en'));
      expect(tags.length, 5);
      expect(
        tags.map((t) => t.name).toList(),
        ['Urgent', 'Dairy', 'Produce', 'Bakery', 'Home'],
      );
      for (final tag in tags) {
        expect(tag.name.length, lessThanOrEqualTo(8));
      }
    });

    test('seedDefaultTags использует сохранённую локаль при отсутствии переданной', () async {
      SharedPreferences.setMockInitialValues({
        'app_selected_locale': 'en',
      });
      final service = TagsService();

      final seeded = await service.seedDefaultTags();
      expect(seeded.map((t) => t.name).toList(), [
        'Urgent',
        'Dairy',
        'Produce',
        'Bakery',
        'Home',
      ]);
      expect(await service.hasSeededDefaultTags(), isTrue);
    });

    test('CustomTagsNotifier засевает стартовые теги, позволяет редактировать, добавлять и удалять все без повторного засева', () async {
      SharedPreferences.setMockInitialValues({
        'app_selected_locale': 'ru',
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(customTagsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      var tags = container.read(customTagsProvider);
      expect(
        tags.map((t) => t.name).toList(),
        ['Срочно', 'Молочка', 'Овощи', 'Выпечка', 'Дом'],
      );

      // Можно добавить свой тег и обновить предустановленный
      await container.read(customTagsProvider.notifier).addTag('Специи', 0xFF787774);
      final urgent = container
          .read(customTagsProvider)
          .firstWhere((t) => t.id == 'preset_urgent');
      await container
          .read(customTagsProvider.notifier)
          .updateTag(urgent.copyWith(name: 'Важно'));

      tags = container.read(customTagsProvider);
      expect(tags.any((t) => t.name == 'Важно'), isTrue);
      expect(tags.any((t) => t.name == 'Специи'), isTrue);

      // Удаляем все теги
      for (final tag in List<ItemTag>.from(tags)) {
        await container.read(customTagsProvider.notifier).deleteTag(tag.id);
      }
      expect(container.read(customTagsProvider), isEmpty);

      // Повторное создание контейнера (перезапуск) не засевает стартовые теги заново
      final restarted = ProviderContainer();
      addTearDown(restarted.dispose);
      restarted.read(customTagsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(restarted.read(customTagsProvider), isEmpty);
    });
  });
}
