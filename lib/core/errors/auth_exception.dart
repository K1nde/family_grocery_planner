// lib/core/errors/auth_exception.dart
enum AuthErrorCode {
  invalidEmail,
  emailAlreadyInUse,
  weakPassword,
  invalidCredentials,
  userNotFound,
  tooManyRequests,
  networkError,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.code, [this.originalMessage]);

  final AuthErrorCode code;
  final String? originalMessage;

  /// Пользовательское сообщение — по спецификации UX_FLOWS.
  String get userMessage {
    switch (code) {
      case AuthErrorCode.invalidEmail:
        return 'Enter a valid email address';
      case AuthErrorCode.emailAlreadyInUse:
        return 'This email is already registered';
      case AuthErrorCode.weakPassword:
        return 'Password must be at least 6 characters';
      case AuthErrorCode.invalidCredentials:
        return 'Incorrect email or password';
      case AuthErrorCode.userNotFound:
        return 'No account found with this email';
      case AuthErrorCode.tooManyRequests:
        return 'Too many attempts. Please try again later';
      case AuthErrorCode.networkError:
        return 'No internet connection. Try again.';
      case AuthErrorCode.unknown:
        return 'Could not complete the request. Please try again.';
    }
  }

  @override
  String toString() => 'AuthException($code): $originalMessage';
}