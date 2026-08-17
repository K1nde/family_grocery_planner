import 'package:flutter/material.dart';

import '../../components/cards/budget_summary_card.dart';
import '../../components/cards/shopping_item_tile.dart';
import '../../components/chips/filter_chip.dart';
import '../../components/dialogs/clear_purchased_dialog.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../theme/app_spacing.dart';
import '../item_form/item_form_screen.dart';
import '../settings/settings_screen.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  StoreType? _storeFilter;

  final List<_ListItem> _items = [
    const _ListItem(
      id: '1',
      name: 'Milk',
      store: StoreType.walmart,
      quantity: 2,
      price: 3.49,
      status: ShoppingItemStatus.planned,
    ),
    const _ListItem(
      id: '2',
      name: 'Bread',
      store: StoreType.kroger,
      quantity: 1,
      price: 2.99,
      status: ShoppingItemStatus.planned,
    ),
    const _ListItem(
      id: '3',
      name: 'Eggs',
      store: StoreType.walmart,
      quantity: 1,
      price: 4.29,
      status: ShoppingItemStatus.purchased,
    ),
    const _ListItem(
      id: '4',
      name: 'Paper towels',
      store: StoreType.other,
      quantity: 1,
      status: ShoppingItemStatus.planned,
    ),
  ];

  List<_ListItem> get _visibleItems {
    final items = _storeFilter == null
        ? List.of(_items)
        : _items.where((item) => item.store == _storeFilter).toList();

    items.sort((a, b) {
      if (a.status != b.status) {
        return a.status == ShoppingItemStatus.planned ? -1 : 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return items;
  }

  Map<StoreType, double> get _storeTotals {
    final totals = {
      for (final store in StoreType.values) store: 0.0,
    };

    for (final item in _items) {
      if (item.status != ShoppingItemStatus.planned) continue;

      final price = item.price;
      if (price == null) continue;

      totals[item.store] = (totals[item.store] ?? 0) + price * item.quantity;
    }

    return totals;
  }

  double get _total {
    return _storeTotals.values.fold(0.0, (sum, value) => sum + value);
  }

  int get _itemsWithoutPrice {
    return _items
        .where(
          (item) => item.status == ShoppingItemStatus.planned && item.price == null,
        )
        .length;
  }

  int _countFor(StoreType? store) {
    if (store == null) return _items.length;
    return _items.where((item) => item.store == store).length;
  }

  void _toggleItem(String id) {
    setState(() {
      final index = _items.indexWhere((item) => item.id == id);
      if (index == -1) return;

      final item = _items[index];

      _items[index] = item.copyWith(
        status: item.status == ShoppingItemStatus.planned
            ? ShoppingItemStatus.purchased
            : ShoppingItemStatus.planned,
      );
    });

    showAppSnackBar(context, 'Status updated');
  }

  Future<void> _deleteItem(_ListItem item) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Delete item?',
      message: '"${item.name}" will be removed from the list.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );

    if (confirmed == true) {
      setState(() {
        _items.removeWhere((e) => e.id == item.id);
      });

      if (mounted) {
        showAppSnackBar(context, 'Item deleted');
      }
    }
  }

  Future<void> _addItem() async {
    final result = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (_) => const ItemFormScreen(),
      ),
    );

    if (result == null) return;

    setState(() {
      _items.add(
        _ListItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: result['name'] as String,
          store: result['store'] as StoreType,
          quantity: result['quantity'] as int,
          price: result['price'] as double?,
          note: result['note'] as String?,
          status: ShoppingItemStatus.planned,
        ),
      );
    });

    if (mounted) {
      showAppSnackBar(context, 'Item added');
    }
  }

  Future<void> _clearPurchased() async {
    final purchasedCount = _items
        .where((item) => item.status == ShoppingItemStatus.purchased)
        .length;

    if (purchasedCount == 0) {
      showAppSnackBar(context, 'No purchased items');
      return;
    }

    final confirmed = await showClearPurchasedDialog(
      context,
      purchasedCount: purchasedCount,
    );

    if (confirmed == true) {
      setState(() {
        _items.removeWhere(
          (item) => item.status == ShoppingItemStatus.purchased,
        );
      });

      if (mounted) {
        showAppSnackBar(context, 'Purchased items cleared');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _visibleItems;
    final storeTotals = _storeTotals;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smith Family'),
        actions: [
          IconButton(
            tooltip: 'Invite members',
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () {
              showAppSnackBar(context, 'Invite code: K4T9LZ');
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') {
                _clearPurchased();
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
                total: _total,
                storeTotals: storeTotals,
                itemsWithoutPrice: _itemsWithoutPrice,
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
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return AppFilterChip(
                      label: 'All (${_countFor(null)})',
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
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = visibleItems[index];

                        return ShoppingItemTile(
                          name: item.name,
                          store: item.store,
                          quantity: item.quantity,
                          estimatedPrice: item.price,
                          note: item.note,
                          status: item.status,
                          onTap: () {
                            showAppSnackBar(context, 'Edit item placeholder');
                          },
                          onStatusChanged: (_) => _toggleItem(item.id),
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

class _ListItem {
  const _ListItem({
    required this.id,
    required this.name,
    required this.store,
    required this.quantity,
    required this.status,
    this.price,
    this.note,
  });

  final String id;
  final String name;
  final StoreType store;
  final int quantity;
  final double? price;
  final String? note;
  final ShoppingItemStatus status;

  _ListItem copyWith({
    String? id,
    String? name,
    StoreType? store,
    int? quantity,
    double? price,
    String? note,
    ShoppingItemStatus? status,
  }) {
    return _ListItem(
      id: id ?? this.id,
      name: name ?? this.name,
      store: store ?? this.store,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      note: note ?? this.note,
      status: status ?? this.status,
    );
  }
}