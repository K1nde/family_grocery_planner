import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Открывает модальный экран настройки уведомлений в стиле Notion (Modal Page Sheet).
void showNotificationSettingsSheet(
  BuildContext context,
  SettingsController controller,
) {
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => NotificationSettingsScreen(controller: controller),
    ),
  );
}

/// Экран детальной настройки уведомлений в стиле Notion.
/// Выезжает снизу с единой карточкой свойств и мгновенным сохранением переключателей.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({
    super.key,
    required this.controller,
  });

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
          tooltip: context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          context.l10n.notifications,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.outlineVariant,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                return SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildNotificationOptionTile(
                          icon: Icons.add_shopping_cart_rounded,
                          iconColor: const Color(0xFF2E7D5B),
                          iconBackgroundColor: const Color(0xFFE8F5EE),
                          title: context.l10n.notifyItemAdded,
                          subtitle: context.l10n.notifyItemAddedSubtitle,
                          value: controller.notifyItemAdded,
                          onChanged: controller.setNotifyItemAdded,
                          isFirst: true,
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.outlineVariant,
                        ),
                        _buildNotificationOptionTile(
                          icon: Icons.remove_shopping_cart_rounded,
                          iconColor: const Color(0xFFDC2626),
                          iconBackgroundColor: const Color(0xFFFEF2F2),
                          title: context.l10n.notifyItemDeleted,
                          subtitle: context.l10n.notifyItemDeletedSubtitle,
                          value: controller.notifyItemDeleted,
                          onChanged: controller.setNotifyItemDeleted,
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.outlineVariant,
                        ),
                        _buildNotificationOptionTile(
                          icon: Icons.edit_note_rounded,
                          iconColor: const Color(0xFFD97706),
                          iconBackgroundColor: const Color(0xFFFFFBEB),
                          title: context.l10n.notifyItemEdited,
                          subtitle: context.l10n.notifyItemEditedSubtitle,
                          value: controller.notifyItemEdited,
                          onChanged: controller.setNotifyItemEdited,
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.outlineVariant,
                        ),
                        _buildNotificationOptionTile(
                          icon: Icons.check_circle_outline_rounded,
                          iconColor: const Color(0xFF2563EB),
                          iconBackgroundColor: const Color(0xFFEFF6FF),
                          title: context.l10n.notifyItemStatusChanged,
                          subtitle: context.l10n.notifyItemStatusChangedSubtitle,
                          value: controller.notifyItemStatusChanged,
                          onChanged: controller.setNotifyItemStatusChanged,
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.outlineVariant,
                        ),
                        _buildNotificationOptionTile(
                          icon: Icons.group_add_outlined,
                          iconColor: const Color(0xFF7C3AED),
                          iconBackgroundColor: const Color(0xFFF5F3FF),
                          title: context.l10n.notifyUserJoinedFamily,
                          subtitle: context.l10n.notifyUserJoinedFamilySubtitle,
                          value: controller.notifyUserJoinedFamily,
                          onChanged: controller.setNotifyUserJoinedFamily,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationOptionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBackgroundColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final borderRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(12) : Radius.zero,
      bottom: isLast ? const Radius.circular(12) : Radius.zero,
    );

    return InkWell(
      borderRadius: borderRadius,
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: value ? iconBackgroundColor : AppColors.background,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: value
                      ? iconColor.withValues(alpha: 0.22)
                      : AppColors.outlineVariant,
                  width: 0.9,
                ),
              ),
              child: Icon(
                icon,
                size: 16,
                color: value ? iconColor : AppColors.textTertiary,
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
                      fontSize: 13.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch.adaptive(
              value: value,
              activeTrackColor: AppColors.primaryAccent,
              onChanged: (next) {
                unawaited(HapticFeedback.selectionClick());
                onChanged(next);
              },
            ),
          ],
        ),
      ),
    );
  }
}
