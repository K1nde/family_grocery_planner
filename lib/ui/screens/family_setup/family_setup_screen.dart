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
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../components/illustrations/mascot_illustration.dart';
import '../../components/qr/notion_qr_scanner_dialog.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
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

  Future<void> _pasteInviteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text;
    if (raw == null || raw.trim().isEmpty || !mounted) return;
    final extracted = InviteLinkParser.extractFromRaw(raw) ??
        raw.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    if (extracted.isEmpty) return;
    final clamped =
        extracted.length > 6 ? extracted.substring(0, 6) : extracted;
    setState(() {
      _inviteCodeController.text = clamped;
      _inviteCodeController.selection =
          TextSelection.collapsed(offset: clamped.length);
      _serverError = null;
    });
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
        final msg = next.error!.localizedMessage(context.l10n);
        showAppSnackBar(context, msg);
        setState(() => _serverError = msg);
      }
      if (next.createdFamily != null) {
        ref.read(pendingInviteCodeProvider.notifier).clear();
        context.go('/shopping-list');
      }
    });

    ref.listen<JoinFamilyState>(joinFamilyProvider, (_, next) {
      if (next.error != null) {
        final msg = next.error!.localizedMessage(context.l10n);
        showAppSnackBar(context, msg);
        setState(() => _serverError = msg);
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
    final screenSize = MediaQuery.sizeOf(context);
    final horizontalPadding = screenSize.width <= 360 ? 16.0 : 24.0;
    final bottomViewInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasKeyboard = bottomViewInset > 0;
    final illustrationSize = hasKeyboard
        ? 136.0
        : (screenSize.height < 700 ? 196.0 : 224.0);
    const topPadding = 12.0;
    final bottomPadding = hasKeyboard ? bottomViewInset + 16.0 : 20.0;
    final verticalPad = topPadding + bottomPadding;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Stack(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final minHeight = (constraints.maxHeight - verticalPad)
                      .clamp(0.0, double.infinity);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      physics: const SnappyBouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        topPadding,
                        horizontalPadding,
                        bottomPadding,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 380),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Иллюстрация Сэма фиксированного размера под выбранный режим
                                  Center(
                                    child: SizedBox(
                                      height: illustrationSize,
                                      width: illustrationSize,
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        child: isCreate
                                            ? MascotIllustration(
                                                key: const ValueKey(
                                                  'mascot_create_family',
                                                ),
                                                assetPath:
                                                    MascotAssets.createFamily,
                                                height: illustrationSize,
                                                width: illustrationSize,
                                                fallbackIcon:
                                                    Icons.add_home_outlined,
                                              )
                                            : MascotIllustration(
                                                key: const ValueKey(
                                                  'mascot_join_family',
                                                ),
                                                assetPath:
                                                    MascotAssets.joinFamily,
                                                height: illustrationSize,
                                                width: illustrationSize,
                                                fallbackIcon:
                                                    Icons.group_add_outlined,
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  // Заголовок и фиксированный по высоте блок подзаголовка
                                  Center(
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 340),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            context.l10n.familySetupTitle,
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.authTitle
                                                .copyWith(
                                              fontSize: 21,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.4,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Stack(
                                            alignment: Alignment.topCenter,
                                            children: [
                                              Opacity(
                                                opacity: 0.0,
                                                child: IgnorePointer(
                                                  child: ExcludeSemantics(
                                                    child: Text(
                                                      isCreate
                                                          ? context.l10n
                                                              .familySetupJoinSubtitle
                                                          : context.l10n
                                                              .familySetupSubtitle,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: AppTextStyles
                                                          .authSubtitle
                                                          .copyWith(
                                                        fontSize: 13,
                                                        color: AppColors
                                                            .textSecondary,
                                                        height: 1.4,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                isCreate
                                                    ? context
                                                        .l10n.familySetupSubtitle
                                                    : context.l10n
                                                        .familySetupJoinSubtitle,
                                                textAlign: TextAlign.center,
                                                style: AppTextStyles
                                                    .authSubtitle
                                                    .copyWith(
                                                  fontSize: 13,
                                                  color:
                                                      AppColors.textSecondary,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  // Переключатель Создать / Присоединиться
                                  AppSegmentedControl<FamilySetupMode>(
                                    selectedValue: _mode,
                                    items: [
                                      AppSegmentItem(
                                        value: FamilySetupMode.create,
                                        label: context.l10n.createTab,
                                        icon: Icons.add_home_outlined,
                                      ),
                                      AppSegmentItem(
                                        value: FamilySetupMode.join,
                                        label: context.l10n.joinTab,
                                        icon: Icons.group_add_outlined,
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

                                  const SizedBox(height: 16),

                                  // Поле ввода (единый шрифт и фиксированная высота в обоих режимах)
                                  if (isCreate) ...[
                                    Text(
                                      context.l10n.familyNameLabel,
                                      style: AppTextStyles.authFieldLabel
                                          .copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    AppTextField(
                                      controller: _familyNameController,
                                      enabled: !isLoading,
                                      inputFormatters: [
                                        LengthLimitingTextInputFormatter(30),
                                      ],
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.done,
                                      hintText: context.l10n.familyNameHint,
                                      prefixIcon: Icons.home_outlined,
                                      suffixIcon: const SizedBox(
                                        width: 36,
                                        height: 36,
                                      ),
                                      validator: (value) {
                                        final input = value?.trim() ?? '';
                                        if (input.isEmpty) {
                                          return context
                                              .l10n.enterFamilyNameError;
                                        }
                                        if (input.length < 2) {
                                          return context
                                              .l10n.familyNameMinLengthError;
                                        }
                                        return null;
                                      },
                                      onFieldSubmitted: (_) => _submit(),
                                    ),
                                  ] else ...[
                                    Text(
                                      context.l10n.inviteCodeLabel,
                                      style: AppTextStyles.authFieldLabel
                                          .copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    AppTextField(
                                      controller: _inviteCodeController,
                                      enabled: !isLoading,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      textInputAction: TextInputAction.done,
                                      inputFormatters: [
                                        _InviteCodePasteFormatter(),
                                      ],
                                      hintText: context.l10n.inviteCodeHint,
                                      prefixIcon: Icons.tag_rounded,
                                      suffixIcon: SizedBox(
                                        width: 36,
                                        height: 36,
                                        child: IconButton(
                                          key: const ValueKey(
                                            'paste_invite_code_button',
                                          ),
                                          style: IconButton.styleFrom(
                                            tapTargetSize:
                                                MaterialTapTargetSize
                                                    .shrinkWrap,
                                          ),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 36,
                                          ),
                                          tooltip: context.l10n.pasteAction,
                                          splashColor: Colors.transparent,
                                          highlightColor: Colors.transparent,
                                          icon: const Icon(
                                            Icons.content_paste_rounded,
                                            size: 18,
                                            color: AppColors.textSecondary,
                                          ),
                                          onPressed: isLoading
                                              ? null
                                              : _pasteInviteCode,
                                        ),
                                      ),
                                      validator: (value) {
                                        final input = value?.trim() ?? '';
                                        if (input.isEmpty) {
                                          return context
                                              .l10n.enterInviteCodeError;
                                        }
                                        if (input.length != 6) {
                                          return context
                                              .l10n.inviteCodeLengthError;
                                        }
                                        return null;
                                      },
                                      onFieldSubmitted: (_) => _submit(),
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

                                  const SizedBox(height: 16),

                                  // Кнопка CTA (Notion Obsidian) — всегда на одном уровне
                                  SpringyButton(
                                    key: const ValueKey(
                                      'family_setup_primary_cta',
                                    ),
                                    scaleDown: 0.97,
                                    onTap: isLoading ? null : _submit,
                                    child: Container(
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppColors.textPrimary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: isLoading
                                            ? const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(
                                                    Colors.white,
                                                  ),
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      isCreate
                                                          ? context.l10n
                                                              .createFamilyButton
                                                          : context.l10n
                                                              .joinFamilyButton,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: AppTextStyles
                                                          .authButtonLabel
                                                          .copyWith(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 14,
                                                      ),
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

                                  const SizedBox(height: 10),

                                  // Фиксированный слот для кнопки QR-сканера (сохраняет геометрию при переключении вкладок)
                                  IgnorePointer(
                                    ignoring: isCreate,
                                    child: ExcludeSemantics(
                                      excluding: isCreate,
                                      child: Opacity(
                                        opacity: isCreate ? 0.0 : 1.0,
                                        child: SpringyButton(
                                          scaleDown: 0.98,
                                          onTap: isCreate || isLoading
                                              ? null
                                              : _scanQrCode,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minHeight: 40,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.surface,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppColors.outlineVariant,
                                                width: 1.0,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const Icon(
                                                  Icons.qr_code_scanner_rounded,
                                                  size: 16,
                                                  color: AppColors.textPrimary,
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    context.l10n
                                                        .scanQrInviteButton,
                                                    style: AppTextStyles
                                                        .bodyPrimary
                                                        .copyWith(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Ненавязчивая кнопка «Назад» без шапки и разделительной линии
              Positioned(
                top: 4,
                left: 8,
                child: IconButton(
                  key: const ValueKey('family_setup_back_button'),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: _handleBack,
                ),
              ),
            ],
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