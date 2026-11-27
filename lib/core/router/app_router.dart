import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/providers/pending_invite_provider.dart';
import '../../features/auth/providers/welcome_seen_provider.dart';
import '../../models/family.dart';
import '../../features/family/presentation/screens/create_family_screen.dart';
import '../../features/family/presentation/screens/invite_screen.dart';
import '../../ui/screens/auth/auth_screen.dart';
import '../../ui/screens/family_setup/family_setup_screen.dart';
import '../../ui/screens/settings/settings_screen.dart';
import '../../ui/screens/shopping_list/shopping_list_screen.dart';
import '../../ui/screens/splash/splash_screen.dart';
import '../../ui/screens/welcome/welcome_screen.dart';
import '../utils/invite_link_parser.dart';

/// Простой ChangeNotifier, который уведомляет GoRouter
/// о необходимости перепроверить редиректы при изменении authState.
class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final navigatorKey = GlobalKey<NavigatorState>();
  // Notifier, который будет триггерить refresh роутера
  final refreshNotifier = _RouterRefreshNotifier();

  // При выходе из аккаунта сбрасываем возможные императивные экраны/диалоги поверх GoRouter.
  ref.listen<AsyncValue<User?>>(authStateChangesProvider, (previous, next) {
    if (previous?.value != null && next.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = navigatorKey.currentState;
        if (nav != null && nav.mounted) {
          nav.popUntil((route) => route.settings is Page);
        }
      });
    }
    refreshNotifier.notify();
  });

  // Подписываемся на изменения профиля и статуса авторизации и уведомляем роутер.
  ref.listen<AsyncValue<dynamic>>(authStateProvider, (previous, next) {
    refreshNotifier.notify();
  });
  ref.listen<AsyncValue<void>>(authControllerProvider, (previous, next) {
    refreshNotifier.notify();
  });
  ref.listen<bool?>(welcomeSeenProvider, (previous, next) {
    refreshNotifier.notify();
  });

  // Освобождаем ресурсы, когда Provider уничтожается
  ref.onDispose(() => refreshNotifier.dispose());

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authUserAsync = ref.read(authStateChangesProvider);
      final userProfileAsync = ref.read(authStateProvider);
      final authActionAsync = ref.read(authControllerProvider);
      final welcomeSeen = ref.read(welcomeSeenProvider);
      final currentPath = state.matchedLocation;

      final authUser = authUserAsync.value;
      final rawProfile = userProfileAsync.value;
      final matchingProfile = (authUser != null &&
              rawProfile != null &&
              rawProfile.uid == authUser.uid)
          ? rawProfile
          : null;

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

      // 0. Пока на экране /auth выполняется вход/регистрация (или создаётся users/{uid}),
      // остаёмся на /auth без мелькания /splash и старых экранов.
      if (authActionAsync.isLoading && currentPath == '/auth') {
        return null;
      }

      // 1. Ждём первичную проверку Firebase Auth или загрузку профиля вошедшего пользователя.
      final waitingInitialAuth =
          authUserAsync.isLoading && !authUserAsync.hasValue;
      final waitingProfileForSignedInUser = authUser != null &&
          userProfileAsync.isLoading &&
          matchingProfile == null;
      final waitingWelcomePref = authUser == null && welcomeSeen == null;

      if (waitingInitialAuth ||
          waitingProfileForSignedInUser ||
          waitingWelcomePref) {
        if (currentPath == '/auth' || currentPath == '/welcome') {
          return null;
        }
        return currentPath == '/splash' ? null : '/splash';
      }

      final loggedIn = matchingProfile != null;

      // 2. Не авторизован → welcome (если ещё не показан) или auth
      if (!loggedIn) {
        final hasSeenWelcome = welcomeSeen ?? false;
        if (!hasSeenWelcome) {
          return currentPath == '/welcome' ? null : '/welcome';
        }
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
          matchingProfile.familyId != null &&
          matchingProfile.familyId!.isNotEmpty;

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

      // Если у пользователя уже есть семья и не открыта свежая invite-ссылка,
      // очищаем устаревший отложенный код приглашения из SharedPreferences.
      if (incomingInviteCode == null &&
          ref.read(pendingInviteCodeProvider) != null) {
        Future.microtask(
          () => ref.read(pendingInviteCodeProvider.notifier).clear(),
        );
      }

      // 4. Авторизован и есть семья → shopping-list (но /invite оставляем доступным)
      if (currentPath == '/auth' ||
          currentPath == '/welcome' ||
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
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: '/auth',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AuthScreen(),
        ),
      ),
      GoRoute(
        path: '/family-setup',
        pageBuilder: (context, state) {
          final uid = ref.read(authStateChangesProvider).value?.uid ?? 'anon';
          return NoTransitionPage<void>(
            key: state.pageKey,
            child: FamilySetupScreen(
              key: ValueKey('family_setup_$uid'),
              initialInviteCode: InviteLinkParser.extractInviteCode(state.uri),
            ),
          );
        },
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
        pageBuilder: (context, state) {
          final uid = ref.read(authStateChangesProvider).value?.uid ?? 'anon';
          final familyId =
              ref.read(authStateProvider).value?.familyId ?? 'none';
          return NoTransitionPage<void>(
            key: state.pageKey,
            child: ShoppingListScreen(
              key: ValueKey('shopping_list_${uid}_$familyId'),
            ),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});