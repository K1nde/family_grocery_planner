import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../components/media/app_cached_image.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../controllers/settings_controller.dart';
import 'avatar_picker_sheet.dart';

/// Верхняя карточка профиля пользователя в стиле Notion.
class SettingsProfileCard extends StatefulWidget {
  const SettingsProfileCard({
    super.key,
    required this.controller,
    required this.displayName,
    required this.email,
    required this.isCreator,
    required this.userId,
    this.onDeleteAccount,
  });

  final SettingsController controller;
  final String displayName;
  final String email;
  final bool isCreator;
  final String userId;
  final VoidCallback? onDeleteAccount;

  @override
  State<SettingsProfileCard> createState() => _SettingsProfileCardState();
}

class _SettingsProfileCardState extends State<SettingsProfileCard> {
  bool _isEditingDisplayName = false;
  late final TextEditingController _displayNameController;
  late final FocusNode _displayNameFocusNode;

  @override
  void initState() {
    super.initState();
    _displayNameController = TextEditingController(text: widget.displayName);
    _displayNameFocusNode = FocusNode()..addListener(_onDisplayNameFocusChanged);
  }

  @override
  void didUpdateWidget(covariant SettingsProfileCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditingDisplayName && oldWidget.displayName != widget.displayName) {
      _displayNameController.text = widget.displayName;
    }
  }

  @override
  void dispose() {
    _displayNameFocusNode.removeListener(_onDisplayNameFocusChanged);
    _displayNameFocusNode.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  void _onDisplayNameFocusChanged() {
    if (!_displayNameFocusNode.hasFocus && _isEditingDisplayName) {
      _saveEditedDisplayName();
    }
  }

  void _startEditingDisplayName() {
    if (widget.userId.isEmpty) return;
    _displayNameController.text = widget.displayName;
    setState(() => _isEditingDisplayName = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _displayNameFocusNode.requestFocus();
      _displayNameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _displayNameController.text.length,
      );
    });
  }

  Future<void> _saveEditedDisplayName() async {
    if (!_isEditingDisplayName) return;
    final currentName = widget.displayName;
    final newName = _displayNameController.text.trim();
    if (widget.userId.isEmpty || newName.isEmpty || newName == currentName) {
      _displayNameController.text = currentName;
      if (mounted) {
        setState(() => _isEditingDisplayName = false);
      }
      return;
    }

    setState(() => _isEditingDisplayName = false);
    try {
      await widget.controller.updateDisplayName(
        userId: widget.userId,
        newName: newName,
      );
    } catch (_) {
      if (mounted) {
        _displayNameController.text = currentName;
        showAppSnackBar(
          context,
          context.l10n.profileUpdateFailed,
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final brightness = Theme.of(context).brightness;
    final controller = widget.controller;
    final avatarColor = AppAvatars.getAvatarColor(
      controller.selectedPresetAvatar,
      brightness: brightness,
    );
    final avatarBg = AppAvatars.getAvatarBackgroundColor(
      controller.selectedPresetAvatar,
      brightness: brightness,
    );

    Widget buildPresetGlyph() => Center(
          child: AppAvatarGlyph(
            avatarIndex: controller.selectedPresetAvatar,
            size: 46,
          ),
        );

    final customAvatarUrl = controller.customAvatarUrl;
    final Widget avatarContent;
    if (controller.customAvatarFile != null) {
      avatarContent = ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Image.file(
          controller.customAvatarFile!,
          fit: BoxFit.cover,
          width: 58,
          height: 58,
          cacheWidth: 180,
          cacheHeight: 180,
          errorBuilder: (_, _, _) => buildPresetGlyph(),
        ),
      );
    } else if (customAvatarUrl != null && customAvatarUrl.isNotEmpty) {
      avatarContent = ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: AppCachedImage(
          imageUrl: customAvatarUrl,
          width: 58,
          height: 58,
          memCacheWidth: 180,
          memCacheHeight: 180,
          errorBuilder: (_) => buildPresetGlyph(),
        ),
      );
    } else {
      avatarContent = buildPresetGlyph();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Заголовок секции в стиле Notion
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            context.l10n.settingsSectionAccount,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Карточка профиля Notion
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
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
              // Аватар в стиле Notion (squircle с пастельной подложкой)
              InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                onTap: () => showAvatarPickerSheet(
                  context,
                  controller,
                  userId: widget.userId,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: avatarBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: avatarColor.withValues(alpha: 0.24),
                          width: 1.0,
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          avatarContent,
                          if (controller.isUploadingAvatar)
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Микро-иконка смены аватара
                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: AppRadius.xsBorder,
                          border: Border.all(
                            color: colors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: Icon(
                          Icons.camera_alt_outlined,
                          size: 11,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // Данные пользователя
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 24),
                      child: _isEditingDisplayName
                          ? Row(
                              key: const ValueKey('display_name_editing_row'),
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _displayNameController,
                                    focusNode: _displayNameFocusNode,
                                    autofocus: true,
                                    maxLines: 1,
                                    maxLength:
                                        SettingsController.maxDisplayNameLength,
                                    cursorColor: colors.primary,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    inputFormatters: [
                                      LengthLimitingTextInputFormatter(
                                        SettingsController.maxDisplayNameLength,
                                      ),
                                    ],
                                    onTapOutside: (_) =>
                                        _saveEditedDisplayName(),
                                    onSubmitted: (_) =>
                                        _saveEditedDisplayName(),
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      color: colors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: context.l10n.displayNameHint,
                                      hintStyle:
                                          AppTextStyles.bodySecondary.copyWith(
                                        color: colors.textTertiary,
                                        fontSize: 15,
                                      ),
                                      isCollapsed: true,
                                      isDense: true,
                                      counterText: '',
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
                                        'display_name_save_button',
                                      ),
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                      onTap: _saveEditedDisplayName,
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
                              key: const ValueKey('display_name_display_row'),
                              children: [
                                Flexible(
                                  child: GestureDetector(
                                    onTap: widget.userId.isNotEmpty
                                        ? _startEditingDisplayName
                                        : null,
                                    child: Text(
                                      widget.displayName,
                                      style: AppTextStyles.titleMedium.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                        color: colors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                if (widget.userId.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Tooltip(
                                    message: context.l10n.editItemTitle,
                                    child: InkWell(
                                      key: const ValueKey(
                                        'display_name_edit_button',
                                      ),
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                      onTap: _startEditingDisplayName,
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
                    if (widget.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.email,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),

                    // Notion Badges (Роль + Тариф)
                    Row(
                      children: [
                        // Роль в семье (пастельный бейдж)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isCreator
                                ? colors.notionPurpleBg
                                : colors.notionWarmGreyBg,
                            borderRadius: AppRadius.xsBorder,
                            border: Border.all(
                              color: widget.isCreator
                                  ? colors.notionPurple.withValues(alpha: 0.22)
                                  : colors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            widget.isCreator
                                ? context.l10n.familyCreator
                                : context.l10n.familyMember,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: widget.isCreator
                                  ? colors.notionPurple
                                  : colors.notionWarmGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
              if (widget.onDeleteAccount != null) ...[
                Divider(
                  height: 1,
                  thickness: 1,
                  color: colors.divider,
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    splashColor: Colors.transparent,
                    highlightColor: colors.notionRedBg.withValues(alpha: 0.45),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(11),
                    ),
                    onTap: widget.onDeleteAccount,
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
                              borderRadius:
                                  BorderRadius.circular(AppRadius.xs + 1),
                              border: colors.adaptIconBorder(),
                            ),
                            child: Icon(
                              Icons.delete_forever_outlined,
                              size: 16,
                              color: colors.notionRed,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.l10n.deleteAccountButton,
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
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
