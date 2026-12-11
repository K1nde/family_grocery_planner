import 'package:firebase_auth/firebase_auth.dart';
import '../../l10n/app_localizations.dart';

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
      case 'account-exists-with-different-credential':
      case 'credential-already-in-use':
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
      case 'INVALID_LOGIN_CREDENTIALS':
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
          AuthErrorCode.tooManyAttempts,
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

extension AuthErrorCodeExt on AuthErrorCode {
  String localizedMessage(AppLocalizations l10n) {
    switch (this) {
      case AuthErrorCode.invalidEmail:
        return l10n.invalidEmailError;
      case AuthErrorCode.emailAlreadyInUse:
        return l10n.emailAlreadyInUseError;
      case AuthErrorCode.weakPassword:
        return l10n.weakPasswordError;
      case AuthErrorCode.wrongPassword:
        return l10n.wrongPasswordError;
      case AuthErrorCode.userNotFound:
        return l10n.userNotFoundError;
      case AuthErrorCode.networkError:
        return l10n.noInternetError;
      case AuthErrorCode.invalidVerificationCode:
        return l10n.invalidCodeError;
      case AuthErrorCode.expiredVerificationCode:
        return l10n.codeExpiredError;
      case AuthErrorCode.tooManyAttempts:
        return l10n.tooManyAttemptsError;
      case AuthErrorCode.unknown:
        return l10n.authFailed;
    }
  }
}