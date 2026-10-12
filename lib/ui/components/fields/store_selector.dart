import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/models/store_type.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../screens/settings/store_form_screen.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

// StoreType enum lives in lib/features/items/models/store_type.dart
// Re-exported here for backwards compatibility with code that imports from store_selector.dart
export '../../../features/items/models/store_type.dart';

extension StoreTypeX on StoreType {
  String localizedLabel(BuildContext context) => switch (this) {
        StoreType.walmart => 'Walmart',
        StoreType.kroger => 'Kroger',
        StoreType.other => context.l10n.storeOther,
      };

  String description(BuildContext context) => switch (this) {
        StoreType.walmart => 'Крупнейшая торговая сеть',
        StoreType.kroger => 'Сеть продуктовых супермаркетов',
        StoreType.other => 'Любой другой магазин или рынок',
      };
}

/// Фирменный логотип Walmart с использованием изображения из lib/assets/images/walmart.png (walmart.jpg).
class WalmartLogo extends StatelessWidget {
  const WalmartLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0071DC),
        borderRadius: BorderRadius.circular(size * 0.22),
        
      ),
      padding: EdgeInsets.all(size * 0.12),
      child: Center(
        child: Image.asset(
          'lib/assets/images/walmart.png',
          width: size * 0.76,
          height: size * 0.76,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            'lib/assets/images/walmart.jpg',
            fit: BoxFit.contain,
            errorBuilder: (context2, error2, stackTrace2) => Icon(
              Icons.shopping_bag_rounded,
              color: Colors.white,
              size: size * 0.6,
            ),
          ),
        ),
      ),
    );
  }
}

/// Фирменный логотип Kroger с использованием изображения из lib/assets/images/Kroger.png (kroger.jpg).
class KrogerLogo extends StatelessWidget {
  const KrogerLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0C479D),
        borderRadius: BorderRadius.circular(size * 0.22),
        
      ),
      padding: EdgeInsets.all(size * 0.12),
      child: Center(
        child: Image.asset(
          'lib/assets/images/Kroger.png',
          width: size * 0.76,
          height: size * 0.76,
          fit: BoxFit.contain,
          color: Colors.white,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            'lib/assets/images/kroger.jpg',
            fit: BoxFit.contain,
            color: Colors.white,
            errorBuilder: (context2, error2, stackTrace2) => Image.asset(
              'lib/assets/images/kroger.png',
              fit: BoxFit.contain,
              color: Colors.white,
              errorBuilder: (context3, error3, stackTrace3) => Icon(
                Icons.shopping_cart_rounded,
                color: Colors.white,
                size: size * 0.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Иконка для других / кастомных магазинов.
class OtherStoreLogo extends StatelessWidget {
  const OtherStoreLogo({
    super.key,
    this.size = 26,
    this.iconName,
    this.customImagePath,
  });

  final double size;
  final String? iconName;
  final String? customImagePath;

  @override
  Widget build(BuildContext context) {
    if (customImagePath != null && customImagePath!.trim().isNotEmpty) {
      final file = File(customImagePath!);
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primaryAccent.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(size * 0.22),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Center(
              child: Icon(
                StoreIcons.getIcon(iconName),
                color: AppColors.primaryShadow,
                size: size * 0.88,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryAccent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      child: Center(
        child: Icon(
          StoreIcons.getIcon(iconName),
          color: AppColors.primaryShadow,
          size: size * 0.88,
        ),
      ),
    );
  }
}

/// Выбор магазина в стиле полей авторизации и модальных шторок приложения.
class StoreSelector extends StatelessWidget {
  const StoreSelector({
    super.key,
    required this.selected,
    this.selectedStoreName,
    this.availableStores,
    this.onChanged,
    this.onStoreNameChanged,
    this.errorText,
    this.enabled = true,
  });

  final StoreType selected;
  final String? selectedStoreName;
  final List<String>? availableStores;
  final ValueChanged<StoreType>? onChanged;
  final ValueChanged<String>? onStoreNameChanged;
  final String? errorText;
  final bool enabled;

  static Widget buildStoreLogo(StoreType store, {double size = 26, String? customName}) {
    switch (store) {
      case StoreType.walmart:
        return WalmartLogo(size: size);
      case StoreType.kroger:
        return KrogerLogo(size: size);
      case StoreType.other:
        return OtherStoreLogo(size: size);
    }
  }

  static Widget buildStoreLogoForName(
    String? storeName, {
    double size = 26,
    String? iconName,
    String? customImagePath,
  }) {
    final clean = storeName?.trim().toLowerCase() ?? '';
    if (clean == 'walmart') return WalmartLogo(size: size);
    if (clean == 'kroger') return KrogerLogo(size: size);
    return OtherStoreLogo(
      size: size,
      iconName: iconName,
      customImagePath: customImagePath,
    );
  }

  static void showStorePicker(
    BuildContext context, {
    required StoreType currentStore,
    String? currentStoreName,
    List<String>? customStores,
    required ValueChanged<StoreType> onSelect,
    ValueChanged<String>? onSelectName,
  }) {
    final effectiveCurrentName = currentStoreName ?? currentStore.name;
    final allStoreOptions = <_StoreOption>[
      _StoreOption(
        type: StoreType.walmart,
        name: 'Walmart',
        displayName: 'Walmart',
        description: context.l10n.walmartDescription,
      ),
      _StoreOption(
        type: StoreType.kroger,
        name: 'Kroger',
        displayName: 'Kroger',
        description: context.l10n.krogerDescription,
      ),
      _StoreOption(
        type: StoreType.other,
        name: 'Other',
        displayName: context.l10n.storeOther,
        description: context.l10n.otherStoreDescription,
      ),
    ];

    if (customStores != null) {
      for (final custom in customStores) {
        final store = StoresService.deserializeStore(custom);
        final clean = store.name.trim();
        if (clean.isNotEmpty &&
            clean.toLowerCase() != 'walmart' &&
            clean.toLowerCase() != 'kroger' &&
            clean.toLowerCase() != 'other' &&
            clean.toLowerCase() != 'другой') {
          allStoreOptions.add(
            _StoreOption(
              type: StoreType.other,
              name: clean,
              displayName: clean,
              description: context.l10n.customStoreDescription,
              iconName: store.iconName,
              customImagePath: store.customImagePath,
              isCustom: true,
            ),
          );
        }
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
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
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.15),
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
                            context.l10n.storeLabel,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    itemCount: allStoreOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final option = allStoreOptions[index];
                      final isSelected = option.name.toLowerCase() ==
                              effectiveCurrentName.toLowerCase() ||
                          (option.isCustom == false &&
                              option.type == currentStore &&
                              (currentStoreName == null ||
                                  currentStoreName.isEmpty ||
                                  currentStoreName.toLowerCase() ==
                                      option.type.name));

                      return InkWell(
                        borderRadius: AppRadius.mediumBorder,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          onSelect(option.type);
                          if (onSelectName != null) {
                            onSelectName(option.name);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryAccent
                                    .withValues(alpha: 0.08)
                                : AppColors.surface,
                            borderRadius: AppRadius.mediumBorder,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                  : AppColors.outlineVariant,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              buildStoreLogoForName(
                                option.name,
                                size: 32,
                                iconName: option.iconName,
                                customImagePath: option.customImagePath,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      option.displayName,
                                      style:
                                          AppTextStyles.bodyPrimary.copyWith(
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      option.description,
                                      style: AppTextStyles.bodySecondary
                                          .copyWith(
                                        color: AppColors.textTertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.primaryShadow,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      Navigator.of(sheetCtx).pop();
                      final created = await StoreFormScreen.show(context);
                      if (created != null) {
                        onSelect(StoreType.other);
                        onSelectName?.call(created.name);
                      }
                    },
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.l10n.addCustomStore,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (selectedStoreName != null &&
            selectedStoreName!.isNotEmpty &&
            selectedStoreName!.toLowerCase() != 'other' &&
            selectedStoreName!.toLowerCase() != 'walmart' &&
            selectedStoreName!.toLowerCase() != 'kroger')
        ? selectedStoreName!
        : selected.localizedLabel(context);

    // Find custom store metadata if available
    String? customIcon;
    String? customImg;
    if (availableStores != null && selectedStoreName != null) {
      for (final raw in availableStores!) {
        final store = StoresService.deserializeStore(raw);
        if (store.name.toLowerCase() == selectedStoreName!.toLowerCase()) {
          customIcon = store.iconName;
          customImg = store.customImagePath;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.storeLabel,
          style: AppTextStyles.authFieldLabel,
        ),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: AppRadius.mediumBorder,
          onTap: enabled && (onChanged != null || onStoreNameChanged != null)
              ? () => showStorePicker(
                    context,
                    currentStore: selected,
                    currentStoreName: selectedStoreName,
                    customStores: availableStores,
                    onSelect: (store) => onChanged?.call(store),
                    onSelectName: (name) => onStoreNameChanged?.call(name),
                  )
              : null,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: errorText != null
                    ? AppColors.error
                    : AppColors.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                buildStoreLogoForName(
                  selectedStoreName ?? selected.name,
                  size: 24,
                  iconName: customIcon,
                  customImagePath: customImg,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    displayName,
                    style: AppTextStyles.authFieldText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTextStyles.labelSmall.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _StoreOption {
  const _StoreOption({
    required this.type,
    required this.name,
    required this.displayName,
    required this.description,
    this.iconName,
    this.customImagePath,
    this.isCustom = false,
  });

  final StoreType type;
  final String name;
  final String displayName;
  final String description;
  final String? iconName;
  final String? customImagePath;
  final bool isCustom;
}