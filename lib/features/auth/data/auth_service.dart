// lib/features/auth/data/auth_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/errors/auth_exception.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  static const int minPasswordLength = 6;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Проверяет, что текущий пользователь действительно существует на сервере.
  /// Если токен невалиден (пользователь удалён из консоли) — делает signOut.
  Future<void> validateSession() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await user.getIdToken(true);
    } catch (e) {
      await _auth.signOut();
    }
  }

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

      // Создаём документ пользователя в Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': cleanEmail,
        'displayName': displayName ?? '',
        'familyId': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }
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
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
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

  Future<void> signOut() async {
    await _auth.signOut();
  }
}