import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/network/sync_status_provider.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Компактный Notion-индикатор состояния сети и синхронизации.
///
/// Скрывается при [SyncStatus.synced] и плавно появляется в состоянии
/// [SyncStatus.offline] («Нет сети · изменения сохранены») или
/// [SyncStatus.syncing] («Синхронизация изменений…»).
class SyncStatusBanner extends ConsumerWidget {
  /// Позволяет переопределить отображаемый статус (например, в тестах).
  final SyncStatus? statusOverride;

  const SyncStatusBanner({
    super.key,
    this.statusOverride,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppThemeColors.of(context);
    final SyncStatus status = statusOverride ?? ref.watch(syncStatusProvider);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: switch (status) {
          SyncStatus.synced => const SizedBox.shrink(
              key: ValueKey('sync_status_synced'),
            ),
          SyncStatus.offline => _SyncStatusCallout(
              key: const ValueKey('sync_status_offline'),
              backgroundColor: colors.notionYellowBg.withValues(alpha: 0.8),
              borderColor: colors.warning.withValues(alpha: 0.28),
              textColor: colors.warning,
              leading: Icon(
                Icons.cloud_off_rounded,
                size: 15,
                color: colors.warning,
              ),
              message: context.l10n.offlineSyncStatus,
            ),
          SyncStatus.syncing => _SyncStatusCallout(
              key: const ValueKey('sync_status_syncing'),
              backgroundColor: colors.surfaceVariant,
              borderColor: colors.outlineVariant,
              textColor: colors.textSecondary,
              leading: SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colors.textSecondary,
                  ),
                ),
              ),
              message: context.l10n.syncingStatus,
            ),
        },
      ),
    );
  }
}

class _SyncStatusCallout extends StatelessWidget {
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final Widget leading;
  final String message;

  const _SyncStatusCallout({
    super.key,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.leading,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: message,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          8,
          AppSpacing.screenPadding,
          2,
        ),
        child: ExcludeSemantics(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: AppRadius.smallBorder,
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    message,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
