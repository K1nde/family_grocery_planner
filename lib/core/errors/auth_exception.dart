// lib/core/errors/auth_exception.dart
import 'package:firebase_auth/firebase_auth.dart';

/// Коды ошибок авторизации для типизированной обработки в UI.
enum AuthErrorCode {
  invalidEmail,
  emailAlreadyInUse,
  weakPassword,
  wrongPassword,
  userNotFound,
  networkError,
  invalidVerificationCode,
  expiredVerificationCode,
  tooManyAttempts,
  unknown,
}

/// Исключение, которое бросает AuthService.
/// Содержит код ошибки и человеко-читаемое сообщение для UI.
class AuthException implements Exception {
  final AuthErrorCode code;
  final String userMessage;
  final Object? originalError;

  const AuthException(this.code, this.userMessage, [this.originalError]);

  @override
  String toString() => 'AuthException($code): $userMessage';

  /// Преобразует FirebaseAuthException в AuthException
  /// с понятным сообщением для пользователя.
  factory AuthException.fromFirebase(FirebaseAuthException e) {
    switch (e.code) {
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
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-disabled':
        return const AuthException(
          AuthErrorCode.wrongPassword,
          'Incorrect email or password',
        );
      case 'user-not-found':
        return const AuthException(
          AuthErrorCode.userNotFound,
          'No account found with this email',
        );
      case 'network-request-failed':
      case 'ERROR_INTERNET_DISCONNECTED':
        return const AuthException(
          AuthErrorCode.networkError,
          'No internet connection. Try again.',
        );
      case 'too-many-requests':
        return const AuthException(
          AuthErrorCode.unknown,
          'Too many attempts. Please try again later.',
        );
      default:
        return AuthException(
          AuthErrorCode.unknown,
          e.message ?? 'Authentication failed. Please try again.',
          e,
        );
    }
  }
}