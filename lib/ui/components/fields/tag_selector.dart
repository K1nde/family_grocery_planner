import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../screens/settings/tag_form_screen.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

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

  static void showTagPicker(
    BuildContext context, {
    ItemTag? currentTag,
    required List<ItemTag> availableTags,
    required ValueChanged<ItemTag?> onSelect,
  }) {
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
                              color: AppColors.primaryAccent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.local_offer_outlined,
                              size: 20,
                              color: AppColors.primaryShadow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            context.l10n.selectTagTitle,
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
                    itemCount: availableTags.length + 1, // +1 for "No Tag"
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        final isSelected = currentTag == null;
                        return _buildTagOption(
                          context: context,
                          label: context.l10n.noTagLabel,
                          color: AppColors.textTertiary,
                          isSelected: isSelected,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            onSelect(null);
                          },
                        );
                      }

                      final tag = availableTags[index - 1];
                      final isSelected = currentTag?.id == tag.id;

                      return _buildTagOption(
                        context: context,
                        label: tag.name,
                        color: tag.color,
                        isSelected: isSelected,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          onSelect(tag);
                        },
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
                      final created = await TagFormScreen.show(context);
                      if (created != null) {
                        onSelect(created);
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
                            context.l10n.addCustomTag,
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

  static Widget _buildTagOption({
    required BuildContext context,
    required String label,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: AppRadius.mediumBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryAccent.withValues(alpha: 0.08)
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
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Icon(
                  Icons.local_offer_outlined,
                  size: 16,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                ),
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
                Icon(
                  Icons.local_offer_outlined,
                  size: 18,
                  color: selectedTag?.color ?? AppColors.textTertiary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedTag?.name ?? context.l10n.noTagLabel,
                    style: selectedTag != null
                        ? AppTextStyles.authFieldText
                        : AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 14,
                          ),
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
      ],
    );
  }
}
