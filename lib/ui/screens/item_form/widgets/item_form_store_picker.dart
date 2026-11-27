import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/models/store_type.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../components/chips/store_badge.dart';
import '../../../components/fields/store_selector.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/item_form_controller.dart';
import 'item_form_property_shared.dart';

/// Секция выбора магазина в карточке атрибутов товара.
class ItemFormStorePicker extends ConsumerWidget {
  const ItemFormStorePicker({
    super.key,
    required this.controller,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onCollapse,
  });

  final ItemFormController controller;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeRenames = ref.watch(storeRenamesProvider);
    final allStores = ref.watch(allStoresProvider);
    final allStoreOptions = <({
      StoreType type,
      String name,
      String displayName,
      String? iconName,
      String? imagePath,
    })>[];
    final seenNames = <String>{};

    for (final store in allStores) {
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
      final type = switch (lower) {
        'walmart' => StoreType.walmart,
        'kroger' => StoreType.kroger,
        _ => StoreType.other,
      };
      allStoreOptions.add((
        type: type,
        name: clean,
        displayName: clean,
        iconName: store.iconName,
        imagePath: store.customImagePath,
      ));
    }

    final rawName = controller.selectedStoreName;
    final currentName = (rawName != null && rawName.isNotEmpty)
        ? resolveSyncedStoreKey(rawName, storeRenames, allStores)
        : rawName;
    final isNoStore = currentName == null ||
        currentName.isEmpty ||
        currentName.toLowerCase() == 'without_store' ||
        currentName.toLowerCase() == 'other' ||
        currentName.toLowerCase() == 'другой';

    final selectedStoreObj = !isNoStore
        ? allStores
            .where((s) =>
                s.name.trim().toLowerCase() == currentName.trim().toLowerCase())
            .firstOrNull
        : null;

    return Column(
      children: [
        InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          onTap: () {
            FocusScope.of(context).unfocus();
            onToggleExpand();
            unawaited(HapticFeedback.selectionClick());
          },
          child: ItemFormPropertyRow(
            icon: Icons.storefront_outlined,
            label: context.l10n.filterTabStore,
            child: Row(
              children: [
                StoreSelector.buildStoreLogoForName(
                  isNoStore ? null : currentName,
                  size: 20,
                  iconName: selectedStoreObj?.iconName,
                  customImagePath: selectedStoreObj?.customImagePath,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isNoStore ? context.l10n.noStoreLabel : currentName,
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
                  turns: isExpanded ? 0.5 : 0.0,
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
          child: isExpanded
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
                  child: ItemFormThreeColumnOptionGrid(
                    items: [
                      // Опция «Без магазина»
                      InkWell(
                        key: const ValueKey('store_option_none'),
                        borderRadius: BorderRadius.circular(8),
                        splashColor: Colors.transparent,
                        onTap: () {
                          controller.setSelectedStore(null);
                          controller.setSelectedStoreName(null);
                          onCollapse();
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
                            controller.setSelectedStore(opt.type);
                            controller.setSelectedStoreName(opt.name);
                            onCollapse();
                            unawaited(HapticFeedback.selectionClick());
                          },
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.14)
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
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
