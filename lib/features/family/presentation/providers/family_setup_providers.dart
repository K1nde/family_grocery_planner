import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/utils/user_display_name.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/family.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../auth/providers/pending_invite_provider.dart';
import '../../../items/providers/items_providers.dart';
import '../../../stores/providers/stores_provider.dart';
import '../../../tags/providers/tags_provider.dart';
import '../../../tags/services/tags_service.dart';
import '../../data/family_activity_repository.dart';
import '../../domain/family_exceptions.dart';
import '../providers/family_providers.dart';

/// Типизированные ошибки создания и вступления в семью для локализации в UI.
enum FamilySetupErrorCode {
  authRequired,
  createFailed,
  invalidInviteCode,
  inviteNotFound,
  alreadyMember,
  joinFailed,
  unexpected,
}

extension FamilySetupErrorCodeExt on FamilySetupErrorCode {
  String localizedMessage(AppLocalizations l10n) {
    switch (this) {
      case FamilySetupErrorCode.authRequired:
        return l10n.familyAuthRequired;
      case FamilySetupErrorCode.createFailed:
        return l10n.familyCreateFailed;
      case FamilySetupErrorCode.invalidInviteCode:
        return l10n.familyJoinInvalidCode;
      case FamilySetupErrorCode.inviteNotFound:
        return l10n.familyInviteNotFound;
      case FamilySetupErrorCode.alreadyMember:
        return l10n.familyAlreadyMember;
      case FamilySetupErrorCode.joinFailed:
        return l10n.familyJoinFailed;
      case FamilySetupErrorCode.unexpected:
        return l10n.unexpectedError;
    }
  }
}

// ============================================================
// Create Family
// ============================================================

class CreateFamilyState {
  final bool isLoading;
  final FamilySetupErrorCode? error;
  final Family? createdFamily;

  const CreateFamilyState({
    this.isLoading = false,
    this.error,
    this.createdFamily,
  });

  CreateFamilyState copyWith({
    bool? isLoading,
    FamilySetupErrorCode? error,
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

    if (userId == null) {
      state = state.copyWith(error: FamilySetupErrorCode.authRequired);
      return;
    }

    final repository = ref.read(familyRepositoryProvider);
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final selectedLocale = ref.read(localeProvider);
      final initialStores = await ref
          .read(storesServiceProvider)
          .resolveDefaultStoreNames(locale: selectedLocale);
      final initialTags = TagsService.buildDefaultTags(
        locale: selectedLocale,
      ).map((t) => t.toJson()).toList();
      final selectedCurrencyCode = ref.read(currencyProvider).code;
      final family = await repository.createFamily(
        name,
        userId,
        initialStores: initialStores,
        initialTags: initialTags,
        currency: selectedCurrencyCode,
      );
      await repository.linkUserToFamily(userId, family.id);
      await ref.read(storesServiceProvider).saveLocalCustomStores(initialStores);
      await ref.read(tagsServiceProvider).saveLocalCustomTags(initialTags);
      ref.invalidate(customStoresProvider);
      ref.invalidate(customTagsProvider);
      ref.invalidate(storeRenamesProvider);
      await ref.read(pendingInviteCodeProvider.notifier).clear();
      state = state.copyWith(isLoading: false, createdFamily: family);
    } on FamilyRepositoryException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ CreateFamily: $e');
      }
      state = state.copyWith(
        isLoading: false,
        error: FamilySetupErrorCode.createFailed,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ CreateFamily: Unexpected error: $e\n$stackTrace');
      }
      state = state.copyWith(
        isLoading: false,
        error: FamilySetupErrorCode.unexpected,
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
  final FamilySetupErrorCode? error;
  final Family? joinedFamily;

  const JoinFamilyState({
    this.isLoading = false,
    this.error,
    this.joinedFamily,
  });

  JoinFamilyState copyWith({
    bool? isLoading,
    FamilySetupErrorCode? error,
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

    if (userId == null) {
      state = state.copyWith(error: FamilySetupErrorCode.authRequired);
      return;
    }

    final repository = ref.read(familyRepositoryProvider);
    final previousFamilyId = ref.read(authStateProvider).value?.familyId;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 1. Добавляем пользователя в memberIds и получаем объект семьи за один поток
      final family = await repository.joinFamilyByInviteCode(code, userId);

      // 2. Привязываем пользователя к новой семье и очищаем кеш прошлой семьи
      await repository.linkUserToFamily(userId, family.id);
      ref.read(activeShoppingListProvider.notifier).clear();
      await ref.read(storesServiceProvider).clearLocalCache();
      await ref.read(tagsServiceProvider).clearLocalCache();
      ref.invalidate(storeRenamesProvider);
      ref.invalidate(customStoresProvider);
      ref.invalidate(customTagsProvider);

      // 3. Аккуратно выводим пользователя из прежней семьи (с передачей прав ownerId)
      if (previousFamilyId != null &&
          previousFamilyId.isNotEmpty &&
          previousFamilyId != family.id) {
        try {
          await repository.leaveFamily(
            familyId: previousFamilyId,
            userId: userId,
            clearUserFamilyId: false,
          );
        } catch (e) {
          if (kDebugMode) {
            debugPrint('⚠️ JoinFamily: failed to leave previous family: $e');
          }
        }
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
        error: FamilySetupErrorCode.invalidInviteCode,
      );
    } on FamilyNotFoundException {
      state = state.copyWith(
        isLoading: false,
        error: FamilySetupErrorCode.inviteNotFound,
      );
    } on AlreadyMemberException {
      state = state.copyWith(
        isLoading: false,
        error: FamilySetupErrorCode.alreadyMember,
      );
    } on FamilyRepositoryException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ JoinFamily: FamilyRepositoryException: $e');
      }
      state = state.copyWith(
        isLoading: false,
        error: FamilySetupErrorCode.joinFailed,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ JoinFamily: Unexpected error: $e\n$stackTrace');
      }
      state = state.copyWith(
        isLoading: false,
        error: FamilySetupErrorCode.unexpected,
      );
    }
  }
}

final joinFamilyProvider = NotifierProvider.autoDispose<
  JoinFamilyNotifier,
  JoinFamilyState>(
  JoinFamilyNotifier.new,
);