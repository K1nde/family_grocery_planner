import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../components/buttons/app_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/fields/app_text_field.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/auth_service.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../theme/app_spacing.dart';
import '../../../features/auth/controllers/auth_controller.dart';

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
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLogin = true;

  /// Серверная ошибка (неверный пароль, email занят и т.д.).
  /// Сетевые ошибки показываются через snackbar.
  String? _serverError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Защита от двойного тапа, даже если AppButton сам не блокируется.
    if (ref.read(authControllerProvider).isLoading) return;

      // Сбрасываем серверную ошибку при НОВОЙ попытке,
      // ДО валидации — иначе она «зависнет» от прошлой попытки.
    if (_serverError != null) {
      setState(() => _serverError = null);
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _serverError = null);

    final controller = ref.read(authControllerProvider.notifier);

    final ok = _isLogin
        ? await controller.signIn(
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await controller.signUp(
            email: _emailController.text,
            password: _passwordController.text,
            displayName: _nameController.text,
          );

    // Успех: ничего не делаем — go_router сам сделает редирект.
    if (ok || !mounted) return;

    final message = controller.errorMessage;
    if (message == null) return;

    // По UX_FLOWS: сетевые ошибки — toast/banner, остальные — inline.
    if (message == 'No internet connection. Try again.') {
      showAppSnackBar(context, message);
    } else {
      setState(() => _serverError = message);
    }
  }

  void _toggleMode() {
    if (ref.read(authControllerProvider).isLoading) return;
    setState(() {
      _isLogin = !_isLogin;
      _serverError = null; // ошибка прошлого режима больше не актуальна
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pendingInvite = ref.watch(pendingInviteCodeProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Family Shopping Planner',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // UX_FLOWS flow 2: если неавторизованный пользователь
                    // пришёл по invite link, показываем приглашение.
                    if (pendingInvite != null) ...[
                      Text(
                        "You've been invited to join a family.\n"
                        'Create an account or log in to continue.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    AppTextField(
                      label: 'Email',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty || !_emailRegExp.hasMatch(email)) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Password',
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      suffix: IconButton(
                        onPressed: () {
                          setState(
                            () => _obscurePassword = !_obscurePassword,
                          );
                        },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.length < AuthService.minPasswordLength) {
                          return 'Password must be at least '
                              '${AuthService.minPasswordLength} characters';
                        }
                        return null;
                      },
                    ),

                    // Display Name — только при регистрации (опционально,
                    // чтобы участники семьи видели, кто добавил товар).
                    if (!_isLogin) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Display Name (optional)',
                        controller: _nameController,
                        textInputAction: TextInputAction.done,
                      ),
                    ],

                    // Серверная ошибка (Incorrect email or password,
                    // This email is already registered и т.д.).
                    if (_serverError != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        _serverError!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: _isLogin ? 'Log In' : 'Create Account',
                      isLoading: isLoading,
                      onPressed: _submit,
                      expand: true,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      variant: AppButtonVariant.text,
                      label: _isLogin
                          ? 'Need an account? Sign Up'
                          : 'Have an account? Log In',
                      onPressed: _toggleMode,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}