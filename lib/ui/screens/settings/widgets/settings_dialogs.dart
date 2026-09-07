import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';

/// Диалог приглашения в семью (код приглашения + кнопка копирования).
void showInviteDialog(
  BuildContext context, {
  required String? inviteCode,
  required String familyName,
  required VoidCallback onCopy,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.largeBorder,
        ),
        title: Row(
          children: [
            const Icon(Icons.group_add_outlined,
                color: AppColors.primaryShadow),
            const SizedBox(width: 8),
            Text(
              context.l10n.inviteFamilyDialogTitle,
              style: AppTextStyles.titleMedium
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.inviteFamilyDialogMessage(familyName),
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.12),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(color: AppColors.primaryShadow, width: 1.2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    inviteCode ?? 'FAMILY',
                    style: AppTextStyles.headlineMedium.copyWith(
                      letterSpacing: 3.0,
                      color: AppColors.primaryShadow,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              context.l10n.closeButton,
              style: AppTextStyles.bodyPrimary
                  .copyWith(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryAccent,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.mediumBorder,
              ),
            ),
            onPressed: () {
              onCopy();
              Navigator.of(ctx).pop();
            },
            icon: const Icon(Icons.copy, size: 16),
            label: Text(context.l10n.copyCodeButton),
          ),
        ],
      );
    },
  );
}

/// Диалог управления премиум-подпиской.
void showPremiumInfoDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.largeBorder,
        ),
        title: Row(
          children: [
            const Icon(Icons.workspace_premium_outlined,
                color: AppColors.primaryShadow),
            const SizedBox(width: 8),
            Text(
              context.l10n.subscriptionManagement,
              style: AppTextStyles.titleMedium
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          context.l10n.premiumFeatureComingSoon,
          style: AppTextStyles.bodyPrimary,
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryAccent,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.mediumBorder,
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.l10n.closeButton),
          ),
        ],
      );
    },
  );
}

/// Информационный диалог (Справка/FAQ, Политика конфиденциальности).
void showSettingsInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.largeBorder,
        ),
        title: Text(
          title,
          style:
              AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
        ),
        content: Text(
          message,
          style: AppTextStyles.bodyPrimary,
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryAccent,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.mediumBorder,
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.l10n.closeButton),
          ),
        ],
      );
    },
  );
}
