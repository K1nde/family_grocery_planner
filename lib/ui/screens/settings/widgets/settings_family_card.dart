import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/family/presentation/providers/family_providers.dart';
import '../../../../features/family/presentation/screens/invite_screen.dart';
import '../../../../models/family.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../components/media/app_cached_image.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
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
    } catch (_) {
      if (mounted) {
        _familyNameController.text = currentName;
        showAppSnackBar(
          context,
          context.l10n.familyUpdateFailed,
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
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
              color: colors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Карточка семейного пространства Notion
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: colors.outlineVariant,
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
                  vertical: 4,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: colors.notionGreenBg,
                          borderRadius: AppRadius.smallBorder,
                          border: colors.adaptIconBorder(),
                        ),
                        child: Icon(
                          Icons.group_outlined,
                          size: 16,
                          color: colors.notionGreen,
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
                                      cursorColor: colors.primary,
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
                                        color: colors.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText:
                                            context.l10n.renameFamilyDialogHint,
                                        hintStyle: AppTextStyles.bodySecondary
                                            .copyWith(
                                          color: colors.textTertiary,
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
                                    child: Tooltip(
                                      message: context.l10n.saveAction,
                                      child: InkWell(
                                        key: const ValueKey(
                                          'family_name_save_button',
                                        ),
                                        splashColor: Colors.transparent,
                                        highlightColor: Colors.transparent,
                                        borderRadius: BorderRadius.circular(4),
                                        onTap: _saveEditedFamilyName,
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: Center(
                                            child: Icon(
                                              Icons.check_rounded,
                                              size: 16,
                                              color: colors.primary,
                                            ),
                                          ),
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
                                          color: colors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  if (isCreator && family != null) ...[
                                    const SizedBox(width: 4),
                                    Tooltip(
                                      message: context.l10n.renameFamilyDialogTitle,
                                      child: InkWell(
                                        key: const ValueKey(
                                          'family_name_edit_button',
                                        ),
                                        splashColor: Colors.transparent,
                                        highlightColor: Colors.transparent,
                                        borderRadius: BorderRadius.circular(4),
                                        onTap: _startEditingFamilyName,
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: Center(
                                            child: Icon(
                                              Icons.edit_outlined,
                                              size: 13,
                                              color: colors.textTertiary,
                                            ),
                                          ),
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

              Divider(height: 1, thickness: 1, color: colors.divider),

              // Список участников семьи
              if (membersList.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      context.l10n.noFamilyMembersYet,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12,
                        color: colors.textTertiary,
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
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.divider,
                        ),
                      Builder(
                        builder: (context) {
                          final member = membersList[index];
                          final memberUid = member['uid'] as String? ?? '';
                          final memberEmail = member['email'] as String? ?? '';
                          final isOwner =
                              family != null && memberUid == family.ownerId;
                          final memberNameRaw = member['displayName'] as String?;
                          final memberName = (memberNameRaw != null &&
                                  memberNameRaw.isNotEmpty)
                              ? memberNameRaw
                              : (memberEmail.isNotEmpty
                                  ? memberEmail.split('@').first
                                  : (isOwner
                                      ? context.l10n.familyCreator
                                      : context.l10n.familyMember));

                          final isSelf = memberUid == currentUserId;
                          final canKick = isCreator && !isOwner && !isSelf;

                          final avatarIdx =
                              (member['avatarIndex'] as num?)?.toInt() ?? 0;
                          final memberPhotoUrl =
                              (member['photoUrl'] as String?)?.trim();
                          final resolvedPhotoUrl = isSelf
                              ? (controller.customAvatarUrl ?? memberPhotoUrl)
                              : memberPhotoUrl;

                          return _buildFamilyMemberTile(
                            context: context,
                            name: isSelf
                                ? '$memberName (${context.l10n.youLabel})'
                                : memberName,
                            email: memberEmail,
                            avatarIndex: avatarIdx,
                            avatarFile:
                                isSelf ? controller.customAvatarFile : null,
                            avatarUrl: resolvedPhotoUrl,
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
                Divider(
                  height: 1,
                  thickness: 1,
                  color: colors.divider,
                ),
                InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: colors.outlineVariant.withValues(alpha: 0.2),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    InviteScreen.show(
                      context,
                      family,
                      canRotateCode: widget.isCreator,
                      onRotateCode: () => ref
                          .read(familyRepositoryProvider)
                          .rotateInviteCode(family.id),
                    );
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
                            color: colors.notionPurpleBg,
                            borderRadius: AppRadius.smallBorder,
                          ),
                          child: Icon(
                            Icons.qr_code_2_rounded,
                            size: 16,
                            color: colors.notionPurple,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.l10n.inviteViaLinkOrQr,
                            style: AppTextStyles.bodyPrimary.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: colors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (family != null && currentUserId.isNotEmpty) ...[
                Divider(
                  height: 1,
                  thickness: 1,
                  color: colors.divider,
                ),
                InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: colors.notionRedBg.withValues(alpha: 0.45),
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
                            color: colors.notionRedBg,
                            borderRadius: AppRadius.smallBorder,
                            border: colors.adaptIconBorder(),
                          ),
                          child: Icon(
                            Icons.group_remove_outlined,
                            size: 16,
                            color: colors.notionRed,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.l10n.leaveFamilyAction,
                            style: AppTextStyles.bodyPrimary.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: colors.notionRed,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: colors.textTertiary,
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
    String? avatarUrl,
    required bool isOwner,
    required bool canKick,
    VoidCallback? onTap,
  }) {
    final colors = AppThemeColors.of(context);
    final avatarBg = AppAvatars.getAvatarBackgroundColor(
      avatarIndex,
      brightness: Theme.of(context).brightness,
    );

    Widget buildFallbackGlyph() => Center(
          child: AppAvatarGlyph(
            avatarIndex: avatarIndex,
            size: 24,
          ),
        );

    final trimmedAvatarUrl = avatarUrl?.trim();
    final Widget leadingAvatar;
    if (avatarFile != null) {
      leadingAvatar = ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Image.file(
          avatarFile,
          width: 30,
          height: 30,
          cacheWidth: 96,
          cacheHeight: 96,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => buildFallbackGlyph(),
        ),
      );
    } else if (trimmedAvatarUrl != null && trimmedAvatarUrl.isNotEmpty) {
      leadingAvatar = ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: AppCachedImage(
          imageUrl: trimmedAvatarUrl,
          width: 30,
          height: 30,
          memCacheWidth: 96,
          memCacheHeight: 96,
          errorBuilder: (_) => buildFallbackGlyph(),
        ),
      );
    } else {
      leadingAvatar = buildFallbackGlyph();
    }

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
            child: leadingAvatar,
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
                    color: colors.textPrimary,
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
                      color: colors.textSecondary,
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
                  ? colors.notionGreenBg
                  : colors.notionWarmGreyBg,
              borderRadius: AppRadius.xsBorder,
            ),
            child: Text(
              isOwner
                  ? context.l10n.familyCreator
                  : context.l10n.familyMember,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: isOwner
                    ? colors.notionGreen
                    : colors.textTertiary,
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
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: context.l10n.kick,
              icon: Icon(
                Icons.person_remove_outlined,
                color: colors.error,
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
