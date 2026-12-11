import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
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
  late final FocusNode _customQtyFocusNode;

  ItemFormController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _customQtyFocusNode = FocusNode()..addListener(_handleCustomQtyFocusChanged);
    final qtyText = _controller.quantityController.text.trim();
    final initialQty = int.tryParse(qtyText) ?? 1;
    _isCustomQuantity = initialQty > 4;
  }

  @override
  void dispose() {
    _customQtyFocusNode.removeListener(_handleCustomQtyFocusChanged);
    _customQtyFocusNode.dispose();
    super.dispose();
  }

  void _handleCustomQtyFocusChanged() {
    if (_customQtyFocusNode.hasFocus) return;
    final raw = _controller.quantityController.text.trim();
    final parsed = int.tryParse(raw);
    if (raw.isEmpty || parsed == null || parsed <= 0) {
      _controller.quantityController.text = '1';
      _controller.quantityController.selection =
          const TextSelection.collapsed(offset: 1);
    }
  }

  Widget _buildStoreProperty() {
    return ValueListenableBuilder<ItemFormStoreSelection>(
      valueListenable: _controller.storeSelectionNotifier,
      builder: (context, _, _) => ItemFormStorePicker(
        controller: _controller,
        isExpanded: _isStoreExpanded,
        onToggleExpand: () {
          setState(() {
            _isStoreExpanded = !_isStoreExpanded;
            if (_isStoreExpanded) _isTagExpanded = false;
          });
        },
        onCollapse: () => setState(() => _isStoreExpanded = false),
      ),
    );
  }

  Widget _buildTagProperty() {
    return ValueListenableBuilder<ItemTag?>(
      valueListenable: _controller.selectedTagNotifier,
      builder: (context, _, _) => ItemFormTagPicker(
        controller: _controller,
        isExpanded: _isTagExpanded,
        onToggleExpand: () {
          setState(() {
            _isTagExpanded = !_isTagExpanded;
            if (_isTagExpanded) _isStoreExpanded = false;
          });
        },
        onCollapse: () => setState(() => _isTagExpanded = false),
      ),
    );
  }

  Widget _buildQuantityValue() {
    final colors = AppThemeColors.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller.quantityController,
      builder: (context, qtyValue, _) {
        final qtyText = qtyValue.text.trim();
        final qty = int.tryParse(qtyText) ?? 1;
        final isCustom = qty > 4 || _isCustomQuantity;

        Widget buildPill(int value) {
          final isSelected = !isCustom && qty == value;
          return Semantics(
            button: true,
            selected: isSelected,
            child: InkWell(
              borderRadius: AppRadius.xsBorder,
              onTap: () {
                setState(() {
                  _isCustomQuantity = false;
                });
                _controller.quantityController.text = value.toString();
                unawaited(HapticFeedback.selectionClick());
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
                child: Center(
                  child: Container(
                    width: 34,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primaryAccent.withValues(alpha: 0.14)
                          : colors.surfaceVariant.withValues(alpha: 0.4),
                      borderRadius: AppRadius.xsBorder,
                      border: Border.all(
                        color: isSelected
                            ? colors.primaryAccent
                            : colors.outlineVariant,
                        width: isSelected ? 1.2 : 0.8,
                      ),
                    ),
                    child: Text(
                      value.toString(),
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? colors.primaryText
                            : colors.textPrimary,
                      ),
                    ),
                  ),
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
              const SizedBox(width: 2),
              buildPill(2),
              const SizedBox(width: 2),
              buildPill(3),
              const SizedBox(width: 2),
              buildPill(4),
              const SizedBox(width: 2),
              if (!isCustom)
                Semantics(
                  button: true,
                  selected: false,
                  child: InkWell(
                    borderRadius: AppRadius.xsBorder,
                    onTap: () {
                      setState(() {
                        _isCustomQuantity = true;
                      });
                      if (qty <= 4) {
                        _controller.quantityController.text = '5';
                      }
                      unawaited(HapticFeedback.selectionClick());
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surfaceVariant.withValues(alpha: 0.4),
                            borderRadius: AppRadius.xsBorder,
                            border: Border.all(
                              color: colors.outlineVariant,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            '5+',
                            style: AppTextStyles.bodySecondary.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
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
                color: colors.primaryAccent.withValues(alpha: 0.12),
                borderRadius: AppRadius.xsBorder,
                border: Border.all(
                  color: colors.primaryAccent,
                  width: 1.2,
                ),
              ),
              child: Center(
                child: TextFormField(
                  controller: _controller.quantityController,
                  focusNode: _customQtyFocusNode,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: colors.primaryText,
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
                    if (val.startsWith('0')) {
                      final clean = val.replaceAll(RegExp(r'^0+'), '');
                      _controller.quantityController.text = clean;
                      _controller.quantityController.selection =
                          TextSelection.collapsed(offset: clean.length);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
      },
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
    final colors = AppThemeColors.of(context);
    final currency = ref.watch(currencyProvider);
    final affixStyle = AppTextStyles.bodyPrimary.copyWith(
      color: colors.textSecondary,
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
      keyboardType: TextInputType.numberWithOptions(
        decimal: currency.decimalDigits > 0,
      ),
      textInputAction: TextInputAction.next,
      textAlign: TextAlign.start,
      decoration: InputDecoration(
        hintText: currency.decimalDigits == 0 ? '0' : '0.00',
        hintStyle: AppTextStyles.bodySecondary.copyWith(
          color: colors.textTertiary,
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
        DecimalTextInputFormatter(decimalRange: currency.decimalDigits),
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
      textInputAction: TextInputAction.done,
      buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
          null,
      maxLines: 1,
      decoration: InputDecoration(
        hintText: context.l10n.noteHint,
        hintStyle: AppTextStyles.bodySecondary.copyWith(
          color: AppThemeColors.of(context).textTertiary,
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
    final colors = AppThemeColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Column(
        children: [
          _buildStoreProperty(),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
          ),
          _buildTagProperty(),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
          ),
          _buildQuantityProperty(),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
          ),
          _buildPriceProperty(),
          Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
          ),
          _buildNoteProperty(),
        ],
      ),
    );
  }
}
