import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../features/items/data/items_repository.dart';
import '../../../../features/items/providers/items_providers.dart';
import '../../../../features/items/utils/onboarding_starter_items.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_colors.dart';

/// Период выборки статистики.
enum StatsPeriod {
  thisMonth,
  lastMonth,
  last7Days,
  allTime,
}

/// Проверяет, попадает ли товар [item] в выбранный период [period] относительно [now].
bool isItemInStatsPeriod(ShoppingItem item, StatsPeriod period, DateTime now) {
  final d = item.updatedAt;
  return switch (period) {
    StatsPeriod.thisMonth => d.year == now.year && d.month == now.month,
    StatsPeriod.lastMonth => () {
        final prevMonth = DateTime(now.year, now.month - 1, 1);
        return d.year == prevMonth.year && d.month == prevMonth.month;
      }(),
    StatsPeriod.last7Days => d.isAfter(now.subtract(const Duration(days: 7))),
    StatsPeriod.allTime => true,
  };
}

/// Чистые агрегированные данные по разбивке трат по магазину (без привязки к BuildContext/l10n).
class StoreBreakdownEntry {
  const StoreBreakdownEntry({
    required this.id,
    this.customName,
    this.iconName,
    required this.color,
    required this.iconBackgroundColor,
    required this.amount,
    required this.percentage,
    required this.count,
    this.isNoStore = false,
    this.isOther = false,
  });

  final String id;
  final String? customName;
  final String? iconName;
  final Color color;
  final Color iconBackgroundColor;
  final double amount;
  final double percentage;
  final int count;
  final bool isNoStore;
  final bool isOther;
}

/// Чистые агрегированные данные по разбивке трат по тегу/категории (без привязки к l10n).
class TagBreakdownEntry {
  const TagBreakdownEntry({
    required this.id,
    this.customName,
    required this.color,
    required this.amount,
    required this.percentage,
    required this.count,
    this.isUntagged = false,
  });

  final String id;
  final String? customName;
  final Color color;
  final double amount;
  final double percentage;
  final int count;
  final bool isUntagged;
}

/// Мемоизированный снимок вычисленной статистики для выбранного фильтра списка и периода.
class StatisticsSummary {
  const StatisticsSummary({
    required this.purchasedItems,
    required this.pendingItems,
    required this.totalSpent,
    required this.totalPlanned,
    required this.avgPrice,
    this.pricedPurchasedCount = 0,
    this.spentByCurrency = const <String, double>{},
    this.plannedByCurrency = const <String, double>{},
    required this.storeBreakdowns,
    required this.tagBreakdowns,
    required this.combinedTagsMap,
  });

  final List<ShoppingItem> purchasedItems;
  final List<ShoppingItem> pendingItems;
  final double totalSpent;
  final double totalPlanned;
  final double avgPrice;
  final int pricedPurchasedCount;
  final Map<String, double> spentByCurrency;
  final Map<String, double> plannedByCurrency;
  final List<StoreBreakdownEntry> storeBreakdowns;
  final List<TagBreakdownEntry> tagBreakdowns;
  final Map<String, ItemTag> combinedTagsMap;

  bool get hasMixedCurrencies {
    final codes = <String>{
      for (final entry in spentByCurrency.entries)
        if (entry.value > 0) entry.key,
      for (final entry in plannedByCurrency.entries)
        if (entry.value > 0) entry.key,
    };
    return codes.length > 1;
  }
}

/// Чистая функция расчёта статистики и разбивок для тестирования и провайдера.
///
/// Если передан список [transactions] из леджера `families/{familyId}/transactions`,
/// купленные товары объединяются с устаревшими `isDone`-товарами из [allItems]
/// с дедупликацией по `id` (приоритет у снимка транзакции и её `purchasedAt`).
StatisticsSummary computeStatisticsSummary({
  required List<ShoppingItem> allItems,
  List<ShoppingItem> transactions = const <ShoppingItem>[],
  required List<AppStore> allStores,
  required Map<String, String> storeRenames,
  required List<ItemTag> allTags,
  required String? selectedListId,
  required StatsPeriod period,
  DateTime? now,
}) {
  final effectiveNow = now ?? DateTime.now();

  final nonOnboardingItems = allItems
      .where((i) => !OnboardingStarterItems.isOnboardingItem(i))
      .toList();

  // 1. Фильтрация по списку
  final listFilteredItems = selectedListId == null
      ? nonOnboardingItems
      : nonOnboardingItems.where((i) => i.listId == selectedListId).toList();

  // 2. Фильтрация по периоду
  final periodItems = listFilteredItems
      .where((i) => isItemInStatsPeriod(i, period, effectiveNow))
      .toList();

  // Купленные (леджер транзакций + мягкий фоллбэк на легаси isDone-товары) и запланированные
  final purchasedById = <String, ShoppingItem>{};
  for (final tx in transactions) {
    if (OnboardingStarterItems.isOnboardingItem(tx)) continue;
    if (selectedListId != null && tx.listId != selectedListId) continue;
    if (!isItemInStatsPeriod(tx, period, effectiveNow)) continue;
    purchasedById[tx.id] = tx;
  }
  for (final item in periodItems) {
    if (!item.isDone) continue;
    purchasedById.putIfAbsent(item.id, () => item);
  }
  final purchasedItems = purchasedById.values.toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  final pendingItems = periodItems.where((i) => !i.isDone).toList();

  // KPI показатели
  final totalSpent = purchasedItems.fold<double>(
    0.0,
    (sum, item) => sum + item.estimatedTotal,
  );
  final totalPlanned = pendingItems.fold<double>(
    0.0,
    (sum, item) => sum + item.estimatedTotal,
  );
  final pricedPurchasedCount = purchasedItems
      .where((item) => item.estimatedPrice != null && item.estimatedPrice! > 0)
      .length;
  final avgPrice =
      pricedPurchasedCount == 0 ? 0.0 : totalSpent / pricedPurchasedCount;

  // 3. Подготовка данных магазинов
  final storeMap = <String, double>{};
  final storeCounts = <String, int>{};
  final storeCache = <String, String>{};
  for (final item in purchasedItems) {
    final syncedStore = item.storeKey.isNotEmpty
        ? (storeCache[item.storeKey] ??= resolveSyncedStoreKey(
            item.storeKey,
            storeRenames,
            allStores,
          ))
        : '';
    final key = syncedStore.trim().toLowerCase();
    final canonicalKey = (key == 'другой') ? 'other' : key;
    storeMap[canonicalKey] = (storeMap[canonicalKey] ?? 0.0) + item.estimatedTotal;
    storeCounts[canonicalKey] = (storeCounts[canonicalKey] ?? 0) + 1;
  }

  final storeBreakdowns = <StoreBreakdownEntry>[];
  final handledStores = <String>{};

  for (final store in allStores) {
    final key = store.name.trim().toLowerCase();
    final canonicalKey = (key == 'другой') ? 'other' : key;
    final amount = storeMap[canonicalKey] ?? 0.0;
    if (amount > 0 && !handledStores.contains(canonicalKey)) {
      final Color storeColor = store.colorValue != null
          ? Color(store.colorValue!)
          : switch (canonicalKey) {
              'walmart' => AppColors.notionBlue,
              'kroger' => AppColors.notionPurple,
              'other' => AppColors.notionYellow,
              _ => AppColors.notionGreen,
            };
      storeBreakdowns.add(
        StoreBreakdownEntry(
          id: canonicalKey,
          customName: store.name,
          iconName: store.iconName,
          color: storeColor,
          iconBackgroundColor: storeColor.withValues(alpha: 0.12),
          amount: amount,
          percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
          count: storeCounts[canonicalKey] ?? 0,
        ),
      );
      handledStores.add(canonicalKey);
    }
  }

  for (final key in storeMap.keys) {
    if (handledStores.contains(key)) continue;
    final amount = storeMap[key] ?? 0.0;
    if (amount <= 0) continue;

    if (key.isEmpty) {
      const noStoreColor = AppColors.notionWarmGrey;
      storeBreakdowns.add(
        StoreBreakdownEntry(
          id: '',
          isNoStore: true,
          color: noStoreColor,
          iconBackgroundColor: AppColors.notionWarmGreyBg,
          amount: amount,
          percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
          count: storeCounts[''] ?? 0,
        ),
      );
    } else {
      final isOther = key == 'other';
      final storeColor =
          isOther ? AppColors.notionYellow : AppColors.notionGreen;
      final bgColor = isOther
          ? AppColors.notionYellowBg
          : storeColor.withValues(alpha: 0.12);

      storeBreakdowns.add(
        StoreBreakdownEntry(
          id: key,
          customName: isOther ? null : key,
          isOther: isOther,
          color: storeColor,
          iconBackgroundColor: bgColor,
          amount: amount,
          percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
          count: storeCounts[key] ?? 0,
        ),
      );
    }
    handledStores.add(key);
  }
  storeBreakdowns.sort((a, b) => b.amount.compareTo(a.amount));

  // 4. Подготовка данных тегов / категорий и разбивки по валютам
  final allTagsMap = {for (final t in allTags) t.id: t};
  final tagMap = <String, double>{};
  final tagCounts = <String, int>{};
  final customTagInfo = <String, ItemTag>{};
  final spentByCurrency = <String, double>{};
  final plannedByCurrency = <String, double>{};

  String normalizeCurrency(String raw) {
    final clean = raw.trim().toUpperCase();
    return clean.isEmpty ? 'USD' : clean;
  }

  for (final item in pendingItems) {
    if (item.estimatedTotal <= 0) continue;
    final code = normalizeCurrency(item.currency);
    plannedByCurrency[code] =
        (plannedByCurrency[code] ?? 0.0) + item.estimatedTotal;
  }

  for (final item in purchasedItems) {
    if (item.estimatedTotal > 0) {
      final code = normalizeCurrency(item.currency);
      spentByCurrency[code] =
          (spentByCurrency[code] ?? 0.0) + item.estimatedTotal;
    }
    final tagId = item.tagId?.trim() ?? '';
    tagMap[tagId] = (tagMap[tagId] ?? 0.0) + item.estimatedTotal;
    tagCounts[tagId] = (tagCounts[tagId] ?? 0) + 1;
    if (tagId.isNotEmpty &&
        !allTagsMap.containsKey(tagId) &&
        !customTagInfo.containsKey(tagId)) {
      customTagInfo[tagId] = ItemTag(
        id: tagId,
        name: item.tagName ?? tagId,
        colorValue: item.tagColor ?? ItemTag.presetColorValues.first,
      );
    }
  }

  final tagBreakdowns = <TagBreakdownEntry>[];
  for (final tagId in tagMap.keys) {
    final amount = tagMap[tagId] ?? 0.0;
    if (amount <= 0) continue;

    if (tagId.isEmpty) {
      const untaggedColor = AppColors.notionWarmGrey;
      tagBreakdowns.add(
        TagBreakdownEntry(
          id: '',
          isUntagged: true,
          color: untaggedColor,
          amount: amount,
          percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
          count: tagCounts[''] ?? 0,
        ),
      );
    } else {
      final tag = allTagsMap[tagId] ?? customTagInfo[tagId];
      final tagName = tag?.name ?? tagId;
      final tagColor = tag?.color ?? AppColors.notionGreen;
      tagBreakdowns.add(
        TagBreakdownEntry(
          id: tagId,
          customName: tagName,
          color: tagColor,
          amount: amount,
          percentage: totalSpent > 0 ? (amount / totalSpent) : 0.0,
          count: tagCounts[tagId] ?? 0,
        ),
      );
    }
  }
  tagBreakdowns.sort((a, b) => b.amount.compareTo(a.amount));

  return StatisticsSummary(
    purchasedItems: purchasedItems,
    pendingItems: pendingItems,
    totalSpent: totalSpent,
    totalPlanned: totalPlanned,
    avgPrice: avgPrice,
    pricedPurchasedCount: pricedPurchasedCount,
    spentByCurrency: spentByCurrency,
    plannedByCurrency: plannedByCurrency,
    storeBreakdowns: storeBreakdowns,
    tagBreakdowns: tagBreakdowns,
    combinedTagsMap: {...allTagsMap, ...customTagInfo},
  );
}

typedef StatisticsQuery = ({
  String familyId,
  String? selectedListId,
  StatsPeriod period,
});

typedef StatsTransactionsQuery = ({
  String familyId,
  StatsPeriod period,
});

/// Границы дат выборки транзакций на стороне Firestore для выбранного периода [period].
({DateTime? startAt, DateTime? endBefore}) statsPeriodRange(
  StatsPeriod period,
  DateTime now,
) {
  return switch (period) {
    StatsPeriod.thisMonth => (
        startAt: DateTime(now.year, now.month, 1),
        endBefore: null,
      ),
    StatsPeriod.lastMonth => (
        startAt: DateTime(now.year, now.month - 1, 1),
        endBefore: DateTime(now.year, now.month, 1),
      ),
    StatsPeriod.last7Days => (
        startAt: now.subtract(const Duration(days: 7)),
        endBefore: null,
      ),
    StatsPeriod.allTime => (
        startAt: null,
        endBefore: null,
      ),
  };
}

/// Поток снимков покупок из леджера `families/{familyId}/transactions` для статистики.
///
/// Для недельного/месячного периодов фильтрация выполняется на стороне Firestore;
/// число читаемых записей ограничено лимитом для контроля памяти и стоимости чтения.
final familyTransactionsStreamProvider = StreamProvider.autoDispose
    .family<List<ShoppingItem>, StatsTransactionsQuery>((ref, query) {
  if (Firebase.apps.isEmpty) {
    return Stream.value(const <ShoppingItem>[]);
  }
  final repo = ref.watch(itemsRepositoryProvider);
  final range = statsPeriodRange(query.period, DateTime.now());
  final limit = query.period == StatsPeriod.allTime
      ? ItemsRepository.defaultAllTimeTransactionsLimit
      : ItemsRepository.defaultPeriodTransactionsLimit;
  return repo.streamTransactionItems(
    query.familyId,
    startAt: range.startAt,
    endBefore: range.endBefore,
    limit: limit,
  );
});

/// Мемоизированный провайдер статистики по семье, выбранному списку и периоду.
final statisticsSummaryProvider = Provider.autoDispose
    .family<AsyncValue<StatisticsSummary>, StatisticsQuery>((
  ref,
  query,
) {
  final pendingItemsAsync =
      ref.watch(familyPendingItemsStreamProvider(query.familyId));
  final transactionsAsync = ref.watch(
    familyTransactionsStreamProvider((
      familyId: query.familyId,
      period: query.period,
    )),
  );
  final allStores = ref.watch(allStoresProvider);
  final storeRenames = ref.watch(storeRenamesProvider);
  final allTags = ref.watch(customTagsProvider);

  if (pendingItemsAsync.hasError && !pendingItemsAsync.hasValue) {
    return AsyncValue.error(
      pendingItemsAsync.error!,
      pendingItemsAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (transactionsAsync.hasError && !transactionsAsync.hasValue) {
    return AsyncValue.error(
      transactionsAsync.error!,
      transactionsAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (!pendingItemsAsync.hasValue) {
    return const AsyncValue.loading();
  }

  return AsyncValue.data(
    computeStatisticsSummary(
      allItems: pendingItemsAsync.value ?? const <ShoppingItem>[],
      transactions: transactionsAsync.value ?? const <ShoppingItem>[],
      allStores: allStores,
      storeRenames: storeRenames,
      allTags: allTags,
      selectedListId: query.selectedListId,
      period: query.period,
    ),
  );
});
