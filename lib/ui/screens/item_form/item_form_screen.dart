import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/item_suggestions_provider.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'controllers/item_form_controller.dart';
import 'widgets/item_form_image_sheet.dart';
import 'widgets/item_form_properties_card.dart';
import 'widgets/item_form_scanner_section.dart';
import 'widgets/item_form_suggestions_section.dart';
import 'widgets/item_form_voice_section.dart';

export 'controllers/item_form_controller.dart' show ItemInputMode;
export 'widgets/item_form_properties_card.dart' show DecimalTextInputFormatter;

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
  int _resetGeneration = 0;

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
    if (widget.initialMode != ItemInputMode.manual) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.setMode(widget.initialMode);
          if (widget.initialMode == ItemInputMode.voice) {
            final locale = Localizations.localeOf(context).languageCode;
            unawaited(_controller.toggleVoiceListening(localeCode: locale));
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
    final result = _controller.prepareSaveResult(
      formKey: _formKey,
      availableTags: ref.read(customTagsProvider),
      storeRenames: ref.read(storeRenamesProvider),
      allStores: ref.read(allStoresProvider),
    );
    if (result == null) return;

    if (!_controller.isEditing &&
        _addMoreEnabled &&
        widget.onSaveAndContinue != null) {
      setState(() {
        _isSavingContinuously = true;
      });
      try {
        await widget.onSaveAndContinue!(result);
        unawaited(HapticFeedback.mediumImpact());
        if (mounted) {
          final addedName = (result['name'] as String?)?.trim() ?? '';
          showAppSnackBar(
            context,
            context.l10n.itemAddedContinuously(addedName),
          );
          _controller.resetForNextItem();
          setState(() {
            _resetGeneration++;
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

  /// Компактный чип выбора альтернативного режима ввода в стиле Notion
  Widget _buildInputModeChip({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    Color? activeColor,
    Color? activeBg,
  }) {
    final effectiveActiveColor = activeColor ?? AppColors.textPrimary;
    final effectiveActiveBg = activeBg ?? const Color(0xFFF1F1EF);

    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: () {
        onTap();
        unawaited(HapticFeedback.selectionClick());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? effectiveActiveBg : AppColors.surface,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: isActive
                ? effectiveActiveColor.withValues(alpha: 0.3)
                : AppColors.outlineVariant,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isActive ? effectiveActiveColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.bodySecondary.copyWith(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? effectiveActiveColor : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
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
                    child: _controller.selectedImageUrl != null &&
                            _controller.selectedImageUrl!.trim().isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: ItemImagePreviewWidget(
                              imageUrl: _controller.selectedImageUrl,
                              itemName: _controller.nameController.text.trim(),
                              categoryInfo: _controller.currentCategoryInfo,
                            ),
                          )
                        : ItemImagePreviewWidget(
                            imageUrl: _controller.selectedImageUrl,
                            itemName: _controller.nameController.text.trim(),
                            categoryInfo: _controller.currentCategoryInfo,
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
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  height: 1.25,
                ),
                maxLength: 60,
                minLines: 1,
                maxLines: null,
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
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
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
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
                activeColor: const Color(0xFF9065B0),
                activeBg: const Color(0xFFF4F0F7),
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
                activeColor: const Color(0xFF337EA9),
                activeBg: const Color(0xFFE7F3F8),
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
                Icons.arrow_back_ios_new_rounded,
                size: 18,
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
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: Column(
              children: [
                // Прокручиваемое содержимое формы
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                    child: SingleChildScrollView(
                      physics: const SnappyBouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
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
                              _controller.currentMode ==
                                  ItemInputMode.voice) ...[
                            ItemFormVoiceSection(controller: _controller),
                            if (showPropertyCard)
                              const SizedBox(height: AppSpacing.md),
                          ],

                          // 3. Секция сканера штрихкодов
                          if (!isEditing &&
                              _controller.currentMode ==
                                  ItemInputMode.scan) ...[
                            ItemFormScannerSection(
                              controller: _controller,
                            ),
                            if (showPropertyCard)
                              const SizedBox(height: AppSpacing.md),
                          ],

                          // 4. Основные свойства Notion (магазин, тег, количество, цена, заметка)
                          if (showPropertyCard)
                            RepaintBoundary(
                              child: ItemFormPropertiesCard(
                                key: ValueKey(_resetGeneration),
                                controller: _controller,
                              ),
                            ),

                          // Подсказки товаров на основе истории семьи (только для ручного ввода)
                          if (!isEditing &&
                              _controller.currentMode ==
                                  ItemInputMode.manual) ...[
                            const SizedBox(height: AppSpacing.sm),
                            RepaintBoundary(
                              child: Consumer(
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
                            ),
                          ],
                        ],
                      ),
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
                              unawaited(HapticFeedback.selectionClick());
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
                                      unawaited(HapticFeedback.selectionClick());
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
        ),
      ),
    );
  },
);
  }
}