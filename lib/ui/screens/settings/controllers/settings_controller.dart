import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/errors/auth_exception.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/notifications/push_notification_service.dart';
import '../../../../features/auth/controllers/auth_controller.dart';
import '../../../../features/auth/providers/auth_providers.dart';
import '../../../../features/family/presentation/providers/family_providers.dart';
import '../../../../features/items/providers/items_providers.dart';
import '../../../../features/items/services/item_image_storage_service.dart';
import '../../../../models/family.dart';
import '../../../../models/user_profile.dart';
import '../../../components/dialogs/confirm_dialog.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_avatars.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import 'settings_members_helper.dart';

part 'settings_account_actions_part.dart';

typedef ProfileImagePicker = Future<XFile?> Function({
  required double maxWidth,
  required double maxHeight,
  required int imageQuality,
});

/// Контроллер настроек приложения и профиля пользователя.
/// Управляет пуш-уведомлениями, выбором аватара и действиями аккаунта/семьи.
class SettingsController extends ChangeNotifier {
  SettingsController({
    FirebaseFirestore? firestore,
    ItemImageStorageService? imageStorageService,
    ProfileImagePicker? imagePicker,
    PushNotificationService? pushNotificationService,
  })  : _firestore = firestore,
        _imageStorageService =
            imageStorageService ?? ItemImageStorageService(),
        _imagePicker = imagePicker ?? _defaultImagePicker,
        _pushNotificationService = pushNotificationService {
    loadNotificationPreferences();
  }

  final FirebaseFirestore? _firestore;
  final ItemImageStorageService _imageStorageService;
  final ProfileImagePicker _imagePicker;
  final PushNotificationService? _pushNotificationService;

  static Future<XFile?> _defaultImagePicker({
    required double maxWidth,
    required double maxHeight,
    required int imageQuality,
  }) {
    return ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );
  }

  // Пресеты аватаров профиля
  static const List<IconData> presetAvatars = AppAvatars.presets;

  static const int maxDisplayNameLength = 24;

  File? customAvatarFile;
  String? customAvatarUrl;
  bool isUploadingAvatar = false;
  int selectedPresetAvatar = 0;
  bool isAvatarLoadedFromProfile = false;
  bool _isDisposed = false;
  String? _lastSyncedPhotoUrl;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }
  String? _currentUserId;
  String _currentLocaleCode = 'en';
  bool _hasSyncedPrefsFromProfile = false;

  // Настройки уведомлений и статус системного разрешения
  PushPermissionState pushPermissionState = PushPermissionState.authorized;
  bool notifyItemAdded = true;
  bool notifyItemDeleted = true;
  bool notifyItemEdited = true;
  bool notifyItemStatusChanged = true;
  bool notifyUserJoinedFamily = true;

  Map<String, bool> get notificationPrefsMap => <String, bool>{
        'itemAdded': notifyItemAdded,
        'itemDeleted': notifyItemDeleted,
        'itemEdited': notifyItemEdited,
        'itemStatusChanged': notifyItemStatusChanged,
        'userJoined': notifyUserJoinedFamily,
      };

  Future<void> loadNotificationPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_isDisposed) return;
      notifyItemAdded = prefs.getBool('pref_notify_item_added') ?? true;
      notifyItemDeleted = prefs.getBool('pref_notify_item_deleted') ?? true;
      notifyItemEdited = prefs.getBool('pref_notify_item_edited') ?? true;
      notifyItemStatusChanged =
          prefs.getBool('pref_notify_item_status_changed') ?? true;
      notifyUserJoinedFamily =
          prefs.getBool('pref_notify_user_joined_family') ?? true;
      _safeNotifyListeners();
    } catch (_) {}
  }

  /// Безопасно вызывается синхронно во время build до отрисовки зависимых
  /// виджетов, так как не вызывает notifyListeners().
  void syncNotificationPrefsFromProfile(
    UserProfile? profile, {
    String? localeCode,
  }) {
    _currentUserId = profile?.uid;
    if (localeCode != null && localeCode.trim().isNotEmpty) {
      _currentLocaleCode = PushNotificationService.normalizeLocale(localeCode);
    }
    if (profile == null) {
      _hasSyncedPrefsFromProfile = false;
      return;
    }
    final cloudPrefs = profile.notificationPrefs;
    if (!_hasSyncedPrefsFromProfile && cloudPrefs != null) {
      notifyItemAdded = cloudPrefs['itemAdded'] ?? notifyItemAdded;
      notifyItemDeleted = cloudPrefs['itemDeleted'] ?? notifyItemDeleted;
      notifyItemEdited = cloudPrefs['itemEdited'] ?? notifyItemEdited;
      notifyItemStatusChanged =
          cloudPrefs['itemStatusChanged'] ?? notifyItemStatusChanged;
      notifyUserJoinedFamily =
          cloudPrefs['userJoined'] ?? notifyUserJoinedFamily;
      _hasSyncedPrefsFromProfile = true;
      unawaited(_persistAllNotificationPrefsLocally());
    }
  }

  Future<void> _persistAllNotificationPrefsLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pref_notify_item_added', notifyItemAdded);
      await prefs.setBool('pref_notify_item_deleted', notifyItemDeleted);
      await prefs.setBool('pref_notify_item_edited', notifyItemEdited);
      await prefs.setBool(
        'pref_notify_item_status_changed',
        notifyItemStatusChanged,
      );
      await prefs.setBool(
        'pref_notify_user_joined_family',
        notifyUserJoinedFamily,
      );
    } catch (_) {}
  }

  Future<void> saveNotificationPref(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  Future<void> _syncNotificationPrefsToCloud() async {
    final uid = _currentUserId?.trim();
    if (uid == null || uid.isEmpty) return;

    final service = _pushNotificationService;
    if (service != null) {
      await service.syncNotificationPreferences(
        userId: uid,
        prefs: notificationPrefsMap,
      );
      return;
    }

    final db = _firestore;
    if (db == null) return;
    try {
      await db.collection('users').doc(uid).update({
        'notificationPrefs': notificationPrefsMap,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  void _onNotificationPrefChanged(String key, bool value) {
    unawaited(saveNotificationPref(key, value));
    _safeNotifyListeners();
    unawaited(_syncNotificationPrefsToCloud());
    if (value && pushPermissionState == PushPermissionState.notDetermined) {
      unawaited(enablePushNotifications());
    }
  }

  Future<void> refreshPushPermissionStatus() async {
    final service = _pushNotificationService;
    if (service == null) return;
    final next = await service.getPermissionState();
    if (_isDisposed) return;
    if (next != pushPermissionState) {
      pushPermissionState = next;
      _safeNotifyListeners();
    }
  }

  Future<void> enablePushNotifications() async {
    final service = _pushNotificationService;
    if (service == null) return;
    final next = await service.requestPermissionAndRegister(
      userId: _currentUserId ?? '',
      localeCode: _currentLocaleCode,
    );
    if (_isDisposed) return;
    if (next != pushPermissionState) {
      pushPermissionState = next;
      _safeNotifyListeners();
    }
  }

  void setNotifyItemAdded(bool value) {
    notifyItemAdded = value;
    _onNotificationPrefChanged('pref_notify_item_added', value);
  }

  void setNotifyItemDeleted(bool value) {
    notifyItemDeleted = value;
    _onNotificationPrefChanged('pref_notify_item_deleted', value);
  }

  void setNotifyItemEdited(bool value) {
    notifyItemEdited = value;
    _onNotificationPrefChanged('pref_notify_item_edited', value);
  }

  void setNotifyItemStatusChanged(bool value) {
    notifyItemStatusChanged = value;
    _onNotificationPrefChanged('pref_notify_item_status_changed', value);
  }

  void setNotifyUserJoinedFamily(bool value) {
    notifyUserJoinedFamily = value;
    _onNotificationPrefChanged('pref_notify_user_joined_family', value);
  }

  /// Безопасно вызывается синхронно во время build до отрисовки зависимых
  /// виджетов, так как не вызывает notifyListeners().
  void initProfileAvatar(int? avatarIndex, {String? photoUrl}) {
    final rawUrl = photoUrl?.trim();
    final effectiveUrl =
        (rawUrl != null && rawUrl.isNotEmpty) ? rawUrl : null;
    if (!isAvatarLoadedFromProfile) {
      if (avatarIndex != null || effectiveUrl != null) {
        isAvatarLoadedFromProfile = true;
        if (avatarIndex != null) {
          selectedPresetAvatar =
              avatarIndex.clamp(0, presetAvatars.length - 1);
        }
        customAvatarUrl = effectiveUrl;
        _lastSyncedPhotoUrl = effectiveUrl;
      }
      return;
    }

    if (!isUploadingAvatar &&
        customAvatarFile == null &&
        effectiveUrl != _lastSyncedPhotoUrl) {
      customAvatarUrl = effectiveUrl;
      _lastSyncedPhotoUrl = effectiveUrl;
    }
  }

  static String _inferAvatarContentType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> pickImageFromGallery({
    String? userId,
    void Function(String message)? onError,
    String? errorText,
  }) async {
    if (isUploadingAvatar || _isDisposed) return;

    final XFile? picked;
    try {
      picked = await _imagePicker(
        maxWidth: ItemImageStorageService.avatarMaxDimension,
        maxHeight: ItemImageStorageService.avatarMaxDimension,
        imageQuality: ItemImageStorageService.avatarQuality,
      );
    } catch (_) {
      if (!_isDisposed && onError != null && errorText != null) {
        onError(errorText);
      }
      return;
    }

    if (picked == null || _isDisposed) return;

    final previousFile = customAvatarFile;
    final previousUrl = customAvatarUrl;
    customAvatarFile = File(picked.path);
    isUploadingAvatar = true;
    _safeNotifyListeners();

    final cleanUserId = userId?.trim() ?? '';
    if (cleanUserId.isEmpty) {
      isUploadingAvatar = false;
      _safeNotifyListeners();
      return;
    }

    try {
      final bytes = await picked.readAsBytes();
      if (_isDisposed) return;
      final contentType = _inferAvatarContentType(picked.path);
      final uploadedUrl = await _imageStorageService.uploadProfileAvatar(
        userId: cleanUserId,
        bytes: bytes,
        contentType: contentType,
      );
      if (_isDisposed) return;
      if (uploadedUrl == null) {
        customAvatarFile = previousFile;
        customAvatarUrl = previousUrl;
        isUploadingAvatar = false;
        _safeNotifyListeners();
        if (onError != null && errorText != null) {
          onError(errorText);
        }
        return;
      }

      final db = _firestore ?? FirebaseFirestore.instance;
      await db.collection('users').doc(cleanUserId).update({
        'photoUrl': uploadedUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (_isDisposed) return;

      customAvatarUrl = uploadedUrl;
      _lastSyncedPhotoUrl = uploadedUrl;
      isUploadingAvatar = false;
      _safeNotifyListeners();
      if (previousUrl != null &&
          previousUrl.isNotEmpty &&
          previousUrl != uploadedUrl) {
        unawaited(
          _imageStorageService.deleteProfileAvatarByUrl(
            previousUrl,
            expectedUserId: cleanUserId,
          ),
        );
      }
    } catch (_) {
      if (_isDisposed) return;
      customAvatarFile = previousFile;
      customAvatarUrl = previousUrl;
      isUploadingAvatar = false;
      _safeNotifyListeners();
      if (onError != null && errorText != null) {
        onError(errorText);
      }
    }
  }

  Future<void> selectPresetAvatar(
    int index, {
    String? userId,
    VoidCallback? onError,
  }) async {
    final previousUrl = customAvatarUrl;
    customAvatarFile = null;
    customAvatarUrl = null;
    _lastSyncedPhotoUrl = null;
    selectedPresetAvatar = index;
    _safeNotifyListeners();
    if (userId != null && userId.isNotEmpty) {
      final saved = await saveAvatarToDatabase(
        index,
        userId: userId,
        clearPhotoUrl: true,
        onError: onError,
      );
      if (saved && previousUrl != null && previousUrl.isNotEmpty) {
        unawaited(
          _imageStorageService.deleteProfileAvatarByUrl(
            previousUrl,
            expectedUserId: userId,
          ),
        );
      }
    }
  }

  Future<bool> saveAvatarToDatabase(
    int avatarIndex, {
    required String userId,
    bool clearPhotoUrl = false,
    VoidCallback? onError,
  }) async {
    try {
      final db = _firestore ?? FirebaseFirestore.instance;
      await db.collection('users').doc(userId).update({
        'avatarIndex': avatarIndex,
        if (clearPhotoUrl) 'photoUrl': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      onError?.call();
      return false;
    }
  }

  Future<void> copyInviteCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
  }

  Future<void> updateDisplayName({
    required String userId,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    if (userId.isEmpty || trimmed.isEmpty) return;
    final db = _firestore ?? FirebaseFirestore.instance;
    await db.collection('users').doc(userId).update({
      'displayName': trimmed,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateFamilyName({
    required WidgetRef ref,
    required String familyId,
    required String newName,
  }) async {
    if (newName.trim().isEmpty) return;
    await ref.read(familyRepositoryProvider).updateFamilyName(familyId, newName);
  }

  List<Map<String, dynamic>> buildSortedMembersList({
    required List<Map<String, dynamic>> rawMembers,
    required Family? family,
    required UserProfile? currentUserProfile,
    required int currentAvatarIndex,
    String? currentPhotoUrl,
  }) {
    final resolvedCurrentPhotoUrl = currentPhotoUrl ??
        (isAvatarLoadedFromProfile
            ? customAvatarUrl
            : currentUserProfile?.photoUrl);

    return sortFamilyMembers(
      rawMembers: rawMembers,
      family: family,
      currentUserProfile: currentUserProfile,
      currentAvatarIndex: currentAvatarIndex,
      currentPhotoUrl: resolvedCurrentPhotoUrl,
    );
  }
}
