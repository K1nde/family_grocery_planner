import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/family.dart';
import '../../data/family_repository.dart';
import '../../../auth/providers/auth_providers.dart';

/// Singleton-провайдер репозитория семьи.
final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepository(firestore: ref.watch(firestoreProvider));
});

/// Id текущей семьи пользователя.
/// Берётся из UserProfile только если он соответствует текущему FirebaseAuth User.
final currentFamilyIdProvider = Provider<String?>((ref) {
  final authUser = ref.watch(authStateChangesProvider).value;
  if (authUser == null) return null;
  final profile = ref.watch(authStateProvider).value;
  if (profile == null || profile.uid != authUser.uid) return null;
  return profile.familyId;
});

/// Стрим текущей семьи. Возвращает null, если семья не создана.
final currentFamilyProvider = StreamProvider<Family?>((ref) {
  final familyId = ref.watch(currentFamilyIdProvider);
  if (familyId == null) return Stream.value(null);

  // ✅ Используем существующий метод streamFamilyById
  return ref.watch(familyRepositoryProvider).streamFamilyById(familyId);
});

/// Id активного списка покупок.
/// В MVP один список на семью, поэтому shoppingListId == family.id.
final currentListIdProvider = Provider<String?>((ref) {
  final family = ref.watch(currentFamilyProvider).value;
  return family?.shoppingListId;
});

/// Стрим пользователей, входящих в текущую семью.
final familyMembersStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final familyId = ref.watch(currentFamilyIdProvider);
  if (familyId == null) return Stream.value([]);
  return ref
      .watch(familyRepositoryProvider)
      .streamFamilyMembers(familyId)
      .handleError((error, stackTrace) => <Map<String, dynamic>>[]);
});