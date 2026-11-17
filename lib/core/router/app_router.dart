import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/providers/pending_invite_provider.dart';
import '../../models/family.dart';
import '../../features/family/presentation/screens/create_family_screen.dart';
import '../../features/family/presentation/screens/invite_screen.dart';
import '../../ui/screens/auth/auth_screen.dart';
import '../../ui/screens/auth/verify_email_code_screen.dart';
import '../../ui/screens/family_setup/family_setup_screen.dart';
import '../../ui/screens/settings/settings_screen.dart';
import '../../ui/screens/shopping_list/shopping_list_screen.dart';
import '../../ui/screens/splash/splash_screen.dart';
import '../utils/invite_link_parser.dart';

/// Простой ChangeNotifier, который уведомляет GoRouter
/// о необходимости перепроверить редиректы при изменении authState.
class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  // Notifier, который будет триггерить refresh роутера
  final refreshNotifier = _RouterRefreshNotifier();

  // Подписываемся на изменения провайдера и уведомляем роутер
  ref.listen<AsyncValue<dynamic>>(authStateProvider, (previous, next) {
    refreshNotifier.notify();
  });

  // Освобождаем ресурсы, когда Provider уничтожается
  ref.onDispose(() => refreshNotifier.dispose());

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final userProfileAsync = ref.read(authStateProvider);
      final isProfileLoading = userProfileAsync.isLoading;
      final currentPath = state.matchedLocation;

      // 1. Грузится профиль → splash
      if (isProfileLoading) {
        return currentPath == '/splash' ? null : '/splash';
      }

      final userProfile = userProfileAsync.value;
      final loggedIn = userProfile != null;
      final incomingInviteCode = InviteLinkParser.extractInviteCode(state.uri);

      if (incomingInviteCode != null) {
        final existingPending = ref.read(pendingInviteCodeProvider);
        if (existingPending != incomingInviteCode) {
          Future.microtask(
            () => ref
                .read(pendingInviteCodeProvider.notifier)
                .save(incomingInviteCode),
          );
        }
      }

      // 2. Не авторизован → auth или verify-email
      if (!loggedIn) {
        if (currentPath == '/verify-email') return null;
        return currentPath == '/auth' ? null : '/auth';
      }

      // 2.5. Переход по deep link приглашению (sambag://join?code=XXXXXX)
      if (incomingInviteCode != null) {
        final target = '/family-setup?code=$incomingInviteCode';
        final alreadyThere = currentPath == '/family-setup' &&
            state.uri.queryParameters['code']?.toUpperCase() ==
                incomingInviteCode;
        if (!alreadyThere) {
          return target;
        }
        return null;
      }

      // 3. Авторизован, но семьи нет → family-setup
      final hasFamily =
          userProfile.familyId != null && userProfile.familyId!.isNotEmpty;

      if (!hasFamily) {
        if (currentPath.startsWith('/family-setup') ||
            currentPath.startsWith('/create-family') ||
            currentPath.startsWith('/join-family') ||
            currentPath.startsWith('/join') ||
            currentPath.startsWith('/invite')) {
          return null; // уже на нужном экране
        }
        return '/family-setup';
      }

      // 4. Авторизован и есть семья → shopping-list (но /invite оставляем доступным)
      if (currentPath == '/auth' ||
          currentPath == '/verify-email' ||
          currentPath == '/splash' ||
          (currentPath == '/family-setup' && incomingInviteCode == null) ||
          currentPath.startsWith('/create-family') ||
          currentPath.startsWith('/join-family')) {
        return '/shopping-list';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (context, state) {
          final email = state.extra as String?;
          return VerifyEmailCodeScreen(initialEmail: email);
        },
      ),
      GoRoute(
        path: '/family-setup',
        builder: (context, state) => FamilySetupScreen(
          initialInviteCode: InviteLinkParser.extractInviteCode(state.uri),
        ),
      ),
      GoRoute(
        path: '/join',
        builder: (context, state) => FamilySetupScreen(
          initialInviteCode: InviteLinkParser.extractInviteCode(state.uri),
        ),
      ),
      GoRoute(
        path: '/join/:code',
        builder: (context, state) => FamilySetupScreen(
          initialInviteCode: InviteLinkParser.extractInviteCode(state.uri),
        ),
      ),
      GoRoute(
        path: '/create-family',
        builder: (context, state) => const CreateFamilyScreen(),
      ),
      GoRoute(
        path: '/invite',
        pageBuilder: (context, state) {
          final family = state.extra;
          return MaterialPage<void>(
            key: state.pageKey,
            fullscreenDialog: true,
            child: family is Family
                ? InviteScreen(family: family)
                : const ShoppingListScreen(),
          );
        },
      ),
      GoRoute(
        path: '/shopping-list',
        builder: (context, state) => const ShoppingListScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});