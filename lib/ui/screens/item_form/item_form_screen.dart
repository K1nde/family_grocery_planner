import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/item_suggestions_provider.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'controllers/item_form_controller.dart';
import 'widgets/item_form_image_sheet.dart';
import 'widgets/item_form_scanner_section.dart';
import 'widgets/item_form_suggestions_section.dart';
import 'widgets/item_form_voice_section.dart';

export 'controllers/item_form_controller.dart' show ItemInputMode;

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
    String newText = newValue.text.replaceAll(',', '.');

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

/// Модальная шторка добавления и редактирования товара.
///
/// Поддерживает 3 способа ввода:
/// 1. Ручной (Manual) — стандартный ввод полей в стиле форм авторизации.
/// 2. Голосом (Voice) — диктовка через микрофон и интеллектуальный парсинг.
/// 3. Сканер (Scan) — сканирование штрихкода через камеру устройства.
class ItemFormScreen extends ConsumerStatefulWidget {
  const ItemFormScreen({
    super.key,
    this.item,
    this.initialMode = ItemInputMode.manual,
    this.initialName,
    this.initialQuantity,
    this.initialStoreKey,
    this.initialTag,
    this.onSaveAndContinue,
  });

  /// Существующий товар для редактирования (null для создания нового).
  final ShoppingItem? item;

  /// Начальный режим ввода (ручной, голос, сканер).
  final ItemInputMode initialMode;

  /// Начальное название товара (например, переданное из умной строки).
  final String? initialName;

  /// Начальное количество.
  final int? initialQuantity;

  /// Начальный ключ магазина.
  final String? initialStoreKey;

  /// Начальный тег / категория.
  final ItemTag? initialTag;

  /// Callback для непрерывного добавления товаров («Добавить ещё») без закрытия шторки.
  final Future<void> Function(Map<String, Object?> itemData)? onSaveAndContinue;

  /// Открывает экран формы добавления/редактирования товара.
  static Future<Map<String, Object?>?> show(
    BuildContext context, {
    ShoppingItem? item,
    ItemInputMode initialMode = ItemInputMode.manual,
    String? initialName,
    int? initialQuantity,
    String? initialStoreKey,
    ItemTag? initialTag,
    Future<void> Function(Map<String, Object?> itemData)? onSaveAndContinue,
  }) {
    return Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute<Map<String, Object?>>(
        fullscreenDialog: true,
        builder: (_) => ItemFormScreen(
          item: item,
          initialMode: initialMode,
          initialName: initialName,
          initialQuantity: initialQuantity,
          initialStoreKey: initialStoreKey,
          initialTag: initialTag,
          onSaveAndContinue: onSaveAndContinue,
        ),
      ),
    );
  }

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final ItemFormController _controller;
  late final FocusNode _nameFocusNode;
  bool _addMoreEnabled = false;
  bool _isSavingContinuously = false;
  bool _isStoreExpanded = false;
  bool _isTagExpanded = false;
  bool _isCustomQuantity = false;

  @override
  void initState() {
    super.initState();
    _nameFocusNode = FocusNode();
    _controller = ItemFormController(
      initialItem: widget.item,
      initialName: widget.initialName,
      initialQuantity: widget.initialQuantity,
      initialStoreKey: widget.initialStoreKey,
      initialTag: widget.initialTag,
      vsync: this,
    );
    final initialQty = widget.initialQuantity ?? widget.item?.quantity ?? 1;
    _isCustomQuantity = initialQty > 4;
    if (widget.initialMode != ItemInputMode.manual) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.setMode(widget.initialMode);
          if (widget.initialMode == ItemInputMode.voice) {
            final locale = Localizations.localeOf(context).languageCode;
            _controller.toggleVoiceListening(localeCode: locale);
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSavingContinuously) return;

    if (!_controller.isEditing) {
      if (_controller.currentMode == ItemInputMode.voice &&
          _controller.parsedVoiceItems.isEmpty &&
          _controller.lastParsedVoiceData == null &&
          _controller.nameController.text.trim().isEmpty) {
        showAppSnackBar(context, context.l10n.voiceInputPrompt);
        return;
      }
      if (_controller.currentMode == ItemInputMode.scan &&
          _controller.lastScannedProduct == null &&
          _controller.nameController.text.trim().isEmpty) {
        showAppSnackBar(context, context.l10n.scanBarcodePrompt);
        return;
      }
    }
    final result = _controller.prepareSaveResult(formKey: _formKey);
    if (result == null) return;

    if (!_controller.isEditing && _addMoreEnabled && widget.onSaveAndContinue != null) {
      setState(() {
        _isSavingContinuously = true;
      });
      try {
        await widget.onSaveAndContinue!(result);
        HapticFeedback.mediumImpact();
        if (mounted) {
          final addedName = (result['name'] as String?)?.trim() ?? '';
          showAppSnackBar(
            context,
            context.l10n.itemAddedContinuously(addedName),
          );
          _controller.resetForNextItem();
          setState(() {
            _isStoreExpanded = false;
            _isTagExpanded = false;
            _isCustomQuantity = false;
          });
          _nameFocusNode.requestFocus();
        }
      } catch (e) {
        if (mounted) {
          showAppSnackBar(context, context.l10n.addItemFailed);
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSavingContinuously = false;
          });
        }
      }
    } else {
      Navigator.of(context).pop(result);
    }
  }

  Widget _buildPropertyRow({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 112,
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
                    ),
                    maxLines: 1,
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
    final allStoreOptions = <({StoreType type, String name, String displayName, String? iconName, String? imagePath})>[
      (type: StoreType.walmart, name: 'Walmart', displayName: 'Walmart', iconName: null, imagePath: null),
      (type: StoreType.kroger, name: 'Kroger', displayName: 'Kroger', iconName: null, imagePath: null),
      (type: StoreType.other, name: 'Other', displayName: context.l10n.storeOther, iconName: null, imagePath: null),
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
            HapticFeedback.selectionClick();
          },
          child: _buildPropertyRow(
            icon: Icons.storefront_outlined,
            label: context.l10n.filterTabStore,
            child: Row(
              children: [
                StoreSelector.buildStoreLogoForName(
                  currentName,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentName,
                    style: AppTextStyles.bodyPrimary.copyWith(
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
                    children: allStoreOptions.map((opt) {
                      final isSelected = currentName.toLowerCase() ==
                              opt.name.toLowerCase() ||
                          (opt.name == 'Other' &&
                              _controller.selectedStore == StoreType.other &&
                              (currentName == 'Other' ||
                                  currentName == context.l10n.storeOther));
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          _controller.setSelectedStore(opt.type);
                          _controller.setSelectedStoreName(opt.name);
                          setState(() {
                            _isStoreExpanded = false;
                          });
                          HapticFeedback.selectionClick();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryAccent.withValues(alpha: 0.12)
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
                    }).toList(),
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
            HapticFeedback.selectionClick();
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
                      // Опция "Без тега"
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          _controller.setSelectedTag(null);
                          setState(() {
                            _isTagExpanded = false;
                          });
                          HapticFeedback.selectionClick();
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
                      // Список доступных тегов
                      ...availableTags.map((tag) {
                        final isSelected = currentTag?.id == tag.id;
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            _controller.setSelectedTag(tag);
                            setState(() {
                              _isTagExpanded = false;
                            });
                            HapticFeedback.selectionClick();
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
          HapticFeedback.selectionClick();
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
              HapticFeedback.selectionClick();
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

  Widget _buildNoteProperty() {
    return _buildPropertyRow(
      icon: Icons.notes_rounded,
      label: context.l10n.noteLabel,
      child: _buildNoteValue(),
    );
  }

  /// Компактный чип выбора альтернативного режима ввода в стиле Notion
  Widget _buildInputModeChip({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        onTap();
        HapticFeedback.selectionClick();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryAccent.withValues(alpha: 0.12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? AppColors.primaryAccent : AppColors.outlineVariant,
            width: isActive ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isActive ? AppColors.primaryAccent : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.bodySecondary.copyWith(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? AppColors.primaryAccent : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteValue() {
    return TextFormField(
      controller: _controller.noteController,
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

  Widget _buildTitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => showItemImagePickerSheet(
                context,
                _controller,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: ItemImagePreviewWidget(
                        imageUrl: _controller.selectedImageUrl,
                        itemName: _controller.nameController.text.trim(),
                        categoryInfo: _controller.currentCategoryInfo,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -3,
                    bottom: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Поле: Название товара (Notion Page Title - чистый заголовок без рамки)
            Expanded(
              child: TextFormField(
                controller: _controller.nameController,
                focusNode: _nameFocusNode,
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  height: 1.25,
                ),
                maxLength: 60,
                minLines: 1,
                maxLines: null,
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(60),
                ],
                decoration: InputDecoration(
                  hintText: context.l10n.itemNameHint,
                  hintStyle: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.textTertiary,
                  ),
                  filled: false,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return context.l10n.enterItemNameError;
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        if (!_controller.isEditing) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              _buildInputModeChip(
                icon: Icons.mic_rounded,
                label: context.l10n.inputModeVoice,
                isActive: _controller.currentMode == ItemInputMode.voice,
                onTap: () {
                  if (_controller.currentMode == ItemInputMode.voice) {
                    _controller.setMode(ItemInputMode.manual);
                  } else {
                    _controller.setMode(ItemInputMode.voice);
                  }
                },
              ),
              const SizedBox(width: 8),
              _buildInputModeChip(
                icon: Icons.qr_code_scanner_rounded,
                label: context.l10n.inputModeScan,
                isActive: _controller.currentMode == ItemInputMode.scan,
                onTap: () {
                  if (_controller.currentMode == ItemInputMode.scan) {
                    _controller.setMode(ItemInputMode.manual);
                  } else {
                    _controller.setMode(ItemInputMode.scan);
                  }
                },
              ),
            ],
          ),
        ],
      ],
    );
  }

  // Единая карточка атрибутов товара (Notion Property Card)
  Widget _buildPropertyCard() {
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
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          _buildTagProperty(),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          _buildQuantityProperty(),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          _buildPriceProperty(),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          _buildNoteProperty(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isCompact = screenWidth <= 360;
        final horizontalPadding = isCompact ? 12.0 : 16.0;

        final isEditing = _controller.isEditing;
        final showPropertyCard = isEditing ||
            _controller.currentMode == ItemInputMode.manual ||
            _controller.currentMode == ItemInputMode.scan ||
            (_controller.currentMode == ItemInputMode.voice &&
                _controller.parsedVoiceItems.length <= 1);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: AppColors.textPrimary,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            titleSpacing: 0,
            title: Text(
              _controller.isEditing
                  ? context.l10n.editItemTitle
                  : context.l10n.addItemTitle,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            bottom: true,
            child: Column(
              children: [
                // Прокручиваемое содержимое формы
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      8,
                      horizontalPadding,
                      16,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Верхний блок страницы Notion: Фото + Название + Чипы режимов
                          _buildTitleSection(),
                          const SizedBox(height: 12),

                          // 2. Секция голосового ввода
                          if (!isEditing &&
                              _controller.currentMode == ItemInputMode.voice) ...[
                            ItemFormVoiceSection(controller: _controller),
                            if (showPropertyCard)
                              const SizedBox(height: AppSpacing.md),
                          ],

                          // 3. Секция сканера штрихкодов
                          if (!isEditing &&
                              _controller.currentMode == ItemInputMode.scan) ...[
                            ItemFormScannerSection(
                              controller: _controller,
                            ),
                            if (showPropertyCard)
                              const SizedBox(height: AppSpacing.md),
                          ],

                          // 4. Основные свойства Notion (магазин, тег, количество, цена, заметка)
                          if (showPropertyCard)
                            _buildPropertyCard(),

                          // Подсказки товаров на основе истории семьи (только для ручного ввода)
                          if (!isEditing &&
                              _controller.currentMode == ItemInputMode.manual) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Consumer(
                              builder: (context, ref, _) {
                                final familyId =
                                    ref.watch(currentFamilyIdProvider) ?? '';
                                final suggestions = ref.watch(
                                  familyItemSuggestionsProvider(familyId),
                                );
                                return ItemFormSuggestionsSection(
                                  suggestions: suggestions,
                                  currentQuery:
                                      _controller.nameController.text,
                                  onSelect: (suggestion) {
                                    _controller.applySuggestion(suggestion);
                                  },
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Кнопка сохранения / добавления с поддержкой режима «Создать ещё»
                Container(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    10,
                    horizontalPadding,
                    12,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!_controller.isEditing)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() {
                                _addMoreEnabled = !_addMoreEnabled;
                              });
                              HapticFeedback.selectionClick();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context.l10n.addMoreItemsToggle,
                                          style: AppTextStyles.bodyPrimary
                                              .copyWith(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          context.l10n.addMoreItemsSubtitle,
                                          style: AppTextStyles.bodySecondary
                                              .copyWith(
                                            color: AppColors.textTertiary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: _addMoreEnabled,
                                    activeTrackColor: AppColors.primaryAccent,
                                    onChanged: (val) {
                                      setState(() {
                                        _addMoreEnabled = val;
                                      });
                                      HapticFeedback.selectionClick();
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      SpringyButton(
                        scaleDown: 0.96,
                        onTap: _save,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          decoration: BoxDecoration(
                            color: _addMoreEnabled
                                ? AppColors.primaryAccent
                                : AppColors.textPrimary,
                            borderRadius: AppRadius.mediumBorder,
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isSavingContinuously)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              else ...[
                                Icon(
                                  _controller.isEditing
                                    ? Icons.check_rounded
                                    : (_addMoreEnabled
                                        ? Icons.arrow_forward_rounded
                                        : Icons.add_rounded),
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  _controller.isEditing
                                      ? context.l10n.saveChangesButton
                                      : (_controller.currentMode ==
                                                  ItemInputMode.voice &&
                                              _controller.parsedVoiceItems.length > 1
                                          ? context.l10n.addAllItemsButton(
                                              _controller
                                                  .parsedVoiceItems.length,
                                            )
                                          : (_addMoreEnabled
                                              ? context.l10n.addAndContinueButton
                                              : context.l10n.addToListButton)),
                                  style: AppTextStyles.authButtonLabel.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}