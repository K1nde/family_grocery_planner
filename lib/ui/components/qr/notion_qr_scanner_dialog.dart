import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/invite_link_parser.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Компактный Notion-диалог для сканирования QR-кода приглашения в семью.
class NotionQrScannerDialog extends StatefulWidget {
  const NotionQrScannerDialog({super.key});

  /// Открывает диалог сканирования и возвращает 6-значный код приглашения, либо `null`.
  static Future<String?> show(BuildContext context) {
    return showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'ScanQrInviteDialog',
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
    with SingleTickerProviderStateMixin {
  late final MobileScannerController _scannerController;
  late final AnimationController _laserController;
  bool _resolved = false;
  String? _invalidError;
  DateTime? _lastInvalidTime;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _laserController.dispose();
    _scannerController.dispose();
    super.dispose();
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
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          constraints: const BoxConstraints(maxWidth: 340),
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
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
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
                      color: const Color(0xFFF7EDF8),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 16,
                      color: Color(0xFF9065B0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.scanQrInviteDialogTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  InkWell(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                context.l10n.scanQrInviteDialogHint,
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              // Видоискатель камеры
              Center(
                child: Container(
                  width: 228,
                  height: 228,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2022),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Stack(
                      children: [
                        MobileScanner(
                          controller: _scannerController,
                          onDetect: _onDetect,
                        ),
                        Center(
                          child: Container(
                            width: 148,
                            height: 148,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        AnimatedBuilder(
                          animation: _laserController,
                          builder: (context, _) {
                            return Positioned(
                              top: 38 + _laserController.value * 148,
                              left: 44,
                              right: 44,
                              child: Container(
                                height: 1.5,
                                color: const Color(0xFF9065B0),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (_invalidError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _invalidError!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authError.copyWith(fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
