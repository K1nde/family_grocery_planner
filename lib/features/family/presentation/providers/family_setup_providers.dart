import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/logging/app_logger.dart';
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
    final storesService = ref.read(storesServiceProvider);
    final tagsService = ref.read(tagsServiceProvider);
    final pendingInviteNotifier = ref.read(pendingInviteCodeProvider.notifier);
    final selectedLocale = ref.read(localeProvider);
    final selectedCurrencyCode = ref.read(currencyProvider).code;
    state = state.copyWith(isLoading: true, clearError: true);

    final keepAliveLink = ref.keepAlive();
    try {
      final initialStores = await storesService.resolveDefaultStoreNames(
        locale: selectedLocale,
      );
      final initialTags = TagsService.buildDefaultTags(
        locale: selectedLocale,
      ).map((t) => t.toJson()).toList();
      final family = await repository.createFamily(
        name,
        userId,
        initialStores: initialStores,
        initialTags: initialTags,
        currency: selectedCurrencyCode,
        linkOwnerToFamily: true,
      );
      await storesService.saveLocalCustomStores(initialStores);
      await tagsService.saveLocalCustomTags(initialTags);
      if (ref.mounted) {
        await pendingInviteNotifier.clear();
      }
      if (ref.mounted) {
        ref.invalidate(customStoresProvider);
        ref.invalidate(customTagsProvider);
        ref.invalidate(storeRenamesProvider);
        state = state.copyWith(isLoading: false, createdFamily: family);
      }
    } on FamilyRepositoryException catch (e) {
      AppLogger.error(
        'CreateFamily failed',
        tag: 'FamilySetup',
        error: e,
      );
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.createFailed,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        'CreateFamily unexpected error',
        tag: 'FamilySetup',
        error: e,
        stackTrace: stackTrace,
      );
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.unexpected,
        );
      }
    } finally {
      keepAliveLink.close();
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
    final activityRepository = ref.read(familyActivityRepositoryProvider);
    final storesService = ref.read(storesServiceProvider);
    final tagsService = ref.read(tagsServiceProvider);
    final barcodeCatalogService = ref.read(barcodeCatalogServiceProvider);
    final userProfile = ref.read(authStateProvider).value;
    final previousFamilyId = userProfile?.familyId;
    state = state.copyWith(isLoading: true, clearError: true);

    final keepAliveLink = ref.keepAlive();
    try {
      // 1. Серверная транзакция joinFamilyByInvite атомарно:
      //    добавляет пользователя в целевую семью, выводит из прежней (с передачей
      //    ownerId или удалением пустой семьи) и обновляет users/{uid}.familyId.
      final family = await repository.joinFamilyByInviteCode(code, userId);

      // 2. Очищаем локальный кеш прошлой семьи
      if (ref.mounted) {
        ref.read(activeShoppingListProvider.notifier).clear();
      }
      await storesService.clearLocalCache();
      await tagsService.clearLocalCache();
      if (previousFamilyId != null &&
          previousFamilyId.isNotEmpty &&
          previousFamilyId != family.id) {
        await barcodeCatalogService.clearAllCaches();
      }
      if (ref.mounted) {
        await ref.read(pendingInviteCodeProvider.notifier).clear();
      }

      if (ref.mounted) {
        ref.invalidate(storeRenamesProvider);
        ref.invalidate(customStoresProvider);
        ref.invalidate(customTagsProvider);
      }

      // 4. Логируем событие для уведомлений семьи
      try {
        final effectiveProfile =
            ref.mounted ? (ref.read(authStateProvider).value ?? userProfile) : userProfile;
        final memberName = resolveDisplayName(effectiveProfile);

        await activityRepository.logUserJoined(
          familyId: family.id,
          memberId: userId,
          memberName: memberName,
          memberAvatarIndex: effectiveProfile?.avatarIndex ?? 0,
        );
      } catch (_) {}

      if (ref.mounted) {
        state = state.copyWith(isLoading: false, joinedFamily: family);
      }
    } on InvalidInviteCodeException {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.invalidInviteCode,
        );
      }
    } on FamilyNotFoundException {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.inviteNotFound,
        );
      }
    } on AlreadyMemberException {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.alreadyMember,
        );
      }
    } on FamilyRepositoryException catch (e) {
      AppLogger.error(
        'JoinFamily failed',
        tag: 'FamilySetup',
        error: e,
      );
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.joinFailed,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        'JoinFamily unexpected error',
        tag: 'FamilySetup',
        error: e,
        stackTrace: stackTrace,
      );
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: FamilySetupErrorCode.unexpected,
        );
      }
    } finally {
      keepAliveLink.close();
    }
  }
}

final joinFamilyProvider = NotifierProvider.autoDispose<
  JoinFamilyNotifier,
  JoinFamilyState>(
  JoinFamilyNotifier.new,
);