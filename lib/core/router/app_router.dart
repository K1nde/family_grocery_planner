import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../ui/screens/auth/auth_screen.dart';
import '../../ui/screens/splash/splash_screen.dart'; 
import 'go_router_refresh_stream.dart';
import '../../features/auth/controllers/auth_controller.dart';

final routerProvider = Provider<GoRouter>((ref) {
final authService = ref.watch(authServiceProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(authService.authStateChanges),
    redirect: (context, state) {
      final signedIn = authService.isSignedIn;
      final onAuth = state.matchedLocation == '/auth';
      final onSplash = state.matchedLocation == '/splash';

      // Не авторизован и не на экране входа -> на /auth
      if (!signedIn && !onAuth) return '/auth';

      // Авторизован и на /auth или /splash -> на главный маршрут
      if (signedIn && (onAuth || onSplash)) return '/';

      return null;
    },
    
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/auth', builder: (_, _) => const AuthScreen()),
GoRoute(
  path: '/',
  builder: (context, _) => Consumer(
    builder: (context, ref, _) {
      final user = ref.watch(currentUserProvider);
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Auth OK ✅',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(user?.email ?? 'no email'),
              Text(user?.displayName ?? 'no display name'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                child: const Text('Sign Out'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Здесь будет Shopping List (Фаза 6)',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    },
  ),
),
    ],
  );
});

/// Чистая функция редиректа. Вынесена отдельно, чтобы покрыть её
/// unit-тестами (критичное правило безопасности Фазы 5):
/// при signedIn == false ЛЮБОЙ маршрут ведёт на /auth.
String? authRedirect({
  required bool signedIn,
  required String matchedLocation,
}) {
  final onAuth = matchedLocation == '/auth';
  final onSplash = matchedLocation == '/splash';

  if (!signedIn && !onAuth) return '/auth';
  if (signedIn && (onAuth || onSplash)) return '/';
  return null;
}