import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/author_resolver.dart';
import '../../../../features/auth/providers/auth_providers.dart';
import '../../../../features/family/presentation/providers/family_providers.dart';
import '../../../../features/items/providers/items_providers.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/stores/services/stores_service.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../../models/shopping_item.dart';
import '../../../../models/shopping_list.dart';
import '../widgets/group_header_delegate.dart';

typedef ShoppingListKey = ({String familyId, String listId});

/// Кэшированный O(1) провайдер сопоставления автора товара с индексом его аватара.
final authorAvatarLookupProvider = Provider<AuthorAvatarLookup>((ref) {
  final currentUser = ref.watch(authStateProvider.select((a) => a.value));
  final familyMembers = ref.watch(
    familyMembersStreamProvider
        .select((a) => a.value ?? const <Map<String, dynamic>>[]),
  );
  return AuthorAvatarLookup(
    currentUser: currentUser,
    familyMembers: familyMembers,
  );
});

bool _nullableSetEquals(Set<String>? a, Set<String>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  return setEquals(a, b);
}

int _nullableSetHash(Set<String>? s) {
  if (s == null) return -1;
  return Object.hashAllUnordered(s);
}

Set<String>? _freezeNullableSet(Set<String>? raw) {
  if (raw == null || raw.isEmpty) return null;
  return Set<String>.unmodifiable(raw);
}

/// Неизменяемое состояние фильтров, группировки и отложенного удаления для экрана списка.
class ShoppingListViewFilter {
  const ShoppingListViewFilter({
    this.grouping = GroupingMode.none,
    this.selectedStoreKeys,
    this.selectedAuthors,
    this.selectedTagIds,
    this.searchQuery = '',
    this.pendingDeleteItemIds = const <String>{},
  });

  final GroupingMode grouping;
  final Set<String>? selectedStoreKeys;
  final Set<String>? selectedAuthors;
  final Set<String>? selectedTagIds;
  final String searchQuery;
  final Set<String> pendingDeleteItemIds;

  bool get hasActiveFilters =>
      (selectedStoreKeys != null && selectedStoreKeys!.isNotEmpty) ||
      (selectedAuthors != null && selectedAuthors!.isNotEmpty) ||
      (selectedTagIds != null && selectedTagIds!.isNotEmpty);

  bool get hasSearchQuery => searchQuery.trim().isNotEmpty;

  bool get hasAnyFilter => hasActiveFilters || hasSearchQuery;

  ShoppingListViewFilter copyWith({
    GroupingMode? grouping,
    Set<String>? selectedStoreKeys,
    bool clearSelectedStoreKeys = false,
    Set<String>? selectedAuthors,
    bool clearSelectedAuthors = false,
    Set<String>? selectedTagIds,
    bool clearSelectedTagIds = false,
    String? searchQuery,
    Set<String>? pendingDeleteItemIds,
  }) {
    return ShoppingListViewFilter(
      grouping: grouping ?? this.grouping,
      selectedStoreKeys: clearSelectedStoreKeys
          ? null
          : (selectedStoreKeys ?? this.selectedStoreKeys),
      selectedAuthors: clearSelectedAuthors
          ? null
          : (selectedAuthors ?? this.selectedAuthors),
      selectedTagIds:
          clearSelectedTagIds ? null : (selectedTagIds ?? this.selectedTagIds),
      searchQuery: searchQuery ?? this.searchQuery,
      pendingDeleteItemIds: pendingDeleteItemIds ?? this.pendingDeleteItemIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShoppingListViewFilter &&
          runtimeType == other.runtimeType &&
          grouping == other.grouping &&
          _nullableSetEquals(selectedStoreKeys, other.selectedStoreKeys) &&
          _nullableSetEquals(selectedAuthors, other.selectedAuthors) &&
          _nullableSetEquals(selectedTagIds, other.selectedTagIds) &&
          searchQuery == other.searchQuery &&
          setEquals(pendingDeleteItemIds, other.pendingDeleteItemIds);

  @override
  int get hashCode => Object.hash(
        grouping,
        _nullableSetHash(selectedStoreKeys),
        _nullableSetHash(selectedAuthors),
        _nullableSetHash(selectedTagIds),
        searchQuery,
        Object.hashAllUnordered(pendingDeleteItemIds),
      );
}

/// Сохраняет выбранный режим группировки для каждого списка на время сессии
/// даже при закрытии и повторном открытии экрана списка.
class ShoppingListGroupingPrefsNotifier
    extends Notifier<Map<ShoppingListKey, GroupingMode>> {
  @override
  Map<ShoppingListKey, GroupingMode> build() =>
      const <ShoppingListKey, GroupingMode>{};

  void setGrouping(ShoppingListKey listKey, GroupingMode mode) {
    if (state[listKey] == mode) return;
    state = Map<ShoppingListKey, GroupingMode>.unmodifiable({
      ...state,
      listKey: mode,
    });
  }
}

final shoppingListGroupingPrefsProvider = NotifierProvider<
    ShoppingListGroupingPrefsNotifier, Map<ShoppingListKey, GroupingMode>>(
  ShoppingListGroupingPrefsNotifier.new,
);

/// Управляет фильтрами, группировкой и ожидающими удаления позициями конкретного списка.
class ShoppingListViewFilterNotifier extends Notifier<ShoppingListViewFilter> {
  ShoppingListViewFilterNotifier(this.listKey);

  final ShoppingListKey listKey;

  @override
  ShoppingListViewFilter build() {
    final savedGrouping =
        ref.read(shoppingListGroupingPrefsProvider)[listKey] ??
            GroupingMode.none;
    return ShoppingListViewFilter(grouping: savedGrouping);
  }

  void setGrouping(GroupingMode mode) {
    ref.read(shoppingListGroupingPrefsProvider.notifier).setGrouping(listKey, mode);
    if (state.grouping == mode) return;
    state = state.copyWith(grouping: mode);
  }

  void setSelectedStores(Set<String>? stores) {
    final frozen = _freezeNullableSet(stores);
    if (_nullableSetEquals(state.selectedStoreKeys, frozen)) return;
    state = state.copyWith(
      selectedStoreKeys: frozen,
      clearSelectedStoreKeys: frozen == null,
    );
  }

  void setSelectedAuthors(Set<String>? authors) {
    final frozen = _freezeNullableSet(authors);
    if (_nullableSetEquals(state.selectedAuthors, frozen)) return;
    state = state.copyWith(
      selectedAuthors: frozen,
      clearSelectedAuthors: frozen == null,
    );
  }

  void setSelectedTagIds(Set<String>? tagIds) {
    final frozen = _freezeNullableSet(tagIds);
    if (_nullableSetEquals(state.selectedTagIds, frozen)) return;
    state = state.copyWith(
      selectedTagIds: frozen,
      clearSelectedTagIds: frozen == null,
    );
  }

  void resetFilters() {
    if (!state.hasActiveFilters) return;
    state = state.copyWith(
      clearSelectedStoreKeys: true,
      clearSelectedAuthors: true,
      clearSelectedTagIds: true,
    );
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
  }

  void clearSearchQuery() {
    if (state.searchQuery.isEmpty) return;
    state = state.copyWith(searchQuery: '');
  }

  void addPendingDelete(String itemId) {
    if (state.pendingDeleteItemIds.contains(itemId)) return;
    state = state.copyWith(
      pendingDeleteItemIds: Set<String>.unmodifiable({
        ...state.pendingDeleteItemIds,
        itemId,
      }),
    );
  }

  void removePendingDelete(String itemId) {
    if (!state.pendingDeleteItemIds.contains(itemId)) return;
    final next = Set<String>.from(state.pendingDeleteItemIds)..remove(itemId);
    state = state.copyWith(
      pendingDeleteItemIds: Set<String>.unmodifiable(next),
    );
  }
}

/// Провайдер состояния фильтров и группировки для конкретного списка.
final shoppingListViewFilterProvider = NotifierProvider.autoDispose.family<
    ShoppingListViewFilterNotifier,
    ShoppingListViewFilter,
    ShoppingListKey>(ShoppingListViewFilterNotifier.new);

/// Этап 1: синхронизирует названия и цвета тегов, а также переименования магазинов.
/// Кэшируется отдельно от фильтров и переключений режима группировки.
List<ShoppingItem> syncShoppingItemsMetadata({
  required List<ShoppingItem> items,
  required Map<String, ItemTag> tagsMap,
  required Map<String, String> storeRenames,
  required List<AppStore> allStores,
}) {
  if (items.isEmpty) return const <ShoppingItem>[];

  final storeCache = <String, String>{};
  final synced = List<ShoppingItem>.generate(items.length, (index) {
    final item = items[index];
    final tagId = item.tagId?.trim();
    final liveTag =
        (tagId != null && tagId.isNotEmpty) ? tagsMap[tagId] : null;
    final effectiveStoreKey = item.storeKey.isNotEmpty
        ? (storeCache[item.storeKey] ??= resolveSyncedStoreKey(
            item.storeKey,
            storeRenames,
            allStores,
          ))
        : item.storeKey;

    final effectiveTagName = liveTag?.name ?? item.tagName;
    final effectiveTagColor = liveTag?.colorValue ?? item.tagColor;

    if (effectiveStoreKey == item.storeKey &&
        effectiveTagName == item.tagName &&
        effectiveTagColor == item.tagColor) {
      return item;
    }

    return item.copyWith(
      storeKey: effectiveStoreKey,
      tagName: effectiveTagName,
      tagColor: effectiveTagColor,
    );
  }, growable: false);

  return List<ShoppingItem>.unmodifiable(synced);
}

/// Кэшированный производный провайдер товаров списка с актуальными тегами и магазинами.
final shoppingListSyncedItemsProvider = Provider.autoDispose
    .family<AsyncValue<List<ShoppingItem>>, ShoppingListKey>((ref, key) {
  final itemsAsync = ref.watch(itemsByListStreamProvider(key));
  final tagsMap = ref.watch(tagsByIdProvider);
  final storeRenames = ref.watch(storeRenamesProvider);
  final allStores = ref.watch(allStoresProvider);

  return itemsAsync.whenData(
    (items) => syncShoppingItemsMetadata(
      items: items,
      tagsMap: tagsMap,
      storeRenames: storeRenames,
      allStores: allStores,
    ),
  );
});

/// Тип группы секции в списке покупок.
enum ShoppingItemGroupKind { tag, untagged, store, noStore }

/// Предвычисленная группа товаров для секции `CustomScrollView`.
class ShoppingItemGroup {
  const ShoppingItemGroup({
    required this.key,
    required this.kind,
    this.title,
    this.dotColorValue,
    required this.items,
  });

  final String key;
  final ShoppingItemGroupKind kind;

  /// Локализованное/пользовательское имя группы или `null`, если UI должен
  /// подставить строку из `context.l10n` (`untagged`, `noStoreLabel`, `tagLabel`).
  final String? title;
  final int? dotColorValue;
  final List<ShoppingItem> items;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShoppingItemGroup &&
          runtimeType == other.runtimeType &&
          key == other.key &&
          kind == other.kind &&
          title == other.title &&
          dotColorValue == other.dotColorValue &&
          listEquals(items, other.items);

  @override
  int get hashCode => Object.hash(
        key,
        kind,
        title,
        dotColorValue,
        Object.hashAll(items),
      );
}

/// Мемоизированный снимок состояния экрана одного списка:
/// фильтрация, сортировка, группировка и подсчёт итогов.
class ShoppingListViewState {
  const ShoppingListViewState({
    required this.allActiveItems,
    required this.visibleItems,
    required this.pendingItems,
    required this.purchasedItems,
    required this.pendingGroups,
    required this.grouping,
    required this.normalizedSelectedStores,
    required this.selectedTagIds,
    required this.selectedAuthors,
    required this.isFiltered,
    this.searchQuery = '',
    required this.unfilteredPendingCount,
    required this.unfilteredPurchasedCount,
    required this.pendingTotal,
    required this.purchasedTotal,
    double? unfilteredTotalCost,
  }) : unfilteredTotalCost =
            unfilteredTotalCost ?? (pendingTotal + purchasedTotal);

  final List<ShoppingItem> allActiveItems;
  final List<ShoppingItem> visibleItems;
  final List<ShoppingItem> pendingItems;
  final List<ShoppingItem> purchasedItems;
  final List<ShoppingItemGroup> pendingGroups;
  final GroupingMode grouping;
  final Set<String>? normalizedSelectedStores;
  final Set<String>? selectedTagIds;
  final Set<String>? selectedAuthors;
  final bool isFiltered;
  final String searchQuery;
  final int unfilteredPendingCount;
  final int unfilteredPurchasedCount;
  final double pendingTotal;
  final double purchasedTotal;
  final double unfilteredTotalCost;

  double get totalListPrice => pendingTotal + purchasedTotal;
}

/// Нормализует выбранные ключи магазинов в канонический вид нижнего регистра.
Set<String>? normalizeSelectedStores(
  Set<String>? selected,
  Map<String, String> storeRenames,
  List<AppStore> allStores,
) {
  if (selected == null || selected.isEmpty) {
    return selected;
  }
  return Set<String>.unmodifiable(
    selected.map((k) {
      if (k == '__no_store__') return k;
      final synced = resolveSyncedStoreKey(k, storeRenames, allStores);
      return synced.isNotEmpty ? synced.trim().toLowerCase() : k;
    }),
  );
}

String _canonicalStoreGroupKey(
  String rawStoreKey,
  Map<String, String> storeRenames,
  List<AppStore> allStores,
  Map<String, String> storeResolutionCache,
) {
  final trimmed = rawStoreKey.trim();
  if (trimmed.isEmpty) return '';
  final synced = storeResolutionCache[trimmed] ??=
      resolveSyncedStoreKey(trimmed, storeRenames, allStores).trim();
  final lower = synced.toLowerCase();
  if (lower.isEmpty ||
      lower == 'without_store' ||
      lower == 'other' ||
      lower == 'другой') {
    return '';
  }
  if (lower == 'walmart') return 'walmart';
  if (lower == 'kroger') return 'kroger';
  return lower;
}

/// Чистая функция расчёта отфильтрованных списков, группировок и итоговых сумм.
ShoppingListViewState computeShoppingListViewState({
  required List<ShoppingItem> syncedItems,
  required ShoppingListViewFilter filter,
  required List<AppStore> allStores,
  required Map<String, String> storeRenames,
  required Map<String, ItemTag> tagsMap,
}) {
  return Timeline.timeSync('computeShoppingListViewState', () {
    final normalizedSelectedStores = normalizeSelectedStores(
      filter.selectedStoreKeys,
      storeRenames,
      allStores,
    );
    final hasStoreFilter =
        normalizedSelectedStores != null && normalizedSelectedStores.isNotEmpty;
    final selectedAuthors = filter.selectedAuthors;
    final hasAuthorFilter =
        selectedAuthors != null && selectedAuthors.isNotEmpty;
    final selectedTags = filter.selectedTagIds;
    final hasTagFilter = selectedTags != null && selectedTags.isNotEmpty;
    final normalizedQuery = filter.searchQuery.trim().toLowerCase();
    final hasSearchQuery = normalizedQuery.isNotEmpty;
    final isFiltered =
        hasStoreFilter || hasAuthorFilter || hasTagFilter || hasSearchQuery;
    final pendingDeleteIds = filter.pendingDeleteItemIds;

    final storeResolutionCache = <String, String>{};
    final allActiveItems = <ShoppingItem>[];
    final visibleItems = <ShoppingItem>[];
    var unfilteredPendingCount = 0;
    var unfilteredPurchasedCount = 0;
    var unfilteredTotalCost = 0.0;

    for (final item in syncedItems) {
      if (pendingDeleteIds.contains(item.id)) continue;
      allActiveItems.add(item);
      unfilteredTotalCost += item.estimatedTotal;
      if (item.isDone) {
        unfilteredPurchasedCount++;
      } else {
        unfilteredPendingCount++;
      }

      if (hasStoreFilter) {
        final rawKey = item.storeKey;
        final resolved = storeResolutionCache[rawKey] ??=
            resolveSyncedStoreKey(rawKey, storeRenames, allStores);
        final key = resolved.toLowerCase();
        final isNoStore = key.isEmpty ||
            key == 'without_store' ||
            key == 'other' ||
            key == 'другой';
        final matchesStore =
            (isNoStore && normalizedSelectedStores.contains('__no_store__')) ||
                normalizedSelectedStores.contains(key);
        if (!matchesStore) continue;
      }

      if (hasAuthorFilter && !selectedAuthors.contains(item.addedBy)) {
        continue;
      }

      if (hasTagFilter) {
        final tagKey =
            (item.tagId == null || item.tagId!.isEmpty) ? '' : item.tagId!;
        if (!selectedTags.contains(tagKey)) continue;
      }

      if (hasSearchQuery) {
        final resolvedStore = storeResolutionCache[item.storeKey] ??=
            resolveSyncedStoreKey(item.storeKey, storeRenames, allStores);
        final matchesName = item.name.toLowerCase().contains(normalizedQuery);
        final matchesNote =
            item.note?.toLowerCase().contains(normalizedQuery) ?? false;
        final matchesTag =
            item.tagName?.toLowerCase().contains(normalizedQuery) ?? false;
        final matchesStore =
            resolvedStore.toLowerCase().contains(normalizedQuery);
        if (!matchesName && !matchesNote && !matchesTag && !matchesStore) {
          continue;
        }
      }

      visibleItems.add(item);
    }

    if (visibleItems.length > 1) {
      final lowerNames = <String, String>{};
      for (final item in visibleItems) {
        lowerNames[item.id] ??= item.name.toLowerCase();
      }
      visibleItems.sort((a, b) {
        if (a.isDone != b.isDone) {
          return a.isDone ? 1 : -1;
        }
        final aName = lowerNames[a.id] ?? a.name.toLowerCase();
        final bName = lowerNames[b.id] ?? b.name.toLowerCase();
        return aName.compareTo(bName);
      });
    }

    final pendingItems = <ShoppingItem>[];
    final purchasedItems = <ShoppingItem>[];
    var pendingTotal = 0.0;
    var purchasedTotal = 0.0;

    for (final item in visibleItems) {
      if (item.isDone) {
        purchasedItems.add(item);
        purchasedTotal += item.estimatedTotal;
      } else {
        pendingItems.add(item);
        pendingTotal += item.estimatedTotal;
      }
    }

    final pendingGroups = <ShoppingItemGroup>[];
    if (filter.grouping != GroupingMode.none && pendingItems.isNotEmpty) {
      final groupsMap = <String, List<ShoppingItem>>{};
      if (filter.grouping == GroupingMode.tag) {
        for (final item in pendingItems) {
          final key = item.tagId ?? '';
          groupsMap.putIfAbsent(key, () => <ShoppingItem>[]).add(item);
        }
      } else if (filter.grouping == GroupingMode.store) {
        for (final item in pendingItems) {
          final groupKey = _canonicalStoreGroupKey(
            item.storeKey,
            storeRenames,
            allStores,
            storeResolutionCache,
          );
          groupsMap.putIfAbsent(groupKey, () => <ShoppingItem>[]).add(item);
        }
      }

      final sortedKeys = groupsMap.keys.toList()
        ..sort((a, b) {
          if (a.isEmpty) return 1;
          if (b.isEmpty) return -1;
          return a.compareTo(b);
        });

      Map<String, AppStore>? storesByKey;
      if (filter.grouping == GroupingMode.store) {
        storesByKey = <String, AppStore>{};
        for (final store in allStores) {
          final idLower = store.id.toLowerCase();
          final nameLower = store.name.toLowerCase();
          if (idLower.isNotEmpty) {
            storesByKey.putIfAbsent(idLower, () => store);
          }
          if (nameLower.isNotEmpty) {
            storesByKey.putIfAbsent(nameLower, () => store);
          }
        }
      }

      for (final key in sortedKeys) {
        final groupItems = List<ShoppingItem>.unmodifiable(groupsMap[key]!);
        if (filter.grouping == GroupingMode.tag) {
          if (key.isEmpty) {
            pendingGroups.add(
              ShoppingItemGroup(
                key: key,
                kind: ShoppingItemGroupKind.untagged,
                items: groupItems,
              ),
            );
          } else {
            final liveTag = tagsMap[key];
            pendingGroups.add(
              ShoppingItemGroup(
                key: key,
                kind: ShoppingItemGroupKind.tag,
                title: liveTag?.name ?? groupItems.first.tagName,
                dotColorValue: liveTag?.colorValue ?? groupItems.first.tagColor,
                items: groupItems,
              ),
            );
          }
        } else {
          if (key.isEmpty) {
            pendingGroups.add(
              ShoppingItemGroup(
                key: key,
                kind: ShoppingItemGroupKind.noStore,
                items: groupItems,
              ),
            );
          } else {
            final String title;
            if (key == 'walmart') {
              title = 'Walmart';
            } else if (key == 'kroger') {
              title = 'Kroger';
            } else {
              final storeMatch = storesByKey?[key];
              if (storeMatch != null) {
                title = storeMatch.name;
              } else {
                final firstRaw = groupItems.first.storeKey.trim();
                final extracted =
                    StoresService.extractStoreName(firstRaw).trim();
                title = extracted.isNotEmpty ? extracted : key;
              }
            }
            pendingGroups.add(
              ShoppingItemGroup(
                key: key,
                kind: ShoppingItemGroupKind.store,
                title: title,
                items: groupItems,
              ),
            );
          }
        }
      }
    }

    return ShoppingListViewState(
      allActiveItems: List<ShoppingItem>.unmodifiable(allActiveItems),
      visibleItems: List<ShoppingItem>.unmodifiable(visibleItems),
      pendingItems: List<ShoppingItem>.unmodifiable(pendingItems),
      purchasedItems: List<ShoppingItem>.unmodifiable(purchasedItems),
      pendingGroups: List<ShoppingItemGroup>.unmodifiable(pendingGroups),
      grouping: filter.grouping,
      normalizedSelectedStores: normalizedSelectedStores,
      selectedTagIds: selectedTags,
      selectedAuthors: selectedAuthors,
      isFiltered: isFiltered,
      searchQuery: filter.searchQuery,
      unfilteredPendingCount: unfilteredPendingCount,
      unfilteredPurchasedCount: unfilteredPurchasedCount,
      pendingTotal: pendingTotal,
      purchasedTotal: purchasedTotal,
      unfilteredTotalCost: unfilteredTotalCost,
    );
  });
}

/// Этап 2: мемоизированный провайдер готового состояния списка покупок.
final shoppingListViewStateProvider = Provider.autoDispose
    .family<AsyncValue<ShoppingListViewState>, ShoppingListKey>((ref, key) {
  final syncedAsync = ref.watch(shoppingListSyncedItemsProvider(key));
  final filter = ref.watch(shoppingListViewFilterProvider(key));
  final allStores = ref.watch(allStoresProvider);
  final storeRenames = ref.watch(storeRenamesProvider);
  final tagsMap = ref.watch(tagsByIdProvider);

  return syncedAsync.whenData(
    (syncedItems) => computeShoppingListViewState(
      syncedItems: syncedItems,
      filter: filter,
      allStores: allStores,
      storeRenames: storeRenames,
      tagsMap: tagsMap,
    ),
  );
});

/// Предвычисленная сводка карточки списка для экранов обзора и архива.
class ShoppingListCardSummary {
  const ShoppingListCardSummary({
    required this.totalItems,
    required this.purchasedItems,
    required this.totalCost,
    required this.isDone,
    required this.authorAvatarIndices,
  });

  static const empty = ShoppingListCardSummary(
    totalItems: 0,
    purchasedItems: 0,
    totalCost: 0.0,
    isDone: false,
    authorAvatarIndices: <int>[],
  );

  final int totalItems;
  final int purchasedItems;
  final double totalCost;
  final bool isDone;
  final List<int> authorAvatarIndices;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShoppingListCardSummary &&
          runtimeType == other.runtimeType &&
          totalItems == other.totalItems &&
          purchasedItems == other.purchasedItems &&
          totalCost == other.totalCost &&
          isDone == other.isDone &&
          listEquals(authorAvatarIndices, other.authorAvatarIndices);

  @override
  int get hashCode => Object.hash(
        totalItems,
        purchasedItems,
        totalCost,
        isDone,
        Object.hashAll(authorAvatarIndices),
      );
}

/// Мемоизированное состояние экранов обзора и архива списков.
class ShoppingListsOverviewState {
  const ShoppingListsOverviewState({
    required this.activeLists,
    required this.purchasedLists,
    required this.archivedLists,
    required this.summariesByListId,
  });

  final List<ShoppingList> activeLists;
  final List<ShoppingList> purchasedLists;
  final List<ShoppingList> archivedLists;
  final Map<String, ShoppingListCardSummary> summariesByListId;

  bool get hasAnyUnarchivedOrArchived =>
      activeLists.isNotEmpty ||
      purchasedLists.isNotEmpty ||
      archivedLists.isNotEmpty;
}

class _ListMutableAccumulator {
  int totalItems = 0;
  int purchasedItems = 0;
  double totalCost = 0.0;
  final Set<int> avatars = <int>{};
}

/// Управляет ожидающими удаления списками на экране обзора семьи.
class OverviewPendingDeleteNotifier extends Notifier<Set<String>> {
  OverviewPendingDeleteNotifier(this.familyId);

  final String familyId;

  @override
  Set<String> build() => const <String>{};

  void addPendingDelete(String listId) {
    if (state.contains(listId)) return;
    state = Set<String>.unmodifiable({...state, listId});
  }

  void removePendingDelete(String listId) {
    if (!state.contains(listId)) return;
    final next = Set<String>.from(state)..remove(listId);
    state = Set<String>.unmodifiable(next);
  }
}

/// Провайдер ID списков, скрытых на время таймера Undo.
final overviewPendingDeleteListIdsProvider = NotifierProvider.autoDispose
    .family<OverviewPendingDeleteNotifier, Set<String>, String>(
  OverviewPendingDeleteNotifier.new,
);

/// Чистая функция группировки списков семьи и подсчёта итогов за один проход.
///
/// Если у списка сохранены актуальные денормализованные счётчики
/// ([ShoppingList.hasStoredSummary]) и не требуется легаси-пересчёт по `allItems`,
/// агрегаты читаются напрямую из документа списка за O(1) на список.
ShoppingListsOverviewState computeShoppingListsOverview({
  required List<ShoppingList> lists,
  List<ShoppingItem> allItems = const <ShoppingItem>[],
  required AuthorAvatarLookup avatarLookup,
  Set<String> pendingDeleteListIds = const <String>{},
}) {
  return Timeline.timeSync('computeShoppingListsOverview', () {
    final hasAnyUnmigratedList = lists.any((l) => !l.hasStoredSummary);
    final accByListId = <String, _ListMutableAccumulator>{};
    if (allItems.isNotEmpty || hasAnyUnmigratedList) {
      for (final item in allItems) {
        final acc = accByListId.putIfAbsent(
          item.listId,
          _ListMutableAccumulator.new,
        );
        acc.totalItems++;
        if (item.isDone) acc.purchasedItems++;
        acc.totalCost += item.estimatedTotal;
        acc.avatars.add(avatarLookup.resolve(item));
      }
    }

    final activeLists = <ShoppingList>[];
    final purchasedLists = <ShoppingList>[];
    final archivedLists = <ShoppingList>[];
    final summariesByListId = <String, ShoppingListCardSummary>{};

    for (final list in lists) {
      if (pendingDeleteListIds.contains(list.id)) continue;

      final acc = accByListId[list.id];
      final useStored = list.hasStoredSummary && acc == null;
      final totalItems = useStored ? list.totalItems! : (acc?.totalItems ?? 0);
      final purchasedItems =
          useStored ? list.purchasedItems! : (acc?.purchasedItems ?? 0);
      final totalCost =
          useStored ? (list.totalCost ?? 0.0) : (acc?.totalCost ?? 0.0);
      final isDone = list.isDone ||
          (totalItems > 0 && purchasedItems == totalItems);
      final avatars = useStored
          ? List<int>.unmodifiable(
              list.authorAvatarIndices ?? const <int>[],
            )
          : (acc == null
              ? const <int>[]
              : List<int>.unmodifiable(acc.avatars));

      summariesByListId[list.id] = ShoppingListCardSummary(
        totalItems: totalItems,
        purchasedItems: purchasedItems,
        totalCost: totalCost,
        isDone: isDone,
        authorAvatarIndices: avatars,
      );

      if (list.isArchived) {
        archivedLists.add(list);
      } else if (isDone) {
        purchasedLists.add(list);
      } else {
        activeLists.add(list);
      }
    }

    if (archivedLists.length > 1) {
      archivedLists.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }

    return ShoppingListsOverviewState(
      activeLists: List<ShoppingList>.unmodifiable(activeLists),
      purchasedLists: List<ShoppingList>.unmodifiable(purchasedLists),
      archivedLists: List<ShoppingList>.unmodifiable(archivedLists),
      summariesByListId:
          Map<String, ShoppingListCardSummary>.unmodifiable(summariesByListId),
    );
  });
}

/// Мемоизированный провайдер обзора списков покупок семьи (активные, завершённые, архив).
///
/// Подписывается на [familyAllItemsStreamProvider] только если среди списков есть
/// старые документы без денормализованных счётчиков (`!list.hasStoredSummary`).
final shoppingListsOverviewProvider = Provider.autoDispose
    .family<AsyncValue<ShoppingListsOverviewState>, String>((ref, familyId) {
  final listsAsync = ref.watch(shoppingListsStreamProvider(familyId));
  final needsLegacyItemScan =
      listsAsync.value?.any((l) => !l.hasStoredSummary) ?? false;
  final allItems = needsLegacyItemScan
      ? ref.watch(
          familyAllItemsStreamProvider(familyId)
              .select((a) => a.value ?? const <ShoppingItem>[]),
        )
      : const <ShoppingItem>[];
  final avatarLookup = ref.watch(authorAvatarLookupProvider);
  final pendingDeleteIds =
      ref.watch(overviewPendingDeleteListIdsProvider(familyId));

  return listsAsync.whenData(
    (lists) => computeShoppingListsOverview(
      lists: lists,
      allItems: allItems,
      avatarLookup: avatarLookup,
      pendingDeleteListIds: pendingDeleteIds,
    ),
  );
});
