import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/family/presentation/screens/invite_screen.dart';
import '../../../../models/family.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/settings_controller.dart';

/// Карточка семьи со списком участников и быстрым копированием кода приглашения в стиле Notion.
class SettingsFamilyCard extends ConsumerStatefulWidget {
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
  ConsumerState<SettingsFamilyCard> createState() => _SettingsFamilyCardState();
}

class _SettingsFamilyCardState extends ConsumerState<SettingsFamilyCard> {
  bool _isEditingFamilyName = false;
  late final TextEditingController _familyNameController;
  late final FocusNode _familyNameFocusNode;

  @override
  void initState() {
    super.initState();
    _familyNameController =
        TextEditingController(text: widget.family?.name ?? '');
    _familyNameFocusNode = FocusNode()..addListener(_onFamilyNameFocusChanged);
  }

  @override
  void didUpdateWidget(covariant SettingsFamilyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditingFamilyName &&
        oldWidget.family?.name != widget.family?.name) {
      _familyNameController.text = widget.family?.name ?? '';
    }
  }

  @override
  void dispose() {
    _familyNameFocusNode.removeListener(_onFamilyNameFocusChanged);
    _familyNameFocusNode.dispose();
    _familyNameController.dispose();
    super.dispose();
  }

  void _onFamilyNameFocusChanged() {
    if (!_familyNameFocusNode.hasFocus && _isEditingFamilyName) {
      _saveEditedFamilyName();
    }
  }

  void _startEditingFamilyName() {
    final currentFamily = widget.family;
    if (!widget.isCreator || currentFamily == null) return;
    _familyNameController.text = currentFamily.name;
    setState(() => _isEditingFamilyName = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _familyNameFocusNode.requestFocus();
      _familyNameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _familyNameController.text.length,
      );
    });
  }

  Future<void> _saveEditedFamilyName() async {
    if (!_isEditingFamilyName) return;
    final currentFamily = widget.family;
    final currentName = currentFamily?.name ?? '';
    final newName = _familyNameController.text.trim();
    if (currentFamily == null || newName.isEmpty || newName == currentName) {
      _familyNameController.text = currentName;
      if (mounted) {
        setState(() => _isEditingFamilyName = false);
      }
      return;
    }

    final familyId = currentFamily.id;
    setState(() => _isEditingFamilyName = false);
    try {
      await widget.controller.updateFamilyName(
        ref: ref,
        familyId: familyId,
        newName: newName,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.familyRenamedSuccess,
        );
      }
    } catch (_) {
      if (mounted) {
        _familyNameController.text = currentName;
        showAppSnackBar(
          context,
          context.l10n.familyUpdateFailed,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final family = widget.family;
    final membersList = widget.membersList;
    final currentUserId = widget.currentUserId;
    final isCreator = widget.isCreator;
    final controller = widget.controller;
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
              // Шапка семьи: Название + Инлайн-переименование
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: SizedBox(
                  height: 30,
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDF3EC),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Icon(
                          Icons.group_outlined,
                          size: 16,
                          color: Color(0xFF448361),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _isEditingFamilyName
                            ? Row(
                                key: const ValueKey('family_name_editing_row'),
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _familyNameController,
                                      focusNode: _familyNameFocusNode,
                                      autofocus: true,
                                      maxLines: 1,
                                      cursorColor: AppColors.primary,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      inputFormatters: [
                                        LengthLimitingTextInputFormatter(30),
                                      ],
                                      onTapOutside: (_) =>
                                          _saveEditedFamilyName(),
                                      onSubmitted: (_) =>
                                          _saveEditedFamilyName(),
                                      style: AppTextStyles.titleMedium.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                        color: AppColors.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText:
                                            context.l10n.renameFamilyDialogHint,
                                        hintStyle: AppTextStyles.bodySecondary
                                            .copyWith(
                                          color: AppColors.textTertiary,
                                          fontSize: 14,
                                        ),
                                        isCollapsed: true,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                        filled: false,
                                        fillColor: Colors.transparent,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        disabledBorder: InputBorder.none,
                                        errorBorder: InputBorder.none,
                                        focusedErrorBorder: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  TextFieldTapRegion(
                                    child: InkWell(
                                      key: const ValueKey(
                                        'family_name_save_button',
                                      ),
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                      onTap: _saveEditedFamilyName,
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                key: const ValueKey('family_name_display_row'),
                                children: [
                                  Flexible(
                                    child: GestureDetector(
                                      onTap: isCreator && family != null
                                          ? _startEditingFamilyName
                                          : null,
                                      child: Text(
                                        familyName,
                                        style:
                                            AppTextStyles.titleMedium.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  if (isCreator && family != null) ...[
                                    const SizedBox(width: 4),
                                    InkWell(
                                      key: const ValueKey(
                                        'family_name_edit_button',
                                      ),
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                      onTap: _startEditingFamilyName,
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
                    ],
                  ),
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
                              family != null && memberUid == family.ownerId;
                          final isSelf = memberUid == currentUserId;
                          final canKick = isCreator && !isOwner && !isSelf;

                          final avatarIdx =
                              (member['avatarIndex'] as num?)?.toInt() ?? 0;

                          return _buildFamilyMemberTile(
                            context: context,
                            name: isSelf
                                ? '$memberName (${context.l10n.youLabel})'
                                : memberName,
                            email: memberEmail,
                            avatarIndex: avatarIdx,
                            avatarFile:
                                isSelf ? controller.customAvatarFile : null,
                            isOwner: isOwner,
                            canKick: canKick,
                            onTap: canKick && family != null
                                ? () => controller.confirmRemoveMember(
                                      context: context,
                                      ref: ref,
                                      familyId: family.id,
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
              if (family != null && inviteCode.isNotEmpty) ...[
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
                InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: AppColors.outlineVariant.withValues(alpha: 0.2),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    InviteScreen.show(context, family);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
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
                            Icons.qr_code_2_rounded,
                            size: 16,
                            color: Color(0xFF9065B0),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.l10n.inviteViaLinkOrQr,
                            style: AppTextStyles.bodyPrimary.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (family != null && currentUserId.isNotEmpty) ...[
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
                InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: const Color(0xFFFDEBEC).withValues(alpha: 0.45),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(11),
                  ),
                  onTap: () => controller.confirmLeaveFamily(
                    context: context,
                    ref: ref,
                    family: family,
                    currentUserId: currentUserId,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDEBEC),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Icon(
                            Icons.group_remove_outlined,
                            size: 16,
                            color: Color(0xFFD44C47),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.l10n.leaveFamilyAction,
                            style: AppTextStyles.bodyPrimary.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFD44C47),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
    required int avatarIndex,
    File? avatarFile,
    required bool isOwner,
    required bool canKick,
    VoidCallback? onTap,
  }) {
    final avatarBg = AppAvatars.getAvatarBackgroundColor(avatarIndex);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          // Аватар участника в каноничной палитре Notion
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: avatarBg,
              borderRadius: BorderRadius.circular(7),
            ),
            child: avatarFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.file(
                      avatarFile,
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                    ),
                  )
                : Center(
                    child: AppAvatarGlyph(
                      avatarIndex: avatarIndex,
                      size: 24,
                    ),
                  ),
          ),
          const SizedBox(width: 12),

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
                    : AppColors.textTertiary,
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
