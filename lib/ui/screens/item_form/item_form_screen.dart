import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/item_suggestions_provider.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../components/buttons/app_button.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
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
    this.onDelete,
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

  /// Callback для удаления редактируемого товара прямо из формы.
  final VoidCallback? onDelete;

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
    VoidCallback? onDelete,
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
          onDelete: onDelete,
        ),
      ),
    );
  }

  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  late final ItemFormController _controller;
  late final FocusNode _nameFocusNode;
  late final Listenable _imagePreviewListenable;
  late final Listenable _propertiesVisibilityListenable;
  bool _addMoreEnabled = false;
  bool _isSaving = false;
  bool _isSavingContinuously = false;
  bool _allowPop = false;
  int _resetGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nameFocusNode = FocusNode();
    _controller = ItemFormController(
      initialItem: widget.item,
      initialName: widget.initialName,
      initialQuantity: widget.initialQuantity,
      initialStoreKey: widget.initialStoreKey,
      initialTag: widget.initialTag,
      familyId: widget.item?.familyId ?? ref.read(currentFamilyIdProvider),
      activeCurrencyCode: ref.read(currencyProvider).code,
      firestore: Firebase.apps.isNotEmpty ? ref.read(firestoreProvider) : null,
      vsync: this,
      barcodeService: ref.read(barcodeCatalogServiceProvider),
    );
    _imagePreviewListenable = Listenable.merge([
      _controller.imageStateNotifier,
      _controller.categoryInfoNotifier,
    ]);
    _propertiesVisibilityListenable = Listenable.merge([
      _controller.modeNotifier,
      _controller.voiceItemsCountNotifier,
    ]);
    if (widget.initialMode != ItemInputMode.manual) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.setMode(widget.initialMode);
          if (widget.initialMode == ItemInputMode.voice) {
            final localeCode =
                Localizations.localeOf(context).languageCode == 'ru'
                    ? 'ru_RU'
                    : 'en_US';
            unawaited(
              _controller.toggleVoiceListening(
                localeCode: localeCode,
                permissionDeniedMessage:
                    context.l10n.microphonePermissionDeniedError,
                unavailableMessage:
                    context.l10n.voiceRecognitionUnavailableError,
              ),
            );
          }
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _controller.handleAppLifecycleState(state);
  }

  Future<void> _handleCloseAttempt() async {
    if (_isSaving || _isSavingContinuously) return;
    if (!_controller.hasUnsavedChanges) {
      if (mounted) {
        _allowPop = true;
        Navigator.of(context).pop();
      }
      return;
    }

    final shouldDiscard = await showAppConfirmDialog(
      context,
      title: context.l10n.unsavedChangesTitle,
      message: context.l10n.unsavedChangesMessage,
      confirmLabel: context.l10n.discardChangesButton,
      cancelLabel: context.l10n.keepEditingButton,
      isDestructive: true,
    );
    if (shouldDiscard == true && mounted) {
      _allowPop = true;
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmAndDelete() async {
    final item = widget.item;
    final onDelete = widget.onDelete;
    if (item == null || onDelete == null || _isSaving || _isSavingContinuously) {
      return;
    }

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deleteItemDialogTitle,
      message: '${item.name} ${context.l10n.deleteItemDialogMessage}',
      confirmLabel: context.l10n.delete,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      _allowPop = true;
      Navigator.of(context).pop();
      onDelete();
    }
  }

  Future<void> _save() async {
    if (_isSaving || _isSavingContinuously) return;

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

    setState(() => _isSaving = true);
    try {
      await _controller.awaitPendingImageUpload();
      if (!mounted) return;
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
            _controller.resetForNextItem();
            setState(() {
              _resetGeneration++;
            });
            _nameFocusNode.requestFocus();
          }
        } catch (e) {
          if (mounted) {
            showAppSnackBar(context, context.l10n.addItemFailed, isError: true);
          }
        } finally {
          if (mounted) {
            setState(() {
              _isSavingContinuously = false;
            });
          }
        }
      } else {
        _allowPop = true;
        Navigator.of(context).pop(result);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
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
    final colors = AppThemeColors.of(context);
    final effectiveActiveColor = activeColor ?? colors.textPrimary;
    final effectiveActiveBg = activeBg ?? colors.notionWarmGreyBg;

    return InkWell(
      borderRadius: AppRadius.smallBorder,
      onTap: () {
        onTap();
        unawaited(HapticFeedback.selectionClick());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? effectiveActiveBg : colors.surface,
          borderRadius: AppRadius.smallBorder,
          border: Border.all(
            color: isActive
                ? effectiveActiveColor.withValues(alpha: 0.3)
                : colors.outlineVariant,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isActive ? effectiveActiveColor : colors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.bodySecondary.copyWith(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? effectiveActiveColor : colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleSection() {
    final colors = AppThemeColors.of(context);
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
                      color: colors.surface,
                      borderRadius: AppRadius.buttonBorder,
                      border: Border.all(
                        color: colors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                    child: ListenableBuilder(
                      listenable: _imagePreviewListenable,
                      builder: (context, _) {
                        final imageState = _controller.imageStateNotifier.value;
                        final categoryInfo =
                            _controller.categoryInfoNotifier.value;
                        final hasImage = imageState.imageUrl != null &&
                            imageState.imageUrl!.trim().isNotEmpty;
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            if (hasImage)
                              ClipRRect(
                                borderRadius: AppRadius.smallBorder,
                                child: ItemImagePreviewWidget(
                                  imageUrl: imageState.imageUrl,
                                  itemName: _controller.nameController.text.trim(),
                                  categoryInfo: categoryInfo,
                                ),
                              )
                            else
                              ItemImagePreviewWidget(
                                imageUrl: imageState.imageUrl,
                                itemName: _controller.nameController.text.trim(),
                                categoryInfo: categoryInfo,
                              ),
                            if (imageState.isUploading)
                              Container(
                                decoration: BoxDecoration(
                                  color: colors.surface.withValues(alpha: 0.72),
                                  borderRadius: AppRadius.smallBorder,
                                ),
                                child: Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.8,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  Positioned(
                    right: -3,
                    bottom: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: colors.textPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.surface,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 10,
                        color: colors.surface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Поле: Название товара (Notion Page Title - чистый заголовок без рамки)
            Expanded(
              child: AppTextField(
                variant: AppTextFieldVariant.title,
                controller: _controller.nameController,
                focusNode: _nameFocusNode,
                textInputAction: TextInputAction.next,
                maxLength: 60,
                minLines: 1,
                maxLines: null,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(60),
                ],
                hintText: context.l10n.itemNameHint,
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
          ValueListenableBuilder<ItemInputMode>(
            valueListenable: _controller.modeNotifier,
            builder: (context, mode, _) {
              return Row(
                children: [
                  _buildInputModeChip(
                    icon: Icons.mic_rounded,
                    label: context.l10n.inputModeVoice,
                    isActive: mode == ItemInputMode.voice,
                    activeColor: colors.notionPurple,
                    activeBg: colors.notionPurpleBg,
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
                    isActive: mode == ItemInputMode.scan,
                    activeColor: colors.notionBlue,
                    activeBg: colors.notionBlueBg,
                    onTap: () {
                      if (_controller.currentMode == ItemInputMode.scan) {
                        _controller.setMode(ItemInputMode.manual);
                      } else {
                        _controller.setMode(ItemInputMode.scan);
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth <= 360;
    final horizontalPadding = isCompact ? 12.0 : 16.0;
    final isEditing = _controller.isEditing;

    final propertiesCard = RepaintBoundary(
      child: ItemFormPropertiesCard(
        key: ValueKey(_resetGeneration),
        controller: _controller,
      ),
    );

    final scaffold = Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: colors.textPrimary,
          ),
          tooltip: context.l10n.cancel,
          onPressed: _handleCloseAttempt,
        ),
        titleSpacing: 0,
        title: Text(
          isEditing
              ? context.l10n.editItemTitle
              : context.l10n.addItemTitle,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (isEditing && widget.onDelete != null)
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: colors.error,
              ),
              tooltip: context.l10n.delete,
              onPressed:
                  (_isSaving || _isSavingContinuously) ? null : _confirmAndDelete,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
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

                            // 2. Секция голосового ввода / сканера штрихкодов
                            if (!isEditing)
                              ValueListenableBuilder<ItemInputMode>(
                                valueListenable: _controller.modeNotifier,
                                builder: (context, mode, _) {
                                  if (mode == ItemInputMode.voice) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        ItemFormVoiceSection(
                                          controller: _controller,
                                        ),
                                        ValueListenableBuilder<int>(
                                          valueListenable:
                                              _controller.voiceItemsCountNotifier,
                                          builder: (context, count, _) {
                                            if (count <= 1) {
                                              return const SizedBox(
                                                height: AppSpacing.md,
                                              );
                                            }
                                            return const SizedBox.shrink();
                                          },
                                        ),
                                      ],
                                    );
                                  }
                                  if (mode == ItemInputMode.scan) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        ItemFormScannerSection(
                                          controller: _controller,
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                      ],
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),

                            // 3. Основные свойства Notion (магазин, тег, количество, цена, заметка)
                            ListenableBuilder(
                              listenable: _propertiesVisibilityListenable,
                              child: propertiesCard,
                              builder: (context, child) {
                                final mode = _controller.modeNotifier.value;
                                final voiceCount =
                                    _controller.voiceItemsCountNotifier.value;
                                final showPropertyCard = isEditing ||
                                    mode != ItemInputMode.voice ||
                                    voiceCount <= 1;
                                return showPropertyCard
                                    ? child!
                                    : const SizedBox.shrink();
                              },
                            ),

                            // Подсказки товаров на основе истории семьи (только для ручного ввода)
                            if (!isEditing)
                              ValueListenableBuilder<ItemInputMode>(
                                valueListenable: _controller.modeNotifier,
                                builder: (context, mode, _) {
                                  if (mode != ItemInputMode.manual) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const SizedBox(height: AppSpacing.sm),
                                      RepaintBoundary(
                                        child: Consumer(
                                          builder: (context, ref, _) {
                                            final familyId = ref.watch(
                                                  currentFamilyIdProvider,
                                                ) ??
                                                '';
                                            final suggestions = ref.watch(
                                              familyItemSuggestionsProvider(
                                                familyId,
                                              ),
                                            );
                                            return ValueListenableBuilder<
                                                TextEditingValue>(
                                              valueListenable:
                                                  _controller.nameController,
                                              builder:
                                                  (context, nameValue, _) {
                                                return ItemFormSuggestionsSection(
                                                  suggestions: suggestions,
                                                  currentQuery: nameValue.text,
                                                  onSelect: (suggestion) {
                                                    _controller.applySuggestion(
                                                      suggestion,
                                                    );
                                                  },
                                                );
                                              },
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Кнопка сохранения / добавления с поддержкой режима «Создать ещё»
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    10,
                    horizontalPadding,
                    12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isEditing)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: AppRadius.buttonBorder,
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
                                            color: colors.textTertiary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: _addMoreEnabled,
                                    activeTrackColor: colors.primaryAccent,
                                    onChanged: (val) {
                                      setState(() {
                                        _addMoreEnabled = val;
                                      });
                                      unawaited(
                                        HapticFeedback.selectionClick(),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ListenableBuilder(
                        listenable: Listenable.merge([
                          _controller.modeNotifier,
                          _controller.voiceItemsCountNotifier,
                        ]),
                        builder: (context, _) {
                          final mode = _controller.modeNotifier.value;
                          final voiceCount =
                              _controller.voiceItemsCountNotifier.value;
                          final label = isEditing
                              ? context.l10n.saveChangesButton
                              : (mode == ItemInputMode.voice && voiceCount > 1
                                  ? context.l10n.addAllItemsButton(voiceCount)
                                  : (_addMoreEnabled
                                      ? context.l10n.addAndContinueButton
                                      : context.l10n.addToListButton));
                          return AppButton(
                            label: label,
                            icon: isEditing
                                ? Icons.check_rounded
                                : (_addMoreEnabled
                                    ? Icons.arrow_forward_rounded
                                    : Icons.add_rounded),
                            variant: _addMoreEnabled
                                ? AppButtonVariant.primary
                                : AppButtonVariant.obsidian,
                            isLoading: _isSaving || _isSavingContinuously,
                            expand: true,
                            onPressed: _save,
                          );
                        },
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

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isDirtyNotifier,
      child: scaffold,
      builder: (context, isDirty, child) {
        return PopScope(
          canPop: _allowPop || !isDirty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !_allowPop) {
              unawaited(_handleCloseAttempt());
            }
          },
          child: child!,
        );
      },
    );
  }
}