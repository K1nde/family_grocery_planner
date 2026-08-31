import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

import '../buttons/springy_button.dart';

Future<bool?> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  String? cancelLabel,
  bool isDestructive = false,
}) {
  final effectiveConfirm = confirmLabel ?? context.l10n.confirmButton;
  final effectiveCancel = cancelLabel ?? context.l10n.cancel;

  return showDialog<bool?>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.largeBorder,
        ),
        title: Text(
          title,
          style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
        ),
        content: Text(
          message,
          style: AppTextStyles.bodyPrimary,
        ),
        actions: [
          SpringyButton(
            onTap: () => Navigator.of(context).pop(false),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                effectiveCancel,
                style: AppTextStyles.bodyPrimary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          SpringyButton(
            onTap: () => Navigator.of(context).pop(true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: isDestructive ? AppColors.error : AppColors.primaryAccent,
                borderRadius: AppRadius.mediumBorder,
                boxShadow: [
                  BoxShadow(
                    color: isDestructive
                        ? AppColors.error.withValues(alpha: 0.4)
                        : AppColors.primaryShadow,
                    offset: const Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Text(
                effectiveConfirm,
                style: AppTextStyles.bodyPrimary.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}