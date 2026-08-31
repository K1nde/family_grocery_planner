import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Модальная шторка управления списком магазинов семьи (в настройках профиля).
class CustomStoresSettingsSheet extends ConsumerStatefulWidget {
  const CustomStoresSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CustomStoresSettingsSheet(),
    );
  }

  @override
  ConsumerState<CustomStoresSettingsSheet> createState() =>
      _CustomStoresSettingsSheetState();
}

class _CustomStoresSettingsSheetState
    extends ConsumerState<CustomStoresSettingsSheet> {
  void _showAddStoreSheet() {
    _StoreFormSheet.show(context);
  }

  void _showEditStoreSheet(String rawStore) {
    _StoreFormSheet.show(context, initialRawStore: rawStore);
  }

  Future<void> _confirmDelete(String rawStore) async {
    final storeName = StoresService.extractStoreName(rawStore);
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deleteCustomStore,
      message: context.l10n.deleteStoreConfirm(storeName),
      confirmLabel: context.l10n.deleteAction,
      isDestructive: true,
    );

    if (confirmed == true) {
      await ref.read(customStoresProvider.notifier).deleteStore(storeName);
      if (mounted) {
        showAppSnackBar(context, context.l10n.storeDeleted(storeName));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customStores = ref.watch(customStoresProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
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

            // Шапка шторки
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          size: 20,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        context.l10n.storesSettings,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),

            // Скроллируемый контент
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                children: [
                  // ─────────────────────────────────────────────────────────────
                  // БЛОК 1: СТАНДАРТНЫЕ МАГАЗИНЫ
                  // ─────────────────────────────────────────────────────────────
                  Text(
                    context.l10n.standardStores,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadius.largeBorder,
                      border: Border.all(color: AppColors.divider),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.divider,
                          offset: Offset(0, 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildDefaultStoreTile(
                          logo: const WalmartLogo(size: 24),
                          name: 'Walmart',
                          subtitle: context.l10n.walmartDescription,
                        ),
                        const Divider(height: 1, color: AppColors.divider),
                        _buildDefaultStoreTile(
                          logo: const KrogerLogo(size: 24),
                          name: 'Kroger',
                          subtitle: context.l10n.krogerDescription,
                        ),
                        const Divider(height: 1, color: AppColors.divider),
                        _buildDefaultStoreTile(
                          logo: const OtherStoreLogo(size: 24),
                          name: context.l10n.storeOther,
                          subtitle: context.l10n.otherStoreDescription,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ─────────────────────────────────────────────────────────────
                  // БЛОК 2: ПОЛЬЗОВАТЕЛЬСКИЕ МАГАЗИНЫ
                  // ─────────────────────────────────────────────────────────────
                  Row(
                    children: [
                      Text(
                        context.l10n.customStores,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      if (customStores.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${customStores.length}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primaryShadow,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (customStores.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.largeBorder,
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.store_mall_directory_outlined,
                            size: 38,
                            color: AppColors.textTertiary.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.noCustomStoresYet,
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.l10n.addCustomStorePrompt,
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.largeBorder,
                        border: Border.all(color: AppColors.divider),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.divider,
                            offset: Offset(0, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: customStores.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: AppColors.divider,
                        ),
                        itemBuilder: (context, index) {
                          final storeName = customStores[index];
                          return _buildCustomStoreTile(storeName);
                        },
                      ),
                    ),
                ],
              ),
            ),

            // Нижняя кнопка "+ Добавить магазин"
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SpringyButton(
                onTap: _showAddStoreSheet,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.primaryShadow,
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.l10n.addCustomStore,
                        style: AppTextStyles.authButtonLabel.copyWith(
                          color: Colors.white,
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
    );
  }

  Widget _buildDefaultStoreTile({
    required Widget logo,
    required String name,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          logo,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.divider.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              context.l10n.defaultStoreBadge,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textTertiary,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomStoreTile(String rawStore) {
    final store = StoresService.deserializeStore(rawStore);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: store.hasCustomImage
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.file(
                        File(store.customImagePath!),
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          store.iconData,
                          size: 30,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                    )
                  : Icon(
                      store.iconData,
                      size: 30,
                      color: AppColors.primaryShadow,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              store.name,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.textSecondary,
            tooltip: context.l10n.editCustomStore,
            onPressed: () => _showEditStoreSheet(rawStore),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: AppColors.error,
            tooltip: context.l10n.deleteCustomStore,
            onPressed: () => _confirmDelete(rawStore),
          ),
        ],
      ),
    );
  }
}

/// Модальная шторка создания / редактирования пользовательского магазина.
class _StoreFormSheet extends ConsumerStatefulWidget {
  const _StoreFormSheet({
    this.initialRawStore,
  });

  final String? initialRawStore;

  static Future<void> show(
    BuildContext context, {
    String? initialRawStore,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StoreFormSheet(initialRawStore: initialRawStore),
    );
  }

  @override
  ConsumerState<_StoreFormSheet> createState() => _StoreFormSheetState();
}

class _StoreFormSheetState extends ConsumerState<_StoreFormSheet> {
  late final TextEditingController _controller;
  String? _errorText;
  late String _selectedIcon;
  String? _selectedImagePath;
  AppStore? _existingStore;

  bool get _isEditing => _existingStore != null;

  @override
  void initState() {
    super.initState();
    if (widget.initialRawStore != null) {
      _existingStore = StoresService.deserializeStore(widget.initialRawStore!);
      _controller = TextEditingController(text: _existingStore!.name);
      _selectedIcon = _existingStore!.iconName ?? 'storefront';
      _selectedImagePath = _existingStore!.customImagePath;
    } else {
      _controller = TextEditingController();
      _selectedIcon = 'storefront';
      _selectedImagePath = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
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
      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error picking store image: $e');
    }
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorText = context.l10n.storeNameEmptyError;
      });
      return;
    }

    final customStores = ref.read(customStoresProvider);

    if (_isEditing) {
      if (name.toLowerCase() != _existingStore!.name.toLowerCase()) {
        final isDuplicate = customStores.any(
          (s) =>
              StoresService.extractStoreName(s).toLowerCase() ==
              name.toLowerCase(),
        );
        if (isDuplicate) {
          setState(() {
            _errorText = context.l10n.storeAlreadyExists;
          });
          return;
        }
      }

      ref.read(customStoresProvider.notifier).renameStore(
            oldName: _existingStore!.name,
            newName: name,
            newIconName: _selectedIcon,
            newCustomImagePath: _selectedImagePath,
          );
      Navigator.of(context).pop();
      showAppSnackBar(context, context.l10n.storeUpdated(name));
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

      ref.read(customStoresProvider.notifier).addStore(
            name,
            iconName: _selectedIcon,
            customImagePath: _selectedImagePath,
          );
      Navigator.of(context).pop();
      showAppSnackBar(context, context.l10n.storeAdded(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.90),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            // Индикатор перетаскивания (drag handle)
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),

            // Шапка шторки
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _isEditing
                              ? Icons.edit_note_rounded
                              : Icons.add_business_rounded,
                          size: 20,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isEditing
                            ? context.l10n.editCustomStore
                            : context.l10n.addCustomStore,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),

            // Тело шторки
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Название магазина
                    Text(
                      context.l10n.storeNameLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _controller,
                      autofocus: true,
                      maxLength: 30,
                      style: AppTextStyles.authFieldText,
                      decoration: InputDecoration(
                        hintText: context.l10n.storeNameHint,
                        hintStyle: AppTextStyles.authFieldHint,
                        errorText: _errorText,
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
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
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),

                    // Секция фото / иконки
                    Text(
                      context.l10n.storeIconLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 10),

                    // Превью и кнопка выбора из галереи
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent.withValues(alpha: 0.12),
                            borderRadius: AppRadius.mediumBorder,
                            border: Border.all(
                              color: AppColors.primaryAccent,
                              width: 1.5,
                            ),
                          ),
                          child: _selectedImagePath != null &&
                                  _selectedImagePath!.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    File(_selectedImagePath!),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      StoreIcons.getIcon(_selectedIcon),
                                      color: AppColors.primaryShadow,
                                      size: 48,
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Icon(
                                    StoreIcons.getIcon(_selectedIcon),
                                    color: AppColors.primaryShadow,
                                    size: 48,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              side: const BorderSide(color: AppColors.divider),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.smallBorder,
                              ),
                            ),
                            icon: Icon(
                              _selectedImagePath != null
                                  ? Icons.delete_outline_rounded
                                  : Icons.photo_library_outlined,
                              size: 18,
                              color: _selectedImagePath != null
                                  ? AppColors.error
                                  : AppColors.textPrimary,
                            ),
                            label: Text(
                              _selectedImagePath != null
                                  ? context.l10n.removeStorePhoto
                                  : context.l10n.chooseFromGallery,
                              style: AppTextStyles.labelMedium.copyWith(
                                color: _selectedImagePath != null
                                    ? AppColors.error
                                    : AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () {
                              if (_selectedImagePath != null) {
                                setState(() {
                                  _selectedImagePath = null;
                                });
                              } else {
                                _pickFromGallery();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Сетка встроенных иконок
                    Text(
                      context.l10n.chooseBuiltinIcon,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: StoreIcons.all.entries.map((entry) {
                        final isSelected = _selectedIcon == entry.key &&
                            _selectedImagePath == null;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            setState(() {
                              _selectedIcon = entry.key;
                              _selectedImagePath = null;
                            });
                          },
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.18)
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryAccent
                                    : AppColors.divider,
                                width: isSelected ? 1.8 : 1.0,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primaryShadow
                                            .withValues(alpha: 0.3),
                                        offset: const Offset(0, 2),
                                        blurRadius: 4,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: Icon(
                                entry.value,
                                size: 40,
                                color: isSelected
                                    ? AppColors.primaryShadow
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),

                    // Кнопка действия (добавить / сохранить)
                    SpringyButton(
                      onTap: _submit,
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent,
                          borderRadius: AppRadius.mediumBorder,
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.primaryShadow,
                              offset: Offset(0, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Text(
                          _isEditing
                              ? context.l10n.saveChangesButton
                              : context.l10n.addCustomStore,
                          style: AppTextStyles.authButtonLabel.copyWith(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
