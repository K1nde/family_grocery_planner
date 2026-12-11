import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/security/screen_privacy_service.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Obscures sensitive invite UI (codes and QR codes) when the app moves into
/// an inactive, hidden, or paused lifecycle state (e.g. app switcher preview)
/// and acquires platform-level capture protection while mounted.
class ScreenPrivacyGuard extends StatefulWidget {
  const ScreenPrivacyGuard({
    super.key,
    required this.child,
  });

  static const Key veilKey = ValueKey<String>('screen_privacy_veil');

  final Widget child;

  @override
  State<ScreenPrivacyGuard> createState() => _ScreenPrivacyGuardState();
}

class _ScreenPrivacyGuardState extends State<ScreenPrivacyGuard>
    with WidgetsBindingObserver {
  bool _isObscured = false;

  @override
  void initState() {
    super.initState();
    _isObscured = _shouldObscure(WidgetsBinding.instance.lifecycleState);
    WidgetsBinding.instance.addObserver(this);
    ScreenPrivacyService.acquire();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ScreenPrivacyService.release();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final obscured = _shouldObscure(state);
    if (obscured != _isObscured && mounted) {
      setState(() {
        _isObscured = obscured;
      });
    }
  }

  static bool _shouldObscure(AppLifecycleState? state) {
    return state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_isObscured)
          const Positioned.fill(
            child: _PrivacyVeil(key: ScreenPrivacyGuard.veilKey),
          ),
      ],
    );
  }
}

class _PrivacyVeil extends StatelessWidget {
  const _PrivacyVeil({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return AbsorbPointer(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: ColoredBox(
            color: colors.background.withValues(alpha: 0.94),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 280),
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadius.mediumBorder,
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 28,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        context.l10n.invitePrivacyHiddenTitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.authFieldLabel.copyWith(
                          color: colors.textPrimary,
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
    );
  }
}
