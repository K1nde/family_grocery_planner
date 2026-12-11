import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/app_settings_launcher.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Compact camera permission / availability fallback rendered inside
/// `MobileScanner.errorBuilder`.
class ScannerCameraErrorView extends StatelessWidget {
  const ScannerCameraErrorView({
    super.key,
    required this.errorCode,
    required this.deniedHint,
    this.compact = false,
  });

  final MobileScannerErrorCode errorCode;
  final String deniedHint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final isDenied = errorCode == MobileScannerErrorCode.permissionDenied;

    return ColoredBox(
      color: colors.scannerSurface,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: compact ? 10 : 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDenied
                    ? Icons.no_photography_outlined
                    : Icons.videocam_off_outlined,
                color: Colors.white70,
                size: compact ? 22 : 28,
              ),
              SizedBox(height: compact ? 4 : 8),
              Text(
                isDenied
                    ? context.l10n.cameraPermissionDeniedTitle
                    : context.l10n.cameraUnavailableError,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: compact ? 12.5 : 13.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                deniedHint,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  color: Colors.white70,
                  fontSize: compact ? 11 : 12,
                  height: 1.3,
                ),
              ),
              if (isDenied) ...[
                SizedBox(height: compact ? 6 : 12),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 14,
                      vertical: compact ? 4 : 8,
                    ),
                    minimumSize: Size(44, compact ? 32 : 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.smallBorder,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                  onPressed: AppSettingsLauncher.openAppSettings,
                  icon: Icon(
                    Icons.settings_outlined,
                    size: compact ? 14 : 16,
                    color: Colors.white,
                  ),
                  label: Text(
                    context.l10n.openSettingsAction,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: compact ? 11.5 : 12.5,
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
