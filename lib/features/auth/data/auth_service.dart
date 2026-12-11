// lib/features/auth/data/auth_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/errors/auth_exception.dart';

/// Запуск OAuth-провайдера Firebase Auth. Выделен для подмены в тестах.
typedef SocialAuthRunner = Future<UserCredential> Function(AuthProvider provider);

/// Вызов серверной Cloud Function для удаления аккаунта. Выделен для тестов.
typedef AccountDeletionCaller = Future<void> Function();

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    SocialAuthRunner? socialAuthRunner,
    GoogleSignIn? googleSignIn,
    AccountDeletionCaller? accountDeletionCaller,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _socialAuthRunner = socialAuthRunner,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _accountDeletionCaller = accountDeletionCaller;

  static const int minPasswordLength = 6;

  /// Флаг готовности Sign in with Apple.
  ///
  /// Вся функциональная часть (`signInWithApple`, синхронизация профиля) уже
  /// реализована. Переключите в `true`, когда будет активна подписка
  /// Apple Developer Program и включён capability «Sign in with Apple» в Xcode.
  static const bool isAppleSignInEnabled = false;

  static const Set<String> _cancellationErrorCodes = {
    'web-context-canceled',
    'web-context-cancelled',
    'canceled',
    'cancelled',
    'user-cancelled',
    'popup-closed-by-user',
    'cancelled-popup-request',
    'ERROR_ABORTED_BY_USER',
  };

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final SocialAuthRunner? _socialAuthRunner;
  final GoogleSignIn _googleSignIn;
  final AccountDeletionCaller? _accountDeletionCaller;

  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          AuthErrorCode.unknown,
          'Failed to create user',
        );
      }

      await ensureUserProfile(user, fallbackName: displayName);
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not create account. Please try again.',
        e,
      );
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
    String? fallbackDisplayName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await ensureUserProfile(user, fallbackName: fallbackDisplayName);
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not sign in. Please try again.',
        e,
      );
    }
  }

  /// Вход через Google с использованием нативного SDK (google_sign_in).
  /// Не показывает в браузере технический адрес Firebase.
  /// Возвращает `false`, если пользователь отменил окно входа.
  Future<bool> signInWithGoogle() async {
    if (_socialAuthRunner != null) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile');
      return _signInWithSocialProvider(provider);
    }

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return false;
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        throw const AuthException(
          AuthErrorCode.unknown,
          'Could not sign in with Google. Please try again.',
        );
      }
      await ensureUserProfile(
        user,
        fallbackName: googleUser.displayName,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      if (_cancellationErrorCodes.contains(e.code)) {
        return false;
      }
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not sign in with Google. Please try again.',
        e,
      );
    }
  }

  /// Вход через Apple (OAuth через Firebase Auth).
  /// Возвращает `false`, если пользователь отменил окно входа.
  Future<bool> signInWithApple() {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    return _signInWithSocialProvider(
      provider,
      extractFallbackName: (credential) =>
          _extractAppleDisplayName(credential.additionalUserInfo),
    );
  }

  /// Создаёт или мягко обновляет документ `users/{uid}` в Firestore,
  /// не затирая существующие `familyId` и `displayName`.
  Future<void> ensureUserProfile(
    User user, {
    String? fallbackName,
  }) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await docRef.get();
    final email = (user.email ?? '').trim().toLowerCase();
    final photoUrl = user.photoURL?.trim();

    if (!snapshot.exists) {
      final resolvedName = _pickFirstNonEmpty([user.displayName, fallbackName]);
      await docRef.set({
        'uid': user.uid,
        'email': email,
        'displayName': resolvedName,
        'familyId': null,
        if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if ((user.displayName ?? '').trim().isEmpty && resolvedName.isNotEmpty) {
        await user.updateDisplayName(resolvedName);
      }
      return;
    }

    final data = snapshot.data() ?? <String, dynamic>{};
    final existingName = (data['displayName'] as String?)?.trim() ?? '';
    final existingEmail = (data['email'] as String?)?.trim() ?? '';
    final existingPhoto = (data['photoUrl'] as String?)?.trim() ?? '';

    final resolvedName = _pickFirstNonEmpty([
      existingName,
      user.displayName,
      fallbackName,
    ]);

    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (existingName.isEmpty && resolvedName.isNotEmpty) {
      updates['displayName'] = resolvedName;
    }
    if (existingEmail.isEmpty && email.isNotEmpty) {
      updates['email'] = email;
    }
    if (existingPhoto.isEmpty && photoUrl != null && photoUrl.isNotEmpty) {
      updates['photoUrl'] = photoUrl;
    }
    await docRef.update(updates);

    if ((user.displayName ?? '').trim().isEmpty && resolvedName.isNotEmpty) {
      await user.updateDisplayName(resolvedName);
    }
  }

  Future<bool> _signInWithSocialProvider(
    AuthProvider provider, {
    String? Function(UserCredential credential)? extractFallbackName,
  }) async {
    try {
      final credential = await _runSocialAuth(provider);
      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          AuthErrorCode.unknown,
          'Could not sign in. Please try again.',
        );
      }
      final fallbackName = extractFallbackName?.call(credential);
      await ensureUserProfile(user, fallbackName: fallbackName);
      return true;
    } on FirebaseAuthException catch (e) {
      if (_cancellationErrorCodes.contains(e.code)) {
        return false;
      }
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not sign in. Please try again.',
        e,
      );
    }
  }

  Future<UserCredential> _runSocialAuth(AuthProvider provider) {
    final runner = _socialAuthRunner;
    if (runner != null) return runner(provider);
    if (kIsWeb) return _auth.signInWithPopup(provider);
    return _auth.signInWithProvider(provider);
  }

  static String _pickFirstNonEmpty(List<String?> candidates) {
    for (final candidate in candidates) {
      final trimmed = candidate?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  static String? _extractAppleDisplayName(AdditionalUserInfo? info) {
    final profile = info?.profile;
    if (profile == null) return null;

    final given = profile['givenName'] ?? profile['given_name'];
    final family = profile['familyName'] ?? profile['family_name'];
    final combined = [given, family]
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .join(' ');
    if (combined.isNotEmpty) return combined;

    final rawName = profile['name'];
    if (rawName is String && rawName.trim().isNotEmpty) {
      return rawName.trim();
    }
    if (rawName is Map) {
      final first = rawName['firstName'] ?? rawName['givenName'];
      final last = rawName['lastName'] ?? rawName['familyName'];
      final nested = [first, last]
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .join(' ');
      if (nested.isNotEmpty) return nested;
    }
    return null;
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not send password reset email. Please try again.',
        e,
      );
    }
  }

  bool get currentUserHasPasswordProvider =>
      (_auth.currentUser?.providerData ?? const []).any(
        (info) => info.providerId == 'password',
      );

  bool get currentUserHasGoogleProvider =>
      (_auth.currentUser?.providerData ?? const []).any(
        (info) => info.providerId == 'google.com',
      );

  bool get currentUserHasAppleProvider =>
      (_auth.currentUser?.providerData ?? const []).any(
        (info) => info.providerId == 'apple.com',
      );

  Future<void> reauthenticateWithPassword({required String password}) async {
    final user = _auth.currentUser;
    final email = user?.email?.trim() ?? '';
    if (user == null || email.isEmpty) {
      throw const AuthException(
        AuthErrorCode.userNotFound,
        'Please sign in again before deleting your account.',
      );
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not verify your password. Please try again.',
        e,
      );
    }
  }

  Future<bool> reauthenticateWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    if (_socialAuthRunner != null) {
      return _reauthenticateWithSocialProvider(
        user,
        GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile'),
      );
    }

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return false;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await user.reauthenticateWithCredential(credential);
      return true;
    } on FirebaseAuthException catch (e) {
      if (_cancellationErrorCodes.contains(e.code)) return false;
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not verify your Google account. Please try again.',
        e,
      );
    }
  }

  Future<bool> reauthenticateWithApple() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    return _reauthenticateWithSocialProvider(user, provider);
  }

  Future<bool> _reauthenticateWithSocialProvider(
    User user,
    AuthProvider provider,
  ) async {
    try {
      if (kIsWeb) {
        await user.reauthenticateWithPopup(provider);
      } else {
        await user.reauthenticateWithProvider(provider);
      }
      return true;
    } on FirebaseAuthException catch (e) {
      if (_cancellationErrorCodes.contains(e.code)) return false;
      throw AuthException.fromFirebase(e);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(
        AuthErrorCode.unknown,
        'Could not verify your account. Please try again.',
        e,
      );
    }
  }

  /// Вызывает серверную Cloud Function `deleteUserAccount` для каскадного
  /// удаления профиля, семьи (если пользователь единственный участник), Storage и Auth.
  Future<void> deleteAccountOnServer() async {
    if (_accountDeletionCaller != null) {
      await _accountDeletionCaller();
      return;
    }
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('deleteUserAccount')
          .call<Object?>();
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'unauthenticated' ||
          (e.details is Map &&
              (e.details as Map)['reason'] == 'requires-recent-login')) {
        throw const AuthException(
          AuthErrorCode.unknown,
          'Please re-authenticate before deleting your account.',
        );
      }
      throw AuthException(
        AuthErrorCode.unknown,
        e.message ?? 'Could not delete account.',
        e,
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}