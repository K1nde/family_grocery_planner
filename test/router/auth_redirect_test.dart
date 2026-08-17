import 'package:flutter_test/flutter_test.dart';
// замените family_grocery_planner на значение name: из pubspec.yaml
import 'package:family_grocery_planner/core/router/app_router.dart';

void main() {
  group('authRedirect — безопасность Фазы 5', () {
    const protectedRoutes = ['/', '/list', '/family-setup', '/settings'];

    test('не авторизован: любой защищённый маршрут -> /auth', () {
      for (final route in protectedRoutes) {
        expect(
          authRedirect(signedIn: false, matchedLocation: route),
          '/auth',
          reason: 'маршрут $route должен редиректить на /auth',
        );
      }
    });

    test('не авторизован: неизвестный/пустой маршрут -> /auth', () {
      expect(authRedirect(signedIn: false, matchedLocation: ''), '/auth');
    });

    test('не авторизован: /auth не редиректит сам на себя', () {
      expect(authRedirect(signedIn: false, matchedLocation: '/auth'), isNull);
    });

    test('авторизован: /auth и /splash уводят на /', () {
      expect(authRedirect(signedIn: true, matchedLocation: '/auth'), '/');
      expect(authRedirect(signedIn: true, matchedLocation: '/splash'), '/');
    });

    test('авторизован: защищённые маршруты доступны без редиректа', () {
      for (final route in protectedRoutes) {
        expect(authRedirect(signedIn: true, matchedLocation: route), isNull);
      }
    });
  });
}