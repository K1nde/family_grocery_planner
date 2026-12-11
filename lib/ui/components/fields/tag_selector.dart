import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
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
    Widget buildPopoverCard(
      BuildContext popoverCtx,
      double maxCardHeight,
      VoidCallback close,
    ) {
          final colors = AppThemeColors.of(popoverCtx);
          return Material(
            color: Colors.transparent,
            child: Container(
              width: 236,
              constraints: BoxConstraints(maxHeight: maxCardHeight),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.buttonBorder,
                border: Border.all(
                  color: colors.outlineVariant,
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: colors.isDark ? 0.36 : 0.12),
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
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: Center(
                            child: Icon(
                              Icons.label_outline_rounded,
                              size: 14,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            popoverCtx.l10n.tagLabel,
                            style: AppTextStyles.labelMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: colors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (currentTag != null)
                          Semantics(
                            button: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                close();
                                onSelect(null);
                              },
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xs,
                                    ),
                                    child: Text(
                                      popoverCtx.l10n.filterResetSection,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: colors.textTertiary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),

                  // Список тегов
                  Flexible(
                    child: SingleChildScrollView(
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Опция «Без тега»
                          _buildTagOption(
                            colors: colors,
                            label: popoverCtx.l10n.noTagLabel,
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
                              colors: colors,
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
        builder: (ctx, maxHeight, close) =>
            buildPopoverCard(ctx, maxHeight, close),
      );
    }

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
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
            dialogCtx,
            340.0,
            () => Navigator.of(dialogCtx).pop(),
          ),
        );
      },
    );
  }

  static Widget _buildTagOption({
    required AppThemeColors colors,
    required String label,
    Color? tagColor,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final effectiveTagFg =
        tagColor != null ? colors.adaptIconColor(tagColor) : null;
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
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
                      color: effectiveTagFg,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    key: ValueKey('tag_picker_pill_$label'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.isDark
                          ? colors.adaptIconBackground(tagColor, tagColor)
                          : tagColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      label,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: effectiveTagFg,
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
                  color: colors.notionWarmGreyBg,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Center(
                  child: Icon(
                    icon ?? Icons.label_off_outlined,
                    size: 12,
                    color: colors.notionWarmGrey,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? (colors.isDark ? colors.primaryAccent : colors.primary)
                        : colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            if (isSelected) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.check_rounded,
                color: colors.isDark ? colors.primaryAccent : colors.primary,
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
    final colors = AppThemeColors.of(context);
    final selectedFg = selectedTag != null
        ? colors.adaptIconColor(selectedTag!.color)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.tagLabel,
          style: AppTextStyles.authFieldLabel.copyWith(
            color: colors.textDark,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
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
              color: colors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                if (selectedTag != null)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.isDark
                              ? colors.adaptIconBackground(
                                  selectedTag!.color,
                                  selectedTag!.color,
                                )
                              : selectedTag!.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          selectedTag!.name,
                          style: AppTextStyles.labelMedium.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selectedFg,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  )
                else ...[
                  Icon(
                    Icons.label_off_outlined,
                    size: 16,
                    color: colors.textTertiary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      context.l10n.noTagLabel,
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: colors.textTertiary,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: colors.textTertiary,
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
