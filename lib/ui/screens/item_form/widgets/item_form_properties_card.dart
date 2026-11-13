import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/stores/services/stores_service.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../components/fields/store_selector.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/item_form_controller.dart';

/// Форматтер для удобного ввода цены с поддержкой запятой/точки и максимум 2 знаков центов.
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.decimalRange = 2})
      : assert(decimalRange > 0);

  final int decimalRange;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String newText = newValue.text.replaceAll(',', '.');

    if (newText.isEmpty) {
      return newValue.copyWith(text: '');
    }

    if (newText.contains('.')) {
      final parts = newText.split('.');
      if (parts.length > 2) {
        return oldValue;
      }
      if (parts[1].length > decimalRange) {
        return oldValue;
      }
    }

    if (double.tryParse(newText) == null) {
      return oldValue;
    }

    return newValue.copyWith(text: newText);
  }
}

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

  Widget _buildPropertyRow({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 125,
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.textTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreProperty() {
    final customStores = ref.watch(customStoresProvider);
    final allStoreOptions = <({
      StoreType type,
      String name,
      String displayName,
      String? iconName,
      String? imagePath,
    })>[
      (
        type: StoreType.walmart,
        name: 'Walmart',
        displayName: 'Walmart',
        iconName: null,
        imagePath: null,
      ),
      (
        type: StoreType.kroger,
        name: 'Kroger',
        displayName: 'Kroger',
        iconName: null,
        imagePath: null,
      ),
    ];

    for (final custom in customStores) {
      final store = StoresService.deserializeStore(custom);
      final clean = store.name.trim();
      if (clean.isNotEmpty &&
          clean.toLowerCase() != 'walmart' &&
          clean.toLowerCase() != 'kroger' &&
          clean.toLowerCase() != 'other' &&
          clean.toLowerCase() != 'другой') {
        allStoreOptions.add((
          type: StoreType.other,
          name: clean,
          displayName: clean,
          iconName: store.iconName,
          imagePath: store.customImagePath,
        ));
      }
    }

    final currentName = _controller.selectedStoreName;
    final isNoStore = currentName == null ||
        currentName.isEmpty ||
        currentName.toLowerCase() == 'without_store' ||
        currentName.toLowerCase() == 'other' ||
        currentName.toLowerCase() == 'другой';

    return Column(
      children: [
        InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          onTap: () {
            FocusScope.of(context).unfocus();
            setState(() {
              _isStoreExpanded = !_isStoreExpanded;
              if (_isStoreExpanded) _isTagExpanded = false;
            });
            unawaited(HapticFeedback.selectionClick());
          },
          child: _buildPropertyRow(
            icon: Icons.storefront_outlined,
            label: context.l10n.filterTabStore,
            child: Row(
              children: [
                StoreSelector.buildStoreLogoForName(
                  isNoStore ? null : currentName,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isNoStore
                        ? context.l10n.noStoreLabel
                        : currentName,
                    style: isNoStore
                        ? AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 14,
                          )
                        : AppTextStyles.bodyPrimary.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AnimatedRotation(
                  turns: _isStoreExpanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          child: _isStoreExpanded
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.35),
                    border: const Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Опция «Без магазина»
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          _controller.setSelectedStore(null);
                          _controller.setSelectedStoreName(null);
                          setState(() {
                            _isStoreExpanded = false;
                          });
                          unawaited(HapticFeedback.selectionClick());
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: isNoStore
                                ? AppColors.primaryAccent.withValues(alpha: 0.12)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isNoStore
                                  ? AppColors.primaryAccent
                                  : AppColors.outlineVariant,
                              width: isNoStore ? 1.2 : 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.l10n.noStoreLabel,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 13,
                                  fontWeight: isNoStore
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isNoStore
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                ),
                              ),
                              if (isNoStore) ...[
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: AppColors.primaryAccent,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      ...allStoreOptions.map((opt) {
                        final isSelected = !isNoStore &&
                            currentName.toLowerCase() == opt.name.toLowerCase();
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            _controller.setSelectedStore(opt.type);
                            _controller.setSelectedStoreName(opt.name);
                            setState(() {
                              _isStoreExpanded = false;
                            });
                            unawaited(HapticFeedback.selectionClick());
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.12)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryAccent
                                    : AppColors.outlineVariant,
                                width: isSelected ? 1.2 : 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StoreSelector.buildStoreLogoForName(
                                  opt.name,
                                  size: 18,
                                  iconName: opt.iconName,
                                  customImagePath: opt.imagePath,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  opt.displayName,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: AppColors.primaryAccent,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildTagProperty() {
    final availableTags = ref.watch(customTagsProvider);
    final currentTag = _controller.selectedTag;

    return Column(
      children: [
        InkWell(
          onTap: () {
            FocusScope.of(context).unfocus();
            setState(() {
              _isTagExpanded = !_isTagExpanded;
              if (_isTagExpanded) _isStoreExpanded = false;
            });
            unawaited(HapticFeedback.selectionClick());
          },
          child: _buildPropertyRow(
            icon: Icons.label_outline_rounded,
            label: context.l10n.filterTabTag,
            child: Row(
              children: [
                if (currentTag != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Color(currentTag.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      currentTag.name,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: Text(
                      context.l10n.untagged,
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                AnimatedRotation(
                  turns: _isTagExpanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          child: _isTagExpanded
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.35),
                    border: const Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          _controller.setSelectedTag(null);
                          setState(() {
                            _isTagExpanded = false;
                          });
                          unawaited(HapticFeedback.selectionClick());
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: currentTag == null
                                ? AppColors.primaryAccent.withValues(alpha: 0.12)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: currentTag == null
                                  ? AppColors.primaryAccent
                                  : AppColors.outlineVariant,
                              width: currentTag == null ? 1.2 : 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.l10n.untagged,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 13,
                                  fontWeight: currentTag == null
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: currentTag == null
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                ),
                              ),
                              if (currentTag == null) ...[
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: AppColors.primaryAccent,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      ...availableTags.map((tag) {
                        final isSelected = currentTag?.id == tag.id;
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            _controller.setSelectedTag(tag);
                            setState(() {
                              _isTagExpanded = false;
                            });
                            unawaited(HapticFeedback.selectionClick());
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.12)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryAccent
                                    : AppColors.outlineVariant,
                                width: isSelected ? 1.2 : 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: Color(tag.colorValue),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tag.name,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: AppColors.primaryAccent,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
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

    return Row(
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
    );
  }

  Widget _buildQuantityProperty() {
    return _buildPropertyRow(
      icon: Icons.tag_rounded,
      label: context.l10n.quantityLabel,
      child: _buildQuantityValue(),
    );
  }

  Widget _buildPriceValue() {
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
        hintText: '0.00',
        hintStyle: AppTextStyles.bodySecondary.copyWith(
          color: AppColors.textTertiary,
          fontSize: 14,
        ),
        prefixText: '\$ ',
        prefixStyle: AppTextStyles.bodyPrimary.copyWith(
          color: AppColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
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
        DecimalTextInputFormatter(decimalRange: 2),
      ],
    );
  }

  Widget _buildPriceProperty() {
    return _buildPropertyRow(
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
    return _buildPropertyRow(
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
