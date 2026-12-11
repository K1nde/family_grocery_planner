import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../auth/providers/auth_providers.dart';
import '../../family/presentation/providers/family_providers.dart';
import '../data/items_repository.dart';
import '../data/shopping_lists_repository.dart';
import '../services/barcode_catalog_service.dart';
import '../services/item_image_storage_service.dart';
import '../services/pending_item_image_queue.dart';

/// Singleton-провайдер каталога и онлайн-поиска штрихкодов.
final barcodeCatalogServiceProvider = Provider<BarcodeCatalogService>((ref) {
  return BarcodeCatalogService();
});

/// Singleton-провайдер сервиса хранения и очистки миниатюр товаров.
final itemImageStorageServiceProvider =
    Provider<ItemImageStorageService>((ref) {
  return ItemImageStorageService();
});

/// Singleton-провайдер офлайн-очереди загрузки фото товаров.
final pendingItemImageQueueProvider = Provider<PendingItemImageQueue>((ref) {
  final syncEnabled = ref.watch(familySyncEnabledProvider);
  return PendingItemImageQueue(
    storageService: ref.watch(itemImageStorageServiceProvider),
    firestore: syncEnabled ? ref.watch(firestoreProvider) : null,
  );
});

/// Singleton-репозиторий товаров.
final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  final repo = ItemsRepository(
    firestore: ref.watch(firestoreProvider),
    imageStorageService: ref.watch(itemImageStorageServiceProvider),
  );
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

/// Стрим списков конкретной семьи (ограничен [ShoppingListsRepository.defaultListsLimit]).
final shoppingListsStreamProvider =
    StreamProvider.autoDispose.family<List<ShoppingList>, String>((ref, familyId) {
  final repo = ref.watch(shoppingListsRepositoryProvider);
  return repo.streamLists(
    familyId,
    limit: ShoppingListsRepository.defaultListsLimit,
  );
});

/// Пагинированный стрим архивных списков конкретной семьи.
final archivedListsStreamProvider = StreamProvider.autoDispose
    .family<List<ShoppingList>, ({String familyId, int limit})>((ref, arg) {
  final repo = ref.watch(shoppingListsRepositoryProvider);
  return repo.streamArchivedLists(arg.familyId, limit: arg.limit);
});

/// Стрим недавних товаров семьи (ограничен [ItemsRepository.defaultFamilyItemsLimit]).
final familyAllItemsStreamProvider =
    StreamProvider.autoDispose.family<List<ShoppingItem>, String>((ref, familyId) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByFamilyId(
    familyId,
    limit: ItemsRepository.defaultFamilyItemsLimit,
  );
});

/// Ограниченный стрим последних товаров семьи для вычисления подсказок («Частые покупки»).
final familyRecentItemsStreamProvider =
    StreamProvider.autoDispose.family<List<ShoppingItem>, String>((ref, familyId) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByFamilyId(
    familyId,
    limit: ItemsRepository.defaultSuggestionsItemsLimit,
  );
});

/// Ограниченный стрим некупленных товаров семьи (для расчёта запланированных трат).
final familyPendingItemsStreamProvider =
    StreamProvider.autoDispose.family<List<ShoppingItem>, String>((ref, familyId) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamPendingItemsByFamilyId(
    familyId,
    limit: ItemsRepository.defaultFamilyItemsLimit,
  );
});

/// Стрим товаров конкретного списка семьи (ограничен [ItemsRepository.defaultListItemsLimit]).
final itemsByListStreamProvider = StreamProvider.autoDispose
    .family<List<ShoppingItem>, ({String familyId, String listId})>((ref, arg) {
  final repo = ref.watch(itemsRepositoryProvider);
  return repo.streamItemsByList(
    familyId: arg.familyId,
    listId: arg.listId,
    limit: ItemsRepository.defaultListItemsLimit,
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