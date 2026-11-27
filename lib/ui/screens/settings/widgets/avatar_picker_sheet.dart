import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Плавающее модальное окно выбора аватара профиля в стиле Notion.
void showAvatarPickerSheet(
  BuildContext context,
  SettingsController controller, {
  String? userId,
}) {
  final parentContext = context;
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'AvatarPickerModal',
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (dialogCtx, anim1, anim2) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(dialogCtx).size.width * 0.88,
            constraints: BoxConstraints(
              maxWidth: 350,
              maxHeight: MediaQuery.of(dialogCtx).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    // Заголовок и кнопка назад
                    Row(
                      children: [
                        InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => Navigator.of(dialogCtx).pop(),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 2,
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.changeProfilePhoto,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Кнопка «Выбрать из галереи» в стиле Notion
                    InkWell(
                      splashColor: Colors.transparent,
                      highlightColor:
                          AppColors.outlineVariant.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        final errorMsg = context.l10n.uploadImageFailed;
                        Navigator.of(dialogCtx).pop();
                        controller.pickImageFromGallery(
                          errorText: errorMsg,
                          onError: (message) {
                            if (parentContext.mounted) {
                              showAppSnackBar(parentContext, message);
                            }
                          },
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                              color: AppColors.primaryAccent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.l10n.chooseFromGallery,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.outlineVariant,
                    ),
                    const SizedBox(height: 12),

                    // Сетка пресетных аватаров в стиле Notion
                    Text(
                      context.l10n.orChooseAvatar,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.center,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 238),
                        child: GridView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: AppAvatars.presetAssets.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 1,
                          ),
                          itemBuilder: (context, index) {
                            final isSelected =
                                controller.customAvatarFile == null &&
                                controller.selectedPresetAvatar == index;
                            final avatarColor = AppAvatars.getAvatarColor(index);
                            final avatarBg =
                                AppAvatars.getAvatarBackgroundColor(index);
                            return InkWell(
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                final errorMsg =
                                    context.l10n.profileUpdateFailed;
                                controller.selectPresetAvatar(
                                  index,
                                  userId: userId,
                                  onError: () {
                                    if (parentContext.mounted) {
                                      showAppSnackBar(parentContext, errorMsg);
                                    }
                                  },
                                );
                                Navigator.of(dialogCtx).pop();
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: avatarBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? avatarColor
                                        : avatarColor.withValues(alpha: 0.22),
                                    width: isSelected ? 1.8 : 0.9,
                                  ),
                                ),
                                child: Center(
                                  child: AppAvatarGlyph(
                                    avatarIndex: index,
                                    size: 42,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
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
  );
}
