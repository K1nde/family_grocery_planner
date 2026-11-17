import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/stores/services/stores_service.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../components/chips/store_badge.dart';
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

  Widget _buildThreeColumnOptionGrid(List<Widget> items) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 3) {
      if (i > 0) {
        rows.add(const SizedBox(height: 8));
      }
      rows.add(
        Row(
          children: [
            Expanded(child: items[i]),
            const SizedBox(width: 6),
            Expanded(
              child: i + 1 < items.length
                  ? items[i + 1]
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: i + 2 < items.length
                  ? items[i + 2]
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }

  Widget _buildStoreProperty() {
    final customStores = ref.watch(customStoresProvider);
    final storeRenames = ref.watch(storeRenamesProvider);
    final allStores = ref.watch(allStoresProvider);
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

    final rawName = _controller.selectedStoreName;
    final currentName = (rawName != null && rawName.isNotEmpty)
        ? resolveSyncedStoreKey(rawName, storeRenames, allStores)
        : rawName;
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
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.35),
                    border: const Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: _buildThreeColumnOptionGrid([
                    // Опция «Без магазина»
                    InkWell(
                      key: const ValueKey('store_option_none'),
                      borderRadius: BorderRadius.circular(8),
                      splashColor: Colors.transparent,
                      onTap: () {
                        _controller.setSelectedStore(null);
                        _controller.setSelectedStoreName(null);
                        setState(() {
                          _isStoreExpanded = false;
                        });
                        unawaited(HapticFeedback.selectionClick());
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: isNoStore
                              ? AppColors.primaryAccent.withValues(alpha: 0.14)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isNoStore
                                ? AppColors.primaryAccent
                                : AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            StoreOffIcon(
                              size: 16,
                              color: isNoStore
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                context.l10n.noStoreLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: isNoStore
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isNoStore
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ...allStoreOptions.map((opt) {
                      final isSelected = !isNoStore &&
                          currentName.toLowerCase() == opt.name.toLowerCase();
                      return InkWell(
                        key: ValueKey('store_option_${opt.name}'),
                        borderRadius: BorderRadius.circular(8),
                        splashColor: Colors.transparent,
                        onTap: () {
                          _controller.setSelectedStore(opt.type);
                          _controller.setSelectedStoreName(opt.name);
                          setState(() {
                            _isStoreExpanded = false;
                          });
                          unawaited(HapticFeedback.selectionClick());
                        },
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryAccent.withValues(alpha: 0.14)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                  : AppColors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              StoreSelector.buildStoreLogoForName(
                                opt.name,
                                size: 16,
                                iconName: opt.iconName,
                                customImagePath: opt.imagePath,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  opt.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ]),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildTagProperty() {
    final availableTags = ref.watch(customTagsProvider);
    final rawTag = _controller.selectedTag;
    final currentTag = rawTag == null
        ? null
        : availableTags.where((t) => t.id == rawTag.id).firstOrNull ?? rawTag;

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
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Color(currentTag.colorValue)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          currentTag.name,
                          style: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            color: Color(currentTag.colorValue),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const Icon(
                    Icons.label_off_outlined,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 7),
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
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.35),
                    border: const Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: _buildThreeColumnOptionGrid([
                    InkWell(
                      key: const ValueKey('tag_option_none'),
                      borderRadius: BorderRadius.circular(8),
                      splashColor: Colors.transparent,
                      onTap: () {
                        _controller.setSelectedTag(null);
                        setState(() {
                          _isTagExpanded = false;
                        });
                        unawaited(HapticFeedback.selectionClick());
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: currentTag == null
                              ? AppColors.primaryAccent.withValues(alpha: 0.14)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: currentTag == null
                                ? AppColors.primaryAccent
                                : AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.label_off_outlined,
                              size: 16,
                              color: currentTag == null
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                context.l10n.untagged,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: currentTag == null
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: currentTag == null
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ...availableTags.map((tag) {
                      final isSelected = currentTag?.id == tag.id;
                      final tagColor = Color(tag.colorValue);
                      return InkWell(
                        key: ValueKey('tag_option_${tag.id}'),
                        borderRadius: BorderRadius.circular(8),
                        splashColor: Colors.transparent,
                        onTap: () {
                          _controller.setSelectedTag(tag);
                          setState(() {
                            _isTagExpanded = false;
                          });
                          unawaited(HapticFeedback.selectionClick());
                        },
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: tagColor.withValues(
                              alpha: isSelected ? 0.24 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? tagColor
                                  : tagColor.withValues(alpha: 0.28),
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            tag.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelMedium.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: tagColor,
                            ),
                          ),
                        ),
                      );
                    }),
                  ]),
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
