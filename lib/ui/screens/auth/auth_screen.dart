import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/auth_service.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../components/buttons/social_auth_button.dart';
import '../../components/chips/app_segmented_control.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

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
  final _loginInputController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLogin = true;
  AuthMethod _authMethod = AuthMethod.email;
  String? _serverError;

  @override
  void dispose() {
    _loginInputController.dispose();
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

    final email = _loginInputController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    final controller = ref.read(authControllerProvider.notifier);
    debugPrint('👉 [AuthScreen] Calling ${ _isLogin ? "signIn" : "startRegistration" } for email: $email');

    final ok = _isLogin
        ? await controller.signIn(
            email: email,
            password: password,
          )
        : await controller.startRegistration(
            email: email,
            password: password,
            displayName: name,
          );

    debugPrint('👉 [AuthScreen] Auth action result ok = $ok');

    if (!mounted) return;

    if (ok) {
      if (!_isLogin) {
        debugPrint('👉 [AuthScreen] Navigating to /verify-email for $email');
        context.push('/verify-email', extra: email);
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
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pendingInvite = ref.watch(pendingInviteCodeProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final illustrationHeight = screenWidth < 360 ? 140.0 : 180.0;
    final isEmail = _authMethod == AuthMethod.email;

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Center(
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
                    const SizedBox(height: AppSpacing.xs),

                    // Иконка приложения
                    Center(
                      child: Image.asset(
                        'lib/assets/images/app_icon.png',
                        width: 80,
                        height: 80,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: AppRadius.mediumBorder,
                            border: Border.all(color: AppColors.divider),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.divider,
                                offset: Offset(0, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.shopping_cart,
                            size: 40,
                            color: AppColors.primaryShadow,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Иллюстрация
                    ClipRRect(
                      borderRadius: AppRadius.mediumBorder,
                      child: Image.asset(
                        'lib/assets/images/auth_illustration.png',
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

                    const SizedBox(height: AppSpacing.xs),

                    // Заголовки
                    Text(
                      context.l10n.welcomeTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.welcomeSubtitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authSubtitle,
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Переключатель Email / Телефон (слайдер на всю ширину полей ввода)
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
                      onChanged: (method) =>
                          setState(() => _authMethod = method),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Инвайт
                    if (pendingInvite != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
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
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Название поля Email/Phone над полем
                    Text(
                      isEmail ? context.l10n.emailLabel : context.l10n.phoneLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 6),

                    // Поле Email/Phone
                    TextFormField(
                      controller: _loginInputController,
                      keyboardType: isEmail
                          ? TextInputType.emailAddress
                          : TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      style: AppTextStyles.authFieldText,
                      decoration: _buildInputDecoration(
                        hint: isEmail ? context.l10n.emailHint : context.l10n.phoneHint,
                        prefixIcon: isEmail
                            ? Icons.email_outlined
                            : Icons.phone_outlined,
                      ),
                      validator: (value) {
                        final input = value?.trim() ?? '';
                        if (input.isEmpty) {
                          return isEmail
                              ? context.l10n.enterValidEmail
                              : context.l10n.enterValidPhone;
                        }
                        if (isEmail && !_emailRegExp.hasMatch(input)) {
                          return context.l10n.enterValidEmail;
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Название поля Password над полем
                    Text(
                      context.l10n.passwordLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 6),

                    // Поле Password
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: AppTextStyles.authFieldText,
                      decoration: _buildInputDecoration(
                        hint: context.l10n.passwordHint,
                        prefixIcon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? context.l10n.showPasswordTooltip
                              : context.l10n.hidePasswordTooltip,
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textTertiary,
                            size: 20,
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
                    if (!_isLogin) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.l10n.displayNameLabel,
                        style: AppTextStyles.authFieldLabel,
                      ),
                      const SizedBox(height: 6),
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
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(Colors.white),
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
                                    size: 18,
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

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

                    const SizedBox(height: AppSpacing.lg),

                    // Разделитель
                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppColors.divider)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            context.l10n.orDivider,
                            style: AppTextStyles.authDivider,
                          ),
                        ),
                        const Expanded(child: Divider(color: AppColors.divider)),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Кнопки соцсетей
                    SocialAuthButton(
                      icon: Icons.g_mobiledata,
                      label: context.l10n.signInWithGoogle,
                      onTap: () {
                        showAppSnackBar(
                          context,
                          context.l10n.googleAuthLater,
                        );
                      },
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    SocialAuthButton(
                      icon: Icons.apple,
                      label: context.l10n.signInWithApple,
                      onTap: () {
                        showAppSnackBar(
                          context,
                          context.l10n.appleAuthLater,
                        );
                      },
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Футер
                    Text(
                      context.l10n.termsFooter,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authFooter,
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