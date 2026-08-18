// lib/features/auth/providers/auth_providers.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/user_profile.dart';
import '../data/auth_service.dart';

/// Провайдер сервиса авторизации.
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

/// Стримит текущего пользователя Firebase Auth.
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Текущий userId.
/// ВАЖНО: используем FirebaseAuth.instance.currentUser как fallback,
/// чтобы гарантировать наличие uid даже если StreamProvider ещё не эмитил значение.
final currentUserIdProvider = Provider<String?>((ref) {
  final authAsync = ref.watch(authStateProvider);
  
  // Сначала пытаемся получить из стрима
  final uidFromStream = authAsync.value?.uid;
  if (uidFromStream != null) return uidFromStream;
  
  // Fallback: берём напрямую из FirebaseAuth (синхронно, всегда актуально)
  return FirebaseAuth.instance.currentUser?.uid;
});

/// Стримит UserProfile текущего пользователя.
final userProfileStreamProvider = StreamProvider<UserProfile?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      return FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((snap) {
        if (!snap.exists) return null;
        return UserProfile.fromMap(snap.data()!);
      }).handleError((error, stack) {
        // При PERMISSION_DENIED или другой ошибке — возвращаем null
        return null;
      });
    },
    loading: () => const Stream.empty(),
    error: (_, __) => Stream.value(null),
  );
});

/// Простой геттер: есть ли у пользователя семья.
final hasFamilyProvider = Provider<bool>((ref) {
  final profileAsync = ref.watch(userProfileStreamProvider);
  return profileAsync.when(
    data: (profile) =>
        profile?.familyId != null && profile!.familyId!.isNotEmpty,
    loading: () => false,
    error: (_, __) => false,
  );
});