import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/items/models/store_type.dart';
import '../../../features/stores/models/app_store.dart';
import '../../../features/stores/models/branded_store_spec.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../chips/store_badge.dart';
import '../popovers/notion_anchored_popover.dart';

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
        StoreType.walmart => context.l10n.walmartDescription,
        StoreType.kroger => context.l10n.krogerDescription,
        StoreType.other => context.l10n.otherStoreDescription,
      };
}

/// Фирменный логотип Walmart с использованием изображения из lib/assets/images/walmart.png.
class WalmartLogo extends StatelessWidget {
  const WalmartLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cachePx = (size * 3).round().clamp(24, 256);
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
          cacheWidth: cachePx,
          cacheHeight: cachePx,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.shopping_bag_rounded,
            color: Colors.white,
            size: size * 0.6,
          ),
        ),
      ),
    );
  }
}

/// Фирменный логотип Kroger с использованием изображения из lib/assets/images/Kroger.png.
class KrogerLogo extends StatelessWidget {
  const KrogerLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cachePx = (size * 3).round().clamp(24, 256);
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
          cacheWidth: cachePx,
          cacheHeight: cachePx,
          fit: BoxFit.contain,
          color: Colors.white,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.shopping_cart_rounded,
            color: Colors.white,
            size: size * 0.6,
          ),
        ),
      ),
    );
  }
}

/// Иконка для других / кастомных магазинов в спокойной палитре Notion.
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
    const bg = Color(0xFFEDF3EC);
    const fg = Color(0xFF448361);

    if (customImagePath != null && customImagePath!.trim().isNotEmpty) {
      final file = File(customImagePath!);
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.24),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.24),
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Center(
              child: Icon(
                StoreIcons.getIcon(iconName),
                color: fg,
                size: size * 0.62,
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
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: Center(
        child: Icon(
          StoreIcons.getIcon(iconName),
          color: fg,
          size: size * 0.62,
        ),
      ),
    );
  }
}

/// Фирменный логотип предустановленной торговой сети (PNG-эмблема).
class BrandedStoreLogo extends StatelessWidget {
  const BrandedStoreLogo({
    super.key,
    required this.spec,
    this.size = 26,
  });

  final BrandedStoreSpec spec;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cachePx = (size * 3).round().clamp(24, 256);
    final radius = size * 0.22;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: spec.backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: spec.hasLightBackground
            ? Border.all(
                color: AppColors.outlineVariant,
                width: 0.8,
              )
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          spec.assetPath,
          width: size,
          height: size,
          cacheWidth: cachePx,
          cacheHeight: cachePx,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Center(
            child: Icon(
              spec.fallbackIcon,
              color: spec.hasLightBackground ? spec.badgeFgColor : Colors.white,
              size: size * 0.6,
            ),
          ),
        ),
      ),
    );
  }
}

/// Выбор магазина в стиле Notion.
class StoreSelector extends StatelessWidget {
  const StoreSelector({
    super.key,
    this.selected,
    this.selectedStoreName,
    this.availableStores,
    this.onChanged,
    this.onStoreNameChanged,
    this.errorText,
    this.enabled = true,
  });

  final StoreType? selected;
  final String? selectedStoreName;
  final List<String>? availableStores;
  final ValueChanged<StoreType?>? onChanged;
  final ValueChanged<String?>? onStoreNameChanged;
  final String? errorText;
  final bool enabled;

  static Widget buildStoreLogo(
    StoreType? store, {
    double size = 26,
    String? customName,
  }) {
    switch (store) {
      case StoreType.walmart:
        return WalmartLogo(size: size);
      case StoreType.kroger:
        return KrogerLogo(size: size);
      case StoreType.other:
        return OtherStoreLogo(size: size);
      case null:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F1EF),
            borderRadius: BorderRadius.circular(size * 0.24),
          ),
          child: Center(
            child: StoreOffIcon(
              color: const Color(0xFF787774),
              size: size * 0.58,
            ),
          ),
        );
    }
  }

  static Widget buildStoreLogoForName(
    String? storeName, {
    double size = 26,
    String? iconName,
    String? customImagePath,
  }) {
    final clean = storeName?.trim().toLowerCase() ?? '';
    if (clean.isEmpty ||
        clean == 'without_store' ||
        clean == 'other' ||
        clean == 'другой') {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F1EF),
          borderRadius: BorderRadius.circular(size * 0.24),
        ),
        child: Center(
          child: StoreOffIcon(
            color: const Color(0xFF787774),
            size: size * 0.58,
          ),
        ),
      );
    }
    if (customImagePath != null && customImagePath.trim().isNotEmpty) {
      return OtherStoreLogo(
        size: size,
        iconName: iconName,
        customImagePath: customImagePath,
      );
    }
    final useDefaultIcon = iconName == null || iconName == 'storefront';
    if (useDefaultIcon) {
      if (clean == 'walmart') return WalmartLogo(size: size);
      if (clean == 'kroger') return KrogerLogo(size: size);
      final spec = BrandedStoreCatalog.findByName(clean);
      if (spec != null) {
        return BrandedStoreLogo(spec: spec, size: size);
      }
    }
    return OtherStoreLogo(
      size: size,
      iconName: iconName,
      customImagePath: customImagePath,
    );
  }

  /// Показывает компактный поповер выбора магазина в стиле Notion.
  static Future<void> showStorePicker(
    BuildContext context, {
    StoreType? currentStore,
    String? currentStoreName,
    List<String>? customStores,
    required ValueChanged<StoreType?> onSelect,
    ValueChanged<String?>? onSelectName,
    VoidCallback? onClear,
    bool hasSelection = true,
    GlobalKey? anchorKey,
  }) {
    final effectiveCurrentName = currentStoreName ?? currentStore?.name ?? '';
    final lowerCurrent = effectiveCurrentName.trim().toLowerCase();
    final isNoStoreValue = (currentStore == null && lowerCurrent.isEmpty) ||
        lowerCurrent == 'without_store' ||
        lowerCurrent == 'other' ||
        lowerCurrent == 'другой';
    final allStoreOptions = <_StoreOption>[];
    final seenNames = <String>{};

    if (customStores != null) {
      for (final custom in customStores) {
        final store = StoresService.deserializeStore(custom);
        final clean = store.name.trim();
        final lower = clean.toLowerCase();
        if (clean.isEmpty ||
            lower == 'other' ||
            lower == 'другой' ||
            lower == 'without_store' ||
            seenNames.contains(lower)) {
          continue;
        }
        seenNames.add(lower);
        final optionType = switch (lower) {
          'walmart' => StoreType.walmart,
          'kroger' => StoreType.kroger,
          _ => StoreType.other,
        };
        final description = switch (optionType) {
          StoreType.walmart => context.l10n.walmartDescription,
          StoreType.kroger => context.l10n.krogerDescription,
          StoreType.other => context.l10n.customStoreDescription,
        };
        allStoreOptions.add(
          _StoreOption(
            type: optionType,
            name: clean,
            displayName: clean,
            description: description,
            iconName: store.iconName,
            customImagePath: store.customImagePath,
            isCustom: optionType == StoreType.other,
          ),
        );
      }
    }

    Widget buildPopoverCard(double maxCardHeight, VoidCallback close) {
      return Material(
        color: Colors.transparent,
        child: Container(
          width: 236,
          constraints: BoxConstraints(maxHeight: maxCardHeight),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Компактная шапка поповера в стиле Notion
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 10, 8),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: Center(
                        child: Icon(
                          Icons.storefront_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.storeLabel,
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!isNoStoreValue && onClear != null)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          unawaited(HapticFeedback.selectionClick());
                          close();
                          onClear();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            context.l10n.filterResetSection,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),

              // Список магазинов
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Опция «Без магазина»
                      Builder(
                        builder: (context) {
                          final isNoStoreSelected =
                              hasSelection && isNoStoreValue;

                          return InkWell(
                            splashColor: Colors.transparent,
                            highlightColor: AppColors.outlineVariant
                                .withValues(alpha: 0.15),
                            onTap: () {
                              unawaited(HapticFeedback.selectionClick());
                              close();
                              onSelect(null);
                              onSelectName?.call(null);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F1EF),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: const Center(
                                      child: StoreOffIcon(
                                        size: 12,
                                        color: Color(0xFF787774),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      context.l10n.noStoreLabel,
                                      style: AppTextStyles.bodyPrimary.copyWith(
                                        fontSize: 13,
                                        fontWeight: isNoStoreSelected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: isNoStoreSelected
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isNoStoreSelected) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      for (final option in allStoreOptions)
                        Builder(
                          builder: (context) {
                            final isSelected = hasSelection &&
                                !isNoStoreValue &&
                                (option.name.toLowerCase() == lowerCurrent ||
                                    (option.isCustom == false &&
                                        option.type == currentStore &&
                                        (currentStoreName == null ||
                                            currentStoreName.isEmpty ||
                                            currentStoreName.toLowerCase() ==
                                                option.type.name)));

                            return InkWell(
                              splashColor: Colors.transparent,
                              highlightColor: AppColors.outlineVariant
                                  .withValues(alpha: 0.15),
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                close();
                                onSelect(option.type);
                                onSelectName?.call(option.name);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    buildStoreLogoForName(
                                      option.name,
                                      size: 20,
                                      iconName: option.iconName,
                                      customImagePath:
                                          option.customImagePath,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        option.displayName,
                                        style: AppTextStyles.bodyPrimary
                                            .copyWith(
                                          fontSize: 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isSelected) ...[
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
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

    final hasAnchor =
        anchorKey?.currentContext?.findRenderObject() is RenderBox;

    if (hasAnchor) {
      return showNotionAnchoredOverlay(
        context: context,
        anchorKey: anchorKey!,
        width: 236.0,
        builder: (ctx, maxHeight, close) => buildPopoverCard(maxHeight, close),
      );
    }

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'StorePickerModal',
      barrierColor: Colors.black.withValues(alpha: 0.18),
      transitionDuration: const Duration(milliseconds: 140),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (dialogCtx, anim1, anim2) {
        return Center(
          child: buildPopoverCard(
            340.0,
            () => Navigator.of(dialogCtx).pop(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNoStore = (selected == null &&
            (selectedStoreName == null || selectedStoreName!.isEmpty)) ||
        selectedStoreName?.toLowerCase() == 'without_store' ||
        selectedStoreName?.toLowerCase() == 'other' ||
        selectedStoreName?.toLowerCase() == 'другой';

    final displayName = isNoStore
        ? context.l10n.noStoreLabel
        : ((selectedStoreName != null &&
                selectedStoreName!.isNotEmpty &&
                selectedStoreName!.toLowerCase() != 'walmart' &&
                selectedStoreName!.toLowerCase() != 'kroger')
            ? selectedStoreName!
            : selected!.localizedLabel(context));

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
                  selectedStoreName ?? selected?.name,
                  size: 24,
                  iconName: customIcon,
                  customImagePath: customImg,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    displayName,
                    style: isNoStore
                        ? AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 14,
                          )
                        : AppTextStyles.authFieldText,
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