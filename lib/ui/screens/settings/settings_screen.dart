import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../models/family.dart';
import '../../components/app_top_bar.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'custom_stores_sheet.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.isTab = true});

  final bool isTab;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  File? _customAvatarFile;
  int _selectedPresetAvatar = 0;
  bool _isAvatarLoadedFromProfile = false;

  bool _notifyItemAdded = true;
  bool _notifyItemDeleted = true;
  bool _notifyItemEdited = true;
  bool _notifyItemStatusChanged = true;
  bool _notifyUserJoinedFamily = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreferences();
  }

  Future<void> _loadNotificationPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _notifyItemAdded = prefs.getBool('pref_notify_item_added') ?? true;
          _notifyItemDeleted = prefs.getBool('pref_notify_item_deleted') ?? true;
          _notifyItemEdited = prefs.getBool('pref_notify_item_edited') ?? true;
          _notifyItemStatusChanged =
              prefs.getBool('pref_notify_item_status_changed') ?? true;
          _notifyUserJoinedFamily =
              prefs.getBool('pref_notify_user_joined_family') ?? true;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveNotificationPref(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  static const List<IconData> _presetAvatars = [
    Icons.face_rounded,
    Icons.face_3_rounded,
    Icons.face_4_rounded,
    Icons.face_5_rounded,
    Icons.face_6_rounded,
    Icons.sentiment_very_satisfied_rounded,
    Icons.pets_rounded,
    Icons.auto_awesome_rounded,
  ];

  Future<void> _saveAvatarToDatabase(int avatarIndex) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'avatarIndex': avatarIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Игнорируем ошибки для локального режима
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (picked != null) {
        setState(() {
          _customAvatarFile = File(picked.path);
        });
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.uploadImageFailed);
      }
    }
  }

  void _showAvatarPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(width: 28),
                        Text(
                          context.l10n.changeProfilePhoto,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.close_rounded, size: 22),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.photo_library_outlined,
                          color: AppColors.primaryShadow,
                        ),
                      ),
                      title: Text(
                        context.l10n.chooseFromGallery,
                        style: AppTextStyles.bodyPrimary.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppColors.textTertiary),
                      onTap: () async {
                        await _pickImageFromGallery();
                        setSheetState(() {});
                      },
                    ),
                    const Divider(color: AppColors.divider),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.l10n.orChooseAvatar,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _presetAvatars.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final isSelected = _customAvatarFile == null &&
                              _selectedPresetAvatar == index;
                          return GestureDetector(
                            onTap: () {
                              setSheetState(() {
                                _customAvatarFile = null;
                                _selectedPresetAvatar = index;
                              });
                              setState(() {
                                _customAvatarFile = null;
                                _selectedPresetAvatar = index;
                              });
                              _saveAvatarToDatabase(index);
                            },
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? AppColors.primaryAccent
                                        .withValues(alpha: 0.2)
                                    : AppColors.surfaceVariant,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryShadow
                                      : AppColors.divider,
                                  width: isSelected ? 2.5 : 1,
                                ),
                              ),
                              child: Icon(
                                _presetAvatars[index],
                                color: isSelected
                                    ? AppColors.primaryShadow
                                    : AppColors.textSecondary,
                                size: 28,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showNotificationSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryAccent
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.notifications_outlined,
                                  size: 20,
                                  color: AppColors.primaryShadow,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                context.l10n.notifications,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildNotificationOptionTile(
                              icon: Icons.add_shopping_cart_rounded,
                              title: context.l10n.notifyItemAdded,
                              subtitle: context.l10n.notifyItemAddedSubtitle,
                              value: _notifyItemAdded,
                              onChanged: (val) {
                                setSheetState(() {
                                  _notifyItemAdded = val;
                                });
                                setState(() {
                                  _notifyItemAdded = val;
                                });
                                _saveNotificationPref(
                                    'pref_notify_item_added', val);
                              },
                            ),
                            const Divider(
                                height: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.remove_shopping_cart_rounded,
                              title: context.l10n.notifyItemDeleted,
                              subtitle: context.l10n.notifyItemDeletedSubtitle,
                              value: _notifyItemDeleted,
                              onChanged: (val) {
                                setSheetState(() {
                                  _notifyItemDeleted = val;
                                });
                                setState(() {
                                  _notifyItemDeleted = val;
                                });
                                _saveNotificationPref(
                                    'pref_notify_item_deleted', val);
                              },
                            ),
                            const Divider(
                                height: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.edit_note_rounded,
                              title: context.l10n.notifyItemEdited,
                              subtitle: context.l10n.notifyItemEditedSubtitle,
                              value: _notifyItemEdited,
                              onChanged: (val) {
                                setSheetState(() {
                                  _notifyItemEdited = val;
                                });
                                setState(() {
                                  _notifyItemEdited = val;
                                });
                                _saveNotificationPref(
                                    'pref_notify_item_edited', val);
                              },
                            ),
                            const Divider(
                                height: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.swap_horiz_rounded,
                              title: context.l10n.notifyItemStatusChanged,
                              subtitle: context.l10n.notifyItemStatusChangedSubtitle,
                              value: _notifyItemStatusChanged,
                              onChanged: (val) {
                                setSheetState(() {
                                  _notifyItemStatusChanged = val;
                                });
                                setState(() {
                                  _notifyItemStatusChanged = val;
                                });
                                _saveNotificationPref(
                                    'pref_notify_item_status_changed', val);
                              },
                            ),
                            const Divider(
                                height: 1, color: AppColors.divider),
                            _buildNotificationOptionTile(
                              icon: Icons.group_add_outlined,
                              title: context.l10n.notifyUserJoinedFamily,
                              subtitle: context.l10n.notifyUserJoinedFamilySubtitle,
                              value: _notifyUserJoinedFamily,
                              onChanged: (val) {
                                setSheetState(() {
                                  _notifyUserJoinedFamily = val;
                                });
                                setState(() {
                                  _notifyUserJoinedFamily = val;
                                });
                                _saveNotificationPref(
                                    'pref_notify_user_joined_family', val);
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNotificationOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      borderRadius: AppRadius.mediumBorder,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: value
                    ? AppColors.primaryAccent.withValues(alpha: 0.15)
                    : AppColors.divider.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: value
                    ? AppColors.primaryShadow
                    : AppColors.textTertiary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Transform.scale(
              scale: 0.85,
              child: Switch.adaptive(
                value: value,
                activeTrackColor: AppColors.primaryAccent,
                activeThumbColor: Colors.white,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguagePickerSheet(Locale? currentLocale) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final currentCode = currentLocale?.languageCode;

            return Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryAccent
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.language_outlined,
                                  size: 20,
                                  color: AppColors.primaryShadow,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                context.l10n.language,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLanguageOptionTile(
                            icon: Icons.smartphone_rounded,
                            title: context.l10n.systemLanguage,
                            isSelected: currentLocale == null,
                            onChanged: (val) {
                              if (val) {
                                ref
                                    .read(localeProvider.notifier)
                                    .setLocale(null);
                                setSheetState(() {});
                              }
                            },
                          ),
                          const Divider(
                              height: 1, color: AppColors.divider),
                          _buildLanguageOptionTile(
                            icon: Icons.translate_rounded,
                            title: context.l10n.russian,
                            isSelected: currentCode == 'ru',
                            onChanged: (val) {
                              if (val) {
                                ref
                                    .read(localeProvider.notifier)
                                    .setLocale(const Locale('ru'));
                                setSheetState(() {});
                              }
                            },
                          ),
                          const Divider(
                              height: 1, color: AppColors.divider),
                          _buildLanguageOptionTile(
                            icon: Icons.g_translate_rounded,
                            title: context.l10n.english,
                            isSelected: currentCode == 'en',
                            onChanged: (val) {
                              if (val) {
                                ref
                                    .read(localeProvider.notifier)
                                    .setLocale(const Locale('en'));
                                setSheetState(() {});
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLanguageOptionTile({
    required IconData icon,
    required String title,
    required bool isSelected,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      borderRadius: AppRadius.mediumBorder,
      onTap: () => onChanged(true),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryAccent.withValues(alpha: 0.15)
                    : AppColors.divider.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected
                    ? AppColors.primaryShadow
                    : AppColors.textTertiary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodyPrimary.copyWith(
                  fontWeight:
                      isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Transform.scale(
              scale: 0.85,
              child: Switch.adaptive(
                value: isSelected,
                activeTrackColor: AppColors.primaryAccent,
                activeThumbColor: Colors.white,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.signOutDialogTitle,
      message: context.l10n.signOutDialogMessage,
      confirmLabel: context.l10n.signOutConfirm,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  Future<void> _copyInviteCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
  }

  void _showInviteDialog(BuildContext context, String? inviteCode, String familyName) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.largeBorder,
          ),
          title: Row(
            children: [
              const Icon(Icons.group_add_outlined, color: AppColors.primaryShadow),
              const SizedBox(width: 8),
              Text(
                context.l10n.inviteFamilyDialogTitle,
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.inviteFamilyDialogMessage(familyName),
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: AppRadius.mediumBorder,
                  border: Border.all(color: AppColors.primaryShadow, width: 1.2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      inviteCode ?? 'FAMILY',
                      style: AppTextStyles.headlineMedium.copyWith(
                        letterSpacing: 3.0,
                        color: AppColors.primaryShadow,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                context.l10n.closeButton,
                style: AppTextStyles.bodyPrimary.copyWith(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryAccent,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.mediumBorder,
                ),
              ),
              onPressed: () {
                if (inviteCode != null && inviteCode.isNotEmpty) {
                  _copyInviteCode(context, inviteCode);
                }
                Navigator.of(ctx).pop();
              },
              icon: const Icon(Icons.copy, size: 16),
              label: Text(context.l10n.copyCodeButton),
            ),
          ],
        );
      },
    );
  }

  void _showPremiumInfoDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.largeBorder,
          ),
          title: Row(
            children: [
              const Icon(Icons.workspace_premium_outlined, color: AppColors.primaryShadow),
              const SizedBox(width: 8),
              Text(
                context.l10n.subscriptionManagement,
                style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: Text(
            context.l10n.premiumFeatureComingSoon,
            style: AppTextStyles.bodyPrimary,
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryAccent,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.mediumBorder,
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.l10n.closeButton),
            ),
          ],
        );
      },
    );
  }

  void _showInfoDialog(BuildContext context, {required String title, required String message}) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.largeBorder,
          ),
          title: Text(
            title,
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          content: Text(
            message,
            style: AppTextStyles.bodyPrimary,
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryAccent,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.mediumBorder,
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.l10n.closeButton),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmRemoveMember({
    required BuildContext context,
    required String familyId,
    required String memberId,
    required String memberName,
  }) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.kickMemberDialogTitle,
      message: context.l10n.kickMemberDialogMessage(memberName),
      confirmLabel: context.l10n.kick,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(familyRepositoryProvider).removeMember(
              familyId: familyId,
              memberId: memberId,
            );
      } catch (e) {
        // handled
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = ref.watch(localeProvider);

    final profileAsync = ref.watch(authStateProvider);
    final familyAsync = ref.watch(currentFamilyProvider);
    final familyMembersAsync = ref.watch(familyMembersStreamProvider);

    if (profileAsync.isLoading || familyAsync.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(title: context.l10n.tabProfile, showBackButton: false),
        body: const LoadingState(),
      );
    }

    final profile = profileAsync.value;
    final family = familyAsync.value;

    // Инициализация аватара из профиля пользователя при первой загрузке
    if (!_isAvatarLoadedFromProfile && profile?.avatarIndex != null) {
      _isAvatarLoadedFromProfile = true;
      _selectedPresetAvatar = profile!.avatarIndex!.clamp(0, _presetAvatars.length - 1);
    }

    final currentUserId = profile?.uid ?? '';
    final email = profile?.email ?? '';
    final displayName = (profile?.displayName?.isNotEmpty == true)
        ? profile!.displayName!
        : (email.isNotEmpty ? email.split('@').first : 'User');
    final familyName = family?.name ?? context.l10n.myFamily;
    final inviteCode = family?.inviteCode;
    final isCreator = family != null && family.ownerId == currentUserId;

    final rawMembers = familyMembersAsync.value ?? [];
    final membersList = _buildSortedMembersList(
      rawMembers: rawMembers,
      family: family,
      currentUserProfile: profile,
      currentAvatarIndex: _selectedPresetAvatar,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            title: Text(
              context.l10n.tabProfile,
              style: AppTextStyles.headlineSmall,
            ),
            centerTitle: true,
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            floating: false,
            snap: false,
            leading: !widget.isTab
                ? IconButton(
                    icon: const Icon(
                      Icons.chevron_left,
                      size: 32,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  )
                : null,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1.0),
              child: Divider(
                height: 1.0,
                thickness: 1.0,
                color: AppColors.divider,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.md,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
            // ─────────────────────────────────────────────────────────────────
            // ВЕРХНИЙ БЛОК ПРОФИЛЯ С АВАТАРОМ И БЕЙДЖАМИ
            // ─────────────────────────────────────────────────────────────────
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showAvatarPickerSheet,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Круглый аватар
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryAccent.withValues(alpha: 0.18),
                            border: Border.all(
                              color: AppColors.divider,
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.divider,
                                offset: Offset(0, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: _customAvatarFile != null
                                ? Image.file(
                                    _customAvatarFile!,
                                    fit: BoxFit.cover,
                                    width: 104,
                                    height: 104,
                                  )
                                : Icon(
                                    _presetAvatars[_selectedPresetAvatar],
                                    size: 58,
                                    color: AppColors.primaryShadow,
                                  ),
                          ),
                        ),

                        // Зеленая круглая иконка настроек
                        Positioned(
                          right: -2,
                          bottom: 2,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primaryAccent,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.primaryShadow,
                                  offset: Offset(0, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.settings,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Имя пользователя
                  Text(
                    displayName,
                    style: AppTextStyles.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),

                  // Email
                  Text(
                    email,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Бейджи: «Создатель семьи» (или «Участник») и «Premium»
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isCreator ? context.l10n.familyCreator : context.l10n.familyMember,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primaryAccent,
                            width: 1.6,
                          ),
                        ),
                        child: Text(
                          'Premium',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.primaryShadow,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // ─────────────────────────────────────────────────────────────────
            // БЛОК 1: МОЯ СЕМЬЯ
            // ─────────────────────────────────────────────────────────────────
            Row(
              children: [
                Text(
                  context.l10n.myFamily,
                  style: AppTextStyles.headlineSmall,
                ),
                const Spacer(),
                InkWell(
                  borderRadius: AppRadius.smallBorder,
                  onTap: () => _showInviteDialog(context, inviteCode, familyName),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.add,
                          color: AppColors.primaryShadow,
                          size: 18,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          context.l10n.invite,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            color: AppColors.primaryShadow,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Карточка списка реальных членов семьи с их выбранными аватарами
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
                      child: Text(
                        context.l10n.noFamilyMembersYet,
                        style: AppTextStyles.bodySecondary,
                        textAlign: TextAlign.center,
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
                        final memberName = (memberNameRaw != null && memberNameRaw.isNotEmpty)
                            ? memberNameRaw
                            : (memberEmail.isNotEmpty ? memberEmail.split('@').first : 'Member');

                        final isOwner = family != null && memberUid == family.ownerId;
                        final isSelf = memberUid == currentUserId;
                        final canKick = isCreator && !isOwner && !isSelf;

                        // Выбранная иконка аватара конкретного пользователя
                        final avatarIdx = (member['avatarIndex'] as num?)?.toInt() ?? 0;
                        final memberIcon = _presetAvatars[avatarIdx.clamp(0, _presetAvatars.length - 1)];

                        return _buildFamilyMemberTile(
                          name: isSelf ? '$memberName (${context.l10n.youLabel})' : memberName,
                          email: memberEmail,
                          avatarIcon: memberIcon,
                          avatarFile: isSelf ? _customAvatarFile : null,
                          isOwner: isOwner,
                          canKick: canKick,
                          onTap: canKick
                              ? () => _confirmRemoveMember(
                                    context: context,
                                    familyId: family.id,
                                    memberId: memberUid,
                                    memberName: memberName,
                                  )
                              : null,
                        );
                      },
                    ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // ─────────────────────────────────────────────────────────────────
            // БЛОК 2: НАСТРОЙКИ (УВЕДОМЛЕНИЯ, ПОДПИСКА, ЯЗЫК)
            // ─────────────────────────────────────────────────────────────────
            Text(
              context.l10n.settings,
              style: AppTextStyles.headlineSmall,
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
              child: Column(
                children: [
                  // 1. Уведомления (открывает шторку с выбором типов уведомлений)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _showNotificationSettingsSheet,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.notifications_outlined,
                                color: AppColors.primaryShadow,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.notifications,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    context.l10n.notificationsSubtitle,
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Divider(
                      height: 1, thickness: 1, color: AppColors.divider),

                  // 2. Управление подпиской
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showPremiumInfoDialog(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer
                                    .withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.workspace_premium_outlined,
                                color: AppColors.secondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.subscriptionManagement,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    context.l10n.subscriptionSubtitle,
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Divider(
                      height: 1, thickness: 1, color: AppColors.divider),

                  // 3. Выбор языка приложения (открывает шторку с выбором языка)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showLanguagePickerSheet(currentLocale),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.language_outlined,
                                color: AppColors.primaryShadow,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.language,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    currentLocale == null
                                        ? context.l10n.systemLanguage
                                        : (currentLocale.languageCode == 'ru'
                                            ? context.l10n.russian
                                            : context.l10n.english),
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Divider(
                      height: 1, thickness: 1, color: AppColors.divider),

                  // 4. Настройка магазинов (открывает шторку CustomStoresSettingsSheet)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => CustomStoresSettingsSheet.show(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.storefront_outlined,
                                color: AppColors.primaryShadow,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.storesSettings,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Consumer(
                                    builder: (context, ref, _) {
                                      final stores = ref.watch(allStoresProvider);
                                      final storeNames = stores
                                          .map((s) => s.storeType != null
                                              ? s.storeType!.localizedLabel(context)
                                              : s.name)
                                          .take(4)
                                          .join(', ');
                                      return Text(
                                        stores.length > 4 ? '$storeNames...' : storeNames,
                                        style: AppTextStyles.bodySecondary,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // ─────────────────────────────────────────────────────────────────
            // БЛОК 3: ПОДДЕРЖКА (СПРАВКА И FAQ, ПОЛИТИКА КОНФИДЕНЦИАЛЬНОСТИ)
            // ─────────────────────────────────────────────────────────────────
            Text(
              context.l10n.supportBlock,
              style: AppTextStyles.headlineSmall,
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
              child: Column(
                children: [
                  // Справка и FAQ
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      onTap: () => _showInfoDialog(
                        context,
                        title: context.l10n.helpAndFaq,
                        message: context.l10n.faqDescription,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer.withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.help_outline_rounded,
                                color: AppColors.secondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.l10n.helpAndFaq,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Divider(height: 1, thickness: 1, color: AppColors.divider),

                  // Политика конфиденциальности
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showInfoDialog(
                        context,
                        title: context.l10n.privacyPolicy,
                        message: context.l10n.privacyPolicyDescription,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.privacy_tip_outlined,
                                color: AppColors.primaryShadow,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.l10n.privacyPolicy,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Divider(height: 1, thickness: 1, color: AppColors.divider),

                  // Выйти из аккаунта (в составе блока Поддержка)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                      onTap: () => _signOut(context, ref),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.logout_rounded,
                                color: AppColors.error,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.l10n.signOutButton,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: AppColors.error.withValues(alpha: 0.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),
          ]),
        ),
      ),
    ],
  ),
);
  }

  List<Map<String, dynamic>> _buildSortedMembersList({
    required List<Map<String, dynamic>> rawMembers,
    required Family? family,
    required dynamic currentUserProfile,
    required int currentAvatarIndex,
  }) {
    if (family == null) return [];

    final list = List<Map<String, dynamic>>.from(rawMembers);

    final currentUid = currentUserProfile?.uid as String?;
    if (currentUid != null) {
      final existingIndex = list.indexWhere((m) => m['uid'] == currentUid);
      if (existingIndex != -1) {
        list[existingIndex]['avatarIndex'] = currentAvatarIndex;
      } else {
        list.add({
          'uid': currentUid,
          'email': currentUserProfile?.email ?? '',
          'displayName': currentUserProfile?.displayName ?? '',
          'avatarIndex': currentAvatarIndex,
        });
      }
    }

    for (final memberId in family.memberIds) {
      if (!list.any((m) => m['uid'] == memberId)) {
        list.add({
          'uid': memberId,
          'email': '',
          'displayName': memberId == family.ownerId ? 'Family Creator' : 'Member',
          'avatarIndex': 0,
        });
      }
    }

    list.sort((a, b) {
      final aUid = a['uid'] as String? ?? '';
      final bUid = b['uid'] as String? ?? '';

      if (aUid == family.ownerId) return -1;
      if (bUid == family.ownerId) return 1;

      final aIndex = family.memberIds.indexOf(aUid);
      final bIndex = family.memberIds.indexOf(bUid);
      if (aIndex != -1 && bIndex != -1) {
        return aIndex.compareTo(bIndex);
      }
      return 0;
    });

    return list;
  }

  Widget _buildFamilyMemberTile({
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
              // Выбранный аватар члена семьи (из галереи или пресетов)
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
                          color: isOwner ? AppColors.primaryShadow : AppColors.secondary,
                          size: 26,
                        ),
                ),
              ),
              const SizedBox(width: 12),

              // Имя и Email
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

              // Бейдж «Создатель семьи» или кнопка исключения
              if (isOwner)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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