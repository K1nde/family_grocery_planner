import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Компактная модальная шторка подтверждения Email через 6-значный код верификации.
class VerifyEmailCodeScreen extends ConsumerStatefulWidget {
  final String? initialEmail;

  const VerifyEmailCodeScreen({super.key, this.initialEmail});

  /// Открывает модальную шторку подтверждения email.
  static Future<bool?> show(
    BuildContext context, {
    String? initialEmail,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => VerifyEmailCodeScreen(initialEmail: initialEmail),
    );
  }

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

    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }

    final controller = ref.read(authControllerProvider.notifier);
    final error = controller.getLocalizedErrorMessage(context.l10n);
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
      final error = ref
          .read(authControllerProvider.notifier)
          .getLocalizedErrorMessage(context.l10n);
      if (error != null) {
        setState(() => _inlineError = error);
      }
    }
  }

  void _onClose() {
    ref.read(authControllerProvider.notifier).cancelPendingRegistration();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pending = ref.read(authControllerProvider.notifier).pendingRegistration;
    final targetEmail =
        widget.initialEmail ?? pending?.email ?? 'example@mail.ru';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isCompact = AppSpacing.isCompact(context);
    final horizontalPadding = AppSpacing.getScreenPadding(context);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              // Верхний индикатор перетаскивания (drag handle)
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),

              // Шапка шторки
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPadding + 4, 10, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.mark_email_read_outlined,
                              size: 18,
                              color: AppColors.primaryShadow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.l10n.verifyEmailTitle,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: isCompact
                                    ? AppFontSizes.body
                                    : AppFontSizes.titleMedium,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _onClose,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),

              // Основное содержимое
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  14,
                  horizontalPadding,
                  8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Подзаголовок с email
                    Text(
                      context.l10n.verifyEmailSubtitle(targetEmail),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authSubtitle.copyWith(
                        fontSize: AppFontSizes.titleMedium,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Лейбл поля ввода
                    Text(
                      context.l10n.enterCodeLabel,
                      style: AppTextStyles.authFieldLabel,
                    ),
                    const SizedBox(height: 6),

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
                        fontSize: AppFontSizes.authTitle,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 10,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: '------',
                        counterText: '',
                        hintStyle: AppTextStyles.headlineMedium.copyWith(
                          fontSize: AppFontSizes.authTitle,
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
                          vertical: 12,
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

                    const SizedBox(height: 8),

                    // Таймер / кнопка повторной отправки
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
                  ],
                ),
              ),

              // Кнопка подтверждения
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  4,
                  horizontalPadding,
                  14,
                ),
                child: SpringyButton(
                  scaleDown: 0.96,
                  onTap: isLoading ? null : _submitCode,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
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
                      child: isLoading
                          ? const Center(
                              child: SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  context.l10n.verifyButton,
                                  style: AppTextStyles.authButtonLabel,
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
