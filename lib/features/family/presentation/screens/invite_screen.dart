import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../models/family.dart';
import '../../../../ui/components/app_top_bar.dart';
import '../../../../ui/components/buttons/springy_button.dart';
import '../../../../ui/components/feedback/app_snackbar.dart';
import '../../../../ui/theme/app_colors.dart';
import '../../../../ui/theme/app_scroll_physics.dart';
import '../../../../ui/theme/app_spacing.dart';
import '../../../../ui/theme/app_text_styles.dart';

class InviteScreen extends StatelessWidget {
  final Family family;

  const InviteScreen({super.key, required this.family});

  void _copyCode(BuildContext context) {
    final code = family.inviteCode;
    Clipboard.setData(ClipboardData(text: code));
    showAppSnackBar(context, context.l10n.codeCopiedSuccess(code));
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AppSpacing.getScreenPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: context.l10n.inviteToFamilyTitle,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/shopping-list');
          }
        },
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            physics: const SnappyBouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),

                  // Notion Workspace Icon Badge
                  Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7EDF8), // Notion pastel purple
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF9065B0).withValues(alpha: 0.25),
                          width: 1.0,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.vpn_key_outlined,
                          size: 26,
                          color: Color(0xFF9065B0),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Notion Typography Header
                  Text(
                    context.l10n.inviteFamilyDialogTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.authTitle.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.inviteFamilyDialogMessage(family.name),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Notion Code Card
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.people_outline_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                family.name,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(
                          height: 1,
                          color: AppColors.outlineVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.inviteCode.toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => _copyCode(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9F9F8),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.outlineVariant,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  family.inviteCode,
                                  style: AppTextStyles.headlineLarge.copyWith(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 4.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Icon(
                                  Icons.copy_rounded,
                                  size: 16,
                                  color: AppColors.textTertiary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Кнопка "Скопировать код" (Obsidian CTA)
                  SpringyButton(
                    scaleDown: 0.97,
                    onTap: () => _copyCode(context),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              context.l10n.copyCodeButton,
                              style: AppTextStyles.authButtonLabel.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Вторичная кнопка "Готово" (Flat Notion Outline)
                  SpringyButton(
                    scaleDown: 0.97,
                    onTap: () => context.go('/shopping-list'),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          context.l10n.closeButton,
                          style: AppTextStyles.authButtonLabel.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}