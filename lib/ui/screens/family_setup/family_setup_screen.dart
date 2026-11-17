import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/invite_link_parser.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../../features/family/presentation/providers/family_setup_providers.dart';
import '../../components/app_top_bar.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/qr/notion_qr_scanner_dialog.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

enum FamilySetupMode { create, join }

class FamilySetupScreen extends ConsumerStatefulWidget {
  final String? initialInviteCode;

  const FamilySetupScreen({
    super.key,
    this.initialInviteCode,
  });

  @override
  ConsumerState<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends ConsumerState<FamilySetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _familyNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  FamilySetupMode _mode = FamilySetupMode.create;
  String? _serverError;
  String? _lastAutoSubmittedCode;

  @override
  void initState() {
    super.initState();
    final deepLinkCode = widget.initialInviteCode?.trim().toUpperCase();
    final pendingCode = ref.read(pendingInviteCodeProvider);
    final initialCode = (deepLinkCode != null && deepLinkCode.isNotEmpty)
        ? deepLinkCode
        : pendingCode;

    if (initialCode != null && initialCode.isNotEmpty) {
      _mode = FamilySetupMode.join;
      _inviteCodeController.text = initialCode;
    }

    if (deepLinkCode != null && deepLinkCode.length == 6) {
      _scheduleAutoSubmit(deepLinkCode);
    }
  }

  @override
  void didUpdateWidget(covariant FamilySetupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCode = widget.initialInviteCode?.trim().toUpperCase();
    if (nextCode != null &&
        nextCode.isNotEmpty &&
        nextCode != oldWidget.initialInviteCode?.trim().toUpperCase()) {
      setState(() {
        _mode = FamilySetupMode.join;
        _inviteCodeController.text = nextCode;
        _serverError = null;
      });
      if (nextCode.length == 6) {
        _scheduleAutoSubmit(nextCode);
      }
    }
  }

  void _scheduleAutoSubmit(String code) {
    if (_lastAutoSubmittedCode == code) return;
    _lastAutoSubmittedCode = code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _submit();
    });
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
      hintStyle: AppTextStyles.authFieldHint.copyWith(
        color: AppColors.textTertiary,
        fontSize: 14,
      ),
      prefixIcon: Icon(prefixIcon, color: AppColors.textTertiary, size: 18),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppColors.outlineVariant,
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppColors.textPrimary,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: 1.2,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
    );
  }

  Future<void> _scanQrCode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final code = await NotionQrScannerDialog.show(context);
    if (code == null || !mounted) return;

    setState(() {
      _mode = FamilySetupMode.join;
      _inviteCodeController.text = code;
      _serverError = null;
    });
    await _submit();
  }

  Future<void> _handleBack() async {
    final existingFamilyId = ref.read(authStateProvider).value?.familyId;
    if (existingFamilyId != null && existingFamilyId.isNotEmpty) {
      await ref.read(pendingInviteCodeProvider.notifier).clear();
      if (mounted) {
        context.go('/shopping-list');
      }
      return;
    }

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
    // Подтягиваем отложенный код приглашения из deep link, если он обновился асинхронно.
    ref.listen<String?>(pendingInviteCodeProvider, (_, next) {
      if (next != null &&
          next.isNotEmpty &&
          _inviteCodeController.text.isEmpty) {
        setState(() {
          _mode = FamilySetupMode.join;
          _inviteCodeController.text = next;
        });
      }
    });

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
        ref.read(pendingInviteCodeProvider.notifier).clear();
        context.go('/shopping-list');
      }
    });

    final isCreateLoading = ref.watch(createFamilyProvider).isLoading;
    final isJoinLoading = ref.watch(joinFamilyProvider).isLoading;
    final isLoading = isCreateLoading || isJoinLoading;

    final isCreate = _mode == FamilySetupMode.create;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final hasKeyboard = MediaQuery.viewInsetsOf(context).bottom > 0;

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
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: hasKeyboard
                    ? const SnappyBouncingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                16,
                AppSpacing.screenPadding,
                bottomInset + AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 12),

                      // Notion Document Icon Badge
                      Center(
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDF3EC), // Notion pastel sage
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF448361).withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.people_alt_outlined,
                              size: 26,
                              color: Color(0xFF448361),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Заголовок и подзаголовок
                      Text(
                        context.l10n.familySetupTitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authTitle.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.familySetupSubtitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authSubtitle.copyWith(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Переключатель Создать / Присоединиться
                      AppSegmentedControl<FamilySetupMode>(
                        selectedValue: _mode,
                        items: [
                          AppSegmentItem(
                            value: FamilySetupMode.create,
                            label: context.l10n.createTab,
                            icon: Icons.add_circle_outline_rounded,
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

                      const SizedBox(height: 18),

                      // Поле ввода в зависимости от режима
                      if (isCreate) ...[
                        Text(
                          context.l10n.familyNameLabel,
                          style: AppTextStyles.authFieldLabel.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        TextFormField(
                          controller: _familyNameController,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(30),
                          ],
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          style: AppTextStyles.authFieldText,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.familyNameHint,
                            prefixIcon: Icons.badge_outlined,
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
                          style: AppTextStyles.authFieldLabel.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        TextFormField(
                          controller: _inviteCodeController,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            _InviteCodePasteFormatter(),
                          ],
                          style: AppTextStyles.authFieldText.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 4.0,
                          ),
                          decoration: _buildInputDecoration(
                            hint: context.l10n.inviteCodeHint,
                            prefixIcon: Icons.key_outlined,
                            suffixIcon: IconButton(
                              tooltip: context.l10n.scanQrInviteButton,
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                              icon: const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: isLoading ? null : _scanQrCode,
                            ),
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
                        const SizedBox(height: 10),
                        SpringyButton(
                          scaleDown: 0.98,
                          onTap: isLoading ? null : _scanQrCode,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.outlineVariant,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  size: 16,
                                  color: AppColors.textPrimary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    context.l10n.scanQrInviteButton,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Ошибка сервера
                      if (_serverError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _serverError!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.authError,
                        ),
                      ],

                      const SizedBox(height: 18),

                      // Кнопка CTA (Notion Obsidian)
                      SpringyButton(
                        scaleDown: 0.97,
                        onTap: isLoading ? null : _submit,
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.textPrimary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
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
                                        style: AppTextStyles.authButtonLabel.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ],
                                  ),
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
      ),
    );
  }
}

/// Поддерживает как ручной ввод 6 символов, так и вставку полной ссылки/сообщения.
class _InviteCodePasteFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final extracted = InviteLinkParser.extractFromRaw(newValue.text);
    if (extracted != null && newValue.text.trim().length > 6) {
      return TextEditingValue(
        text: extracted,
        selection: TextSelection.collapsed(offset: extracted.length),
      );
    }

    final filtered = newValue.text
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toUpperCase();
    final clamped =
        filtered.length > 6 ? filtered.substring(0, 6) : filtered;
    return TextEditingValue(
      text: clamped,
      selection: TextSelection.collapsed(offset: clamped.length),
    );
  }
}