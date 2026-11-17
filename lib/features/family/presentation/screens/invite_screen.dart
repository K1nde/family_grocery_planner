import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/invite_link_parser.dart';
import '../../../../core/utils/invite_share_service.dart';
import '../../../../models/family.dart';
import '../../../../ui/components/buttons/springy_button.dart';
import '../../../../ui/components/feedback/app_snackbar.dart';
import '../../../../ui/components/qr/notion_qr_code_view.dart';
import '../../../../ui/theme/app_colors.dart';
import '../../../../ui/theme/app_scroll_physics.dart';
import '../../../../ui/theme/app_spacing.dart';
import '../../../../ui/theme/app_text_styles.dart';

/// Модальный экран приглашения в семью в стиле Notion (Modal Page Sheet).
/// Открывается шторкой снизу вверх, как подразделы настроек.
class InviteScreen extends StatelessWidget {
  final Family family;

  const InviteScreen({super.key, required this.family});

  static Future<void> show(BuildContext context, Family family) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => InviteScreen(family: family),
      ),
    );
  }

  void _copyCode(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final code = family.inviteCode;
    Clipboard.setData(ClipboardData(text: code));
    showAppSnackBar(context, context.l10n.codeCopiedSuccess(code));
  }

  Future<void> _shareInvite(BuildContext context) async {
    unawaited(HapticFeedback.selectionClick());
    final code = family.inviteCode;
    final link = InviteLinkParser.buildDeepLink(code);
    final message = context.l10n.shareInviteMessage(family.name, code, link);
    final shared = await InviteShareService.shareText(message);
    if (!shared && context.mounted) {
      showAppSnackBar(context, context.l10n.inviteLinkCopiedSuccess);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = family.inviteCode;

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
          tooltip: context.l10n.closeButton,
          onPressed: () {
            unawaited(HapticFeedback.selectionClick());
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/shopping-list');
            }
          },
        ),
        titleSpacing: 0,
        title: Text(
          context.l10n.inviteToFamilyTitle,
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
            child: SingleChildScrollView(
              physics: const SnappyBouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Описание с единственным упоминанием названия семьи
                      Text(
                        context.l10n.inviteFamilyDialogMessage(family.name),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.l10n.scanQrToJoinHint,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12.5,
                          color: AppColors.textTertiary,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // QR-код прямо на холсте без лишней внешней обёртки
                      Center(
                        child: NotionQrCodeView(
                          data: InviteLinkParser.buildDeepLink(code),
                          size: 176,
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Секция кода приглашения в стиле карточек настроек Notion
                      Padding(
                        padding: const EdgeInsets.only(left: 2, bottom: 8),
                        child: Text(
                          context.l10n.inviteCode.toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          splashColor: Colors.transparent,
                          highlightColor:
                              AppColors.outlineVariant.withValues(alpha: 0.15),
                          onTap: () => _copyCode(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF4F0F7),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: const Icon(
                                    Icons.tag_rounded,
                                    size: 16,
                                    color: Color(0xFF9065B0),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    code,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 3.5,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.copy_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Единственная кнопка действия — системный Share Sheet
                      SpringyButton(
                        scaleDown: 0.97,
                        onTap: () => _shareInvite(context),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.textPrimary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.ios_share_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.l10n.shareInviteLinkButton,
                                    style: AppTextStyles.authButtonLabel.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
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
        ),
      ),
    );
  }
}
