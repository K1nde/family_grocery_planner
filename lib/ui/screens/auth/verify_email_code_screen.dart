import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../components/app_top_bar.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

class VerifyEmailCodeScreen extends ConsumerStatefulWidget {
  final String? initialEmail;

  const VerifyEmailCodeScreen({super.key, this.initialEmail});

  @override
  ConsumerState<VerifyEmailCodeScreen> createState() =>
      _VerifyEmailCodeScreenState();
}

class _VerifyEmailCodeScreenState extends ConsumerState<VerifyEmailCodeScreen> {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _timer;
  int _secondsRemaining = 60;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = 60;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 1) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        setState(() {
          _secondsRemaining = 0;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    final code = _codeController.text.trim();
    if (code.length != 6) return;

    if (ref.read(authControllerProvider).isLoading) return;

    setState(() => _inlineError = null);

    final ok = await ref
        .read(authControllerProvider.notifier)
        .verifyEmailAndRegister(code);

    if (ok || !mounted) return;

    final controller = ref.read(authControllerProvider.notifier);
    final error = controller.errorMessage;
    if (error != null) {
      setState(() => _inlineError = error);
    }
  }

  Future<void> _resendCode() async {
    if (_secondsRemaining > 0) return;
    if (ref.read(authControllerProvider).isLoading) return;

    setState(() => _inlineError = null);

    final ok = await ref
        .read(authControllerProvider.notifier)
        .resendVerificationCode();

    if (!mounted) return;

    if (ok) {
      showAppSnackBar(context, context.l10n.codeSentSuccess);
      _startCountdown();
    } else {
      final error = ref.read(authControllerProvider.notifier).errorMessage;
      if (error != null) {
        setState(() => _inlineError = error);
      }
    }
  }

  void _changeEmail() {
    ref.read(authControllerProvider.notifier).cancelPendingRegistration();
    context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pending = ref.read(authControllerProvider.notifier).pendingRegistration;
    final targetEmail = widget.initialEmail ?? pending?.email ?? 'example@mail.ru';
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(
          title: context.l10n.verifyEmailTitle,
          onBack: _changeEmail,
        ),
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
                AppSpacing.md,
                AppSpacing.screenPadding,
                bottomInset + AppSpacing.xl,
              ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Иконка
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        color: AppColors.primaryAccent,
                        size: 40,
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Заголовок
                  Text(
                    context.l10n.verifyEmailTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.authTitle,
                  ),

                  const SizedBox(height: AppSpacing.xs),

                  // Подзаголовок с адресом email
                  Text(
                    context.l10n.verifyEmailSubtitle(targetEmail),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.authSubtitle,
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Название поля
                  Text(
                    context.l10n.enterCodeLabel,
                    style: AppTextStyles.authFieldLabel,
                  ),
                  const SizedBox(height: 8),

                  // Поле ввода 6 цифр
                  TextFormField(
                    controller: _codeController,
                    focusNode: _focusNode,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    autofocus: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: AppTextStyles.headlineMedium.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 10,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: '------',
                      counterText: '',
                      hintStyle: AppTextStyles.headlineMedium.copyWith(
                        fontSize: 26,
                        letterSpacing: 10,
                        color: AppColors.textTertiary,
                      ),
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
                        vertical: 14,
                      ),
                    ),
                    onChanged: (value) {
                      if (value.trim().length == 6) {
                        _submitCode();
                      }
                    },
                  ),

                  // Ошибка
                  if (_inlineError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _inlineError!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authError,
                    ),
                  ],

                  const SizedBox(height: AppSpacing.lg),

                  // Кнопка подтверждения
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
                      onPressed: isLoading ? null : _submitCode,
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
                                  context.l10n.verifyButton,
                                  style: AppTextStyles.authButtonLabel,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                const Icon(
                                  Icons.check_circle_outline,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Кнопка повторной отправки с таймером
                  Center(
                    child: _secondsRemaining > 0
                        ? Text(
                            context.l10n.resendCodeIn(_secondsRemaining),
                            style: AppTextStyles.bodySecondary,
                          )
                        : TextButton(
                            onPressed: isLoading ? null : _resendCode,
                            child: Text(
                              context.l10n.resendCode,
                              style: AppTextStyles.authLink,
                            ),
                          ),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // Кнопка «Изменить email»
                  Center(
                    child: TextButton(
                      onPressed: isLoading ? null : _changeEmail,
                      child: Text(
                        context.l10n.changeEmail,
                        style: AppTextStyles.bodySecondary.copyWith(
                          decoration: TextDecoration.underline,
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
}
}
