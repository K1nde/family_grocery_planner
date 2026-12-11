import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../components/buttons/app_button.dart';
import '../../components/states/error_state.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

/// Стартовый экран загрузки сессии и профиля.
/// При ошибке загрузки профиля на холодном старте предлагает Retry и выход из аккаунта.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppThemeColors.of(context);
    final authUserAsync = ref.watch(authStateChangesProvider);
    final profileAsync = ref.watch(authStateProvider);

    final hasAuthStreamError = authUserAsync.hasError && !authUserAsync.hasValue;
    final hasProfileLoadError =
        authUserAsync.value != null &&
        profileAsync.hasError &&
        profileAsync.value == null;

    if (hasAuthStreamError || hasProfileLoadError) {
      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ErrorState(
                      title: context.l10n.somethingWentWrong,
                      message: context.l10n.splashProfileLoadError,
                      retryLabel: context.l10n.retryButton,
                      onRetry: () {
                        if (hasAuthStreamError) {
                          ref.invalidate(authStateChangesProvider);
                        }
                        ref.invalidate(authStateProvider);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppButton(
                      variant: AppButtonVariant.text,
                      size: AppButtonSize.medium,
                      label: context.l10n.signOutButton,
                      onPressed: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: CircularProgressIndicator(color: colors.primary),
      ),
    );
  }
}
