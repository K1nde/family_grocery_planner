import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/providers/pending_invite_provider.dart';
import '../../features/auth/providers/welcome_seen_provider.dart';
import '../../features/family/presentation/providers/family_providers.dart';
import '../../features/family/presentation/screens/invite_screen.dart';
import '../../models/family.dart';
import '../../models/shopping_list.dart';
import '../../models/user_profile.dart';
import '../../ui/components/states/error_state.dart';
import '../../ui/components/states/loading_state.dart';
import '../../ui/screens/auth/auth_screen.dart';
import '../../ui/screens/family_setup/family_setup_screen.dart';
import '../../ui/screens/settings/settings_screen.dart';
import '../../ui/screens/shopping_list/shopping_list_screen.dart';
import '../../ui/screens/shopping_list/single_shopping_list_screen.dart';
import '../../ui/screens/splash/splash_screen.dart';
import '../../ui/screens/welcome/welcome_screen.dart';
import '../../ui/theme/app_theme.dart';
import '../localization/app_localizations_ext.dart';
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

  void popImperativeRoutes() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = navigatorKey.currentState;
      if (nav != null && nav.mounted) {
        nav.popUntil((route) => route.settings is Page);
      }
    });
  }

  // При выходе из аккаунта сбрасываем возможные императивные экраны/диалоги поверх GoRouter.
  ref.listen<AsyncValue<User?>>(authStateChangesProvider, (previous, next) {
    if (previous?.value != null && next.value == null) {
      popImperativeRoutes();
    }
    refreshNotifier.notify();
  });

  // Подписываемся на изменения профиля и статуса авторизации и уведомляем роутер.
  // При выходе или исключении из семьи (familyId стал null/пустым) также закрываем модалки/экраны.
  ref.listen<AsyncValue<UserProfile?>>(authStateProvider, (previous, next) {
    final prevFamilyId = previous?.value?.familyId;
    final nextFamilyId = next.value?.familyId;
    final hadFamily = prevFamilyId != null && prevFamilyId.isNotEmpty;
    final hasFamilyNow = nextFamilyId != null && nextFamilyId.isNotEmpty;
    if (hadFamily && !hasFamilyNow && !next.hasError && !next.isLoading) {
      popImperativeRoutes();
    }
    refreshNotifier.notify();
  });
  ref.listen<AsyncValue<void>>(authControllerProvider, (previous, next) {
    refreshNotifier.notify();
  });
  ref.listen<bool?>(welcomeSeenProvider, (previous, next) {
    refreshNotifier.notify();
  });

  final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => const _RouterErrorScreen(),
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

      // Временный сбой снимка Firestore не должен разлогинивать авторизованного пользователя.
      final transientProfileError = authUser != null &&
          userProfileAsync.hasError &&
          matchingProfile == null;
      if (transientProfileError) {
        return null;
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
          (currentPath == '/family-setup' && incomingInviteCode == null)) {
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
        path: '/invite/:code',
        builder: (context, state) => FamilySetupScreen(
          initialInviteCode: InviteLinkParser.extractInviteCode(state.uri),
        ),
      ),
      GoRoute(
        path: '/invite',
        pageBuilder: (context, state) {
          final family = state.extra;
          return MaterialPage<void>(
            key: state.pageKey,
            fullscreenDialog: true,
            child: _InviteRouteScreen(
              initialFamily: family is Family ? family : null,
            ),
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
        routes: [
          GoRoute(
            path: ':listId',
            pageBuilder: (context, state) {
              final listId = state.pathParameters['listId'] ?? '';
              final extraList = state.extra is ShoppingList
                  ? state.extra! as ShoppingList
                  : null;
              return MaterialPage<void>(
                key: state.pageKey,
                child: ShoppingListDetailRouteScreen(
                  listId: listId,
                  initialList: extraList,
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );

  // Освобождаем ресурсы, когда Provider уничтожается
  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});

class _InviteRouteScreen extends ConsumerWidget {
  const _InviteRouteScreen({this.initialFamily});

  final Family? initialFamily;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(currentUserIdProvider);
    final familyAsync = ref.watch(currentFamilyProvider);
    final liveFamily = familyAsync.value;
    final directFamily = initialFamily;

    if (liveFamily != null) {
      return InviteScreen(
        family: liveFamily,
        canRotateCode:
            currentUserId != null && liveFamily.ownerId == currentUserId,
        onRotateCode: () =>
            ref.read(familyRepositoryProvider).rotateInviteCode(liveFamily.id),
      );
    }

    if (directFamily != null) {
      return InviteScreen(
        family: directFamily,
        canRotateCode:
            currentUserId != null && directFamily.ownerId == currentUserId,
        onRotateCode: () => ref
            .read(familyRepositoryProvider)
            .rotateInviteCode(directFamily.id),
      );
    }

    final colors = AppThemeColors.of(context);
    return familyAsync.when(
      loading: () => Scaffold(
        backgroundColor: colors.background,
        body: const LoadingState(),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: colors.background,
        body: ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.splashProfileLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () => ref.invalidate(currentFamilyProvider),
        ),
      ),
      data: (family) {
        return Scaffold(
          backgroundColor: colors.background,
          body: ErrorState(
            title: context.l10n.routeNotFoundTitle,
            message: context.l10n.routeNotFoundMessage,
            retryLabel: context.l10n.goHomeButton,
            onRetry: () => context.go('/family-setup'),
          ),
        );
      },
    );
  }
}

class _RouterErrorScreen extends StatelessWidget {
  const _RouterErrorScreen();

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: ErrorState(
        title: context.l10n.routeNotFoundTitle,
        message: context.l10n.routeNotFoundMessage,
        retryLabel: context.l10n.goHomeButton,
        onRetry: () => context.go('/shopping-list'),
      ),
    );
  }
}