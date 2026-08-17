// lib/features/auth/controllers/auth_controller.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/auth_exception.dart';
import '../providers/auth_providers.dart';

/// Единый контроллер для Sign In / Sign Up.
/// UI читает state как AsyncValue: loading / error / data.
class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).signUp(
            email: email,
            password: password,
            displayName: displayName,
          );
    });
    return !state.hasError;
  }

  Future<bool> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider)
          .signIn(email: email, password: password);
    });
    return !state.hasError;
  }

  Future<void> signOut() => ref.read(authServiceProvider).signOut();

  /// Текст inline-ошибки для UI (если она есть).
  String? get errorMessage {
    final error = state.error;
    if (error is AuthException) return error.userMessage;
    return null;
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);