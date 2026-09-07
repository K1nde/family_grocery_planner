import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Модальная шторка выбора фото профиля (галерея или 8 предустановленных аватаров).
void showAvatarPickerSheet(
  BuildContext context,
  SettingsController controller, {
  String? userId,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 28),
                      Text(
                        context.l10n.changeProfilePhoto,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close_rounded, size: 22),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.photo_library_outlined,
                        color: AppColors.primaryShadow,
                      ),
                    ),
                    title: Text(
                      context.l10n.chooseFromGallery,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.textTertiary,
                    ),
                    onTap: () {
                      controller.pickImageFromGallery(
                        errorText: context.l10n.uploadImageFailed,
                      );
                    },
                  ),
                  const Divider(color: AppColors.divider),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l10n.orChooseAvatar,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: SettingsController.presetAvatars.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final isSelected = controller.customAvatarFile == null &&
                            controller.selectedPresetAvatar == index;
                        return GestureDetector(
                          onTap: () {
                            controller.selectPresetAvatar(
                              index,
                              userId: userId,
                            );
                          },
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.2)
                                  : AppColors.surfaceVariant,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryShadow
                                    : AppColors.divider,
                                width: isSelected ? 2.5 : 1,
                              ),
                            ),
                            child: Icon(
                              SettingsController.presetAvatars[index],
                              color: isSelected
                                  ? AppColors.primaryShadow
                                  : AppColors.textSecondary,
                              size: 28,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
