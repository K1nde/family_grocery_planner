import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/controllers/auth_controller.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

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
      barrierDismissible: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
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

class _VerifyEmailCodeScreenState extends ConsumerState<VerifyEmailCodeScreen>
    with WidgetsBindingObserver {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _timer;
  DateTime? _cooldownEndsAt;
  int _secondsRemaining = 60;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focusNode.addListener(_onStateChange);
    _codeController.addListener(_onStateChange);
    _startCountdown();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  void _syncRemainingFromClock() {
    final endsAt = _cooldownEndsAt;
    if (endsAt == null) return;
    final diffMs = endsAt.difference(DateTime.now()).inMilliseconds;
    final nextSeconds = diffMs <= 0 ? 0 : ((diffMs + 999) ~/ 1000);
    if (nextSeconds <= 0) {
      _timer?.cancel();
      if (_secondsRemaining != 0 && mounted) {
        setState(() => _secondsRemaining = 0);
      }
    } else if (nextSeconds != _secondsRemaining && mounted) {
      setState(() => _secondsRemaining = nextSeconds);
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _cooldownEndsAt = DateTime.now().add(const Duration(seconds: 60));
    setState(() {
      _secondsRemaining = 60;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _syncRemainingFromClock();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncRemainingFromClock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _focusNode.removeListener(_onStateChange);
    _codeController.removeListener(_onStateChange);
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _inlineError = context.l10n.enterCodeLabel);
      return;
    }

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
        final double boxHeight =
            (MediaQuery.textScalerOf(context).scale(22) + 26.0)
                .clamp(48.0, 72.0);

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
                alwaysIncludeSemantics: true,
                child: SizedBox(
                  height: boxHeight,
                  child: TextField(
                    controller: _codeController,
                    focusNode: _focusNode,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.verificationCodeFieldLabel,
                      counterText: '',
                    ),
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
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (index) {
                    final digit = index < text.length ? text[index] : '';
                    final isCurrentCell = isFocused && index == text.length;
                    final isFilled = digit.isNotEmpty;

                    final colors = AppThemeColors.of(context);
                    return Container(
                      width: boxWidth,
                      height: boxHeight,
                      decoration: BoxDecoration(
                        color: isCurrentCell || isFilled
                            ? colors.surface
                            : colors.surfaceVariant,
                        borderRadius: AppRadius.smallBorder,
                        border: Border.all(
                          color: isCurrentCell
                              ? colors.textPrimary
                              : (isFilled
                                  ? colors.outline
                                  : colors.outlineVariant),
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
                                  color: colors.textPrimary,
                                ),
                              )
                            : (isCurrentCell
                                ? Container(
                                    width: 1.5,
                                    height: 20,
                                    color: colors.textPrimary,
                                  )
                                : const SizedBox.shrink()),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final pending = ref.read(authControllerProvider.notifier).pendingRegistration;
    final targetEmail = widget.initialEmail ?? pending?.email ?? '';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenWidth = MediaQuery.of(context).size.width;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && result != true) {
          ref.read(authControllerProvider.notifier).cancelPendingRegistration();
        }
      },
      child: Center(
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: SingleChildScrollView(
            physics: const SnappyBouncingScrollPhysics(),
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
              color: colors.surface,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: colors.outlineVariant,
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
                  padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
                  child: Row(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        tooltip: context.l10n.cancel,
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: colors.textPrimary,
                        ),
                        onPressed: _onClose,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: colors.notionBlueBg,
                          borderRadius: AppRadius.smallBorder,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.mark_email_read_outlined,
                            size: 16,
                            color: colors.notionBlue,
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
                            color: colors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),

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
                          color: colors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),


                      // Лейбл поля ввода
                      Text(
                        context.l10n.enterCodeLabel,
                        style: AppTextStyles.authFieldLabel.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // 6 отдельных Notion ячеек ввода OTP
                      _buildOtpBoxes(context),

                      // Ошибка
                      if (_inlineError != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _inlineError!,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.authError.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Таймер / кнопка повторной отправки
                      Center(
                        child: _secondsRemaining > 0
                            ? Text(
                                context.l10n.resendCodeIn(_secondsRemaining),
                                style: AppTextStyles.bodySecondary.copyWith(
                                  color: colors.textTertiary,
                                  fontSize: 13,
                                ),
                              )
                            : TextButton(
                                onPressed: isLoading ? null : _resendCode,
                                style: TextButton.styleFrom(
                                  foregroundColor: colors.notionBlue,
                                ),
                                child: Text(
                                  context.l10n.resendCode,
                                  style: AppTextStyles.authLink.copyWith(
                                    color: colors.notionBlue,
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
                            color: colors.textPrimary,
                            borderRadius: AppRadius.smallBorder,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: isLoading
                              ? Center(
                                  child: SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        colors.surface,
                                      ),
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline_rounded,
                                      color: colors.surface,
                                      size: 18,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        context.l10n.verifyButton,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.authButtonLabel
                                            .copyWith(
                                          color: colors.surface,
                                          fontWeight: FontWeight.w600,
                                        ),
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
    ),
    );
  }
}
