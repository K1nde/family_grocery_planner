import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/user_display_name.dart';
import '../../../../models/family.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../items/providers/items_providers.dart';
import '../../data/family_activity_repository.dart';
import '../../domain/family_exceptions.dart';
import '../providers/family_providers.dart';

// ============================================================
// Create Family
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
      // createFamily теперь возвращает Family, а не String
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
// Join Family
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
    final previousFamilyId = ref.read(authStateProvider).value?.familyId;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 1. Добавляем пользователя в memberIds семьи
      debugPrint('🔍 JoinFamily: joining family...');
      await repository.joinFamilyByInviteCode(code, userId);
      debugPrint('🔍 JoinFamily: joined to family');

      // 2. Получаем семью (теперь возвращает Family, а не String)
      final family = await repository.getFamilyByInviteCode(code);
      debugPrint('🔍 JoinFamily: family id = ${family.id}');

      // 3. Привязываем пользователя к новой семье
      debugPrint('🔍 JoinFamily: linking user to family...');
      await repository.linkUserToFamily(userId, family.id);
      ref.read(activeShoppingListProvider.notifier).clear();
      debugPrint('🔍 JoinFamily: user linked successfully');

      // 4. Аккуратно выводим пользователя из прежней семьи (с передачей прав ownerId)
      if (previousFamilyId != null &&
          previousFamilyId.isNotEmpty &&
          previousFamilyId != family.id) {
        try {
          await repository.leaveFamily(
            familyId: previousFamilyId,
            userId: userId,
            clearUserFamilyId: false,
          );
        } catch (_) {}
      }

      // 4. Логируем событие для уведомлений семьи
      try {
        final userProfile = ref.read(authStateProvider).value;
        final memberName = resolveDisplayName(userProfile);

        await ref.read(familyActivityRepositoryProvider).logUserJoined(
              familyId: family.id,
              memberId: userId,
              memberName: memberName,
              memberAvatarIndex: userProfile?.avatarIndex ?? 0,
            );
      } catch (_) {}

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