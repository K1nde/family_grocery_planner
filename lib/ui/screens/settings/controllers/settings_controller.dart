import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/auth/controllers/auth_controller.dart';
import '../../../../features/family/presentation/providers/family_providers.dart';
import '../../../../features/items/providers/items_providers.dart';
import '../../../../models/family.dart';
import '../../../components/dialogs/confirm_dialog.dart';

/// Контроллер настроек приложения и профиля пользователя.
/// Управляет пуш-уведомлениями, выбором аватара и действиями аккаунта/семьи.
class SettingsController extends ChangeNotifier {
  SettingsController() {
    loadNotificationPreferences();
  }

  // Пресеты аватаров профиля
  static const List<IconData> presetAvatars = [
    Icons.face_rounded,
    Icons.face_3_rounded,
    Icons.face_4_rounded,
    Icons.face_5_rounded,
    Icons.face_6_rounded,
    Icons.sentiment_very_satisfied_rounded,
    Icons.pets_rounded,
    Icons.auto_awesome_rounded,
  ];

  File? customAvatarFile;
  int selectedPresetAvatar = 0;
  bool isAvatarLoadedFromProfile = false;

  // Настройки уведомлений
  bool notifyItemAdded = true;
  bool notifyItemDeleted = true;
  bool notifyItemEdited = true;
  bool notifyItemStatusChanged = true;
  bool notifyUserJoinedFamily = true;

  Future<void> loadNotificationPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      notifyItemAdded = prefs.getBool('pref_notify_item_added') ?? true;
      notifyItemDeleted = prefs.getBool('pref_notify_item_deleted') ?? true;
      notifyItemEdited = prefs.getBool('pref_notify_item_edited') ?? true;
      notifyItemStatusChanged =
          prefs.getBool('pref_notify_item_status_changed') ?? true;
      notifyUserJoinedFamily =
          prefs.getBool('pref_notify_user_joined_family') ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> saveNotificationPref(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  void setNotifyItemAdded(bool value) {
    notifyItemAdded = value;
    saveNotificationPref('pref_notify_item_added', value);
    notifyListeners();
  }

  void setNotifyItemDeleted(bool value) {
    notifyItemDeleted = value;
    saveNotificationPref('pref_notify_item_deleted', value);
    notifyListeners();
  }

  void setNotifyItemEdited(bool value) {
    notifyItemEdited = value;
    saveNotificationPref('pref_notify_item_edited', value);
    notifyListeners();
  }

  void setNotifyItemStatusChanged(bool value) {
    notifyItemStatusChanged = value;
    saveNotificationPref('pref_notify_item_status_changed', value);
    notifyListeners();
  }

  void setNotifyUserJoinedFamily(bool value) {
    notifyUserJoinedFamily = value;
    saveNotificationPref('pref_notify_user_joined_family', value);
    notifyListeners();
  }

  void initProfileAvatar(int? avatarIndex) {
    if (!isAvatarLoadedFromProfile && avatarIndex != null) {
      isAvatarLoadedFromProfile = true;
      selectedPresetAvatar = avatarIndex.clamp(0, presetAvatars.length - 1);
      notifyListeners();
    }
  }

  Future<void> pickImageFromGallery({
    void Function(String message)? onError,
    String? errorText,
  }) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (picked != null) {
        customAvatarFile = File(picked.path);
        notifyListeners();
      }
    } catch (_) {
      if (onError != null && errorText != null) {
        onError(errorText);
      }
    }
  }

  Future<void> selectPresetAvatar(int index, {String? userId}) async {
    customAvatarFile = null;
    selectedPresetAvatar = index;
    notifyListeners();
    if (userId != null) {
      await saveAvatarToDatabase(index, userId: userId);
    }
  }

  Future<void> saveAvatarToDatabase(int avatarIndex, {required String userId}) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({
        'avatarIndex': avatarIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> copyInviteCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
  }

  Future<void> updateFamilyName({
    required WidgetRef ref,
    required String familyId,
    required String newName,
  }) async {
    if (newName.trim().isEmpty) return;
    try {
      await ref.read(familyRepositoryProvider).updateFamilyName(familyId, newName);
    } catch (_) {}
  }

  Future<void> signOut(BuildContext context, WidgetRef ref) async {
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

  Future<void> confirmRemoveMember({
    required BuildContext context,
    required WidgetRef ref,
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
      } catch (_) {}
    }
  }

  Future<void> confirmLeaveFamily({
    required BuildContext context,
    required WidgetRef ref,
    required Family family,
    required String currentUserId,
  }) async {
    if (currentUserId.isEmpty) return;

    final isCreator = family.ownerId == currentUserId;
    final hasOtherMembers =
        family.memberIds.any((id) => id != currentUserId);

    final String message;
    if (isCreator && hasOtherMembers) {
      message = context.l10n.leaveFamilyDialogMessageCreatorWithMembers(
        family.name,
      );
    } else if (isCreator) {
      message = context.l10n.leaveFamilyDialogMessageCreatorAlone(
        family.name,
      );
    } else {
      message = context.l10n.leaveFamilyDialogMessageMember(family.name);
    }

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.leaveFamilyDialogTitle,
      message: message,
      confirmLabel: context.l10n.leaveFamilyConfirmButton,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        ref.read(activeShoppingListProvider.notifier).clear();
        await ref.read(familyRepositoryProvider).leaveFamily(
              familyId: family.id,
              userId: currentUserId,
            );
      } catch (_) {}
    }
  }

  List<Map<String, dynamic>> buildSortedMembersList({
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
          'displayName':
              memberId == family.ownerId ? 'Family Creator' : 'Member',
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
}
