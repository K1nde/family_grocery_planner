import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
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
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (dialogCtx, anim1, anim2) {
      final dialogColors = AppThemeColors.of(dialogCtx);
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.sizeOf(dialogCtx).width * 0.88,
            constraints: BoxConstraints(
              maxWidth: 350,
              maxHeight: MediaQuery.sizeOf(dialogCtx).height * 0.85,
            ),
            decoration: BoxDecoration(
              color: dialogColors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: dialogColors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: dialogColors.isDark ? 0.36 : 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final colors = AppThemeColors.of(context);
                final brightness = Theme.of(context).brightness;
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    // Заголовок и кнопка назад
                    Row(
                      children: [
                        IconButton(
                          tooltip: context.l10n.backButtonTooltip,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            context.l10n.changeProfilePhoto,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md + 2),

                    // Кнопка «Выбрать из галереи» в стиле Notion
                    InkWell(
                      splashColor: Colors.transparent,
                      highlightColor:
                          colors.outlineVariant.withValues(alpha: 0.15),
                      borderRadius: AppRadius.smallBorder,
                      onTap: () {
                        final errorMsg = context.l10n.uploadImageFailed;
                        Navigator.of(dialogCtx).pop();
                        controller.pickImageFromGallery(
                          userId: userId,
                          errorText: errorMsg,
                          onError: (message) {
                            if (parentContext.mounted) {
                              showAppSnackBar(
                                parentContext,
                                message,
                                isError: true,
                              );
                            }
                          },
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: AppRadius.smallBorder,
                          border: Border.all(
                            color: colors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                              color: colors.primaryAccent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.l10n.chooseFromGallery,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: colors.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md + 2),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.outlineVariant,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Сетка пресетных аватаров в стиле Notion
                    Text(
                      context.l10n.orChooseAvatar,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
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
                                (controller.customAvatarUrl == null ||
                                    controller.customAvatarUrl!.isEmpty) &&
                                controller.selectedPresetAvatar == index;
                            final avatarColor = AppAvatars.getAvatarColor(
                              index,
                              brightness: brightness,
                            );
                            final avatarBg = AppAvatars.getAvatarBackgroundColor(
                              index,
                              brightness: brightness,
                            );
                            return Semantics(
                              button: true,
                              selected: isSelected,
                              label: context.l10n.avatarOptionSemantics(
                                index + 1,
                              ),
                              excludeSemantics: true,
                              child: InkWell(
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                borderRadius: AppRadius.buttonBorder,
                                onTap: () {
                                  final errorMsg =
                                      context.l10n.profileUpdateFailed;
                                  controller.selectPresetAvatar(
                                    index,
                                    userId: userId,
                                    onError: () {
                                      if (parentContext.mounted) {
                                        showAppSnackBar(
                                          parentContext,
                                          errorMsg,
                                          isError: true,
                                        );
                                      }
                                    },
                                  );
                                  Navigator.of(dialogCtx).pop();
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: avatarBg,
                                    borderRadius: AppRadius.buttonBorder,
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
