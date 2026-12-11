import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/auth_exception.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/auth_service.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../components/buttons/app_button.dart';
import '../../components/buttons/social_auth_button.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../components/illustrations/mascot_illustration.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import 'verify_email_code_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.enableAppleSignIn});

  @visibleForTesting
  final bool? enableAppleSignIn;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _nameFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _isLogin = true;
  String? _serverError;

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _nameFocusNode.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authControllerProvider).isLoading) return;

    if (_serverError != null) {
      setState(() => _serverError = null);
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _serverError = null);

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    final controller = ref.read(authControllerProvider.notifier);

    final ok = _isLogin
        ? await controller.signIn(
            email: email,
            password: password,
          )
        : await controller.startRegistration(
            email: email,
            password: password,
            displayName: name.isNotEmpty ? name : null,
          );

    if (!mounted) return;

    if (ok) {
      if (!_isLogin) {
        await VerifyEmailCodeScreen.show(context, initialEmail: email);
      }
      return;
    }

    final message = controller.getLocalizedErrorMessage(context.l10n);
    if (message == null) return;

    setState(() => _serverError = message);
  }

  Future<void> _handleGoogleSignIn() =>
      _runSocialSignIn((c) => c.signInWithGoogle());

  Future<void> _handleAppleSignIn() async {
    if (!AuthService.isAppleSignInEnabled) {
      showAppSnackBar(context, context.l10n.appleAuthLater);
      return;
    }
    await _runSocialSignIn((c) => c.signInWithApple());
  }

  Future<void> _runSocialSignIn(
    Future<bool> Function(AuthController controller) action,
  ) async {
    if (ref.read(authControllerProvider).isLoading) return;

    if (_serverError != null) {
      setState(() => _serverError = null);
    }

    final controller = ref.read(authControllerProvider.notifier);
    final ok = await action(controller);

    if (!mounted || ok) return;

    final message = controller.getLocalizedErrorMessage(context.l10n);
    if (message == null) return;

    setState(() => _serverError = message);
  }

  void _toggleMode() {
    if (ref.read(authControllerProvider).isLoading) return;
    setState(() {
      _isLogin = !_isLogin;
      _serverError = null;
    });
  }

  Future<void> _handleForgotPassword() async {
    if (ref.read(authControllerProvider).isLoading) return;

    final email = _emailController.text.trim();
    if (email.isEmpty || !_emailRegExp.hasMatch(email)) {
      final msg = context.l10n.enterValidEmail;
      setState(() => _serverError = msg);
      return;
    }

    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.resetPasswordDialogTitle,
      message: context.l10n.resetPasswordDialogMessage(email),
      confirmLabel: context.l10n.resetPasswordSendButton,
      cancelLabel: context.l10n.cancel,
    );
    if (confirmed != true || !mounted) return;

    final controller = ref.read(authControllerProvider.notifier);
    final ok = await controller.sendPasswordResetEmail(email: email);
    if (!mounted) return;

    if (ok) {
      setState(() => _serverError = null);
      showAppSnackBar(context, context.l10n.resetPasswordSent(email));
      return;
    }

    final message = controller.getLocalizedErrorMessage(context.l10n);
    if (message == null) return;
    setState(() => _serverError = message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pendingInvite = ref.watch(pendingInviteCodeProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasKeyboard = bottomInset > 0;
    final horizontalPadding = screenWidth <= 360 ? 16.0 : 24.0;
    final illustrationSize = hasKeyboard
        ? 136.0
        : (screenHeight < 700 ? 196.0 : 224.0);
    const topPadding = 12.0;
    const bottomPadding = 20.0;
    const verticalPad = topPadding + bottomPadding;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final minHeight =
                  (constraints.maxHeight - verticalPad).clamp(0.0, double.infinity);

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
                              // Notion Mascot Illustration: Sam welcoming the user
                              Center(
                                child: MascotIllustration(
                                  assetPath: MascotAssets.welcome,
                                  height: illustrationSize,
                                  width: illustrationSize,
                                  fallbackIcon:
                                      Icons.local_grocery_store_outlined,
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Clean Notion Typography
                              Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 340),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        context.l10n.welcomeTitle,
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.authTitle.copyWith(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        context.l10n.welcomeSubtitle,
                                        textAlign: TextAlign.center,
                                        style:
                                            AppTextStyles.authSubtitle.copyWith(
                                          fontSize: 13,
                                          color: colors.textSecondary,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Invite banner (если приглашён)
                              if (pendingInvite != null) ...[
                                Container(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 7, 4, 7),
                                  decoration: BoxDecoration(
                                    color: colors.notionBlueBg,
                                    borderRadius: AppRadius.smallBorder,
                                    border: Border.all(
                                      color: colors.notionBlue
                                          .withValues(alpha: 0.25),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.card_giftcard_outlined,
                                        size: 16,
                                        color: colors.notionBlue,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 2,
                                          ),
                                          child: Text(
                                            context.l10n.invitedBanner,
                                            style: AppTextStyles.bodySecondary
                                                .copyWith(
                                              fontSize: 12.5,
                                              color: colors.notionBlue,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 44,
                                          minHeight: 44,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        tooltip: context.l10n.closeButton,
                                        splashColor: Colors.transparent,
                                        highlightColor: Colors.transparent,
                                        onPressed: () {
                                          ref
                                              .read(
                                                pendingInviteCodeProvider
                                                    .notifier,
                                              )
                                              .clear();
                                        },
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: colors.notionBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Поля ввода с поддержкой менеджера паролей
                              AutofillGroup(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Поле Email
                                    AppTextField(
                                      key: const ValueKey('auth_email_field'),
                                      controller: _emailController,
                                      focusNode: _emailFocusNode,
                                      enabled: !isLoading,
                                      keyboardType: TextInputType.emailAddress,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          _passwordFocusNode.requestFocus(),
                                      hintText: context.l10n.emailHint,
                                      prefixIcon: Icons.mail_outline_rounded,
                                      validator: (value) {
                                        final input = value?.trim() ?? '';
                                        if (input.isEmpty ||
                                            !_emailRegExp.hasMatch(input)) {
                                          return context.l10n.enterValidEmail;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 10),

                                    // Поле Password
                                    AppTextField(
                                      controller: _passwordController,
                                      focusNode: _passwordFocusNode,
                                      enabled: !isLoading,
                                      obscureText: _obscurePassword,
                                      autofillHints: _isLogin
                                          ? const [AutofillHints.password]
                                          : const [AutofillHints.newPassword],
                                      textInputAction: _isLogin
                                          ? TextInputAction.done
                                          : TextInputAction.next,
                                      onFieldSubmitted: _isLogin
                                          ? (_) => _submit()
                                          : (_) => _nameFocusNode.requestFocus(),
                                      hintText: context.l10n.passwordHint,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      suffixIcon: Focus(
                                        canRequestFocus: false,
                                        descendantsAreFocusable: false,
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 44,
                                            minHeight: 44,
                                          ),
                                          splashColor: Colors.transparent,
                                          highlightColor: Colors.transparent,
                                          tooltip: _obscurePassword
                                              ? context.l10n.showPasswordTooltip
                                              : context
                                                  .l10n.hidePasswordTooltip,
                                          onPressed: () {
                                            setState(
                                              () => _obscurePassword =
                                                  !_obscurePassword,
                                            );
                                          },
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: colors.textTertiary,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.length <
                                                AuthService.minPasswordLength) {
                                          return context.l10n.passwordMinLength(
                                            AuthService.minPasswordLength,
                                          );
                                        }
                                        return null;
                                      },
                                    ),

                                    // Ссылка «Забыли пароль?» в режиме входа
                                    if (_isLogin)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Semantics(
                                            button: true,
                                            label:
                                                context.l10n.forgotPasswordLink,
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minWidth: 44,
                                                minHeight: 44,
                                              ),
                                              child: TextButton(
                                                style: TextButton.styleFrom(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 8,
                                                  ),
                                                  minimumSize:
                                                      const Size(44, 44),
                                                  tapTargetSize:
                                                      MaterialTapTargetSize
                                                          .padded,
                                                ),
                                                onPressed: isLoading
                                                    ? null
                                                    : _handleForgotPassword,
                                                child: Text(
                                                  context
                                                      .l10n.forgotPasswordLink,
                                                  style: AppTextStyles
                                                      .bodySecondary
                                                      .copyWith(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                    color: colors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                    // Поле Display Name (при регистрации)
                                    AnimatedSize(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      curve: Curves.easeInOut,
                                      child: _isLogin
                                          ? const SizedBox.shrink()
                                          : Padding(
                                              padding: const EdgeInsets.only(
                                                top: 10,
                                              ),
                                              child: AppTextField(
                                                controller: _nameController,
                                                focusNode: _nameFocusNode,
                                                enabled: !isLoading,
                                                autofillHints: const [
                                                  AutofillHints.name,
                                                ],
                                                textInputAction:
                                                    TextInputAction.done,
                                                onFieldSubmitted: (_) =>
                                                    _submit(),
                                                hintText: context
                                                    .l10n.displayNameHint,
                                                prefixIcon: Icons
                                                    .person_outline_rounded,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),

                              // Ошибка сервера
                              if (_serverError != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  _serverError!,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.authError.copyWith(
                                    color: colors.error,
                                  ),
                                ),
                                if (!_isLogin &&
                                    ref
                                            .read(authControllerProvider
                                                .notifier)
                                            .errorCode ==
                                        AuthErrorCode.emailAlreadyInUse) ...[
                                  const SizedBox(height: 6),
                                  Semantics(
                                    button: true,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _toggleMode,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minWidth: 44,
                                          minHeight: 44,
                                        ),
                                        child: Center(
                                          child: Text(
                                            context.l10n.signInLink,
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.bodySecondary
                                                .copyWith(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: colors.textPrimary,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor: colors.textPrimary
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],

                              const SizedBox(height: 14),

                              // Фирменная Notion-кнопка CTA (Obsidian)
                              AppButton(
                                label: _isLogin
                                    ? context.l10n.signInButton
                                    : context.l10n.signUpButton,
                                icon: Icons.arrow_forward_rounded,
                                variant: AppButtonVariant.obsidian,
                                isLoading: isLoading,
                                expand: true,
                                onPressed: isLoading ? null : _submit,
                              ),

                              const SizedBox(height: 12),

                              // Переключатель режима (Логин / Регистрация)
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _isLogin
                                        ? context.l10n.noAccountPrompt
                                        : context.l10n.alreadyHaveAccountPrompt,
                                    style: AppTextStyles.bodySecondary.copyWith(
                                      fontSize: 13,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                  Semantics(
                                    button: true,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _toggleMode,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minWidth: 44,
                                          minHeight: 44,
                                        ),
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            child: Text(
                                              _isLogin
                                                  ? context.l10n.signUpLink
                                                  : context.l10n.signInLink,
                                              style: AppTextStyles.bodySecondary
                                                  .copyWith(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: colors.textPrimary,
                                                decoration:
                                                    TextDecoration.underline,
                                                decorationColor: colors
                                                    .textPrimary
                                                    .withValues(alpha: 0.35),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Разделитель «ИЛИ ЧЕРЕЗ»
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: colors.outlineVariant,
                                      height: 1,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      context.l10n.orDivider,
                                      style: AppTextStyles.authDivider.copyWith(
                                        color: colors.textTertiary,
                                        fontSize: 10.5,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: colors.outlineVariant,
                                      height: 1,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // Кнопки соцсетей в компактный ряд
                              Row(
                                children: [
                                  Expanded(
                                    child: SocialAuthButton(
                                      icon: Icons.g_mobiledata,
                                      label: context.l10n.socialProviderGoogle,
                                      onTap: _handleGoogleSignIn,
                                    ),
                                  ),
                                  if (widget.enableAppleSignIn ??
                                      AuthService.isAppleSignInEnabled) ...[
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: SocialAuthButton(
                                        icon: Icons.apple,
                                        label: context.l10n.socialProviderApple,
                                        onTap: _handleAppleSignIn,
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              const SizedBox(height: 14),

                              // Футер
                              Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 320),
                                  child: Text(
                                    context.l10n.termsFooter,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.authFooter.copyWith(
                                      color: colors.textTertiary,
                                      fontSize: 11,
                                      height: 1.38,
                                      letterSpacing: 0,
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
        ),
      ),
    );
  }
}
