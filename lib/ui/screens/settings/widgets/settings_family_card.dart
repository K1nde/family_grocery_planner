import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../models/family.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';
import 'settings_dialogs.dart';

/// Карточка семьи со списком участников и кнопкой приглашения.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familyName = family?.name ?? context.l10n.myFamily;
    final inviteCode = family?.inviteCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              familyName,
              style: AppTextStyles.headlineSmall,
            ),
            if (isCreator)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryShadow,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                onPressed: () => showInviteDialog(
                  context,
                  inviteCode: inviteCode,
                  familyName: familyName,
                  onCopy: () {
                    if (inviteCode != null && inviteCode.isNotEmpty) {
                      controller.copyInviteCode(context, inviteCode);
                    }
                  },
                ),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: Text(
                  context.l10n.invite,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryShadow,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppRadius.largeBorder,
            border: Border.all(color: AppColors.divider),
            boxShadow: const [
              BoxShadow(
                color: AppColors.divider,
                offset: Offset(0, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: membersList.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Center(
                    child: Text(
                      context.l10n.noFamilyMembersYet,
                      style: AppTextStyles.bodySecondary,
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: membersList.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.divider,
                  ),
                  itemBuilder: (context, index) {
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
                    final memberIcon = SettingsController.presetAvatars[
                        avatarIdx.clamp(
                            0, SettingsController.presetAvatars.length - 1)];

                    return _buildFamilyMemberTile(
                      context: context,
                      name: isSelf
                          ? '$memberName (${context.l10n.youLabel})'
                          : memberName,
                      email: memberEmail,
                      avatarIcon: memberIcon,
                      avatarFile: isSelf ? controller.customAvatarFile : null,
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
        ),
      ],
    );
  }

  Widget _buildFamilyMemberTile({
    required BuildContext context,
    required String name,
    required String email,
    required IconData avatarIcon,
    File? avatarFile,
    required bool isOwner,
    required bool canKick,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOwner
                      ? AppColors.primaryAccent.withValues(alpha: 0.15)
                      : AppColors.secondaryContainer.withValues(alpha: 0.6),
                ),
                child: ClipOval(
                  child: avatarFile != null
                      ? Image.file(
                          avatarFile,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        )
                      : Icon(
                          avatarIcon,
                          color: isOwner
                              ? AppColors.primaryShadow
                              : AppColors.secondary,
                          size: 26,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        email,
                        style: AppTextStyles.bodySecondary.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isOwner)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    context.l10n.familyCreator,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else if (canKick)
                IconButton(
                  tooltip: context.l10n.kick,
                  icon: const Icon(
                    Icons.person_remove_outlined,
                    color: AppColors.error,
                    size: 20,
                  ),
                  onPressed: onTap,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
