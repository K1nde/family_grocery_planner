import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Плавающее модальное окно детальной настройки уведомлений в стиле Notion.
void showNotificationSettingsSheet(
  BuildContext context,
  SettingsController controller,
) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'NotificationSettingsDialog',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogCtx, anim1, anim2) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(dialogCtx).size.width * 0.90,
            constraints: const BoxConstraints(maxWidth: 390),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Заголовок и кнопка закрытия
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                  width: 1.0,
                                ),
                              ),
                              child: const Icon(
                                Icons.notifications_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              context.l10n.notifications,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: () => Navigator.of(dialogCtx).pop(),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, thickness: 1, color: AppColors.divider),
                    const SizedBox(height: 6),

                    // Список переключателей уведомлений
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildNotificationOptionTile(
                              icon: Icons.add_shopping_cart_rounded,
                              title: context.l10n.notifyItemAdded,
                              subtitle: context.l10n.notifyItemAddedSubtitle,
                              value: controller.notifyItemAdded,
                              onChanged: controller.setNotifyItemAdded,
                            ),
                            const Divider(height: 1, thickness: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.remove_shopping_cart_rounded,
                              title: context.l10n.notifyItemDeleted,
                              subtitle: context.l10n.notifyItemDeletedSubtitle,
                              value: controller.notifyItemDeleted,
                              onChanged: controller.setNotifyItemDeleted,
                            ),
                            const Divider(height: 1, thickness: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.edit_note_rounded,
                              title: context.l10n.notifyItemEdited,
                              subtitle: context.l10n.notifyItemEditedSubtitle,
                              value: controller.notifyItemEdited,
                              onChanged: controller.setNotifyItemEdited,
                            ),
                            const Divider(height: 1, thickness: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.check_circle_outline_rounded,
                              title: context.l10n.notifyItemStatusChanged,
                              subtitle:
                                  context.l10n.notifyItemStatusChangedSubtitle,
                              value: controller.notifyItemStatusChanged,
                              onChanged: controller.setNotifyItemStatusChanged,
                            ),
                            const Divider(height: 1, thickness: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.group_add_outlined,
                              title: context.l10n.notifyUserJoinedFamily,
                              subtitle:
                                  context.l10n.notifyUserJoinedFamilySubtitle,
                              value: controller.notifyUserJoinedFamily,
                              onChanged: controller.setNotifyUserJoinedFamily,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Кнопка закрытия
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                        ),
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        child: Text(
                          context.l10n.closeButton,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim1, anim2, child) {
      return ScaleTransition(
        scale: CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
        ),
        child: FadeTransition(
          opacity: anim1,
          child: child,
        ),
      );
    },
  );
}

Widget _buildNotificationOptionTile({
  required IconData icon,
  required String title,
  required String subtitle,
  required bool value,
  required ValueChanged<bool> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
    child: Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: value
                ? AppColors.primary.withValues(alpha: 0.1)
                : AppColors.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: value
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Icon(
            icon,
            size: 15,
            color: value ? AppColors.primary : AppColors.textTertiary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Transform.scale(
          scale: 0.78,
          child: Switch.adaptive(
            value: value,
            activeTrackColor: AppColors.primary,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}
