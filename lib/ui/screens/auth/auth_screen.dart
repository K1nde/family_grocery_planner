import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/auth_service.dart';
import '../../../features/auth/providers/pending_invite_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

// Цвет фона экрана и полей ввода (из макета)
const Color _kScreenBackground = Color(0xFFF6F7F9);

// Цвет тени зелёной кнопки «Войти»
const Color _kPrimaryShadow = Color(0xFF439F01);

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
  bool _isEmailTab = true;

  String? _serverError;

  @override
  void dispose() {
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

    if (ok || !mounted) return;

    final message = controller.errorMessage;
    if (message == null) return;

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
      _serverError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pendingInvite = ref.watch(pendingInviteCodeProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    // Адаптивная высота иллюстрации: меньше на узких экранах
    final illustrationHeight = screenWidth < 360 ? 140.0 : 180.0;

    return Scaffold(
      backgroundColor: _kScreenBackground,
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            // ✅ Компактные отступы по краям
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.sm,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Небольшой отступ сверху (иконка близко к краю)
                    const SizedBox(height: 3),

                    // ── ИКОНКА ПРИЛОЖЕНИЯ ───────────────────────────────
                    Center(
                      child: Image.asset(
                        'lib/assets/images/app_icon.png',
                        width: 80,
                        height: 80,
                        errorBuilder: (_, __, ___) => Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.shopping_cart,
                            size: 40,
                            color: _kPrimaryShadow,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md), // было lg

                    // ── ИЛЛЮСТРАЦИЯ ─────────────────────────────────────
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        'lib/assets/images/auth_illustration.png',
                        width: double.infinity,
                        height: illustrationHeight,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                          height: illustrationHeight,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(Icons.image_outlined,
                                size: 48, color: Color(0xFFD1D5DB)),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xs), // было xl

                    // ── ЗАГОЛОВОК ───────────────────────────────────────
                    const Text(
                      'Добро пожаловать!',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authTitle,
                    ),

                    const SizedBox(height: 4), // было sm (8)

                    // ── ПОДЗАГОЛОВОК ────────────────────────────────────
                    const Text(
                      'Начните планировать покупки вместе с семьёй уже сегодня',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authFieldLabel,
                    ),

                    const SizedBox(height: AppSpacing.lg), // было xl

                    // Сегментированный контроль EMAIL / ТЕЛЕФОН
Container(
  decoration: BoxDecoration(
    color: const Color(0xFFEAECEF),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Row(
    children: [
      Expanded(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => _isEmailTab = true),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 50),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _isEmailTab ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _isEmailTab
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                'EMAIL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  letterSpacing: 0.5,
                  color: _isEmailTab
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF9CA3AF),
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => _isEmailTab = false),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 50),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: !_isEmailTab ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: !_isEmailTab
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                'ТЕЛЕФОН',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  letterSpacing: 0.5,
                  color: !_isEmailTab
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF9CA3AF),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
),

                    const SizedBox(height: AppSpacing.md), // было lg

                    // ─── ПРИГЛАШЕНИЕ (если есть) ─────────────────────────
                    if (pendingInvite != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: _kPrimaryShadow.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          "You've been invited to join a family. "
                          'Create an account or log in to continue.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.authInvite,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // ── ПОЛЕ EMAIL / ТЕЛЕФОН ────────────────────────────
                    TextFormField(
                      controller: _emailController,
                      keyboardType: _isEmailTab
                          ? TextInputType.emailAddress
                          : TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      style: AppTextStyles.authFieldText,
                      decoration: InputDecoration(
                        labelText: _isEmailTab ? 'Email' : 'Phone',
                        labelStyle: AppTextStyles.authFieldLabel,
                        hintText:
                            _isEmailTab ? 'example@mail.ru' : '+1 (555) 123-4567',
                        hintStyle: AppTextStyles.authFieldHint,
                        prefixIcon: Icon(
                          _isEmailTab ? Icons.email_outlined : Icons.phone_outlined,
                          color: const Color(0xFF9CA3AF),
                          size: 20,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _kPrimaryShadow),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
                      ),
                      validator: (value) {
                        final input = value?.trim() ?? '';
                        if (input.isEmpty) {
                          return _isEmailTab
                              ? 'Enter a valid email address'
                              : 'Enter a valid phone number';
                        }
                        if (_isEmailTab && !_emailRegExp.hasMatch(input)) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: AppSpacing.md), // было lg

                    // ─── ПОЛЕ ПАРОЛЬ ─────────────────────────────────────
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: AppTextStyles.authFieldText,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        labelStyle: AppTextStyles.authFieldLabel,
                        hintText: 'Минимум 8 символов',
                        hintStyle: AppTextStyles.authFieldHint,
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: Color(0xFF9CA3AF),
                          size: 20,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: const Color(0xFF9CA3AF),
                            size: 20,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _kPrimaryShadow),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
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

                    // ─── ИМЯ (только при регистрации) ────────────────────
                    if (!_isLogin) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.done,
                        style: AppTextStyles.authFieldText,
                        decoration: InputDecoration(
                          labelText: 'Display Name (optional)',
                          labelStyle: AppTextStyles.authFieldLabel,
                          hintText: 'How others will see you',
                          hintStyle: AppTextStyles.authFieldHint,
                          prefixIcon: const Icon(
                            Icons.person_outline,
                            color: Color(0xFF9CA3AF),
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _kPrimaryShadow),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],

                    // ─── ОШИБКА СЕРВЕРА ──────────────────────────────────
                    if (_serverError != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _serverError!,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authError,
                      ),
                    ],

                    const SizedBox(height: AppSpacing.lg), // было xl

                    // ─── КНОПКА «ВОЙТИ» ──────────────────────────────────
                    Container(
                      height: 50, // было 52
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: _kPrimaryShadow,
                            offset: Offset(0, 4),
                            blurRadius: 0,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5FD63C),
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.zero,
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
                                    _isLogin ? 'Войти' : 'Создать аккаунт',
                                    style: AppTextStyles.authButtonLabel,
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.arrow_forward,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md), // было lg

                    // ─── ССЫЛКА «НЕТ АККАУНТА?» ──────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isLogin ? 'Нет аккаунта? ' : 'Уже есть аккаунт? ',
                          style: AppTextStyles.authLinkLabel,
                        ),
                        GestureDetector(
                          onTap: _toggleMode,
                          child: Text(
                            _isLogin ? 'Зарегистрироваться' : 'Войти',
                            style: AppTextStyles.authLink,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg), // было xl

                    // ─── РАЗДЕЛИТЕЛЬ «ИЛИ ЧЕРЕЗ» ─────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            color: const Color(0xFFE5E7EB),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'ИЛИ ЧЕРЕЗ',
                            style: AppTextStyles.authDivider,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            color: const Color(0xFFE5E7EB),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.md), // было lg

                    // ─── КНОПКА GOOGLE ───────────────────────────────────
                    _buildSocialButton(
                      icon: Icons.g_mobiledata,
                      label: 'Войти через Google',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Вход через Google будет доступен позже'),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: AppSpacing.sm), // было md

                    // ─── КНОПКА GITHUB ───────────────────────────────────
                    _buildSocialButton(
                      icon: Icons.code,
                      label: 'Войти через GitHub',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Вход через GitHub будет доступен позже'),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: AppSpacing.lg), // было xl

                    // ─── ФУТЕР ───────────────────────────────────────────
                    const Text(
                      'НАЖИМАЯ «ВОЙТИ», ВЫ СОГЛАШАЕТЕСЬ С НАШИМИ УСЛОВИЯМИ '
                      'ИСПОЛЬЗОВАНИЯ И ПОЛИТИКОЙ КОНФИДЕНЦИАЛЬНОСТИ',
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
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 48, // было 52
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            offset: const Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: const Color(0xFF374151)),
                const SizedBox(width: 8),
                Text(label, style: AppTextStyles.authSocialButton),
              ],
            ),
          ),
        ),
      ),
    );
  }
}