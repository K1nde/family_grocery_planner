import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../components/buttons/app_button.dart';
import '../../components/cards/app_card.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_spacing.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    if (!context.mounted) return;
    showAppSnackBar(context, 'Signing out...');
    await ref.read(authControllerProvider.notifier).signOut();
    // После signOut authStateProvider эмитит null,
    // и go_router автоматически перенаправит на /auth.
  }

  Future<void> _copyInviteCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) {
      showAppSnackBar(context, 'Invite code copied');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Читаем реальные данные пользователя
    final userAsync = ref.watch(authStateProvider);
    final profileAsync = ref.watch(userProfileStreamProvider);
    final familyAsync = ref.watch(currentFamilyStreamProvider);

    // Пока грузится профиль или семья — показываем loader
    if (profileAsync.isLoading || familyAsync.isLoading) {
      return const Scaffold(
        body: LoadingState(),
      );
    }

    // ✅ Используем .value вместо .valueOrNull
    final user = userAsync.value;
    final profile = profileAsync.value;
    final family = familyAsync.value;

    final email = user?.email ?? 'Unknown';
    final familyName = family?.name ?? 'No family';
    final inviteCode = family?.inviteCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            // --- Профиль ---
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    email,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // --- Семья и invite code ---
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Family',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    familyName,
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (inviteCode != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Invite code: $inviteCode',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy invite code',
                          icon: const Icon(Icons.copy_outlined),
                          onPressed: () =>
                              _copyInviteCode(context, inviteCode),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            // --- Sign out ---
            AppButton(
              variant: AppButtonVariant.destructive,
              label: 'Sign out',
              expand: true,
              onPressed: () => _signOut(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}