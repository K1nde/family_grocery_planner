part of 'settings_controller.dart';

/// Account and family membership actions separated from [SettingsController]
/// to keep avatar/profile state and destructive account flows modular.
extension SettingsAccountActions on SettingsController {
  Future<void> signOut(BuildContext context, WidgetRef ref) async {
    final authNotifier = ref.read(authControllerProvider.notifier);
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.signOutDialogTitle,
      message: context.l10n.signOutDialogMessage,
      confirmLabel: context.l10n.signOutConfirm,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      await authNotifier.signOut();
    }
  }

  /// Запрашивает подтверждение, повторную аутентификацию и полностью
  /// удаляет аккаунт и данные пользователя.
  Future<void> deleteAccount(BuildContext context, WidgetRef ref) async {
    final authService = ref.read(authServiceProvider);
    final authNotifier = ref.read(authControllerProvider.notifier);
    final l10n = context.l10n;

    final confirmed = await showAppConfirmDialog(
      context,
      title: l10n.deleteAccountDialogTitle,
      message: l10n.deleteAccountDialogMessage,
      confirmLabel: l10n.deleteAccountConfirmButton,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      if (authService.currentUserHasPasswordProvider) {
        final password = await _showPasswordReauthDialog(context);
        if (password == null || password.isEmpty) {
          return;
        }
        await authService.reauthenticateWithPassword(password: password);
      } else if (authService.currentUserHasGoogleProvider) {
        final verified = await authService.reauthenticateWithGoogle();
        if (!verified) {
          return;
        }
      } else if (authService.currentUserHasAppleProvider) {
        final verified = await authService.reauthenticateWithApple();
        if (!verified) {
          return;
        }
      }

      await authNotifier.deleteAccount();
    } on AuthException catch (e) {
      if (context.mounted) {
        final message = e.code == AuthErrorCode.unknown
            ? l10n.deleteAccountFailed
            : e.code.localizedMessage(l10n);
        showAppSnackBar(
          context,
          message,
          isError: true,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          l10n.deleteAccountFailed,
          isError: true,
        );
      }
    }
  }

  Future<String?> _showPasswordReauthDialog(BuildContext context) async {
    final controller = TextEditingController();
    var obscurePassword = true;
    try {
      return await showGeneralDialog<String>(
        context: context,
        barrierDismissible: true,
        barrierLabel: context.l10n.cancel,
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (dialogCtx, _, _) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Material(
                  color: Colors.transparent,
                  child: StatefulBuilder(
                    builder: (ctx, setDialogState) {
                      final colors = AppThemeColors.of(ctx);
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: AppRadius.largeBorder,
                          border: Border.all(
                            color: colors.outlineVariant,
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: colors.isDark ? 0.4 : 0.14,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              ctx.l10n.deleteAccountDialogTitle,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ctx.l10n.deleteAccountPasswordPrompt,
                              style: AppTextStyles.bodySecondary.copyWith(
                                fontSize: 13,
                                color: colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: controller,
                              autofocus: true,
                              obscureText: obscurePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (val) => Navigator.of(dialogCtx).pop(
                                val.trim(),
                              ),
                              style: AppTextStyles.bodyPrimary.copyWith(
                                fontSize: 14,
                                color: colors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: ctx.l10n.deleteAccountPasswordHint,
                                hintStyle: AppTextStyles.bodySecondary.copyWith(
                                  fontSize: 14,
                                  color: colors.textTertiary,
                                ),
                                filled: false,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                border: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                enabledBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                focusedBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: colors.primary,
                                    width: 1.5,
                                  ),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                    color: colors.textSecondary,
                                  ),
                                  onPressed: () => setDialogState(
                                    () => obscurePassword = !obscurePassword,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  style: TextButton.styleFrom(
                                    splashFactory: NoSplash.splashFactory,
                                  ),
                                  onPressed: () =>
                                      Navigator.of(dialogCtx).pop(null),
                                  child: Text(
                                    ctx.l10n.cancel,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ValueListenableBuilder<TextEditingValue>(
                                  valueListenable: controller,
                                  builder: (_, value, _) {
                                    final canSubmit =
                                        value.text.trim().isNotEmpty;
                                    return TextButton(
                                      style: TextButton.styleFrom(
                                        backgroundColor: canSubmit
                                            ? colors.notionRedBg
                                            : Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: AppRadius.smallBorder,
                                        ),
                                        splashFactory: NoSplash.splashFactory,
                                      ),
                                      onPressed: canSubmit
                                          ? () => Navigator.of(dialogCtx).pop(
                                                value.text.trim(),
                                              )
                                          : null,
                                      child: Text(
                                        ctx.l10n.deleteAccountReauthButton,
                                        style: AppTextStyles.bodyPrimary
                                            .copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: canSubmit
                                              ? colors.notionRed
                                              : colors.textTertiary,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> confirmRemoveMember({
    required BuildContext context,
    required WidgetRef ref,
    required String familyId,
    required String memberId,
    required String memberName,
  }) async {
    final familyRepo = ref.read(familyRepositoryProvider);
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.kickMemberDialogTitle,
      message: context.l10n.kickMemberDialogMessage(memberName),
      confirmLabel: context.l10n.kick,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await familyRepo.removeMember(
          familyId: familyId,
          memberId: memberId,
        );
      } catch (e, stack) {
        AppLogger.warning(
          'Failed to remove member from family',
          tag: 'SettingsController',
          error: e,
          stackTrace: stack,
        );
        if (context.mounted) {
          showAppSnackBar(
            context,
            context.l10n.familyActionFailed,
            isError: true,
          );
        }
      }
    }
  }

  Future<void> confirmLeaveFamily({
    required BuildContext context,
    required WidgetRef ref,
    required Family family,
    required String currentUserId,
  }) async {
    if (currentUserId.isEmpty) return;

    final activeListNotifier = ref.read(activeShoppingListProvider.notifier);
    final familyRepo = ref.read(familyRepositoryProvider);
    final isCreator = family.ownerId == currentUserId;
    final hasOtherMembers =
        family.memberIds.any((id) => id != currentUserId);

    final String message;
    if (isCreator && hasOtherMembers) {
      message = context.l10n.leaveFamilyDialogMessageCreatorWithMembers(
        family.name,
      );
    } else if (isCreator) {
      message = context.l10n.leaveFamilyDialogMessageCreatorAlone(
        family.name,
      );
    } else {
      message = context.l10n.leaveFamilyDialogMessageMember(family.name);
    }

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.leaveFamilyDialogTitle,
      message: message,
      confirmLabel: context.l10n.leaveFamilyConfirmButton,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await familyRepo.leaveFamily(
          familyId: family.id,
          userId: currentUserId,
        );
        activeListNotifier.clear();
      } catch (e, stack) {
        AppLogger.warning(
          'Failed to leave family',
          tag: 'SettingsController',
          error: e,
          stackTrace: stack,
        );
        if (context.mounted) {
          showAppSnackBar(
            context,
            context.l10n.familyActionFailed,
            isError: true,
          );
        }
      }
    }
  }
}
