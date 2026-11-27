import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/user_profile.dart';
import '../data/auth_service.dart';
import '../data/email_verification_service.dart';

/// Инжектируемый экземпляр FirebaseAuth для DI и тестирования.
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

/// Инжектируемый экземпляр FirebaseFirestore для DI и тестирования.
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// Singleton-провайдер AuthService.
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    auth: ref.watch(firebaseAuthProvider),
    firestore: ref.watch(firestoreProvider),
  );
});

/// Singleton-провайдер EmailVerificationService.
final emailVerificationServiceProvider = Provider<EmailVerificationService>((ref) {
  return EmailVerificationService();
});

/// Сырой стрим Firebase Auth — возвращает User? (или null при выходе).
final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

/// Профиль текущего пользователя из Firestore.
/// Возвращает null, если пользователь не авторизован.
final authStateProvider = StreamProvider<UserProfile?>((ref) {
  final userAsync = ref.watch(authStateChangesProvider);
  if (userAsync.isLoading && !userAsync.hasValue) {
    return const Stream<UserProfile?>.empty();
  }
  final user = userAsync.value;

  if (user == null) return Stream.value(null);

  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists) return null;

    final rawData = snapshot.data();
    if (rawData == null) return null;

    // ✅ Явно приводим Map<String, Object?> к Map<String, dynamic>
    final data = Map<String, dynamic>.from(rawData);

    return UserProfile.fromMap(user.uid, data);
  });
});

/// Удобный доступ к uid текущего пользователя.
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateChangesProvider).value?.uid;
});