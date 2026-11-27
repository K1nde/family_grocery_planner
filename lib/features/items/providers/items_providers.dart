import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../auth/providers/auth_providers.dart';
import '../../family/presentation/providers/family_providers.dart';
import '../data/items_repository.dart';
import '../data/shopping_lists_repository.dart';
import '../services/barcode_catalog_service.dart';

/// Singleton-провайдер каталога и онлайн-поиска штрихкодов.
final barcodeCatalogServiceProvider = Provider<BarcodeCatalogService>((ref) {
  return BarcodeCatalogService();
});

/// Singleton-репозиторий товаров.
final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  final repo = ItemsRepository(firestore: ref.watch(firestoreProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

/// Singleton-репозиторий списков покупок.
final shoppingListsRepositoryProvider = Provider<ShoppingListsRepository>((ref) {
  final repo = ShoppingListsRepository(
    firestore: ref.watch(firestoreProvider),
    itemsRepository: ref.watch(itemsRepositoryProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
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

class ActiveShoppingListNotifier extends Notifier<ShoppingList?> {
  @override
  ShoppingList? build() {
    if (Firebase.apps.isNotEmpty) {
      ref.watch(currentUserIdProvider);
      ref.watch(currentFamilyIdProvider);
    }
    return null;
  }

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