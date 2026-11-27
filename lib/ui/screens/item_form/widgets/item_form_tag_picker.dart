import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/item_form_controller.dart';
import 'item_form_property_shared.dart';

/// Секция выбора тега/категории в карточке атрибутов товара.
class ItemFormTagPicker extends ConsumerWidget {
  const ItemFormTagPicker({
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
    final availableTags = ref.watch(customTagsProvider);
    final rawTag = controller.selectedTag;
    final currentTag = rawTag == null
        ? null
        : availableTags.where((t) => t.id == rawTag.id).firstOrNull ?? rawTag;

    return Column(
      children: [
        InkWell(
          onTap: () {
            FocusScope.of(context).unfocus();
            onToggleExpand();
            unawaited(HapticFeedback.selectionClick());
          },
          child: ItemFormPropertyRow(
            icon: Icons.label_outline_rounded,
            label: context.l10n.filterTabTag,
            child: Row(
              children: [
                if (currentTag != null) ...[
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Color(currentTag.colorValue)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          currentTag.name,
                          style: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            color: Color(currentTag.colorValue),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const Icon(
                    Icons.label_off_outlined,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 7),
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
                      InkWell(
                        key: const ValueKey('tag_option_none'),
                        borderRadius: BorderRadius.circular(8),
                        splashColor: Colors.transparent,
                        onTap: () {
                          controller.setSelectedTag(null);
                          onCollapse();
                          unawaited(HapticFeedback.selectionClick());
                        },
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: currentTag == null
                                ? AppColors.primaryAccent
                                    .withValues(alpha: 0.14)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: currentTag == null
                                  ? AppColors.primaryAccent
                                  : AppColors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.label_off_outlined,
                                size: 16,
                                color: currentTag == null
                                    ? AppColors.textPrimary
                                    : AppColors.textTertiary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  context.l10n.untagged,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: currentTag == null
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: currentTag == null
                                        ? AppColors.textPrimary
                                        : AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      ...availableTags.map((tag) {
                        final isSelected = currentTag?.id == tag.id;
                        final tagColor = Color(tag.colorValue);
                        return InkWell(
                          key: ValueKey('tag_option_${tag.id}'),
                          borderRadius: BorderRadius.circular(8),
                          splashColor: Colors.transparent,
                          onTap: () {
                            controller.setSelectedTag(tag);
                            onCollapse();
                            unawaited(HapticFeedback.selectionClick());
                          },
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(
                              color: tagColor.withValues(
                                alpha: isSelected ? 0.24 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? tagColor
                                    : tagColor.withValues(alpha: 0.28),
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              tag.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: tagColor,
                              ),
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
