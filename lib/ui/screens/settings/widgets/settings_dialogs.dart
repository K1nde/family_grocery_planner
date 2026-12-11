import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../../statistics/widgets/notion_pro_teaser_card.dart';

/// Диалог управления премиум-подпиской (открывает полноценный Notion Pro Modal).
void showPremiumInfoDialog(BuildContext context) {
  showNotionProModal(context);
}

/// Информационный диалог (Справка/FAQ, Политика конфиденциальности) в стиле Notion.
void showSettingsInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (dialogCtx, anim1, anim2) {
      final colors = AppThemeColors.of(dialogCtx);
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.sizeOf(dialogCtx).width * 0.88,
            constraints: BoxConstraints(
              maxWidth: 380,
              maxHeight: MediaQuery.sizeOf(dialogCtx).height * 0.85,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: colors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: colors.isDark ? 0.36 : 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(AppSpacing.lg + 2),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: context.l10n.cancel,
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontSize: 13,
                      color: colors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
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
