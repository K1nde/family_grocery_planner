import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/auth_service.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../components/buttons/social_auth_button.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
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
        debugPrint('👉 [AuthScreen] Showing /verify-email bottom sheet for $emailOrPhone');
        await VerifyEmailCodeScreen.show(context, initialEmail: emailOrPhone);
      }
      return;
    }

    final message = controller.errorMessage;
    debugPrint('👉 [AuthScreen] Auth failed with message: $message');
    if (message == null) return;

    if (message == 'No internet connection. Try again.') {
      showAppSnackBar(context, context.l10n.noInternetError);
    } else {
      showAppSnackBar(context, message);
      setState(() => _serverError = message);
    }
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
      hintStyle: AppTextStyles.authFieldHint,
      prefixIcon: Icon(prefixIcon, color: AppColors.textTertiary, size: 18),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.background,
      isDense: true,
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
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 8,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pendingInvite = ref.watch(pendingInviteCodeProvider);
    final isEmail = _authMethod == AuthMethod.email;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = AppSpacing.getScreenPadding(context);
    final isCompact = screenWidth <= 360 || screenHeight < 680;
    final illustrationHeight = isCompact ? 96.0 : 120.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              physics: keyboardOpen
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                4,
                horizontalPadding,
                8,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Иллюстрация
                      Center(
                        child: ClipRRect(
                          borderRadius: AppRadius.mediumBorder,
                          child: Image.asset(
                            'lib/assets/images/auth_illustration.png',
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
                                  size: 40,
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Заголовки
                      Text(
                        context.l10n.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.welcomeSubtitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authSubtitle,
                      ),
                      const SizedBox(height: 6),

                      // Переключатель Email / Телефон
                      AppSegmentedControl<AuthMethod>(
                        selectedValue: _authMethod,
                        items: [
                          AppSegmentItem(
                            value: AuthMethod.email,
                            label: context.l10n.emailTab,
                            icon: Icons.email_outlined,
                          ),
                          AppSegmentItem(
                            value: AuthMethod.phone,
                            label: context.l10n.phoneTab,
                            icon: Icons.phone_android_outlined,
                          ),
                        ],
                        onChanged: _onMethodChanged,
                      ),
                      const SizedBox(height: 6),

                      // Инвайт (если есть)
                      if (pendingInvite != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryShadow.withValues(alpha: 0.1),
                            borderRadius: AppRadius.mediumBorder,
                          ),
                          child: Text(
                            context.l10n.invitedBanner,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.authInvite,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],

                      // Название поля Email/Phone над полем
                      Text(
                        isEmail ? context.l10n.emailLabel : context.l10n.phoneLabel,
                        style: AppTextStyles.authFieldLabel,
                      ),
                      const SizedBox(height: 3),

                      // Поле Email/Phone (раздельные контроллеры для чистоты ввода)
                      if (isEmail)
                        TextFormField(
                          key: const ValueKey('auth_email_field'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          style: AppTextStyles.authFieldText,
                          decoration: _buildInputDecoration(
                            hint: context.l10n.emailHint,
                            prefixIcon: Icons.email_outlined,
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
                      const SizedBox(height: 5),

                      // Название поля Password над полем
                      Text(
                        context.l10n.passwordLabel,
                        style: AppTextStyles.authFieldLabel,
                      ),
                      const SizedBox(height: 3),

                      // Поле Password (всегда на своем месте)
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: AppTextStyles.authFieldText,
                        decoration: _buildInputDecoration(
                          hint: context.l10n.passwordHint,
                          prefixIcon: Icons.lock_outline,
                          suffixIcon: IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: _obscurePassword
                                ? context.l10n.showPasswordTooltip
                                : context.l10n.hidePasswordTooltip,
                            onPressed: () {
                              setState(
                                  () => _obscurePassword = !_obscurePassword);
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

                      // Поле Display Name (при регистрации плавно появляется ниже, толкая нижнюю часть вниз)
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        child: _isLogin
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 5),
                                  Text(
                                    context.l10n.displayNameLabel,
                                    style: AppTextStyles.authFieldLabel,
                                  ),
                                  const SizedBox(height: 3),
                                  TextFormField(
                                    controller: _nameController,
                                    textInputAction: TextInputAction.done,
                                    style: AppTextStyles.authFieldText,
                                    decoration: _buildInputDecoration(
                                      hint: context.l10n.displayNameHint,
                                      prefixIcon: Icons.person_outline,
                                    ),
                                  ),
                                ],
                              ),
                      ),

                      // Ошибка сервера
                      if (_serverError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _serverError!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.authError,
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Фирменная 3D-кнопка CTA с анимацией нажатия SpringyButton
                      SpringyButton(
                        scaleDown: 0.96,
                        onTap: isLoading ? null : _submit,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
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
                          child: Container(
                            decoration: const BoxDecoration(
                              color: AppColors.primaryAccent,
                              borderRadius: AppRadius.mediumBorder,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                                          style: AppTextStyles.authButtonLabel,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        const Icon(
                                          Icons.arrow_forward,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // Переключатель режима (Логин / Регистрация)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isLogin
                                ? context.l10n.noAccountPrompt
                                : context.l10n.alreadyHaveAccountPrompt,
                            style: AppTextStyles.authLinkLabel,
                          ),
                          GestureDetector(
                            onTap: _toggleMode,
                            child: Text(
                              _isLogin
                                  ? context.l10n.signUpLink
                                  : context.l10n.signInLink,
                              style: AppTextStyles.authLink,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      // Разделитель «ИЛИ ЧЕРЕЗ»
                      Row(
                        children: [
                          const Expanded(
                            child: Divider(color: AppColors.divider),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              context.l10n.orDivider,
                              style: AppTextStyles.authDivider,
                            ),
                          ),
                          const Expanded(
                            child: Divider(color: AppColors.divider),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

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

                      const SizedBox(height: 6),

                      // Футер
                      Text(
                        context.l10n.termsFooter,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authFooter,
                      ),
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