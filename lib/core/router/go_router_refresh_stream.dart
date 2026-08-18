import 'dart:async';
import 'package:flutter/foundation.dart';

/// Утилита, которая превращает любой [Stream] в [Listenable].
/// Это необходимо для параметра [GoRouter.refreshListenable],
/// чтобы роутер автоматически перестраивал редиректы при изменении
/// состояния авторизации или профиля.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    // Сразу уведомляем слушателей, чтобы роутер проверил редиректы при старте
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}