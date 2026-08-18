// lib/features/family/presentation/providers/family_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/family.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../data/family_repository.dart';

/// Репозиторий семей (если ещё не добавлен)
final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepository();
});

/// Стримит текущую семью пользователя.
/// Если у пользователя нет семьи — возвращает null.
final currentFamilyStreamProvider = StreamProvider<Family?>((ref) {
  final profileAsync = ref.watch(userProfileStreamProvider);
  return profileAsync.when(
    data: (profile) {
      final familyId = profile?.familyId;
      if (familyId == null || familyId.isEmpty) {
        return Stream.value(null);
      }
      return ref.read(familyRepositoryProvider).streamFamily(familyId);
    },
    loading: () => const Stream.empty(),
    error: (_, __) => const Stream.empty(),
  );
});