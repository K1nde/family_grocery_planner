import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import '../buttons/app_button.dart';
import '../illustrations/mascot_illustration.dart';

export '../illustrations/mascot_illustration.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    this.fallbackIcon,
    this.imageWidget,
    this.imageAsset,
    this.imageHeight = 220,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.actionVariant = AppButtonVariant.obsidian,
    this.onAction,
    this.celebrate = false,
  });

  final IconData? icon;
  final IconData? fallbackIcon;
  final Widget? imageWidget;
  final String? imageAsset;
  final double imageHeight;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final AppButtonVariant actionVariant;
  final VoidCallback? onAction;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    Widget? visual;
    if (imageWidget != null) {
      visual = imageWidget;
    } else if (imageAsset != null) {
      visual = celebrate
          ? CelebrationMascot(
              assetPath: imageAsset!,
              fallbackIcon: fallbackIcon ?? icon,
              height: imageHeight,
              width: imageHeight,
            )
          : MascotIllustration(
              assetPath: imageAsset!,
              fallbackIcon: fallbackIcon ?? icon,
              height: imageHeight,
              width: imageHeight,
            );
    } else if (icon != null) {
      visual = Icon(
        icon,
        size: 90,
        color: colors.textPrimary,
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ?visual,
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.textDark,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: actionLabel!,
                icon: actionIcon,
                variant: actionVariant,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}