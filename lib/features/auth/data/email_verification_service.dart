import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/auth_exception.dart';
import '../../../core/logging/app_logger.dart';

/// Вызов серверной функции: (имя, данные) -> ответ.
/// Выделен для подмены в тестах.
typedef CloudCaller = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

/// Клиент серверной верификации email.
///
/// Код генерируется, хранится (в виде хэша) и отправляется письмом только на
/// сервере (Cloud Functions). Приложение не содержит ключей почтовых сервисов
/// и не может прочитать код — оно лишь просит отправить его и проверить.
class EmailVerificationService {
  EmailVerificationService({CloudCaller? caller})
      : _call = caller ?? _defaultCaller;

  static const int codeLength = 6;

  final CloudCaller _call;

  static Future<Map<String, dynamic>> _defaultCaller(
    String name,
    Map<String, dynamic> data,
  ) async {
    final result = await FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(name)
        .call<Object?>(data);
    final raw = result.data;
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  /// Просит сервер сгенерировать и отправить 6-значный код на [email].
  /// [languageCode] ('ru' / 'en') определяет язык письма.
  Future<void> sendVerificationCode({
    required String email,
    String languageCode = 'en',
  }) async {
    await _invoke('requestEmailCode', {
      'email': email.trim().toLowerCase(),
      'locale': languageCode,
    });
  }

  /// Проверяет введённый код на сервере и при передаче [password] создаёт
  /// верифицированного пользователя на сервере. Бросает [AuthException] при ошибке.
  Future<({bool verified, bool userCreated})> verifyCodeDetailed({
    required String email,
    required String inputCode,
    String? password,
    String? displayName,
  }) async {
    final payload = <String, dynamic>{
      'email': email.trim().toLowerCase(),
      'code': inputCode.trim(),
      if (password != null) 'password': password,
      if (displayName != null && displayName.trim().isNotEmpty)
        'displayName': displayName.trim(),
    };
    final data = await _invoke('verifyEmailCode', payload);
    return (
      verified: data['verified'] == true,
      userCreated: data['userCreated'] == true,
    );
  }

  /// Проверяет введённый код на сервере. Бросает [AuthException] при ошибке.
  Future<bool> verifyCode({
    required String email,
    required String inputCode,
    String? password,
    String? displayName,
  }) async {
    final result = await verifyCodeDetailed(
      email: email,
      inputCode: inputCode,
      password: password,
      displayName: displayName,
    );
    return result.verified;
  }

  Future<Map<String, dynamic>> _invoke(
    String name,
    Map<String, dynamic> payload,
  ) async {
    try {
      return await _call(name, payload);
    } on FirebaseFunctionsException catch (e) {
      throw mapFunctionsError(e.code, e.details);
    } on AuthException {
      rethrow;
    } catch (e) {
      AppLogger.warning(
        'Email verification call "$name" failed',
        tag: 'EmailVerification',
        error: e,
      );
      throw AuthException(
        AuthErrorCode.networkError,
        'No internet connection. Try again.',
        e,
      );
    }
  }

  /// Преобразует ошибку функции в типизированный [AuthException].
  /// Различает по `details.reason`, которое задаёт сервер.
  @visibleForTesting
  static AuthException mapFunctionsError(String code, Object? details) {
    final reason = details is Map ? details['reason'] as String? : null;
    switch (reason) {
      case 'invalid-email':
        return const AuthException(
          AuthErrorCode.invalidEmail,
          'Enter a valid email address',
        );
      case 'email-already-in-use':
        return const AuthException(
          AuthErrorCode.emailAlreadyInUse,
          'This email is already registered',
        );
      case 'weak-password':
        return const AuthException(
          AuthErrorCode.weakPassword,
          'Password must be at least 6 characters',
        );
      case 'invalid-code':
        return const AuthException(
          AuthErrorCode.invalidVerificationCode,
          'Invalid verification code. Please check and try again.',
        );
      case 'code-expired':
        return const AuthException(
          AuthErrorCode.expiredVerificationCode,
          'Code has expired. Please request a new one.',
        );
      case 'too-many-attempts':
      case 'too-many-requests':
      case 'resend-too-soon':
        return const AuthException(
          AuthErrorCode.tooManyAttempts,
          'Too many attempts. Please try again later.',
        );
      case 'send-failed':
        return const AuthException(
          AuthErrorCode.networkError,
          'Could not send the code. Try again.',
        );
    }
    if (code == 'unavailable' || code == 'deadline-exceeded') {
      return const AuthException(
        AuthErrorCode.networkError,
        'No internet connection. Try again.',
      );
    }
    return const AuthException(
      AuthErrorCode.unknown,
      'Verification failed. Please try again.',
    );
  }
}
