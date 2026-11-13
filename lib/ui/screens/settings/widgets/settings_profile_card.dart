import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';
import 'avatar_picker_sheet.dart';

/// Верхняя карточка профиля пользователя в стиле Notion.
class SettingsProfileCard extends StatelessWidget {
  const SettingsProfileCard({
    super.key,
    required this.controller,
    required this.displayName,
    required this.email,
    required this.isCreator,
    required this.userId,
  });

  final SettingsController controller;
  final String displayName;
  final String email;
  final bool isCreator;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final avatarColor =
        AppAvatars.getAvatarColor(controller.selectedPresetAvatar);
    final avatarBg =
        AppAvatars.getAvatarBackgroundColor(controller.selectedPresetAvatar);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Заголовок секции в стиле Notion
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            context.l10n.settingsSectionAccount,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Карточка профиля Notion
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Аватар в стиле Notion (squircle с пастельной подложкой)
              InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                onTap: () => showAvatarPickerSheet(
                  context,
                  controller,
                  userId: userId,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: avatarBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: avatarColor.withValues(alpha: 0.24),
                          width: 1.0,
                        ),
                      ),
                      child: controller.customAvatarFile != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.file(
                                controller.customAvatarFile!,
                                fit: BoxFit.cover,
                                width: 58,
                                height: 58,
                              ),
                            )
                          : Icon(
                              AppAvatars.getAvatarIcon(
                                controller.selectedPresetAvatar,
                              ),
                              size: 32,
                              color: avatarColor,
                            ),
                    ),

                    // Микро-иконка смены аватара
                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt_outlined,
                          size: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // Данные пользователя
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),

                    // Notion Badges (Роль + Тариф)
                    Row(
                      children: [
                        // Роль в семье (пастельный бейдж)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isCreator
                                ? const Color(0xFFEEF2FF)
                                : const Color(0xFFF3F2EE),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isCreator
                                  ? const Color(0xFF4F46E5)
                                      .withValues(alpha: 0.22)
                                  : AppColors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            isCreator
                                ? context.l10n.familyCreator
                                : context.l10n.familyMember,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isCreator
                                  ? const Color(0xFF4338CA)
                                  : const Color(0xFF57534E),
                            ),
                          ),
                        ),

                        const SizedBox(width: 6),

                        // Тариф Pro
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                context.l10n.planBadgePro,
                                style: AppTextStyles.labelSmall.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
