import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Модальная шторка детальной настройки уведомлений.
void showNotificationSettingsSheet(
  BuildContext context,
  SettingsController controller,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(999),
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
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.notifications_outlined,
                                size: 20,
                                color: AppColors.primaryShadow,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              context.l10n.notifications,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.divider),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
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
                          const Divider(height: 1, color: AppColors.divider),
                          _buildNotificationOptionTile(
                            icon: Icons.remove_shopping_cart_rounded,
                            title: context.l10n.notifyItemDeleted,
                            subtitle: context.l10n.notifyItemDeletedSubtitle,
                            value: controller.notifyItemDeleted,
                            onChanged: controller.setNotifyItemDeleted,
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _buildNotificationOptionTile(
                            icon: Icons.edit_note_rounded,
                            title: context.l10n.notifyItemEdited,
                            subtitle: context.l10n.notifyItemEditedSubtitle,
                            value: controller.notifyItemEdited,
                            onChanged: controller.setNotifyItemEdited,
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _buildNotificationOptionTile(
                            icon: Icons.check_circle_outline_rounded,
                            title: context.l10n.notifyItemStatusChanged,
                            subtitle:
                                context.l10n.notifyItemStatusChangedSubtitle,
                            value: controller.notifyItemStatusChanged,
                            onChanged: controller.setNotifyItemStatusChanged,
                          ),
                          const Divider(height: 1, color: AppColors.divider),
                          _buildNotificationOptionTile(
                            icon: Icons.group_add_outlined,
                            title: context.l10n.notifyUserJoinedFamily,
                            subtitle:
                                context.l10n.notifyUserJoinedFamilySubtitle,
                            value: controller.notifyUserJoinedFamily,
                            onChanged: controller.setNotifyUserJoinedFamily,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: value
                ? AppColors.primaryAccent.withValues(alpha: 0.15)
                : AppColors.divider.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 20,
            color: value ? AppColors.primaryShadow : AppColors.textTertiary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Transform.scale(
          scale: 0.85,
          child: Switch.adaptive(
            value: value,
            activeTrackColor: AppColors.primaryAccent,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}
