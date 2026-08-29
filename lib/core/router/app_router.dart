import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../models/family.dart';
import '../../features/family/presentation/screens/create_family_screen.dart';
import '../../features/family/presentation/screens/invite_screen.dart';
import '../../ui/screens/auth/auth_screen.dart';
import '../../ui/screens/auth/verify_email_code_screen.dart';
import '../../ui/screens/family_setup/family_setup_screen.dart';
import '../../ui/screens/settings/settings_screen.dart';
import '../../ui/screens/shopping_list/shopping_list_screen.dart';
import '../../ui/screens/splash/splash_screen.dart';

/// Простой ChangeNotifier, который уведомляет GoRouter
/// о необходимости перепроверить редиректы при изменении authState.
class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  // ✅ Используем только authStateProvider, который возвращает UserProfile?
  final userProfileAsync = ref.watch(authStateProvider);

  // Notifier, который будет триггерить refresh роутера
  final refreshNotifier = _RouterRefreshNotifier();

  // Подписываемся на изменения провайдера и уведомляем роутер
  ref.listen<AsyncValue<dynamic>>(authStateProvider, (previous, next) {
    refreshNotifier.notify();
  });

  // Освобождаем ресурсы, когда Provider уничтожается
  ref.onDispose(() => refreshNotifier.dispose());

  final isProfileLoading = userProfileAsync.isLoading;

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final currentPath = state.matchedLocation;

      // 1. Грузится профиль → splash
      if (isProfileLoading) {
        return currentPath == '/splash' ? null : '/splash';
      }

      // ✅ Используем .value вместо .valueOrNull для совместимости
      final userProfile = userProfileAsync.value;
      final loggedIn = userProfile != null;

      // 2. Не авторизован → auth или verify-email
      if (!loggedIn) {
        if (currentPath == '/verify-email') return null;
        return currentPath == '/auth' ? null : '/auth';
      }

      // 3. Авторизован, но семьи нет → family-setup
      final hasFamily =
          userProfile.familyId != null && userProfile.familyId!.isNotEmpty;

      if (!hasFamily) {
        if (currentPath.startsWith('/family-setup') ||
            currentPath.startsWith('/create-family') ||
            currentPath.startsWith('/join-family') ||
            currentPath.startsWith('/invite')) {
          return null; // уже на нужном экране
        }
        return '/family-setup';
      }

      // 4. Авторизован и есть семья → shopping-list
      if (currentPath == '/auth' ||
          currentPath == '/verify-email' ||
          currentPath == '/splash' ||
          currentPath == '/family-setup' ||
          currentPath.startsWith('/create-family') ||
          currentPath.startsWith('/join-family') ||
          currentPath.startsWith('/invite')) {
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
        builder: (context, state) => const FamilySetupScreen(),
      ),
      GoRoute(
        path: '/create-family',
        builder: (context, state) => const CreateFamilyScreen(),
      ),
      GoRoute(
        path: '/invite',
        builder: (context, state) {
          final family = state.extra as Family;
          return InviteScreen(family: family);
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