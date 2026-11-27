import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../popovers/notion_anchored_popover.dart';

class TagSelector extends StatelessWidget {
  const TagSelector({
    super.key,
    required this.selectedTag,
    required this.availableTags,
    required this.onChanged,
    this.enabled = true,
  });

  final ItemTag? selectedTag;
  final List<ItemTag> availableTags;
  final ValueChanged<ItemTag?>? onChanged;
  final bool enabled;

  /// Показывает компактный поповер выбора тега в стиле Notion.
  static Future<void> showTagPicker(
    BuildContext context, {
    ItemTag? currentTag,
    required List<ItemTag> availableTags,
    required ValueChanged<ItemTag?> onSelect,
    GlobalKey? anchorKey,
  }) {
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
                              Icons.label_outline_rounded,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.tagLabel,
                            style: AppTextStyles.labelMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (currentTag != null)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              unawaited(HapticFeedback.selectionClick());
                              close();
                              onSelect(null);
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

                  // Список тегов
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Опция «Без тега»
                          _buildTagOption(
                            label: context.l10n.noTagLabel,
                            icon: Icons.label_off_outlined,
                            isSelected: currentTag == null,
                            onTap: () {
                              unawaited(HapticFeedback.selectionClick());
                              close();
                              onSelect(null);
                            },
                          ),

                          for (final tag in availableTags)
                            _buildTagOption(
                              label: tag.name,
                              tagColor: tag.color,
                              isSelected: currentTag?.id == tag.id,
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                close();
                                onSelect(tag);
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
      barrierLabel: 'TagPickerModal',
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

  static Widget _buildTagOption({
    required String label,
    Color? tagColor,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        child: Row(
          children: [
            if (tagColor != null) ...[
              SizedBox(
                width: 20,
                height: 20,
                child: Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: tagColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    key: ValueKey('tag_picker_pill_$label'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tagColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      label,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: tagColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F1EF),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Center(
                  child: Icon(
                    icon ?? Icons.label_off_outlined,
                    size: 12,
                    color: const Color(0xFF787774),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color:
                        isSelected ? AppColors.primary : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            if (isSelected) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.check_rounded,
                color: AppColors.primary,
                size: 16,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          onTap: enabled && onChanged != null
              ? () => showTagPicker(
                    context,
                    currentTag: selectedTag,
                    availableTags: availableTags,
                    onSelect: (tag) => onChanged?.call(tag),
                  )
              : null,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Row(
              children: [
                if (selectedTag != null)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: selectedTag!.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          selectedTag!.name,
                          style: AppTextStyles.labelMedium.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selectedTag!.color,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  )
                else ...[
                  const Icon(
                    Icons.label_off_outlined,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.noTagLabel,
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
