import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/auth_exception.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/auth_service.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../components/buttons/social_auth_button.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'verify_email_code_screen.dart';

enum AuthMethod { email, phone }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLogin = true;
  AuthMethod _authMethod = AuthMethod.email;
  String? _serverError;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    debugPrint('👉 [AuthScreen] _submit called. _isLogin = $_isLogin, authMethod = $_authMethod');

    if (ref.read(authControllerProvider).isLoading) {
      debugPrint('👉 [AuthScreen] Already loading, skipping submit.');
      return;
    }

    if (_serverError != null) {
      setState(() => _serverError = null);
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    debugPrint('👉 [AuthScreen] Form validate result: $isValid');
    if (!isValid) return;

    setState(() => _serverError = null);

    final emailOrPhone = _authMethod == AuthMethod.email
        ? _emailController.text.trim()
        : _phoneController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    final controller = ref.read(authControllerProvider.notifier);
    debugPrint('👉 [AuthScreen] Calling ${_isLogin ? "signIn" : "startRegistration"} for login: $emailOrPhone');

    final ok = _isLogin
        ? await controller.signIn(
            email: emailOrPhone,
            password: password,
          )
        : await controller.startRegistration(
            email: emailOrPhone,
            password: password,
            displayName: name,
          );

    debugPrint('👉 [AuthScreen] Auth action result ok = $ok');

    if (!mounted) return;

    if (ok) {
      if (!_isLogin) {
        debugPrint('👉 [AuthScreen] Showing /verify-email dialog for $emailOrPhone');
        await VerifyEmailCodeScreen.show(context, initialEmail: emailOrPhone);
      }
      return;
    }

    final message = controller.getLocalizedErrorMessage(context.l10n);
    debugPrint('👉 [AuthScreen] Auth failed with message: $message');
    if (message == null) return;

    showAppSnackBar(context, message);
    setState(() => _serverError = message);
  }

  void _toggleMode() {
    if (ref.read(authControllerProvider).isLoading) return;
    setState(() {
      _isLogin = !_isLogin;
      _serverError = null;
    });
  }

  void _onMethodChanged(AuthMethod method) {
    if (_authMethod == method) return;
    setState(() {
      _authMethod = method;
      _serverError = null;
    });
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
        vertical: 11,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pendingInvite = ref.watch(pendingInviteCodeProvider);
    final isEmail = _authMethod == AuthMethod.email;
    final horizontalPadding = AppSpacing.getScreenPadding(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                16,
                horizontalPadding,
                bottomInset > 0 ? bottomInset + 16 : 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 12),

                      // Notion-style Document Header Icon
                      Center(
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F3F8), // Notion pastel blue
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF337EA9).withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.local_grocery_store_outlined,
                              size: 26,
                              color: Color(0xFF337EA9),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Clean Notion Typography
                      Text(
                        context.l10n.welcomeTitle,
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
                        context.l10n.welcomeSubtitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authSubtitle.copyWith(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Segmented Control (Email / Телефон)
                      AppSegmentedControl<AuthMethod>(
                        selectedValue: _authMethod,
                        items: [
                          AppSegmentItem(
                            value: AuthMethod.email,
                            label: context.l10n.emailTab,
                            icon: Icons.mail_outline_rounded,
                          ),
                          AppSegmentItem(
                            value: AuthMethod.phone,
                            label: context.l10n.phoneTab,
                            icon: Icons.phone_android_outlined,
                          ),
                        ],
                        onChanged: _onMethodChanged,
                      ),
                      const SizedBox(height: 14),

                      // Invite banner (если приглашён)
                      if (pendingInvite != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F3F8),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF337EA9).withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.card_giftcard_outlined,
                                size: 16,
                                color: Color(0xFF337EA9),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.l10n.invitedBanner,
                                  style: AppTextStyles.bodySecondary.copyWith(
                                    fontSize: 12.5,
                                    color: const Color(0xFF205D80),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Название поля Email/Phone
                      Text(
                        isEmail
                            ? context.l10n.emailLabel
                            : context.l10n.phoneLabel,
                        style: AppTextStyles.authFieldLabel.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Поле Email/Phone
                      if (isEmail)
                        TextFormField(
                          key: const ValueKey('auth_email_field'),
                          controller: _emailController,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          style: AppTextStyles.authFieldText,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.emailHint,
                            prefixIcon: Icons.mail_outline_rounded,
                          ),
                          validator: (value) {
                            final input = value?.trim() ?? '';
                            if (input.isEmpty) {
                              return context.l10n.enterValidEmail;
                            }
                            if (!_emailRegExp.hasMatch(input)) {
                              return context.l10n.enterValidEmail;
                            }
                            return null;
                          },
                        )
                      else
                        TextFormField(
                          key: const ValueKey('auth_phone_field'),
                          controller: _phoneController,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          style: AppTextStyles.authFieldText,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.phoneHint,
                            prefixIcon: Icons.phone_outlined,
                          ),
                          validator: (value) {
                            final input = value?.trim() ?? '';
                            if (input.isEmpty) {
                              return context.l10n.enterValidPhone;
                            }
                            return null;
                          },
                        ),
                      const SizedBox(height: 10),

                      // Название поля Password
                      Text(
                        context.l10n.passwordLabel,
                        style: AppTextStyles.authFieldLabel.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Поле Password
                      TextFormField(
                        controller: _passwordController,
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        obscureText: _obscurePassword,
                        style: AppTextStyles.authFieldText,
                        decoration: _buildInputDecoration(
                          hint: context.l10n.passwordHint,
                          prefixIcon: Icons.lock_outline_rounded,
                          suffixIcon: IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: _obscurePassword
                                ? context.l10n.showPasswordTooltip
                                : context.l10n.hidePasswordTooltip,
                            onPressed: () {
                              setState(
                                () => _obscurePassword = !_obscurePassword,
                              );
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textTertiary,
                              size: 18,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.length < AuthService.minPasswordLength) {
                            return context.l10n.passwordMinLength(
                              AuthService.minPasswordLength,
                            );
                          }
                          return null;
                        },
                      ),

                      // Поле Display Name (при регистрации)
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        child: _isLogin
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 10),
                                  Text(
                                    context.l10n.displayNameLabel,
                                    style: AppTextStyles.authFieldLabel.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  TextFormField(
                                    controller: _nameController,
                                    onTapOutside: (_) =>
                                        FocusManager.instance.primaryFocus?.unfocus(),
                                    textInputAction: TextInputAction.done,
                                    style: AppTextStyles.authFieldText,
                                    decoration: _buildInputDecoration(
                                      hint: context.l10n.displayNameHint,
                                      prefixIcon: Icons.person_outline_rounded,
                                    ),
                                  ),
                                ],
                              ),
                      ),

                      // Ошибка сервера
                      if (_serverError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _serverError!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.authError,
                        ),
                        if (!_isLogin &&
                            ref.read(authControllerProvider.notifier).errorCode ==
                                AuthErrorCode.emailAlreadyInUse) ...[
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: _toggleMode,
                            child: Text(
                              context.l10n.signInLink,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySecondary.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                decoration: TextDecoration.underline,
                                decorationColor:
                                    AppColors.textPrimary.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        ],
                      ],

                      const SizedBox(height: 14),

                      // Фирменная Notion-кнопка CTA (Obsidian)
                      SpringyButton(
                        scaleDown: 0.97,
                        onTap: isLoading ? null : _submit,
                        child: Container(
                          height: 44,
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
                                        _isLogin
                                            ? context.l10n.signInButton
                                            : context.l10n.signUpButton,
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

                      const SizedBox(height: 12),

                      // Переключатель режима (Логин / Регистрация)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isLogin
                                ? context.l10n.noAccountPrompt
                                : context.l10n.alreadyHaveAccountPrompt,
                            style: AppTextStyles.bodySecondary.copyWith(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          GestureDetector(
                            onTap: _toggleMode,
                            child: Text(
                              _isLogin
                                  ? context.l10n.signUpLink
                                  : context.l10n.signInLink,
                              style: AppTextStyles.bodySecondary.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.textPrimary.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Разделитель «ИЛИ ЧЕРЕЗ»
                      Row(
                        children: [
                          const Expanded(
                            child: Divider(
                              color: AppColors.outlineVariant,
                              height: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              context.l10n.orDivider,
                              style: AppTextStyles.authDivider.copyWith(
                                fontSize: 10.5,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const Expanded(
                            child: Divider(
                              color: AppColors.outlineVariant,
                              height: 1,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Кнопки соцсетей в компактный ряд
                      Row(
                        children: [
                          Expanded(
                            child: SocialAuthButton(
                              icon: Icons.g_mobiledata,
                              label: 'Google',
                              onTap: () {
                                showAppSnackBar(
                                  context,
                                  context.l10n.googleAuthLater,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SocialAuthButton(
                              icon: Icons.apple,
                              label: 'Apple',
                              onTap: () {
                                showAppSnackBar(
                                  context,
                                  context.l10n.appleAuthLater,
                                );
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Футер
                      Text(
                        context.l10n.termsFooter,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authFooter.copyWith(
                          fontSize: 10.5,
                          height: 1.4,
                        ),
                      ),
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