import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/logging/app_logger.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/models/branded_store_spec.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../components/buttons/app_button.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../components/fields/store_selector.dart';
import '../../components/media/app_cached_image.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Модальный экран создания и редактирования магазина в стиле Notion (Modal Page Sheet).
/// Выезжает снизу с понятной структурой свойств и прижатой кнопкой действия,
/// полностью повторяя дизайн-паттерн экрана добавления товара.
class StoreFormScreen extends ConsumerStatefulWidget {
  const StoreFormScreen({
    super.key,
    this.initialStore,
    this.initialName,
  });

  /// Существующий магазин для редактирования (null для создания).
  final AppStore? initialStore;

  /// Начальное имя (если передано при быстром создании).
  final String? initialName;

  /// Открывает модальный экран формы магазина.
  static Future<AppStore?> show(
    BuildContext context, {
    AppStore? initialStore,
    String? initialName,
  }) {
    return Navigator.of(context).push<AppStore?>(
      MaterialPageRoute<AppStore?>(
        fullscreenDialog: true,
        builder: (_) => StoreFormScreen(
          initialStore: initialStore,
          initialName: initialName,
        ),
      ),
    );
  }

  @override
  ConsumerState<StoreFormScreen> createState() => _StoreFormScreenState();
}

class _StoreFormScreenState extends ConsumerState<StoreFormScreen> {
  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;

  late String _selectedIcon;
  String? _selectedImagePath;
  String? _errorText;
  bool _isSaving = false;
  bool _allowPop = false;

  late final String _baselineName;
  late final String _baselineIcon;
  late final String? _baselineImagePath;

  bool get _isEditing => widget.initialStore != null;

  bool get _hasUnsavedChanges =>
      _nameController.text != _baselineName ||
      _selectedIcon != _baselineIcon ||
      _selectedImagePath != _baselineImagePath;

  @override
  void initState() {
    super.initState();
    final initialName = widget.initialStore?.name ?? widget.initialName ?? '';
    _nameController = TextEditingController(text: initialName);
    _nameFocusNode = FocusNode();

    _selectedIcon = StoreIcons.resolvePickerKey(widget.initialStore?.iconName);
    _selectedImagePath = widget.initialStore?.customImagePath;
    _baselineName = initialName;
    _baselineIcon = _selectedIcon;
    _baselineImagePath = _selectedImagePath;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        setState(() {
          _selectedImagePath = image.path;
        });
      }
    } on PlatformException catch (e) {
      AppLogger.warning(
        'Error picking store image',
        tag: 'StoreForm',
        error: e,
      );
      if (mounted) {
        final isDenied = e.code == 'camera_access_denied' ||
            e.code == 'photo_access_denied';
        showAppSnackBar(
          context,
          isDenied
              ? context.l10n.photoPermissionDeniedError
              : context.l10n.uploadImageFailed,
          isError: true,
        );
      }
    } catch (e) {
      AppLogger.warning(
        'Error picking store image',
        tag: 'StoreForm',
        error: e,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.uploadImageFailed,
          isError: true,
        );
      }
    }
  }

  void _removePhoto() {
    setState(() {
      _selectedImagePath = null;
    });
  }

  static bool _isRemoteUrl(String path) {
    final lower = path.trim().toLowerCase();
    return lower.startsWith('https://') || lower.startsWith('http://');
  }

  static String _inferContentType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<String?> _resolvePersistedImagePath() async {
    final selected = _selectedImagePath?.trim();
    if (selected == null || selected.isEmpty) return null;
    if (_isRemoteUrl(selected)) return selected;

    final familyId = ref.read(currentFamilyIdProvider);
    final storageService = ref.read(itemImageStorageServiceProvider);
    if (familyId == null ||
        familyId.isEmpty ||
        !storageService.isAvailable) {
      return selected;
    }

    try {
      final bytes = await File(selected).readAsBytes();
      final uploadedUrl = await storageService.uploadStoreIcon(
        familyId: familyId,
        bytes: bytes,
        contentType: _inferContentType(selected),
      );
      return uploadedUrl ?? selected;
    } catch (e, stackTrace) {
      AppLogger.warning(
        'Failed to upload store icon to Storage',
        tag: 'StoreForm',
        error: e,
        stackTrace: stackTrace,
      );
      return selected;
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = context.l10n.storeNameEmptyError;
      });
      return;
    }

    if (name.length > 24) {
      setState(() {
        _errorText = context.l10n.storeNameTooLongError;
      });
      return;
    }

    final customStores = ref.read(customStoresProvider);
    final lowerName = name.toLowerCase();
    final isReserved = lowerName == 'other' ||
        lowerName == 'другой' ||
        lowerName == 'without_store';

    if (_isEditing) {
      final oldName = widget.initialStore!.name;
      final isDuplicate = isReserved ||
          customStores.any(
            (s) {
              final existingName = StoresService.extractStoreName(s);
              return existingName.toLowerCase() == lowerName &&
                  existingName.toLowerCase() != oldName.toLowerCase();
            },
          );

      if (isDuplicate) {
        setState(() {
          _errorText = context.l10n.storeAlreadyExists;
        });
        return;
      }

      setState(() => _isSaving = true);
      try {
        final effectiveImagePath = await _resolvePersistedImagePath();
        final shouldClearImage = effectiveImagePath == null &&
            (widget.initialStore?.customImagePath?.isNotEmpty ?? false);
        await ref.read(customStoresProvider.notifier).renameStore(
              oldName: oldName,
              newName: name,
              newIconName: effectiveImagePath != null ? null : _selectedIcon,
              newCustomImagePath: effectiveImagePath,
              clearCustomImage: shouldClearImage,
            );

        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(
            AppStore.custom(
              name,
              iconName: effectiveImagePath != null ? null : _selectedIcon,
              customImagePath: effectiveImagePath,
            ),
          );
        }
      } catch (_) {
        if (mounted) {
          showAppSnackBar(
            context,
            context.l10n.somethingWentWrong,
            isError: true,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    } else {
      final isDuplicate = isReserved ||
          customStores.any(
            (s) =>
                StoresService.extractStoreName(s).toLowerCase() == lowerName,
          );

      if (isDuplicate) {
        setState(() {
          _errorText = context.l10n.storeAlreadyExists;
        });
        return;
      }

      setState(() => _isSaving = true);
      try {
        final effectiveImagePath = await _resolvePersistedImagePath();
        await ref.read(customStoresProvider.notifier).addStore(
              name,
              iconName: effectiveImagePath != null ? null : _selectedIcon,
              customImagePath: effectiveImagePath,
            );

        if (mounted) {
          _allowPop = true;
          Navigator.of(context).pop(
            AppStore.custom(
              name,
              iconName: effectiveImagePath != null ? null : _selectedIcon,
              customImagePath: effectiveImagePath,
            ),
          );
        }
      } catch (_) {
        if (mounted) {
          showAppSnackBar(
            context,
            context.l10n.somethingWentWrong,
            isError: true,
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final store = widget.initialStore;
    if (store == null || _isSaving) return;

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.delete,
      message: context.l10n.deleteStoreConfirm(store.name),
      confirmLabel: context.l10n.delete,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(customStoresProvider.notifier).deleteStore(store.name);
      if (mounted) {
        _allowPop = true;
        Navigator.of(context).pop(null);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.somethingWentWrong,
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildTitleSection() {
    final colors = AppThemeColors.of(context);
    final previewName = _nameController.text.trim();
    final selectedImagePath = _selectedImagePath?.trim();
    final hasSelectedImage =
        selectedImagePath != null && selectedImagePath.isNotEmpty;
    final showBrandedLogo = _selectedIcon == 'storefront' &&
        BrandedStoreCatalog.hasBrandedLogo(previewName);

    Widget buildFallbackPreview() {
      if (showBrandedLogo) {
        return StoreSelector.buildStoreLogoForName(previewName, size: 48);
      }
      return Icon(
        StoreIcons.getIcon(_selectedIcon),
        size: 24,
        color: colors.primary,
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            _pickFromGallery();
          },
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
                child: Center(
                  child: hasSelectedImage
                      ? ClipRRect(
                          borderRadius: AppRadius.smallBorder,
                          child: AppCachedImage(
                            imageUrl: selectedImagePath,
                            width: 50,
                            height: 50,
                            memCacheWidth: 160,
                            memCacheHeight: 160,
                            fit: BoxFit.cover,
                            errorBuilder: (_) => buildFallbackPreview(),
                          ),
                        )
                      : buildFallbackPreview(),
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
        Expanded(
          child: AppTextField(
            variant: AppTextFieldVariant.title,
            controller: _nameController,
            focusNode: _nameFocusNode,
            maxLength: 24,
            inputFormatters: [
              LengthLimitingTextInputFormatter(24),
            ],
            hintText: context.l10n.storeNameLabel,
            errorText: _errorText,
            onChanged: (_) {
              setState(() {
                _errorText = null;
              });
            },
            onFieldSubmitted: (_) => _save(),
          ),
        ),
      ],
    );
  }

  Future<void> _handleCloseAttempt() async {
    if (_isSaving) return;
    if (!_hasUnsavedChanges) {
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

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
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
          _isEditing
              ? context.l10n.editCustomStore
              : context.l10n.addCustomStore,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_isEditing)
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: colors.error,
              ),
              tooltip: context.l10n.delete,
              onPressed: _isSaving ? null : _confirmAndDelete,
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
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const SnappyBouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Чистый заголовок Notion: Фото/Иконка + Название
                    _buildTitleSection(),
                    const SizedBox(height: 16),

                    // Сетка встроенных иконок Notion
                    Text(
                      context.l10n.chooseBuiltinIcon.toUpperCase(),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadius.mediumBorder,
                        border: Border.all(
                          color: colors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 364),
                              child: GridView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: StoreIcons.pickerKeys.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                  childAspectRatio: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final iconName = StoreIcons.pickerKeys[index];
                                  final isSelected =
                                      _selectedImagePath == null &&
                                          _selectedIcon == iconName;
                                  return Semantics(
                                    button: true,
                                    selected: isSelected,
                                    label:
                                        '${context.l10n.storeIconLabel} ${index + 1}',
                                    child: InkWell(
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: AppRadius.smallBorder,
                                      onTap: () {
                                        setState(() {
                                          _selectedImagePath = null;
                                          _selectedIcon = iconName;
                                        });
                                        HapticFeedback.selectionClick();
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? colors.primary
                                                  .withValues(alpha: 0.12)
                                              : colors.surfaceVariant
                                                  .withValues(alpha: 0.4),
                                          borderRadius: AppRadius.smallBorder,
                                          border: Border.all(
                                            color: isSelected
                                                ? colors.primary
                                                : colors.outlineVariant,
                                            width: isSelected ? 1.5 : 0.8,
                                          ),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            StoreIcons.getIcon(iconName),
                                            size: 20,
                                            color: isSelected
                                                ? colors.primary
                                                : colors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: colors.outlineVariant,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                child: OutlinedButton.icon(
                                  onPressed: _pickFromGallery,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: colors.surface,
                                    foregroundColor: colors.textPrimary,
                                    side: BorderSide(
                                      color: colors.outlineVariant,
                                      width: 1.0,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: AppRadius.smallBorder,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(44, 44),
                                    tapTargetSize: MaterialTapTargetSize.padded,
                                  ),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 15,
                                  ),
                                  label: Text(
                                    _selectedImagePath != null
                                        ? context.l10n.changePhotoAction
                                        : context.l10n.storeIconLabel,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              if (_selectedImagePath != null) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: colors.error,
                                  ),
                                  tooltip: context.l10n.removeStorePhoto,
                                  onPressed: _removePhoto,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Фиксированная нижняя контрастная кнопка действия
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: AppButton(
                label: _isEditing
                    ? context.l10n.saveAction
                    : context.l10n.addCustomStore,
                icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
                variant: AppButtonVariant.obsidian,
                isLoading: _isSaving,
                expand: true,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _nameController,
      child: scaffold,
      builder: (context, _, child) {
        return PopScope(
          canPop: _allowPop || !_hasUnsavedChanges,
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
