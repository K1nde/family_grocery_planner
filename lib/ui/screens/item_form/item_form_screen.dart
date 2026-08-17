import 'package:flutter/material.dart';

import '../../components/buttons/app_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../components/fields/price_field.dart';
import '../../components/fields/quantity_field.dart';
import '../../components/fields/store_selector.dart';
import '../../theme/app_spacing.dart';

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key});

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _noteController = TextEditingController();

  StoreType? _store = StoreType.walmart;
  int _quantity = 1;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_store == null) {
      showAppSnackBar(context, 'Choose a store');
      return;
    }

    final priceText = _priceController.text.trim();
    double? price;

    if (priceText.isNotEmpty) {
      price = double.tryParse(priceText);

      if (price == null || price < 0) {
        showAppSnackBar(context, 'Enter a valid price');
        return;
      }
    }

    Navigator.of(context).pop({
      'name': _nameController.text.trim(),
      'store': _store,
      'quantity': _quantity,
      'price': price,
      'note': _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add item'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Item name',
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter item name';
                    }

                    if (value.trim().length > 80) {
                      return 'Item name is too long';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                StoreSelector(
                  selected: _store,
                  onChanged: (store) {
                    setState(() {
                      _store = store;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                QuantityField(
                  value: _quantity,
                  onChanged: (value) {
                    setState(() {
                      _quantity = value;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                PriceField(
                  controller: _priceController,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Note',
                  hint: 'Optional note',
                  controller: _noteController,
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: 'Save item',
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