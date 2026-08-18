import 'package:flutter/foundation.dart';
import '../../../../models/family.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../domain/family_exceptions.dart';
import '../providers/family_providers.dart';

// ============================================================
// Create Family (без изменений)
// ============================================================
class CreateFamilyState {
  final bool isLoading;
  final String? error;
  final Family? createdFamily;

  const CreateFamilyState({
    this.isLoading = false,
    this.error,
    this.createdFamily,
  });

  CreateFamilyState copyWith({
    bool? isLoading,
    String? error,
    Family? createdFamily,
    bool clearError = false,
    bool clearFamily = false,
  }) {
    return CreateFamilyState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      createdFamily: clearFamily ? null : (createdFamily ?? this.createdFamily),
    );
  }
}

class CreateFamilyNotifier extends Notifier<CreateFamilyState> {
  @override
  CreateFamilyState build() => const CreateFamilyState();

  Future<void> createFamily(String name) async {
    final userId = ref.read(currentUserIdProvider);
    debugPrint('🔍 CreateFamily: userId = $userId');

    if (userId == null) {
      state = state.copyWith(error: 'User must be authenticated to create family');
      return;
    }

    final repository = ref.read(familyRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final family = await repository.createFamily(name, userId);
      debugPrint('🔍 CreateFamily: family created, id = ${family.id}');

      await repository.linkUserToFamily(userId, family.id);
      debugPrint('🔍 CreateFamily: user linked successfully');

      state = state.copyWith(isLoading: false, createdFamily: family);
    } on FamilyRepositoryException catch (e) {
      debugPrint('❌ CreateFamily: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Could not create family. Please try again.',
      );
    } catch (e, stackTrace) {
      debugPrint('❌ CreateFamily: Unexpected error: $e\n$stackTrace');
      state = state.copyWith(
        isLoading: false,
        error: 'Unexpected error occurred.',
      );
    }
  }
}

final createFamilyProvider = NotifierProvider.autoDispose<
    CreateFamilyNotifier,
    CreateFamilyState>(
  CreateFamilyNotifier.new,
);

// ============================================================
// Join Family (ИСПРАВЛЕНО)
// ============================================================
class JoinFamilyState {
  final bool isLoading;
  final String? error;
  final Family? joinedFamily;

  const JoinFamilyState({
    this.isLoading = false,
    this.error,
    this.joinedFamily,
  });

  JoinFamilyState copyWith({
    bool? isLoading,
    String? error,
    Family? joinedFamily,
    bool clearError = false,
    bool clearFamily = false,
  }) {
    return JoinFamilyState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      joinedFamily: clearFamily ? null : (joinedFamily ?? this.joinedFamily),
    );
  }
}

class JoinFamilyNotifier extends Notifier<JoinFamilyState> {
  @override
  JoinFamilyState build() => const JoinFamilyState();

  Future<void> joinFamily(String code) async {
    final userId = ref.read(currentUserIdProvider);
    debugPrint('🔍 JoinFamily: userId = $userId, code = $code');

    if (userId == null) {
      state = state.copyWith(error: 'User must be authenticated to join family');
      return;
    }

    final repository = ref.read(familyRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 1. Добавляем пользователя в memberIds семьи
      debugPrint('🔍 JoinFamily: joining family...');
      await repository.joinFamilyByInviteCode(code, userId);
      debugPrint('🔍 JoinFamily: joined to family');

      // 2. Получаем семью, чтобы узнать её ID
      final family = await repository.getFamilyByInviteCode(code);
      debugPrint('🔍 JoinFamily: family id = ${family.id}');

      // 3. ✅ КЛЮЧЕВОЕ: привязываем пользователя к семье
      // Без этого в документе users/{uid} не появится familyId,
      // и роутер вернёт пользователя обратно на /family-setup
      debugPrint('🔍 JoinFamily: linking user to family...');
      await repository.linkUserToFamily(userId, family.id);
      debugPrint('🔍 JoinFamily: user linked successfully');

      state = state.copyWith(isLoading: false, joinedFamily: family);
    } on InvalidInviteCodeException {
      state = state.copyWith(
        isLoading: false,
        error: 'Enter the 6-character invite code',
      );
    } on FamilyNotFoundException {
      state = state.copyWith(
        isLoading: false,
        error: 'Invite code not found. Check the code and try again.',
      );
    } on AlreadyMemberException {
      state = state.copyWith(
        isLoading: false,
        error: 'You\'re already part of this family.',
      );
    } on FamilyRepositoryException catch (e) {
      debugPrint('❌ JoinFamily: FamilyRepositoryException: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Could not join family. Try again.',
      );
    } catch (e, stackTrace) {
      debugPrint('❌ JoinFamily: Unexpected error: $e\n$stackTrace');
      state = state.copyWith(
        isLoading: false,
        error: 'Unexpected error occurred.',
      );
    }
  }
}

final joinFamilyProvider = NotifierProvider.autoDispose<
    JoinFamilyNotifier,
    JoinFamilyState>(
  JoinFamilyNotifier.new,
);