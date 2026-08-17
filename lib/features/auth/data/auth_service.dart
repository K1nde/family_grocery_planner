// lib/features/auth/data/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/errors/auth_exception.dart';

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static const int minPasswordLength = 6;

  User? get currentUser => _auth.currentUser;

  bool get isSignedIn => _auth.currentUser != null;

  /// Единственный источник правды для роутера и Riverpod.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Регистрация. displayName опционален — по UX_FLOWS,
  /// чтобы участники семьи видели, кто добавил товар.
  Future<User> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _validateEmail(email);
    _validatePassword(password);

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) throw const AuthException(AuthErrorCode.unknown);

      final name = displayName?.trim() ?? '';
      if (name.isNotEmpty) {
        await user.updateDisplayName(name);
        await user.reload();
        return _auth.currentUser ?? user;
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorCode(e.code), e.message);
    }
  }

  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    _validateEmail(email);
    if (password.isEmpty) {
      throw const AuthException(AuthErrorCode.invalidCredentials);
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) throw const AuthException(AuthErrorCode.unknown);
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorCode(e.code), e.message);
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Метод готов на будущее; UI "Forgot password" в MVP не критичен.
  Future<void> sendPasswordResetEmail(String email) async {
    _validateEmail(email);
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapErrorCode(e.code), e.message);
    }
  }

  // ---------- Валидация (client-side, до запроса) ----------

  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  void _validateEmail(String email) {
    if (!_emailRegExp.hasMatch(email.trim())) {
      throw const AuthException(AuthErrorCode.invalidEmail);
    }
  }

  void _validatePassword(String password) {
    if (password.length < minPasswordLength) {
      throw const AuthException(AuthErrorCode.weakPassword);
    }
  }

  AuthErrorCode _mapErrorCode(String code) {
    switch (code) {
      case 'invalid-email':
        return AuthErrorCode.invalidEmail;
      case 'email-already-in-use':
        return AuthErrorCode.emailAlreadyInUse;
      case 'weak-password':
        return AuthErrorCode.weakPassword;
      case 'wrong-password':
      case 'invalid-credential':
        return AuthErrorCode.invalidCredentials;
      case 'user-not-found':
        return AuthErrorCode.userNotFound;
      case 'too-many-requests':
        return AuthErrorCode.tooManyRequests;
      case 'network-request-failed':
        return AuthErrorCode.networkError;
      default:
        return AuthErrorCode.unknown;
    }
  }
}