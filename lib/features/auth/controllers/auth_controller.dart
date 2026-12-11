// lib/features/auth/controllers/auth_controller.dart
import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/currency/currency_provider.dart';
import '../../../core/errors/auth_exception.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../items/providers/items_providers.dart';
import '../../stores/providers/stores_provider.dart';
import '../../tags/providers/tags_provider.dart';
import '../providers/auth_providers.dart';
import '../providers/pending_invite_provider.dart';

class PendingRegistration {
  final String email;
  final String password;
  final String? displayName;

  const PendingRegistration({
    required this.email,
    required this.password,
    this.displayName,
  });
}

/// Единый контроллер для Sign In / Sign Up и верификации email.
/// UI читает state как AsyncValue: loading / error / data.
class AuthController extends Notifier<AsyncValue<void>> {
  static const List<String> _notificationPrefKeys = <String>[
    'pref_notify_item_added',
    'pref_notify_item_deleted',
    'pref_notify_item_edited',
    'pref_notify_item_status_changed',
    'pref_notify_user_joined_family',
  ];

  PendingRegistration? _pendingRegistration;

  PendingRegistration? get pendingRegistration => _pendingRegistration;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Шаг 1 регистрации: проверка email и отправка 6-значного кода подтверждения.
  Future<bool> startRegistration({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final cleanEmail = email.trim().toLowerCase();

      // Занятость email проверяет сервер (Firebase Auth) при отправке кода:
      // если адрес уже зарегистрирован, придёт ошибка emailAlreadyInUse.
      final verificationService = ref.read(emailVerificationServiceProvider);
      await verificationService.sendVerificationCode(
        email: cleanEmail,
        languageCode: _languageCode,
      );
      _pendingRegistration = PendingRegistration(
        email: cleanEmail,
        password: password,
        displayName: displayName,
      );
    });
    return !state.hasError;
  }

  /// Язык письма с кодом: выбранный в приложении или системный.
  String get _languageCode =>
      ref.read(localeProvider)?.languageCode ??
      PlatformDispatcher.instance.locale.languageCode;

  /// Шаг 2 регистрации: проверка кода и создание аккаунта в Firebase.
  Future<bool> verifyEmailAndRegister(String code) async {
    final pending = _pendingRegistration;
    if (pending == null) {
      state = AsyncError(
        const AuthException(
          AuthErrorCode.unknown,
          'Registration session expired. Please start over.',
        ),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final verificationService = ref.read(emailVerificationServiceProvider);
      final result = await verificationService.verifyCodeDetailed(
        email: pending.email,
        inputCode: code,
        password: pending.password,
        displayName: pending.displayName,
      );
      if (!result.verified) {
        throw const AuthException(
          AuthErrorCode.invalidVerificationCode,
          'Invalid verification code. Please check and try again.',
        );
      }

      final authService = ref.read(authServiceProvider);
      if (result.userCreated) {
        // Сбрасываем pending-регистрацию сразу после создания пользователя на сервере,
        // чтобы при транзиентной ошибке signIn не пытаться повторно отправить сожжённый OTP.
        _pendingRegistration = null;
        await authService.signIn(
          email: pending.email,
          password: pending.password,
          fallbackDisplayName: pending.displayName,
        );
      } else {
        await authService.signUp(
          email: pending.email,
          password: pending.password,
          displayName: pending.displayName,
        );
        _pendingRegistration = null;
      }
    });

    return !state.hasError;
  }

  /// Повторная отправка кода подтверждения.
  Future<bool> resendVerificationCode() async {
    final pending = _pendingRegistration;
    if (pending == null) return false;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final verificationService = ref.read(emailVerificationServiceProvider);
      await verificationService.sendVerificationCode(
        email: pending.email,
        languageCode: _languageCode,
      );
    });

    return !state.hasError;
  }

  /// Отмена текущей регистрации и возврат к вводу данных.
  void cancelPendingRegistration() {
    _pendingRegistration = null;
    state = const AsyncData(null);
  }

  Future<bool> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).signIn(
            email: email,
            password: password,
          );
    });
    return !state.hasError;
  }

  Future<bool> sendPasswordResetEmail({required String email}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).sendPasswordResetEmail(email: email);
    });
    return !state.hasError;
  }

  /// Вход через Google. Возвращает `true`, если вход завершён успешно.
  Future<bool> signInWithGoogle() =>
      _runSocialSignIn(() => ref.read(authServiceProvider).signInWithGoogle());

  /// Вход через Apple. Возвращает `true`, если вход завершён успешно.
  Future<bool> signInWithApple() =>
      _runSocialSignIn(() => ref.read(authServiceProvider).signInWithApple());

  Future<bool> _runSocialSignIn(Future<bool> Function() action) async {
    var signedIn = false;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      signedIn = await action();
    });
    return !state.hasError && signedIn;
  }

  Future<void> _safeSignOutStep(
    String label,
    FutureOr<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e, stackTrace) {
      AppLogger.warning(
        'SignOut cleanup step failed ($label)',
        tag: 'AuthController',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _clearLocalUserState() async {
    await _safeSignOutStep(
      'activeShoppingListProvider.clear',
      () => ref.read(activeShoppingListProvider.notifier).clear(),
    );
    await _safeSignOutStep(
      'pendingInviteCodeProvider.clear',
      () => ref.read(pendingInviteCodeProvider.notifier).clear(),
    );
    await _safeSignOutStep(
      'storesService.clearLocalCache',
      () => ref.read(storesServiceProvider).clearLocalCache(),
    );
    await _safeSignOutStep(
      'tagsService.clearLocalCache',
      () => ref.read(tagsServiceProvider).clearLocalCache(),
    );
    await _safeSignOutStep(
      'barcodeCatalogService.clearAllCaches',
      () => ref.read(barcodeCatalogServiceProvider).clearAllCaches(),
    );
    await _safeSignOutStep(
      'pendingItemImageQueue.clearAll',
      () => ref.read(pendingItemImageQueueProvider).clearAll(),
    );
    await _safeSignOutStep(
      '_clearUserScopedPreferences',
      _clearUserScopedPreferences,
    );
    await _safeSignOutStep('invalidate user providers', () {
      ref.invalidate(currencyProvider);
      ref.invalidate(storeRenamesProvider);
      ref.invalidate(customStoresProvider);
      ref.invalidate(customTagsProvider);
    });
  }

  Future<void> signOut() async {
    _pendingRegistration = null;
    try {
      await _clearLocalUserState();
      await _safeSignOutStep('unregisterCurrentToken', () async {
        String? currentUid;
        try {
          currentUid = ref.read(currentUserIdProvider);
        } catch (_) {
          currentUid = null;
        }
        await ref
            .read(pushNotificationServiceProvider)
            .unregisterCurrentToken(userId: currentUid);
      });
    } finally {
      await ref.read(authServiceProvider).signOut();
    }
  }

  /// Удаляет аккаунт пользователя на сервере и очищает локальное состояние сессии.
  Future<void> deleteAccount() async {
    _pendingRegistration = null;
    await ref.read(authServiceProvider).deleteAccountOnServer();
    try {
      await _clearLocalUserState();
    } finally {
      await _safeSignOutStep(
        'authService.signOut',
        () => ref.read(authServiceProvider).signOut(),
      );
    }
  }

  Future<void> _clearUserScopedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(currencyPrefKey);
      for (final key in _notificationPrefKeys) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  /// Код ошибки для локализации в UI.
  AuthErrorCode? get errorCode {
    final error = state.error;
    if (error is AuthException) return error.code;
    return null;
  }

  /// Текст inline-ошибки для UI с поддержкой локализации.
  String? getLocalizedErrorMessage(dynamic l10n) {
    final code = errorCode;
    if (code != null) return code.localizedMessage(l10n);
    final error = state.error;
    if (error is AuthException) return error.userMessage;
    if (error != null) return l10n.somethingWentWrong as String;
    return null;
  }

  /// Текст inline-ошибки для UI (fallback).
  String? get errorMessage {
    final error = state.error;
    if (error is AuthException) return error.userMessage;
    if (error != null) return error.toString();
    return null;
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);