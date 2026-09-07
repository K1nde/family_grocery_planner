import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../data/items_repository.dart';
import '../data/shopping_lists_repository.dart';

/// Singleton-репозиторий товаров.
final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  return ItemsRepository();
});

/// Singleton-репозиторий списков покупок.
final shoppingListsRepositoryProvider = Provider<ShoppingListsRepository>((ref) {
  return ShoppingListsRepository();
});

/// Стрим всех списков конкретной семьи.
final shoppingListsStreamProvider =
    StreamProvider.autoDispose.family<List<ShoppingList>, String>((ref, familyId) {
  final repo = ref.watch(shoppingListsRepositoryProvider);
  return repo.streamLists(familyId);
});

/// Стрим всех товаров семьи (для подсчета общего бейджа/статистики).
final familyAllItemsStreamProvider =
    StreamProvider.autoDispose.family<List<ShoppingItem>, String>((ref, familyId) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByFamilyId(familyId);
});

/// Стрим товаров конкретного списка семьи.
final itemsByListStreamProvider = StreamProvider.autoDispose
    .family<List<ShoppingItem>, ({String familyId, String listId})>((ref, arg) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByList(
    familyId: arg.familyId,
    listId: arg.listId,
  );
});

/// Стрим товаров активного списка. Пересоздаётся при смене `listId`.
final itemsStreamProvider = StreamProvider.autoDispose
    .family<List<ShoppingItem>, String>((ref, listId) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByListId(listId);
});

class ActiveShoppingListNotifier extends Notifier<ShoppingList?> {
  @override
  ShoppingList? build() => null;

  void selectList(ShoppingList? list) {
    state = list;
  }

  void clear() {
    state = null;
  }
}

/// Провайдер текущего выбранного списка покупок (null = обзор всех списков).
final activeShoppingListProvider =
    NotifierProvider<ActiveShoppingListNotifier, ShoppingList?>(
  ActiveShoppingListNotifier.new,
);