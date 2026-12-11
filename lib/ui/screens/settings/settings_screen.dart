import 'dart:io';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../models/family.dart';
import '../../../models/user_profile.dart';
import '../../components/app_top_bar.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import 'controllers/settings_controller.dart';
import 'widgets/settings_family_card.dart';
import 'widgets/settings_profile_card.dart';
import 'widgets/settings_section_cards.dart';

/// Экран профиля и настроек пользователя / семьи.
/// Поддерживает как отображение отдельной вкладкой, так и автономным экраном.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.isTab = true});

  final bool isTab;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final SettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SettingsController(
      pushNotificationService: ref.read(pushNotificationServiceProvider),
    );
    final initialProfile = ref.read(authStateProvider).value;
    if (initialProfile != null) {
      _controller.initProfileAvatar(
        initialProfile.avatarIndex,
        photoUrl: initialProfile.photoUrl,
      );
      _controller.syncNotificationPrefsFromProfile(initialProfile);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final localeCode = Localizations.localeOf(context).languageCode;
    _controller.syncNotificationPrefsFromProfile(
      ref.read(authStateProvider).value,
      localeCode: localeCode,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDeleteAccount() => _controller.deleteAccount(context, ref);

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;

    ref.listen<AsyncValue<UserProfile?>>(authStateProvider, (_, next) {
      final profile = next.value;
      _controller.initProfileAvatar(
        profile?.avatarIndex,
        photoUrl: profile?.photoUrl,
      );
      _controller.syncNotificationPrefsFromProfile(
        profile,
        localeCode: localeCode,
      );
    });

    final profileSlice = ref.watch(
      authStateProvider.select(
        (async) => (
          isLoading: async.isLoading,
          hasErrorWithoutValue: async.hasError && !async.hasValue,
          profile: async.value,
        ),
      ),
    );
    final familySlice = ref.watch(
      currentFamilyProvider.select(
        (async) => (
          isLoading: async.isLoading,
          hasErrorWithoutValue: async.hasError && !async.hasValue,
          family: async.value,
        ),
      ),
    );

    if (profileSlice.isLoading || familySlice.isLoading) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppTopBar(
          title: context.l10n.tabProfile,
          showBackButton: false,
        ),
        body: const LoadingState(),
      );
    }

    if (profileSlice.hasErrorWithoutValue || familySlice.hasErrorWithoutValue) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppTopBar(
          title: context.l10n.tabProfile,
          showBackButton: !widget.isTab,
        ),
        body: ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.settingsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () {
            ref.invalidate(authStateProvider);
            ref.invalidate(currentFamilyProvider);
          },
        ),
      );
    }

    final profile = profileSlice.profile;
    final family = familySlice.family;
    final currentUserId = profile?.uid ?? '';
    final email = profile?.email ?? '';
    final displayName = (profile?.displayName?.isNotEmpty == true)
        ? profile!.displayName!
        : (email.isNotEmpty
            ? email.split('@').first
            : context.l10n.defaultUserFallback);
    final isCreator = family != null && family.ownerId == currentUserId;

    return Scaffold(
      backgroundColor: colors.background,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: CustomScrollView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
            physics: const SnappyBouncingScrollPhysics(),
            slivers: [
              NotionSliverHeader(
                title: context.l10n.tabProfile,
                showBackButton: !widget.isTab,
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                  vertical: AppSpacing.md,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // 1. Верхний блок профиля пользователя
                    RepaintBoundary(
                      child: _SettingsProfileSection(
                        controller: _controller,
                        displayName: displayName,
                        email: email,
                        isCreator: isCreator,
                        userId: currentUserId,
                        onDeleteAccount: _handleDeleteAccount,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 2. Блок семьи с изолированной подпиской на участников
                    RepaintBoundary(
                      child: _SettingsFamilySection(
                        family: family,
                        profile: profile,
                        currentUserId: currentUserId,
                        isCreator: isCreator,
                        controller: _controller,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 3. Блок справочников и данных (Кастомные магазины и теги)
                    const RepaintBoundary(
                      child: SettingsCatalogsCard(),
                    ),

                    const SizedBox(height: 18),

                    // 4. Блок основных настроек приложения
                    RepaintBoundary(
                      child: SettingsPreferencesCard(
                        controller: _controller,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 5. Блок поддержки, версии и выхода из аккаунта
                    RepaintBoundary(
                      child: SettingsSupportCard(
                        controller: _controller,
                      ),
                    ),

                    const SizedBox(height: 96),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsProfileSection extends StatefulWidget {
  const _SettingsProfileSection({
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
  State<_SettingsProfileSection> createState() =>
      _SettingsProfileSectionState();
}

class _SettingsProfileSectionState extends State<_SettingsProfileSection> {
  late (int, String?, File?, bool) _avatarState;

  (int, String?, File?, bool) _readAvatarState() => (
        widget.controller.selectedPresetAvatar,
        widget.controller.customAvatarUrl,
        widget.controller.customAvatarFile,
        widget.controller.isUploadingAvatar,
      );

  @override
  void initState() {
    super.initState();
    _avatarState = _readAvatarState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _SettingsProfileSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _avatarState = _readAvatarState();
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    final next = _readAvatarState();
    if (next != _avatarState && mounted) {
      setState(() => _avatarState = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsProfileCard(
      controller: widget.controller,
      displayName: widget.displayName,
      email: widget.email,
      isCreator: widget.isCreator,
      userId: widget.userId,
      onDeleteAccount: widget.onDeleteAccount,
    );
  }
}

class _SettingsFamilySection extends ConsumerStatefulWidget {
  const _SettingsFamilySection({
    required this.family,
    required this.profile,
    required this.currentUserId,
    required this.isCreator,
    required this.controller,
  });

  final Family? family;
  final UserProfile? profile;
  final String currentUserId;
  final bool isCreator;
  final SettingsController controller;

  @override
  ConsumerState<_SettingsFamilySection> createState() =>
      _SettingsFamilySectionState();
}

class _SettingsFamilySectionState extends ConsumerState<_SettingsFamilySection> {
  late (int, String?, File?) _avatarState;
  List<Map<String, dynamic>> _cachedRawMembers = const [];
  Family? _cachedFamily;
  UserProfile? _cachedProfile;
  int? _cachedAvatarIndex;
  String? _cachedCustomAvatarUrl;
  List<Map<String, dynamic>> _sortedMembers = const [];

  (int, String?, File?) _readAvatarState() => (
        widget.controller.selectedPresetAvatar,
        widget.controller.customAvatarUrl,
        widget.controller.customAvatarFile,
      );

  @override
  void initState() {
    super.initState();
    _avatarState = _readAvatarState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _SettingsFamilySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _avatarState = _readAvatarState();
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    final next = _readAvatarState();
    if (next != _avatarState && mounted) {
      setState(() => _avatarState = next);
    }
  }

  List<Map<String, dynamic>> _getSortedMembers(
    List<Map<String, dynamic>> rawMembers,
  ) {
    final currentAvatarIndex = widget.controller.selectedPresetAvatar;
    final currentAvatarUrl = widget.controller.customAvatarUrl;
    if (listEquals(_cachedRawMembers, rawMembers) &&
        _cachedFamily == widget.family &&
        _cachedProfile == widget.profile &&
        _cachedAvatarIndex == currentAvatarIndex &&
        _cachedCustomAvatarUrl == currentAvatarUrl) {
      return _sortedMembers;
    }
    _cachedRawMembers = rawMembers;
    _cachedFamily = widget.family;
    _cachedProfile = widget.profile;
    _cachedAvatarIndex = currentAvatarIndex;
    _cachedCustomAvatarUrl = currentAvatarUrl;
    _sortedMembers = widget.controller.buildSortedMembersList(
      rawMembers: rawMembers,
      family: widget.family,
      currentUserProfile: widget.profile,
      currentAvatarIndex: currentAvatarIndex,
    );
    return _sortedMembers;
  }

  @override
  Widget build(BuildContext context) {
    final rawMembers = ref.watch(
      familyMembersStreamProvider.select(
        (async) => async.value ?? const <Map<String, dynamic>>[],
      ),
    );
    final membersList = _getSortedMembers(rawMembers);
    return SettingsFamilyCard(
      family: widget.family,
      membersList: membersList,
      currentUserId: widget.currentUserId,
      isCreator: widget.isCreator,
      controller: widget.controller,
    );
  }
}