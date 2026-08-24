import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/shopping_item.dart';
import '../../components/cards/budget_summary_card.dart';
import '../../components/cards/shopping_item_tile.dart';
import '../../components/chips/filter_chip.dart';
import '../../components/dialogs/clear_purchased_dialog.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_spacing.dart';
import '../item_form/item_form_screen.dart';
import '../settings/settings_screen.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';

class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  StoreType? _storeFilter;

  // ---------------------------------------------------------------------------
  // Маппинг между UI и моделью
  // ---------------------------------------------------------------------------

  StoreType _storeKeyToType(String key) {
    switch (key) {
      case 'kroger':
        return StoreType.kroger;
      case 'other':
        return StoreType.other;
      case 'walmart':
      default:
        return StoreType.walmart;
    }
  }

  String _storeTypeToKey(StoreType type) {
    switch (type) {
      case StoreType.kroger:
        return 'kroger';
      case StoreType.other:
        return 'other';
      case StoreType.walmart:
        return 'walmart';
    }
  }

  ShoppingItemStatus _isDoneToStatus(bool isDone) {
    return isDone ? ShoppingItemStatus.purchased : ShoppingItemStatus.planned;
  }

  // ---------------------------------------------------------------------------
  // Вычисляемые свойства
  // ---------------------------------------------------------------------------

  List<ShoppingItem> _getVisibleItems(List<ShoppingItem> items) {
    final filtered = _storeFilter == null
        ? List.of(items)
        : items.where((item) => _storeKeyToType(item.storeKey) == _storeFilter).toList();

    filtered.sort((a, b) {
      if (a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return filtered;
  }

  Map<StoreType, double> _calculateStoreTotals(List<ShoppingItem> items) {
    final totals = {
      for (final store in StoreType.values) store: 0.0,
    };

    for (final item in items) {
      if (item.isDone) continue;
      final price = item.estimatedPrice;
      if (price == null) continue;
      final storeType = _storeKeyToType(item.storeKey);
      totals[storeType] = (totals[storeType] ?? 0.0) + price * item.quantity;
    }

    return totals;
  }

  double _calculateTotal(Map<StoreType, double> storeTotals) {
    return storeTotals.values.fold(0.0, (sum, value) => sum + value);
  }

  int _countItemsWithoutPrice(List<ShoppingItem> items) {
    return items.where((item) => !item.isDone && item.estimatedPrice == null).length;
  }

  int _countFor(List<ShoppingItem> items, StoreType? store) {
    if (store == null) return items.length;
    return items.where((item) => _storeKeyToType(item.storeKey) == store).length;
  }

  // ---------------------------------------------------------------------------
  // Действия
  // ---------------------------------------------------------------------------

  Future<void> _toggleItem(ShoppingItem item) async {
    final repo = ref.read(itemsRepositoryProvider);
    
    // Оптимистичное обновление
    ref.invalidate(itemsStreamProvider(ref.read(currentListIdProvider)!));
    
    try {
      await repo.toggleDone(item);
      if (mounted) {
        showAppSnackBar(context, 'Status updated');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Could not update status. Try again.');
      }
    }
  }

  Future<void> _deleteItem(ShoppingItem item) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Delete item?',
      message: '"${item.name}" will be removed from the list.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );

    if (confirmed == true) {
      final repo = ref.read(itemsRepositoryProvider);
      try {
        await repo.deleteItem(item.id);
        if (mounted) {
          showAppSnackBar(context, 'Item deleted');
        }
      } catch (e) {
        if (mounted) {
          showAppSnackBar(context, 'Could not delete item. Try again.');
        }
      }
    }
  }

  Future<void> _addItem() async {
    final listId = ref.read(currentListIdProvider);
    if (listId == null) return;

    final result = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (_) => const ItemFormScreen(),
      ),
    );

    if (result == null) return;

    final repo = ref.read(itemsRepositoryProvider);
    final familyId = ref.read(currentFamilyIdProvider);
    
    final newItem = ShoppingItem(
      id: '', // будет сгенерирован в репозитории
      listId: listId,
      familyId: familyId ?? '',
      name: result['name'] as String,
      brand: null,
      size: null,
      quantity: result['quantity'] as int,
      storeKey: _storeTypeToKey(result['store'] as StoreType),
      estimatedPrice: result['price'] as double?,
      currency: 'USD',
      note: result['note'] as String?,
      isDone: false,
      addedBy: '', // TODO: получить из auth
      updatedAt: DateTime.now(),
    );

    try {
      await repo.addItem(newItem);
      if (mounted) {
        showAppSnackBar(context, 'Item added');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Could not add item. Try again.');
      }
    }
  }
  Future<void> _editItem(ShoppingItem item) async {
  final result = await Navigator.of(context).push<Map<String, Object?>>(
    MaterialPageRoute(
      builder: (_) => ItemFormScreen(item: item),
    ),
  );

  if (result == null) return; // Пользователь нажал Cancel

  final repo = ref.read(itemsRepositoryProvider);

  // Создаём обновлённый товар с теми же id, listId, familyId, addedBy
  final updatedItem = ShoppingItem(
    id: item.id,
    listId: item.listId,
    familyId: item.familyId,
    name: result['name'] as String,
    brand: item.brand, // Сохраняем существующие поля
    size: item.size,
    quantity: result['quantity'] as int,
    storeKey: _storeTypeToKey(result['store'] as StoreType),
    estimatedPrice: result['price'] as double?,
    currency: item.currency,
    note: result['note'] as String?,
    isDone: item.isDone, // Сохраняем статус
    addedBy: item.addedBy,
    updatedAt: DateTime.now(),
  );

  try {
    await repo.updateItem(updatedItem);
    if (mounted) {
      showAppSnackBar(context, 'Item updated');
    }
  } catch (e) {
    if (mounted) {
      showAppSnackBar(context, 'Could not update item. Try again.');
    }
  }
}
  Future<void> _clearPurchased(List<ShoppingItem> items) async {
    final purchasedItems = items.where((item) => item.isDone).toList();
    
    if (purchasedItems.isEmpty) {
      showAppSnackBar(context, 'No purchased items');
      return;
    }

    final confirmed = await showClearPurchasedDialog(
      context,
      purchasedCount: purchasedItems.length,
    );

    if (confirmed == true) {
      final repo = ref.read(itemsRepositoryProvider);
      try {
        // Удаляем все купленные товары
        for (final item in purchasedItems) {
          await repo.deleteItem(item.id);
        }
        if (mounted) {
          showAppSnackBar(context, 'Purchased items cleared');
        }
      } catch (e) {
        if (mounted) {
          showAppSnackBar(context, 'Could not clear items. Try again.');
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final listId = ref.watch(currentListIdProvider);
    
    if (listId == null) {
      return const Scaffold(
        body: LoadingState(),
      );
    }

    final itemsAsync = ref.watch(itemsStreamProvider(listId));

    return itemsAsync.when(
      loading: () => const Scaffold(
        body: LoadingState(),
      ),
      error: (error, stack) => Scaffold(
        body: ErrorState(
          message: 'Could not load items',
          onRetry: () {
            ref.invalidate(itemsStreamProvider(listId));
          },
        ),
      ),
      data: (items) => _buildContent(items),
    );
  }

  Widget _buildContent(List<ShoppingItem> items) {
    final visibleItems = _getVisibleItems(items);
    final storeTotals = _calculateStoreTotals(items);
    final total = _calculateTotal(storeTotals);
    final itemsWithoutPrice = _countItemsWithoutPrice(items);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smith Family'), // TODO: получить из семьи
        actions: [
          IconButton(
            tooltip: 'Invite members',
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () {
              showAppSnackBar(context, 'Invite code: K4T9LZ'); // TODO: получить из семьи
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') {
                _clearPurchased(items);
              } else if (value == 'settings') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear',
                child: Text('Clear purchased'),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Text('Settings'),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.screenPadding,
                AppSpacing.screenPadding,
                0,
              ),
              child: BudgetSummaryCard(
                total: total,
                storeTotals: storeTotals,
                itemsWithoutPrice: itemsWithoutPrice,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                itemCount: StoreType.values.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return AppFilterChip(
                      label: 'All (${_countFor(items, null)})',
                      selected: _storeFilter == null,
                      onSelected: () {
                        setState(() {
                          _storeFilter = null;
                        });
                      },
                    );
                  }
                  final store = StoreType.values[index - 1];
                  return AppFilterChip(
                    label: store.label,
                    amount: formatUsd(storeTotals[store] ?? 0),
                    selected: _storeFilter == store,
                    onSelected: () {
                      setState(() {
                        _storeFilter = store;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: visibleItems.isEmpty
                  ? EmptyState(
                      icon: Icons.shopping_cart_outlined,
                      title: 'No items yet',
                      message: _storeFilter == null
                          ? 'Add your first item and choose a store.'
                          : 'No ${_storeFilter?.label} items yet.',
                      actionLabel: 'Add Item',
                      onAction: _addItem,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.screenPadding),
                      itemCount: visibleItems.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = visibleItems[index];
                        return ShoppingItemTile(
                          name: item.name,
                          store: _storeKeyToType(item.storeKey),
                          quantity: item.quantity,
                          estimatedPrice: item.estimatedPrice,
                          note: item.note,
                          status: _isDoneToStatus(item.isDone),
                          onTap: () => _editItem(item),
                          onStatusChanged: (_) => _toggleItem(item),
                          onDelete: () => _deleteItem(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
    );
  }
}