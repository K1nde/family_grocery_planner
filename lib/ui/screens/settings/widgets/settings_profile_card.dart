import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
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
  });

  final SettingsController controller;
  final String displayName;
  final String email;
  final bool isCreator;
  final String userId;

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
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final avatarColor =
        AppAvatars.getAvatarColor(controller.selectedPresetAvatar);
    final avatarBg =
        AppAvatars.getAvatarBackgroundColor(controller.selectedPresetAvatar);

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
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Карточка профиля Notion
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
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
                      child: controller.customAvatarFile != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.file(
                                controller.customAvatarFile!,
                                fit: BoxFit.cover,
                                width: 58,
                                height: 58,
                              ),
                            )
                          : Center(
                              child: AppAvatarGlyph(
                                avatarIndex: controller.selectedPresetAvatar,
                                size: 46,
                              ),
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
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt_outlined,
                          size: 11,
                          color: AppColors.textSecondary,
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
                    SizedBox(
                      height: 24,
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
                                    cursorColor: AppColors.primary,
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
                                      color: AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: context.l10n.displayNameHint,
                                      hintStyle:
                                          AppTextStyles.bodySecondary.copyWith(
                                        color: AppColors.textTertiary,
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
                                  child: InkWell(
                                    key: const ValueKey(
                                      'display_name_save_button',
                                    ),
                                    splashColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    borderRadius: BorderRadius.circular(4),
                                    onTap: _saveEditedDisplayName,
                                    child: const Padding(
                                      padding: EdgeInsets.all(3),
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
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                if (widget.userId.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  InkWell(
                                    key: const ValueKey(
                                      'display_name_edit_button',
                                    ),
                                    splashColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    borderRadius: BorderRadius.circular(4),
                                    onTap: _startEditingDisplayName,
                                    child: const Padding(
                                      padding: EdgeInsets.all(3),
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
                    if (widget.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.email,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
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
                                ? const Color(0xFFEEF2FF)
                                : const Color(0xFFF3F2EE),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: widget.isCreator
                                  ? const Color(0xFF4F46E5)
                                      .withValues(alpha: 0.22)
                                  : AppColors.outlineVariant,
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
                                  ? const Color(0xFF4338CA)
                                  : const Color(0xFF57534E),
                            ),
                          ),
                        ),

                        const SizedBox(width: 6),

                        // Тариф Pro
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                context.l10n.planBadgePro,
                                style: AppTextStyles.labelSmall.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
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
      ],
    );
  }
}
