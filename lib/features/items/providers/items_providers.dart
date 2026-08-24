import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/items_repository.dart';
import '../../../models/shopping_item.dart';

/// Singleton-репозиторий. При необходимости можно подменить в тестах.
final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  return ItemsRepository();
});

/// Стрим товаров активного списка. Пересоздаётся при смене `listId`.
final itemsStreamProvider = StreamProvider.autoDispose
    .family<List<ShoppingItem>, String>((ref, listId) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByListId(listId);
});