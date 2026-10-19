import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../../features/auth/data/email_verification_service.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Компактный плавающий диалог подтверждения Email через 6-значный код верификации в стиле Notion.
class VerifyEmailCodeScreen extends ConsumerStatefulWidget {
  final String? initialEmail;

  const VerifyEmailCodeScreen({super.key, this.initialEmail});

  /// Открывает плавающий диалог подтверждения email в стиле Notion.
  static Future<bool?> show(
    BuildContext context, {
    String? initialEmail,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'VerifyEmailCodeDialog',
      barrierColor: Colors.black.withValues(alpha: 0.32),
      transitionDuration: const Duration(milliseconds: 160),
      transitionBuilder: (dialogCtx, anim1, anim2, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim1, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (dialogCtx, anim1, anim2) {
        return VerifyEmailCodeScreen(initialEmail: initialEmail);
      },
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
  String? _debugCode;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onStateChange);
    _codeController.addListener(_onStateChange);
    _startCountdown();
    if (kDebugMode) {
      _loadDebugCode();
    }
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  Future<void> _loadDebugCode() async {
    final pending = ref.read(authControllerProvider.notifier).pendingRegistration;
    final targetEmail = widget.initialEmail ?? pending?.email;
    if (targetEmail != null && targetEmail.isNotEmpty) {
      final code = await EmailVerificationService.getLatestCodeForEmail(targetEmail);
      if (mounted && code != null) {
        setState(() => _debugCode = code);
      }
    }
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
    _focusNode.removeListener(_onStateChange);
    _codeController.removeListener(_onStateChange);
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

  Widget _buildOtpBoxes(BuildContext context) {
    final text = _codeController.text;
    final isFocused = _focusNode.hasFocus;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        const double gap = 8.0;
        final double boxWidth =
            ((availableWidth - (5 * gap)) / 6).clamp(36.0, 44.0);
        const double boxHeight = 48.0;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!_focusNode.hasFocus) {
              _focusNode.requestFocus();
            }
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Invisible text field to receive hardware and virtual keyboard input
              Opacity(
                opacity: 0.0,
                child: SizedBox(
                  height: boxHeight,
                  child: TextField(
                    controller: _codeController,
                    focusNode: _focusNode,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofocus: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (value) {
                      if (value.trim().length == 6) {
                        _submitCode();
                      }
                    },
                  ),
                ),
              ),

              // 6 distinct Notion OTP digit boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  final digit = index < text.length ? text[index] : '';
                  final isCurrentCell = isFocused && index == text.length;
                  final isFilled = digit.isNotEmpty;

                  return Container(
                    width: boxWidth,
                    height: boxHeight,
                    decoration: BoxDecoration(
                      color: isCurrentCell || isFilled
                          ? AppColors.surface
                          : const Color(0xFFF9F9F8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isCurrentCell
                            ? AppColors.textPrimary
                            : (isFilled
                                ? AppColors.outline
                                : AppColors.outlineVariant),
                        width: isCurrentCell ? 1.5 : 1.0,
                      ),
                    ),
                    child: Center(
                      child: digit.isNotEmpty
                          ? Text(
                              digit,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            )
                          : (isCurrentCell
                              ? Container(
                                  width: 1.5,
                                  height: 20,
                                  color: AppColors.textPrimary,
                                )
                              : const SizedBox.shrink()),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pending = ref.read(authControllerProvider.notifier).pendingRegistration;
    final targetEmail =
        widget.initialEmail ?? pending?.email ?? 'example@mail.ru';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenWidth = MediaQuery.of(context).size.width;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            bottomInset > 0 ? bottomInset + 16 : 16,
          ),
          child: Container(
            width: screenWidth * 0.92,
            constraints: const BoxConstraints(maxWidth: 370),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Шапка диалога
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7F3F8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.mark_email_read_outlined,
                                  size: 16,
                                  color: Color(0xFF337EA9),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.l10n.verifyEmailTitle,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: AppColors.textTertiary,
                        ),
                        onPressed: _onClose,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),

                // Основное содержимое диалога
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Подзаголовок с email
                      Text(
                        context.l10n.verifyEmailSubtitle(targetEmail),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authSubtitle.copyWith(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Баннер отладки с кодом в kDebugMode
                      if (kDebugMode && _debugCode != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBF3DB),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFCB912F).withValues(alpha: 0.35),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.bug_report_rounded,
                                size: 16,
                                color: Color(0xFFCB912F),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.l10n.debugCodeBanner(_debugCode!),
                                  style: AppTextStyles.bodySecondary.copyWith(
                                    color: const Color(0xFF8A5A1F),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  _codeController.text = _debugCode!;
                                  _submitCode();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFCB912F)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    context.l10n.pasteAction,
                                    style: AppTextStyles.bodySecondary.copyWith(
                                      color: const Color(0xFF8A5A1F),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Лейбл поля ввода
                      Text(
                        context.l10n.enterCodeLabel,
                        style: AppTextStyles.authFieldLabel.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // 6 отдельных Notion ячеек ввода OTP
                      _buildOtpBoxes(context),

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
                                style: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: 13,
                                ),
                              )
                            : TextButton(
                                onPressed: isLoading ? null : _resendCode,
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF337EA9),
                                ),
                                child: Text(
                                  context.l10n.resendCode,
                                  style: AppTextStyles.authLink.copyWith(
                                    color: const Color(0xFF337EA9),
                                  ),
                                ),
                              ),
                      ),

                      const SizedBox(height: 10),

                      // Кнопка подтверждения
                      SpringyButton(
                        scaleDown: 0.96,
                        onTap: isLoading ? null : _submitCode,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          decoration: BoxDecoration(
                            color: AppColors.textPrimary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: isLoading
                              ? const Center(
                                  child: SizedBox(
                                    height: 18,
                                    width: 18,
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
                                      Icons.check_circle_outline_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      context.l10n.verifyButton,
                                      style: AppTextStyles.authButtonLabel.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
