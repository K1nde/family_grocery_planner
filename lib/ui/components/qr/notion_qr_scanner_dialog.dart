import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/invite_link_parser.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import '../media/scanner_permission_view.dart';

/// Компактный Notion-диалог для сканирования QR-кода приглашения в семью.
class NotionQrScannerDialog extends StatefulWidget {
  const NotionQrScannerDialog({super.key});

  /// Открывает диалог сканирования и возвращает 6-значный код приглашения, либо `null`.
  static Future<String?> show(BuildContext context) {
    return showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (dialogCtx, anim1, anim2) {
        return const NotionQrScannerDialog();
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<NotionQrScannerDialog> createState() => _NotionQrScannerDialogState();
}

class _NotionQrScannerDialogState extends State<NotionQrScannerDialog>
    with WidgetsBindingObserver {
  late final MobileScannerController _scannerController;
  bool _resolved = false;
  bool _pausedByLifecycle = false;
  String? _invalidError;
  DateTime? _lastInvalidTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scannerController = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _pausedByLifecycle = true;
        unawaited(_scannerController.stop().catchError((Object _) {}));
      case AppLifecycleState.resumed:
        if (_pausedByLifecycle && !_resolved) {
          _pausedByLifecycle = false;
          unawaited(_scannerController.start().catchError((Object _) {}));
        }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_resolved) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.trim().isEmpty) continue;

      final code = InviteLinkParser.extractFromRaw(raw);
      if (code != null) {
        _resolved = true;
        HapticFeedback.mediumImpact();
        if (mounted) {
          Navigator.of(context).pop(code);
        }
        return;
      }

      final now = DateTime.now();
      if (_lastInvalidTime == null ||
          now.difference(_lastInvalidTime!).inSeconds >= 2) {
        _lastInvalidTime = now;
        if (mounted) {
          setState(() {
            _invalidError = context.l10n.invalidQrInviteError;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.sizeOf(context).width * 0.88,
          constraints: const BoxConstraints(maxWidth: 340),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: colors.isDark ? 0.36 : 0.12),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colors.notionPurpleBg,
                      borderRadius: BorderRadius.circular(AppRadius.xs + 1),
                    ),
                    child: Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 16,
                      color: colors.notionPurple,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      context.l10n.scanQrInviteDialogTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<MobileScannerState>(
                    valueListenable: _scannerController,
                    builder: (context, scannerState, _) {
                      final torchOn = scannerState.torchState == TorchState.on;
                      return Tooltip(
                        message: context.l10n.torchTooltip,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onPressed: () {
                            unawaited(
                              _scannerController
                                  .toggleTorch()
                                  .catchError((Object _) {}),
                            );
                          },
                          icon: Icon(
                            torchOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            size: 18,
                            color: torchOn ? colors.primary : colors.textTertiary,
                          ),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: context.l10n.closeButton,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: colors.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Text(
                context.l10n.scanQrInviteDialogHint,
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 12.5,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Видоискатель камеры
              Center(
                child: Container(
                  width: 228,
                  height: 228,
                  decoration: BoxDecoration(
                    color: colors.scannerSurface,
                    borderRadius: AppRadius.buttonBorder,
                    border: Border.all(
                      color: colors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadius.buttonBorder,
                    child: MobileScanner(
                      controller: _scannerController,
                      errorBuilder: (ctx, error) => ScannerCameraErrorView(
                        errorCode: error.errorCode,
                        deniedHint: ctx.l10n.cameraPermissionDeniedQrHint,
                      ),
                      onDetect: _onDetect,
                    ),
                  ),
                ),
              ),

              if (_invalidError != null) ...[
                const SizedBox(height: AppSpacing.sm + 2),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _invalidError!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.authError.copyWith(
                      fontSize: 12,
                      color: colors.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
