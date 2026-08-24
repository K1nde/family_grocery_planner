import 'package:flutter/material.dart';

import '../../../models/shopping_item.dart';
import '../../components/buttons/app_button.dart';
import '../../components/fields/app_text_field.dart';
import '../../components/fields/store_selector.dart';
import '../../theme/app_spacing.dart';

/// Универсальная форма для создания и редактирования товара.
/// 
/// Если [item] передан — режим редактирования.
/// Если [item] == null — режим создания.
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.item});

  /// Существующий товар для редактирования (null для создания нового).
  final ShoppingItem? item;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _noteController;
  late StoreType _selectedStore;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    
    final item = widget.item;
    
    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(
      text: item?.quantity.toString() ?? '1',
    );
    _priceController = TextEditingController(
      text: item?.estimatedPrice?.toString() ?? '',
    );
    _noteController = TextEditingController(text: item?.note ?? '');
    _selectedStore = _storeKeyToType(item?.storeKey ?? 'walmart');
  }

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

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    final priceText = _priceController.text.trim();
    final price = priceText.isEmpty ? null : double.tryParse(priceText);
    final note = _noteController.text.trim();

    final result = <String, Object?>{
      'name': name,
      'quantity': quantity,
      'store': _selectedStore,
      'price': price,
      'note': note.isEmpty ? null : note,
    };

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Item' : 'Add Item'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                AppTextField(
                  controller: _nameController,
                  label: 'Item name',
                  hint: 'e.g. Milk',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter item name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                StoreSelector(
                  selected: _selectedStore,
                  onChanged: (store) {
                    setState(() {
                      _selectedStore = store;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _quantityController,
                  label: 'Quantity',
                  hint: '1',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter quantity';
                    }
                    final qty = int.tryParse(value.trim());
                    if (qty == null || qty < 1) {
                      return 'Quantity must be at least 1';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _priceController,
                  label: 'Estimated price (optional)',
                  hint: '0.00',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _noteController,
                  label: 'Note (optional)',
                  hint: 'e.g. Organic, 1 gallon',
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: _isEditing ? 'Save changes' : 'Add item',
                  expand: true,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}