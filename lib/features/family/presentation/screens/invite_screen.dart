import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/invite_link_parser.dart';
import '../../../../core/utils/invite_share_service.dart';
import '../../../../models/family.dart';
import '../../../../ui/components/buttons/springy_button.dart';
import '../../../../ui/components/dialogs/confirm_dialog.dart';
import '../../../../ui/components/feedback/app_snackbar.dart';
import '../../../../ui/components/qr/notion_qr_code_view.dart';
import '../../../../ui/components/security/screen_privacy_guard.dart';
import '../../../../ui/theme/app_radius.dart';
import '../../../../ui/theme/app_scroll_physics.dart';
import '../../../../ui/theme/app_spacing.dart';
import '../../../../ui/theme/app_text_styles.dart';
import '../../../../ui/theme/app_theme.dart';

/// Модальный экран приглашения в семью в стиле Notion (Modal Page Sheet).
/// Открывается шторкой снизу вверх, как подразделы настроек.
class InviteScreen extends StatefulWidget {
  final Family family;
  final bool canRotateCode;
  final Future<String> Function()? onRotateCode;

  const InviteScreen({
    super.key,
    required this.family,
    this.canRotateCode = false,
    this.onRotateCode,
  });

  static Future<void> show(
    BuildContext context,
    Family family, {
    bool canRotateCode = false,
    Future<String> Function()? onRotateCode,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => InviteScreen(
          family: family,
          canRotateCode: canRotateCode,
          onRotateCode: onRotateCode,
        ),
      ),
    );
  }

  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  late String _inviteCode;
  bool _isRotating = false;

  @override
  void initState() {
    super.initState();
    _inviteCode = widget.family.inviteCode;
  }

  @override
  void didUpdateWidget(covariant InviteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.family.inviteCode != widget.family.inviteCode) {
      _inviteCode = widget.family.inviteCode;
    }
  }

  void _copyCode(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final code = _inviteCode;
    Clipboard.setData(ClipboardData(text: code));
    showAppSnackBar(context, context.l10n.codeCopiedSuccess(code));
  }

  Future<void> _shareInvite(BuildContext context) async {
    unawaited(HapticFeedback.selectionClick());
    final code = _inviteCode;
    final link = InviteLinkParser.buildUniversalLink(code);
    final message = context.l10n.shareInviteMessage(
      widget.family.name,
      code,
      link,
    );
    final shared = await InviteShareService.shareText(message);
    if (!shared && context.mounted) {
      showAppSnackBar(context, context.l10n.inviteLinkCopiedSuccess);
    }
  }

  Future<void> _confirmAndRotateCode(BuildContext context) async {
    final onRotate = widget.onRotateCode;
    if (_isRotating || onRotate == null) return;

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.rotateInviteCodeDialogTitle,
      message: context.l10n.rotateInviteCodeDialogMessage,
      confirmLabel: context.l10n.rotateInviteCodeConfirm,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isRotating = true);
    try {
      final newCode = await onRotate();
      if (!mounted) return;
      setState(() => _inviteCode = newCode);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        this.context,
        this.context.l10n.rotateInviteCodeFailed,
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isRotating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final code = _inviteCode;
    final family = widget.family;

    return ScreenPrivacyGuard(
      child: Scaffold(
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
                          color: colors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.l10n.scanQrToJoinHint,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12.5,
                          color: colors.textTertiary,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // QR-код прямо на холсте без лишней внешней обёртки
                      Center(
                        child: NotionQrCodeView(
                          data: InviteLinkParser.buildUniversalLink(code),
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
                            color: colors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Material(
                        color: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.mediumBorder,
                          side: BorderSide(
                            color: colors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: AppRadius.mediumBorder,
                          splashColor: Colors.transparent,
                          highlightColor:
                              colors.outlineVariant.withValues(alpha: 0.15),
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
                                    color: colors.notionPurpleBg,
                                    borderRadius: AppRadius.smallBorder,
                                  ),
                                  child: Icon(
                                    Icons.tag_rounded,
                                    size: 16,
                                    color: colors.notionPurple,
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
                                      color: colors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.copy_rounded,
                                  size: 16,
                                  color: colors.textSecondary,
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
                            color: colors.textPrimary,
                            borderRadius: AppRadius.smallBorder,
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.ios_share_rounded,
                                  size: 16,
                                  color: colors.surface,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.l10n.shareInviteLinkButton,
                                    style: AppTextStyles.authButtonLabel.copyWith(
                                      color: colors.surface,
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

                      if (widget.canRotateCode && widget.onRotateCode != null) ...[
                        const SizedBox(height: 10),
                        SpringyButton(
                          scaleDown: 0.97,
                          onTap: _isRotating
                              ? null
                              : () => _confirmAndRotateCode(context),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: AppRadius.smallBorder,
                              border: Border.all(
                                color: colors.outlineVariant,
                                width: 1.0,
                              ),
                            ),
                            child: Center(
                              child: _isRotating
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colors.textSecondary,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.refresh_rounded,
                                          size: 16,
                                          color: colors.textSecondary,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            context.l10n.rotateInviteCodeButton,
                                            style: AppTextStyles.bodySecondary
                                                .copyWith(
                                              color: colors.textPrimary,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13.5,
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
                    ],
                  ),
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
