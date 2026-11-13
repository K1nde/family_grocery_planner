import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../components/app_top_bar.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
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
    _controller = SettingsController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(authStateProvider);
    final familyAsync = ref.watch(currentFamilyProvider);
    final familyMembersAsync = ref.watch(familyMembersStreamProvider);

    if (profileAsync.isLoading || familyAsync.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(
          title: context.l10n.tabProfile,
          showBackButton: false,
        ),
        body: const LoadingState(),
      );
    }

    final profile = profileAsync.value;
    final family = familyAsync.value;

    _controller.initProfileAvatar(profile?.avatarIndex);

    final currentUserId = profile?.uid ?? '';
    final email = profile?.email ?? '';
    final displayName = (profile?.displayName?.isNotEmpty == true)
        ? profile!.displayName!
        : (email.isNotEmpty ? email.split('@').first : 'User');
    final isCreator = family != null && family.ownerId == currentUserId;

    final rawMembers = familyMembersAsync.value ?? [];
    final membersList = _controller.buildSortedMembersList(
      rawMembers: rawMembers,
      family: family,
      currentUserProfile: profile,
      currentAvatarIndex: _controller.selectedPresetAvatar,
    );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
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
              AppTopBar.wrapSliver(
                context,
                SliverAppBar(
                  toolbarHeight: AppTopBar.toolbarHeightFor(context),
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
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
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
                      child: SettingsProfileCard(
                        controller: _controller,
                        displayName: displayName,
                        email: email,
                        isCreator: isCreator,
                        userId: currentUserId,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 2. Блок семьи
                    RepaintBoundary(
                      child: SettingsFamilyCard(
                        family: family,
                        membersList: membersList,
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

                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
  }
}