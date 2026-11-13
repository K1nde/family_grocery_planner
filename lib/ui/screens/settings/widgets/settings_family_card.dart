import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../models/family.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Карточка семьи со списком участников и быстрым копированием кода приглашения в стиле Notion.
class SettingsFamilyCard extends ConsumerWidget {
  const SettingsFamilyCard({
    super.key,
    required this.family,
    required this.membersList,
    required this.currentUserId,
    required this.isCreator,
    required this.controller,
  });

  final Family? family;
  final List<Map<String, dynamic>> membersList;
  final String currentUserId;
  final bool isCreator;
  final SettingsController controller;

  void _showRenameFamilyDialog(BuildContext context, WidgetRef ref) {
    if (family == null) return;
    final textController = TextEditingController(text: family!.name);

    Future<void> save(BuildContext dialogCtx) async {
      final newName = textController.text.trim();
      if (newName.isNotEmpty && newName != family!.name) {
        await controller.updateFamilyName(
          ref: ref,
          familyId: family!.id,
          newName: newName,
        );
        if (context.mounted) {
          showAppSnackBar(
            context,
            context.l10n.familyRenamedSuccess,
          );
        }
      }
      if (dialogCtx.mounted) {
        Navigator.of(dialogCtx).pop();
      }
    }

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'RenameFamilyDialog',
      barrierColor: Colors.black.withValues(alpha: 0.25),
      transitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (dialogCtx, anim1, anim2) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(dialogCtx).size.width * 0.88,
              constraints: const BoxConstraints(maxWidth: 360),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: AppColors.primaryAccent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.renameFamilyDialogTitle,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      InkWell(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        onTap: () => Navigator.of(dialogCtx).pop(),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.outlineVariant,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textController,
                    autofocus: true,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: context.l10n.renameFamilyDialogHint,
                      hintStyle: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 14,
                      ),
                      filled: false,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      border: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.outlineVariant),
                      ),
                      enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.outlineVariant),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: AppColors.primaryAccent,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => save(dialogCtx),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => save(dialogCtx),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        context.l10n.renameFamilyDialogSave,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familyName = family?.name ?? context.l10n.myFamily;
    final inviteCode = family?.inviteCode ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Заголовок секции в стиле Notion
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            context.l10n.settingsSectionFamily,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Карточка семейного пространства Notion
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Шапка семьи: Название + Кнопка переименования + Чип кода приглашения
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF3EC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.group_outlined,
                        size: 16,
                        color: Color(0xFF448361),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              familyName,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCreator) ...[
                            const SizedBox(width: 4),
                            InkWell(
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                              borderRadius: BorderRadius.circular(4),
                              onTap: () => _showRenameFamilyDialog(context, ref),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.edit_outlined,
                                  size: 13,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Спокойный чип кода приглашения в стиле Notion с копированием в 1 тап
                    if (inviteCode.isNotEmpty)
                      InkWell(
                        splashColor: Colors.transparent,
                        highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          controller.copyInviteCode(context, inviteCode);
                          showAppSnackBar(
                            context,
                            context.l10n.codeCopiedSuccess(inviteCode),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F1EF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.l10n.familyInviteCodeChip(inviteCode),
                                style: AppTextStyles.labelSmall.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.copy_rounded,
                                size: 12,
                                color: Color(0xFF787774),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const Divider(height: 1, thickness: 1, color: AppColors.divider),

              // Список участников семьи
              if (membersList.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      context.l10n.noFamilyMembersYet,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                )
              else
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int index = 0; index < membersList.length; index++) ...[
                      if (index > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.divider,
                        ),
                      Builder(
                        builder: (context) {
                          final member = membersList[index];
                          final memberUid = member['uid'] as String? ?? '';
                          final memberEmail = member['email'] as String? ?? '';
                          final memberNameRaw = member['displayName'] as String?;
                          final memberName = (memberNameRaw != null &&
                                  memberNameRaw.isNotEmpty)
                              ? memberNameRaw
                              : (memberEmail.isNotEmpty
                                  ? memberEmail.split('@').first
                                  : 'Member');

                          final isOwner =
                              family != null && memberUid == family!.ownerId;
                          final isSelf = memberUid == currentUserId;
                          final canKick = isCreator && !isOwner && !isSelf;

                          final avatarIdx =
                              (member['avatarIndex'] as num?)?.toInt() ?? 0;
                          final memberIcon = AppAvatars.getAvatarIcon(avatarIdx);

                          return _buildFamilyMemberTile(
                            context: context,
                            name: isSelf
                                ? '$memberName (${context.l10n.youLabel})'
                                : memberName,
                            email: memberEmail,
                            avatarIcon: memberIcon,
                            avatarIndex: avatarIdx,
                            avatarFile:
                                isSelf ? controller.customAvatarFile : null,
                            isOwner: isOwner,
                            canKick: canKick,
                            onTap: canKick && family != null
                                ? () => controller.confirmRemoveMember(
                                      context: context,
                                      ref: ref,
                                      familyId: family!.id,
                                      memberId: memberUid,
                                      memberName: memberName,
                                    )
                                : null,
                          );
                        },
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFamilyMemberTile({
    required BuildContext context,
    required String name,
    required String email,
    required IconData avatarIcon,
    required int avatarIndex,
    File? avatarFile,
    required bool isOwner,
    required bool canKick,
    VoidCallback? onTap,
  }) {
    final avatarColor = AppAvatars.getAvatarColor(avatarIndex);
    final avatarBg = AppAvatars.getAvatarBackgroundColor(avatarIndex);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          // Аватар участника в каноничной палитре Notion
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: avatarBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: avatarFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      avatarFile,
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                    ),
                  )
                : Icon(
                    avatarIcon,
                    color: avatarColor,
                    size: 20,
                  ),
          ),
          const SizedBox(width: 10),

          // Имя и email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    email,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Роль участника (Notion Select Chip)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
            decoration: BoxDecoration(
              color: isOwner
                  ? const Color(0xFFEDF3EC)
                  : const Color(0xFFF1F1EF),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              isOwner
                  ? context.l10n.familyCreator
                  : context.l10n.familyMember,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: isOwner
                    ? const Color(0xFF448361)
                    : const Color(0xFF787774),
              ),
            ),
          ),

          // Кнопка удаления участника
          if (canKick) ...[
            const SizedBox(width: 4),
            IconButton(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              tooltip: context.l10n.kick,
              icon: const Icon(
                Icons.person_remove_outlined,
                color: AppColors.error,
                size: 16,
              ),
              onPressed: onTap,
            ),
          ],
        ],
      ),
    );
  }
}
