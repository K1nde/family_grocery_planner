import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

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

  bool get _isEditing => widget.initialStore != null;

  static const List<String> _builtinIcons = [
    'storefront',
    'shopping_cart',
    'local_grocery_store',
    'shopping_basket',
    'local_mall',
    'local_convenience_store',
    'local_pharmacy',
    'bakery_dining',
    'store',
    'eco',
  ];

  @override
  void initState() {
    super.initState();
    final initialName = widget.initialStore?.name ?? widget.initialName ?? '';
    _nameController = TextEditingController(text: initialName);
    _nameFocusNode = FocusNode();

    _selectedIcon = widget.initialStore?.iconName ?? 'storefront';
    _selectedImagePath = widget.initialStore?.customImagePath;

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
    } catch (e) {
      debugPrint('Error picking store image: $e');
    }
  }

  void _removePhoto() {
    setState(() {
      _selectedImagePath = null;
    });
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

    if (name.length > 8) {
      setState(() {
        _errorText = context.l10n.tagNameTooLongError;
      });
      return;
    }

    final customStores = ref.read(customStoresProvider);

    if (_isEditing) {
      final oldName = widget.initialStore!.name;
      final isDuplicate = customStores.any(
        (s) {
          final existingName = StoresService.extractStoreName(s);
          return existingName.toLowerCase() == name.toLowerCase() &&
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
      await ref.read(customStoresProvider.notifier).renameStore(
            oldName: oldName,
            newName: name,
            newIconName: _selectedImagePath != null ? null : _selectedIcon,
            newCustomImagePath: _selectedImagePath,
          );

      if (mounted) {
        showAppSnackBar(context, context.l10n.storeUpdated(name));
        Navigator.of(context).pop(
          AppStore.custom(
            name,
            iconName: _selectedImagePath != null ? null : _selectedIcon,
            customImagePath: _selectedImagePath,
          ),
        );
      }
    } else {
      final isDuplicate = customStores.any(
            (s) =>
                StoresService.extractStoreName(s).toLowerCase() ==
                name.toLowerCase(),
          ) ||
          name.toLowerCase() == 'walmart' ||
          name.toLowerCase() == 'kroger' ||
          name.toLowerCase() == 'other' ||
          name.toLowerCase() == 'другой';

      if (isDuplicate) {
        setState(() {
          _errorText = context.l10n.storeAlreadyExists;
        });
        return;
      }

      setState(() => _isSaving = true);
      await ref.read(customStoresProvider.notifier).addStore(
            name,
            iconName: _selectedImagePath != null ? null : _selectedIcon,
            customImagePath: _selectedImagePath,
          );

      if (mounted) {
        showAppSnackBar(context, context.l10n.storeAdded(name));
        Navigator.of(context).pop(
          AppStore.custom(
            name,
            iconName: _selectedImagePath != null ? null : _selectedIcon,
            customImagePath: _selectedImagePath,
          ),
        );
      }
    }
  }

  Widget _buildTitleSection() {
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
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 0.8,
                  ),
                ),
                child: Center(
                  child: _selectedImagePath != null &&
                          File(_selectedImagePath!).existsSync()
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.file(
                            File(_selectedImagePath!),
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Icon(
                          StoreIcons.getIcon(_selectedIcon),
                          size: 24,
                          color: AppColors.primary,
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
        Expanded(
          child: TextField(
            controller: _nameController,
            focusNode: _nameFocusNode,
            onTapOutside: (_) =>
                FocusManager.instance.primaryFocus?.unfocus(),
            maxLength: 8,
            inputFormatters: [
              LengthLimitingTextInputFormatter(8),
            ],
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              height: 1.25,
            ),
            decoration: InputDecoration(
              hintText: context.l10n.storeNameLabel,
              hintStyle: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: AppColors.textTertiary,
              ),
              errorText: _errorText,
              errorStyle: AppTextStyles.bodySecondary.copyWith(
                color: AppColors.error,
                fontSize: 11,
              ),
              filled: false,
              fillColor: Colors.transparent,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              isDense: true,
              counterText: '',
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
            ),
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
            onSubmitted: (_) => _save(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
          tooltip: context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(),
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
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _builtinIcons.map((iconName) {
                              final isSelected = _selectedImagePath == null &&
                                  _selectedIcon == iconName;
                              return InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  setState(() {
                                    _selectedImagePath = null;
                                    _selectedIcon = iconName;
                                  });
                                  HapticFeedback.selectionClick();
                                },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primary
                                            .withValues(alpha: 0.12)
                                        : AppColors.surfaceVariant
                                            .withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.outlineVariant,
                                      width: isSelected ? 1.5 : 0.8,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      StoreIcons.getIcon(iconName),
                                      size: 20,
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: _pickFromGallery,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.textPrimary,
                                  side: const BorderSide(
                                    color: AppColors.outlineVariant,
                                    width: 1.0,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 34),
                                ),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 15,
                                ),
                                label: Text(
                                  _selectedImagePath != null
                                      ? context.l10n.changePhotoAction
                                      : context.l10n.storeIconLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (_selectedImagePath != null) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: AppColors.error,
                                  ),
                                  tooltip: context.l10n.removeStorePhoto,
                                  onPressed: _removePhoto,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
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
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(
                    color: AppColors.outlineVariant,
                    width: 1.0,
                  ),
                ),
              ),
              child: SpringyButton(
                scaleDown: 0.98,
                onTap: _save,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: const BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isEditing
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isEditing
                                  ? context.l10n.saveAction
                                  : context.l10n.addCustomStore,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }
}
