import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/notifications/push_notification_service.dart';
import '../../../../core/utils/app_settings_launcher.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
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
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({
    super.key,
    required this.controller,
  });

  final SettingsController controller;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.controller.refreshPushPermissionStatus());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.controller.refreshPushPermissionStatus());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final controller = widget.controller;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: colors.textPrimary,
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
            color: colors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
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
                final perm = controller.pushPermissionState;
                final showBanner = perm == PushPermissionState.denied ||
                    perm == PushPermissionState.notDetermined;
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showBanner) ...[
                        _buildPermissionStatusCard(
                          context,
                          colors,
                          controller,
                          perm,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: AppRadius.mediumBorder,
                          border: Border.all(
                            color: colors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildNotificationOptionTile(
                              colors: colors,
                              icon: Icons.add_shopping_cart_rounded,
                              iconColor: colors.notionGreen,
                              iconBackgroundColor: colors.notionGreenBg,
                              title: context.l10n.notifyItemAdded,
                              subtitle: context.l10n.notifyItemAddedSubtitle,
                              value: controller.notifyItemAdded,
                              onChanged: controller.setNotifyItemAdded,
                              isFirst: true,
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: colors.outlineVariant,
                            ),
                            _buildNotificationOptionTile(
                              colors: colors,
                              icon: Icons.remove_shopping_cart_rounded,
                              iconColor: colors.notionRed,
                              iconBackgroundColor: colors.notionRedBg,
                              title: context.l10n.notifyItemDeleted,
                              subtitle: context.l10n.notifyItemDeletedSubtitle,
                              value: controller.notifyItemDeleted,
                              onChanged: controller.setNotifyItemDeleted,
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: colors.outlineVariant,
                            ),
                            _buildNotificationOptionTile(
                              colors: colors,
                              icon: Icons.edit_note_rounded,
                              iconColor: colors.notionYellow,
                              iconBackgroundColor: colors.notionYellowBg,
                              title: context.l10n.notifyItemEdited,
                              subtitle: context.l10n.notifyItemEditedSubtitle,
                              value: controller.notifyItemEdited,
                              onChanged: controller.setNotifyItemEdited,
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: colors.outlineVariant,
                            ),
                            _buildNotificationOptionTile(
                              colors: colors,
                              icon: Icons.check_circle_outline_rounded,
                              iconColor: colors.notionBlue,
                              iconBackgroundColor: colors.notionBlueBg,
                              title: context.l10n.notifyItemStatusChanged,
                              subtitle:
                                  context.l10n.notifyItemStatusChangedSubtitle,
                              value: controller.notifyItemStatusChanged,
                              onChanged: controller.setNotifyItemStatusChanged,
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: colors.outlineVariant,
                            ),
                            _buildNotificationOptionTile(
                              colors: colors,
                              icon: Icons.group_add_outlined,
                              iconColor: colors.notionPurple,
                              iconBackgroundColor: colors.notionPurpleBg,
                              title: context.l10n.notifyUserJoinedFamily,
                              subtitle:
                                  context.l10n.notifyUserJoinedFamilySubtitle,
                              value: controller.notifyUserJoinedFamily,
                              onChanged: controller.setNotifyUserJoinedFamily,
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionStatusCard(
    BuildContext context,
    AppThemeColors colors,
    SettingsController controller,
    PushPermissionState state,
  ) {
    final isDenied = state == PushPermissionState.denied;
    final buttonLabel = isDenied
        ? context.l10n.openSettingsAction
        : context.l10n.enablePushNotificationsButton;
    final subtitle = isDenied
        ? context.l10n.pushNotificationsDeniedSubtitle
        : context.l10n.pushNotificationsPromptSubtitle;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.notionYellowBg,
                  borderRadius: BorderRadius.circular(AppRadius.xs + 1),
                  border: Border.all(
                    color: colors.notionYellow.withValues(alpha: 0.24),
                    width: 0.9,
                  ),
                ),
                child: Icon(
                  Icons.notifications_off_outlined,
                  size: 16,
                  color: colors.notionYellow,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.pushNotificationsDisabledTitle,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: InkWell(
              borderRadius: AppRadius.smallBorder,
              splashColor: Colors.transparent,
              highlightColor: colors.textPrimary.withValues(alpha: 0.05),
              onTap: () {
                unawaited(HapticFeedback.selectionClick());
                if (isDenied) {
                  unawaited(AppSettingsLauncher.openAppSettings());
                } else {
                  unawaited(controller.enablePushNotifications());
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: AppRadius.smallBorder,
                  border: Border.all(
                    color: colors.outlineVariant,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  buttonLabel,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.primaryAccent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationOptionTile({
    required AppThemeColors colors,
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
      top: isFirst ? const Radius.circular(AppRadius.medium) : Radius.zero,
      bottom: isLast ? const Radius.circular(AppRadius.medium) : Radius.zero,
    );

    return InkWell(
      borderRadius: borderRadius,
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: value ? iconBackgroundColor : colors.background,
                borderRadius: BorderRadius.circular(AppRadius.xs + 1),
                border: Border.all(
                  color: value
                      ? iconColor.withValues(alpha: 0.22)
                      : colors.outlineVariant,
                  width: 0.9,
                ),
              ),
              child: Icon(
                icon,
                size: 16,
                color: value ? iconColor : colors.textTertiary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 11.5,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Switch.adaptive(
              value: value,
              activeTrackColor: colors.primaryAccent,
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
