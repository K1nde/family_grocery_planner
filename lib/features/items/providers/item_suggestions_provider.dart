import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/shopping_item.dart';
import '../utils/onboarding_starter_items.dart';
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

/// Базовый список популярных товаров для подсказок на выбранном языке, если у семьи ещё нет истории.
List<ItemSuggestion> _buildDefaultFamilyStaples(AppLocalizations l10n) => [
      ItemSuggestion(
        name: l10n.stapleMilk,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleMilk),
        storeKey: 'walmart',
      ),
      ItemSuggestion(
        name: l10n.stapleBread,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleBread),
        storeKey: 'kroger',
      ),
      ItemSuggestion(
        name: l10n.stapleEggs,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleEggs),
        storeKey: 'walmart',
      ),
      ItemSuggestion(
        name: l10n.stapleCheese,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleCheese),
        storeKey: 'kroger',
      ),
      ItemSuggestion(
        name: l10n.stapleApples,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleApples),
        storeKey: 'walmart',
      ),
      ItemSuggestion(
        name: l10n.stapleBananas,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleBananas),
        storeKey: 'walmart',
      ),
      ItemSuggestion(
        name: l10n.stapleChicken,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleChicken),
        storeKey: 'walmart',
      ),
      ItemSuggestion(
        name: l10n.stapleTea,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleTea),
        storeKey: 'kroger',
      ),
      ItemSuggestion(
        name: l10n.stapleCoffee,
        categoryInfo: ProductIconResolver.resolve(l10n.stapleCoffee),
        storeKey: 'walmart',
      ),
      ItemSuggestion(
        name: l10n.staplePasta,
        categoryInfo: ProductIconResolver.resolve(l10n.staplePasta),
        storeKey: 'walmart',
      ),
    ];

/// Провайдер подсказок товаров для конкретной семьи на основе всей истории покупок.
final familyItemSuggestionsProvider =
    Provider.autoDispose.family<List<ItemSuggestion>, String>((ref, familyId) {
  final selectedLocale = ref.watch(localeProvider);
  final rawCode =
      selectedLocale?.languageCode ?? PlatformDispatcher.instance.locale.languageCode;
  final l10n = lookupAppLocalizations(Locale(rawCode == 'ru' ? 'ru' : 'en'));
  final defaultStaples = _buildDefaultFamilyStaples(l10n);

  if (familyId.isEmpty) {
    return defaultStaples;
  }

  // Переиспользуем общий семейный стрим товаров без дублирующей подписки.
  final itemsAsync = ref.watch(familyAllItemsStreamProvider(familyId));
  final items = itemsAsync.value ?? <ShoppingItem>[];

  if (items.isEmpty) {
    return defaultStaples;
  }

  // Агрегируем товары по нормализованному названию
  final Map<String, _AggregatedItem> aggregated = {};

  for (final item in items) {
    if (OnboardingStarterItems.isOnboardingItem(item)) continue;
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
    for (final staple in defaultStaples) {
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
