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

  /// Проверяет, зарегистрирован ли уже пользователь с таким email.
  Future<bool> isEmailRegistered({
    required String email,
    String? password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    // 1. Проверяем коллекцию зарегистрированных email в Firestore
    try {
      final doc =
          await _firestore.collection('registered_emails').doc(cleanEmail).get();
      if (doc.exists) {
        return true;
      }
    } catch (_) {
      // Игнорируем сетевые ошибки и отсутствие прав
    }

    // 2. Если передан пароль, проверяем существующую учетную запись через Firebase Auth
    if (password != null && password.isNotEmpty) {
      try {
        final cred = await _auth.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        final uid = cred.user?.uid;
        if (uid != null) {
          // Кэшируем в registered_emails для мгновенных проверок в будущем
          try {
            await _firestore
                .collection('registered_emails')
                .doc(cleanEmail)
                .set({
              'uid': uid,
              'createdAt': FieldValue.serverTimestamp(),
            });
          } catch (_) {}
        }
        await _auth.signOut();
        return true;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'wrong-password' || e.code == 'email-already-in-use') {
          return true;
        }
        if (e.code == 'user-not-found') {
          return false;
        }
      } catch (_) {}
    }

    return false;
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

      // Сохраняем в коллекцию зарегистрированных email для быстрой валидации
      try {
        await _firestore
            .collection('registered_emails')
            .doc(cleanEmail)
            .set({
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}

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