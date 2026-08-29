import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../../features/family/presentation/providers/family_setup_providers.dart';
import '../../components/app_top_bar.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

enum FamilySetupMode { create, join }

class FamilySetupScreen extends ConsumerStatefulWidget {
  const FamilySetupScreen({super.key});

  @override
  ConsumerState<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends ConsumerState<FamilySetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _familyNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  FamilySetupMode _mode = FamilySetupMode.create;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    final pendingCode = ref.read(pendingInviteCodeProvider);
    if (pendingCode != null && pendingCode.isNotEmpty) {
      _mode = FamilySetupMode.join;
      _inviteCodeController.text = pendingCode;
    }
  }

  @override
  void dispose() {
    _familyNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isCreateLoading = ref.read(createFamilyProvider).isLoading;
    final isJoinLoading = ref.read(joinFamilyProvider).isLoading;
    if (isCreateLoading || isJoinLoading) return;

    if (_serverError != null) {
      setState(() => _serverError = null);
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _serverError = null);

    if (_mode == FamilySetupMode.create) {
      final name = _familyNameController.text.trim();
      await ref.read(createFamilyProvider.notifier).createFamily(name);
    } else {
      final code = _inviteCodeController.text.trim().toUpperCase();
      await ref.read(joinFamilyProvider.notifier).joinFamily(code);
    }
  }

  InputDecoration _buildInputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.authFieldHint,
      prefixIcon: Icon(prefixIcon, color: AppColors.textTertiary, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.background,
      border: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.divider),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.divider),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.primaryShadow),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mediumBorder,
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
    );
  }

  Future<void> _handleBack() async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.signOutDialogTitle,
      message: context.l10n.signOutDialogMessage,
      confirmLabel: context.l10n.signOutConfirm,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Слушаем результаты create / join
    ref.listen<CreateFamilyState>(createFamilyProvider, (_, next) {
      if (next.error != null) {
        showAppSnackBar(context, next.error!);
        setState(() => _serverError = next.error);
      }
      if (next.createdFamily != null) {
        context.pushReplacement('/invite', extra: next.createdFamily);
      }
    });

    ref.listen<JoinFamilyState>(joinFamilyProvider, (_, next) {
      if (next.error != null) {
        showAppSnackBar(context, next.error!);
        setState(() => _serverError = next.error);
      }
      if (next.joinedFamily != null) {
        // Роутер автоматически перенаправит на нужный экран
      }
    });

    final isCreateLoading = ref.watch(createFamilyProvider).isLoading;
    final isJoinLoading = ref.watch(joinFamilyProvider).isLoading;
    final isLoading = isCreateLoading || isJoinLoading;

    final isCreate = _mode == FamilySetupMode.create;
    final screenWidth = MediaQuery.of(context).size.width;
    final illustrationHeight = screenWidth < 360 ? 130.0 : 160.0;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(
          title: context.l10n.yourFamily,
          onBack: _handleBack,
        ),
        body: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.sm,
                AppSpacing.screenPadding,
                bottomInset + AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Иллюстрация
                      ClipRRect(
                        borderRadius: AppRadius.mediumBorder,
                        child: Image.asset(
                          'lib/assets/images/family_setup.png',
                          width: double.infinity,
                          height: illustrationHeight,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Container(
                            height: illustrationHeight,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: AppRadius.mediumBorder,
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.image_outlined,
                                size: 48,
                                color: AppColors.border,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.sm),

                      // Заголовок и подзаголовок
                      Text(
                        context.l10n.familySetupTitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authTitle,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.l10n.familySetupSubtitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authSubtitle,
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Переключатель Создать / Присоединиться
                      AppSegmentedControl<FamilySetupMode>(
                        selectedValue: _mode,
                        items: [
                          AppSegmentItem(
                            value: FamilySetupMode.create,
                            label: context.l10n.createTab,
                            icon: Icons.group_add_outlined,
                          ),
                          AppSegmentItem(
                            value: FamilySetupMode.join,
                            label: context.l10n.joinTab,
                            icon: Icons.vpn_key_outlined,
                          ),
                        ],
                        onChanged: (mode) {
                          if (isLoading) return;
                          setState(() {
                            _mode = mode;
                            _serverError = null;
                          });
                        },
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Поле ввода в зависимости от режима
                      if (isCreate) ...[
                        Text(
                          context.l10n.familyNameLabel,
                          style: AppTextStyles.authFieldLabel,
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _familyNameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          style: AppTextStyles.authFieldText,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.familyNameHint,
                            prefixIcon: Icons.family_restroom_outlined,
                          ),
                          validator: (value) {
                            final input = value?.trim() ?? '';
                            if (input.isEmpty) {
                              return context.l10n.enterFamilyNameError;
                            }
                            if (input.length < 2) {
                              return context.l10n.familyNameMinLengthError;
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ] else ...[
                        Text(
                          context.l10n.inviteCodeLabel,
                          style: AppTextStyles.authFieldLabel,
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _inviteCodeController,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(6),
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9]'),
                            ),
                          ],
                          style: AppTextStyles.authFieldText,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.inviteCodeHint,
                            prefixIcon: Icons.vpn_key_outlined,
                          ),
                          validator: (value) {
                            final input = value?.trim() ?? '';
                            if (input.isEmpty) {
                              return context.l10n.enterInviteCodeError;
                            }
                            if (input.length != 6) {
                              return context.l10n.inviteCodeLengthError;
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ],

                      // Ошибка сервера
                      if (_serverError != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _serverError!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.authError,
                        ),
                      ],

                      const SizedBox(height: AppSpacing.lg),

                      // Кнопка CTA
                      Container(
                        constraints: const BoxConstraints(minHeight: 50),
                        decoration: const BoxDecoration(
                          borderRadius: AppRadius.mediumBorder,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryShadow,
                              offset: Offset(0, 4),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryAccent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.mediumBorder,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      isCreate
                                          ? context.l10n.createFamilyButton
                                          : context.l10n.joinFamilyButton,
                                      style: AppTextStyles.authButtonLabel,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    const Icon(
                                      Icons.arrow_forward,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}