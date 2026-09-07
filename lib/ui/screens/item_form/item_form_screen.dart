import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/item_suggestions_provider.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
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
  const ItemFormScreen({super.key, this.item});

  /// Существующий товар для редактирования (null для создания нового).
  final ShoppingItem? item;

  /// Открывает модальную шторку формы добавления/редактирования товара.
  static Future<Map<String, Object?>?> show(
    BuildContext context, {
    ShoppingItem? item,
  }) {
    return showModalBottomSheet<Map<String, Object?>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => ItemFormScreen(item: item),
    );
  }

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final ItemFormController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ItemFormController(
      initialItem: widget.item,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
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
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  InputDecoration _buildInputDecoration({
    required String hint,
    IconData? prefixIcon,
    Widget? prefixWidget,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.authFieldHint,
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textTertiary, size: 18)
          : prefixWidget,
      filled: true,
      fillColor: AppColors.background,
      isDense: true,
      border: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.divider),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.divider),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.primaryShadow),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
    );
  }

  Widget _buildTagSelectorPlaceholder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.tagLabel,
          style: AppTextStyles.authFieldLabel,
        ),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: AppRadius.mediumBorder,
          onTap: () {
            showAppSnackBar(
              context,
              context.l10n.tagSelectionComingSoon,
            );
          },
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.local_offer_outlined,
                  size: 16,
                  color: AppColors.textTertiary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.l10n.noTagLabel,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textTertiary,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.add_rounded,
                  color: AppColors.textTertiary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildMainItemFields() {
    return [
      // Верхний блок: Крупная фотография + Многострочное название товара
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
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.divider,
                      width: 1.5,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ItemImagePreviewWidget(
                      imageUrl: _controller.selectedImageUrl,
                      itemName: _controller.nameController.text.trim(),
                      categoryInfo: _controller.currentCategoryInfo,
                    ),
                  ),
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryShadow.withValues(alpha: 0.25),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Поле: Название товара
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.itemNameLabel,
                  style: AppTextStyles.authFieldLabel,
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _controller.nameController,
                  style: AppTextStyles.authFieldText,
                  maxLength: 60,
                  minLines: 2,
                  maxLines: 3,
                  keyboardType: TextInputType.multiline,
                  buildCounter: (
                    context, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) =>
                      null,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(60),
                  ],
                  decoration: _buildInputDecoration(
                    hint: context.l10n.itemNameHint,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return context.l10n.enterItemNameError;
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),

      // Ряд: Выбор магазина + Плейсхолдер добавления тегов
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: StoreSelector(
              selected: _controller.selectedStore,
              selectedStoreName: _controller.selectedStoreName,
              availableStores: ref.watch(customStoresProvider),
              onChanged: (store) => _controller.setSelectedStore(store),
              onStoreNameChanged: (name) =>
                  _controller.setSelectedStoreName(name),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _buildTagSelectorPlaceholder(),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),

      // Ряд: Количество и Цена
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Количество
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.quantityLabel,
                  style: AppTextStyles.authFieldLabel,
                ),
                const SizedBox(height: 4),
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.mediumBorder,
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(11),
                          ),
                          onTap: (int.tryParse(
                                          _controller.quantityController.text) ??
                                      1) >
                                  1
                              ? _controller.decrementQuantity
                              : null,
                          child: Container(
                            width: 38,
                            height: 44,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.remove_rounded,
                              size: 18,
                              color: (int.tryParse(_controller
                                              .quantityController.text) ??
                                          1) >
                                      1
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 44,
                        color: AppColors.divider,
                      ),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: TextFormField(
                              controller: _controller.quantityController,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              style: AppTextStyles.authFieldText.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                filled: false,
                                fillColor: Colors.transparent,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              onChanged: (val) {
                                if (val.isEmpty ||
                                    val == '0' ||
                                    val.startsWith('0')) {
                                  final clean = val.replaceAll(
                                    RegExp(r'^0+'),
                                    '',
                                  );
                                  _controller.quantityController.text =
                                      clean.isEmpty ? '1' : clean;
                                  _controller.quantityController.selection =
                                      TextSelection.collapsed(
                                    offset: _controller
                                        .quantityController.text.length,
                                  );
                                }
                              },
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return context.l10n.enterQuantityError;
                                }
                                final qty = int.tryParse(value.trim());
                                if (qty == null || qty < 1) {
                                  return context.l10n.quantityMinError;
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 44,
                        color: AppColors.divider,
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(11),
                          ),
                          onTap: (int.tryParse(
                                          _controller.quantityController.text) ??
                                      1) <
                                  9999
                              ? _controller.incrementQuantity
                              : null,
                          child: Container(
                            width: 38,
                            height: 44,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.add_rounded,
                              size: 18,
                              color: (int.tryParse(_controller
                                              .quantityController.text) ??
                                          1) <
                                      9999
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // Цена
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.priceOptionalLabel,
                  style: AppTextStyles.authFieldLabel,
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _controller.priceController,
                  style: AppTextStyles.authFieldText.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLength: 9,
                  buildCounter: (
                    context, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) =>
                      null,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _buildInputDecoration(
                    hint: '0.00',
                    prefixIcon: Icons.attach_money_rounded,
                  ),
                  inputFormatters: [
                    DecimalTextInputFormatter(
                      decimalRange: 2,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),

      // Поле: Заметка
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.noteOptionalLabel,
            style: AppTextStyles.authFieldLabel,
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: _controller.noteController,
            style: AppTextStyles.authFieldText,
            maxLength: 80,
            buildCounter: (
              context, {
              required currentLength,
              required isFocused,
              maxLength,
            }) =>
                null,
            inputFormatters: [
              LengthLimitingTextInputFormatter(80),
            ],
            maxLines: 1,
            decoration: _buildInputDecoration(
              hint: context.l10n.noteHint,
              prefixIcon: Icons.notes_rounded,
            ),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        final screenHeight = MediaQuery.of(context).size.height;
        final screenWidth = MediaQuery.of(context).size.width;
        final isCompact = screenWidth <= 360;
        final horizontalPadding = isCompact ? 12.0 : 16.0;

        final isEditing = _controller.isEditing;
        final showMainItemFields = isEditing ||
            _controller.currentMode == ItemInputMode.manual ||
            _controller.currentMode == ItemInputMode.scan ||
            (_controller.currentMode == ItemInputMode.voice &&
                _controller.parsedVoiceItems.length <= 1);

        return Container(
          constraints: BoxConstraints(
            maxHeight: screenHeight * (isEditing ? 0.85 : 0.88),
          ),
          height: isEditing ? null : screenHeight * 0.88,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: isEditing ? MainAxisSize.min : MainAxisSize.max,
            children: [
              const SizedBox(height: 10),
              // Верхний индикатор перетаскивания (drag handle)
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),

              // Шапка шторки: иконка + заголовок + крестик
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPadding + 4, 10, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _controller.isEditing
                                  ? Icons.edit_note_rounded
                                  : Icons.add_shopping_cart_rounded,
                              size: 18,
                              color: AppColors.primaryShadow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _controller.isEditing
                                  ? context.l10n.editItemTitle
                                  : context.l10n.addItemTitle,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: isCompact
                                    ? AppFontSizes.body
                                    : AppFontSizes.titleMedium,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),

              // Слайдер выбора способа ввода (только при создании нового товара)
              if (!isEditing)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    10,
                    horizontalPadding,
                    4,
                  ),
                  child: AppSegmentedControl<ItemInputMode>(
                    selectedValue: _controller.currentMode,
                    onChanged: _controller.setMode,
                    items: [
                      AppSegmentItem(
                        value: ItemInputMode.manual,
                        label: context.l10n.inputModeManual,
                        icon: Icons.edit_note_rounded,
                      ),
                      AppSegmentItem(
                        value: ItemInputMode.voice,
                        label: context.l10n.inputModeVoice,
                        icon: Icons.mic_rounded,
                      ),
                      AppSegmentItem(
                        value: ItemInputMode.scan,
                        label: context.l10n.inputModeScan,
                        icon: Icons.qr_code_scanner_rounded,
                      ),
                    ],
                  ),
                ),

              // Прокручиваемое содержимое формы
              isEditing
                  ? Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          8,
                          horizontalPadding,
                          12,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: _buildMainItemFields(),
                          ),
                        ),
                      ),
                    )
                  : Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          8,
                          horizontalPadding,
                          12,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Секция голосового ввода
                              if (_controller.currentMode ==
                                  ItemInputMode.voice) ...[
                                ItemFormVoiceSection(controller: _controller),
                                if (showMainItemFields)
                                  const SizedBox(height: AppSpacing.md),
                              ],

                              // Секция сканера штрихкодов
                              if (_controller.currentMode ==
                                  ItemInputMode.scan) ...[
                                ItemFormScannerSection(
                                  controller: _controller,
                                ),
                                if (showMainItemFields)
                                  const SizedBox(height: AppSpacing.md),
                              ],

                              // Основные поля ввода (название, магазин, тег, количество, цена, заметка)
                              if (showMainItemFields)
                                ..._buildMainItemFields(),

                              // Подсказки товаров на основе истории семьи (только для ручного ввода)
                              if (_controller.currentMode ==
                                  ItemInputMode.manual) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Consumer(
                                  builder: (context, ref, _) {
                                    final familyId =
                                        ref.watch(currentFamilyIdProvider) ??
                                            '';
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

              // Кнопка сохранения / добавления
              Container(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  8,
                  horizontalPadding,
                  bottomInset > 0
                      ? bottomInset + 10
                      : math.max(
                              MediaQuery.of(context).viewPadding.bottom,
                              16,
                            ) +
                          8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.divider.withValues(alpha: 0.3),
                      offset: const Offset(0, -2),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: SpringyButton(
                  scaleDown: 0.96,
                  onTap: _save,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    decoration: const BoxDecoration(
                      borderRadius: AppRadius.mediumBorder,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryShadow,
                          offset: Offset(0, 4),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.primaryAccent,
                        borderRadius: AppRadius.mediumBorder,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _controller.isEditing
                                ? Icons.check_rounded
                                : Icons.add_rounded,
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
                                        _controller.parsedVoiceItems.length,
                                      )
                                    : context.l10n.addToListButton),
                            style: AppTextStyles.authButtonLabel,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}