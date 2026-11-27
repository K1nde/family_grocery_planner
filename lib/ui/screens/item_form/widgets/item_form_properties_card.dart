import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/item_form_controller.dart';
import 'item_form_property_shared.dart';
import 'item_form_store_picker.dart';
import 'item_form_tag_picker.dart';

export 'item_form_property_shared.dart' show DecimalTextInputFormatter;

/// Единая карточка атрибутов товара (Notion Property Card):
/// магазин, тег, количество, цена и заметка.
class ItemFormPropertiesCard extends ConsumerStatefulWidget {
  const ItemFormPropertiesCard({
    super.key,
    required this.controller,
  });

  final ItemFormController controller;

  @override
  ConsumerState<ItemFormPropertiesCard> createState() =>
      _ItemFormPropertiesCardState();
}

class _ItemFormPropertiesCardState
    extends ConsumerState<ItemFormPropertiesCard> {
  bool _isStoreExpanded = false;
  bool _isTagExpanded = false;
  bool _isCustomQuantity = false;

  ItemFormController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    final qtyText = _controller.quantityController.text.trim();
    final initialQty = int.tryParse(qtyText) ?? 1;
    _isCustomQuantity = initialQty > 4;
  }

  Widget _buildStoreProperty() {
    return ItemFormStorePicker(
      controller: _controller,
      isExpanded: _isStoreExpanded,
      onToggleExpand: () {
        setState(() {
          _isStoreExpanded = !_isStoreExpanded;
          if (_isStoreExpanded) _isTagExpanded = false;
        });
      },
      onCollapse: () => setState(() => _isStoreExpanded = false),
    );
  }

  Widget _buildTagProperty() {
    return ItemFormTagPicker(
      controller: _controller,
      isExpanded: _isTagExpanded,
      onToggleExpand: () {
        setState(() {
          _isTagExpanded = !_isTagExpanded;
          if (_isTagExpanded) _isStoreExpanded = false;
        });
      },
      onCollapse: () => setState(() => _isTagExpanded = false),
    );
  }

  Widget _buildQuantityValue() {
    final qtyText = _controller.quantityController.text.trim();
    final qty = int.tryParse(qtyText) ?? 1;
    final isCustom = qty > 4 || _isCustomQuantity;

    Widget buildPill(int value) {
      final isSelected = !isCustom && qty == value;
      return InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          setState(() {
            _isCustomQuantity = false;
          });
          _controller.quantityController.text = value.toString();
          unawaited(HapticFeedback.selectionClick());
        },
        child: Container(
          width: 30,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryAccent.withValues(alpha: 0.14)
                : AppColors.surfaceVariant.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryAccent
                  : AppColors.outlineVariant,
              width: isSelected ? 1.2 : 0.8,
            ),
          ),
          child: Text(
            value.toString(),
            style: AppTextStyles.bodySecondary.copyWith(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? AppColors.primaryAccent
                  : AppColors.textPrimary,
            ),
          ),
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildPill(1),
          const SizedBox(width: 5),
          buildPill(2),
          const SizedBox(width: 5),
          buildPill(3),
          const SizedBox(width: 5),
          buildPill(4),
          const SizedBox(width: 5),
          if (!isCustom)
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                setState(() {
                  _isCustomQuantity = true;
                });
                if (qty <= 4) {
                  _controller.quantityController.text = '5';
                }
                unawaited(HapticFeedback.selectionClick());
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 0.8,
                  ),
                ),
                child: Text(
                  '5+',
                  style: AppTextStyles.bodySecondary.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          else
            Container(
              height: 28,
              width: 52,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.primaryAccent,
                  width: 1.2,
                ),
              ),
              child: Center(
                child: TextFormField(
                  controller: _controller.quantityController,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.primaryAccent,
                  ),
                  decoration: const InputDecoration(
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  onChanged: (val) {
                    if (val.isEmpty || val == '0' || val.startsWith('0')) {
                      final clean = val.replaceAll(RegExp(r'^0+'), '');
                      _controller.quantityController.text =
                          clean.isEmpty ? '1' : clean;
                      _controller.quantityController.selection =
                          TextSelection.collapsed(
                        offset: _controller.quantityController.text.length,
                      );
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuantityProperty() {
    return ItemFormPropertyRow(
      icon: Icons.tag_rounded,
      label: context.l10n.quantityLabel,
      child: _buildQuantityValue(),
    );
  }

  Widget _buildPriceValue() {
    final currency = ref.watch(currencyProvider);
    final affixStyle = AppTextStyles.bodyPrimary.copyWith(
      color: AppColors.textSecondary,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    );

    return TextFormField(
      controller: _controller.priceController,
      onTapOutside: (_) =>
          FocusManager.instance.primaryFocus?.unfocus(),
      style: AppTextStyles.bodyPrimary.copyWith(
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
      maxLength: 9,
      buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
          null,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.start,
      decoration: InputDecoration(
        hintText: currency.decimalDigits == 0 ? '0' : '0.00',
        hintStyle: AppTextStyles.bodySecondary.copyWith(
          color: AppColors.textTertiary,
          fontSize: 14,
        ),
        prefixText: currency.inputPrefixText,
        prefixStyle: affixStyle,
        suffixText: currency.inputSuffixText,
        suffixStyle: affixStyle,
        filled: false,
        fillColor: Colors.transparent,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
      inputFormatters: [
        DecimalTextInputFormatter(decimalRange: 2),
      ],
    );
  }

  Widget _buildPriceProperty() {
    return ItemFormPropertyRow(
      icon: Icons.payments_outlined,
      label: context.l10n.priceLabel,
      child: _buildPriceValue(),
    );
  }

  Widget _buildNoteValue() {
    return TextFormField(
      controller: _controller.noteController,
      onTapOutside: (_) =>
          FocusManager.instance.primaryFocus?.unfocus(),
      style: AppTextStyles.bodyPrimary.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      maxLength: 80,
      buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
          null,
      maxLines: 1,
      decoration: InputDecoration(
        hintText: context.l10n.noteHint,
        hintStyle: AppTextStyles.bodySecondary.copyWith(
          color: AppColors.textTertiary,
          fontSize: 14,
        ),
        filled: false,
        fillColor: Colors.transparent,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
      inputFormatters: [
        LengthLimitingTextInputFormatter(80),
      ],
    );
  }

  Widget _buildNoteProperty() {
    return ItemFormPropertyRow(
      icon: Icons.notes_rounded,
      label: context.l10n.noteLabel,
      child: _buildNoteValue(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Column(
            children: [
              _buildStoreProperty(),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
              _buildTagProperty(),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
              _buildQuantityProperty(),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
              _buildPriceProperty(),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
              _buildNoteProperty(),
            ],
          ),
        );
      },
    );
  }
}
