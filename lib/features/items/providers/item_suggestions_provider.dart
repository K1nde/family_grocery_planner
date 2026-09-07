import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/shopping_item.dart';
import '../utils/product_icon_resolver.dart';
import 'items_providers.dart';

/// Модель подсказки товара на основе истории семьи.
class ItemSuggestion {
  const ItemSuggestion({
    required this.name,
    required this.categoryInfo,
    this.storeKey = 'walmart',
    this.estimatedPrice,
    this.frequency = 1,
    this.lastUsedAt,
  });

  final String name;
  final ProductCategoryInfo categoryInfo;
  final String storeKey;
  final double? estimatedPrice;
  final int frequency;
  final DateTime? lastUsedAt;
}

/// Базовый список популярных товаров для подсказок, если у семьи ещё нет истории.
final List<ItemSuggestion> _defaultFamilyStaples = [
  ItemSuggestion(
    name: 'Молоко',
    categoryInfo: ProductIconResolver.resolve('Молоко'),
    storeKey: 'walmart',
  ),
  ItemSuggestion(
    name: 'Хлеб',
    categoryInfo: ProductIconResolver.resolve('Хлеб'),
    storeKey: 'kroger',
  ),
  ItemSuggestion(
    name: 'Яйца С0',
    categoryInfo: ProductIconResolver.resolve('Яйца'),
    storeKey: 'walmart',
  ),
  ItemSuggestion(
    name: 'Сыр Российский',
    categoryInfo: ProductIconResolver.resolve('Сыр'),
    storeKey: 'kroger',
  ),
  ItemSuggestion(
    name: 'Яблоки',
    categoryInfo: ProductIconResolver.resolve('Яблоки'),
    storeKey: 'walmart',
  ),
  ItemSuggestion(
    name: 'Бананы',
    categoryInfo: ProductIconResolver.resolve('Бананы'),
    storeKey: 'walmart',
  ),
  ItemSuggestion(
    name: 'Куриное филе',
    categoryInfo: ProductIconResolver.resolve('Курица'),
    storeKey: 'walmart',
  ),
  ItemSuggestion(
    name: 'Чай черный',
    categoryInfo: ProductIconResolver.resolve('Чай'),
    storeKey: 'kroger',
  ),
  ItemSuggestion(
    name: 'Кофе молотый',
    categoryInfo: ProductIconResolver.resolve('Кофе'),
    storeKey: 'walmart',
  ),
  ItemSuggestion(
    name: 'Макароны',
    categoryInfo: ProductIconResolver.resolve('Макароны'),
    storeKey: 'walmart',
  ),
];

/// Провайдер подсказок товаров для конкретной семьи на основе всей истории покупок.
final familyItemSuggestionsProvider =
    Provider.autoDispose.family<List<ItemSuggestion>, String>((ref, familyId) {
  if (familyId.isEmpty) {
    return _defaultFamilyStaples;
  }

  // Получаем текущие и исторические товары семьи
  final itemsAsync = ref.watch(itemsStreamProvider(familyId));
  final items = itemsAsync.value ?? <ShoppingItem>[];

  if (items.isEmpty) {
    return _defaultFamilyStaples;
  }

  // Агрегируем товары по нормализованному названию
  final Map<String, _AggregatedItem> aggregated = {};

  for (final item in items) {
    final cleanName = item.name.trim();
    if (cleanName.isEmpty) continue;
    final key = cleanName.toLowerCase();

    final existing = aggregated[key];
    if (existing == null) {
      aggregated[key] = _AggregatedItem(
        displayName: cleanName,
        frequency: 1,
        storeKey: item.storeKey,
        estimatedPrice: item.estimatedPrice,
        lastUsedAt: item.updatedAt,
      );
    } else {
      existing.frequency++;
      if (item.updatedAt.isAfter(existing.lastUsedAt)) {
        existing.lastUsedAt = item.updatedAt;
        if (item.estimatedPrice != null) {
          existing.estimatedPrice = item.estimatedPrice;
        }
        existing.storeKey = item.storeKey;
        // Предпочитаем более аккуратное наименование с заглавной буквы
        if (cleanName.length >= existing.displayName.length) {
          existing.displayName = cleanName;
        }
      }
    }
  }

  // Сортируем по частоте использования и свежести
  final sortedAggregates = aggregated.values.toList()
    ..sort((a, b) {
      if (b.frequency != a.frequency) {
        return b.frequency.compareTo(a.frequency);
      }
      return b.lastUsedAt.compareTo(a.lastUsedAt);
    });

  final suggestions = sortedAggregates.map((agg) {
    return ItemSuggestion(
      name: agg.displayName,
      categoryInfo: ProductIconResolver.resolve(agg.displayName),
      storeKey: agg.storeKey,
      estimatedPrice: agg.estimatedPrice,
      frequency: agg.frequency,
      lastUsedAt: agg.lastUsedAt,
    );
  }).toList();

  // Если в истории меньше 4 товаров, дополняем базовыми подсказками
  if (suggestions.length < 4) {
    final existingNames = suggestions.map((s) => s.name.toLowerCase()).toSet();
    for (final staple in _defaultFamilyStaples) {
      if (!existingNames.contains(staple.name.toLowerCase())) {
        suggestions.add(staple);
      }
    }
  }

  return suggestions;
});

class _AggregatedItem {
  _AggregatedItem({
    required this.displayName,
    required this.frequency,
    required this.storeKey,
    this.estimatedPrice,
    required this.lastUsedAt,
  });

  String displayName;
  int frequency;
  String storeKey;
  double? estimatedPrice;
  DateTime lastUsedAt;
}
