import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../components/popovers/notion_anchored_popover.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

class _ThemeOption {
  const _ThemeOption({
    required this.mode,
    required this.title,
    required this.description,
    required this.icon,
  });

  final ThemeMode mode;
  final String title;
  final String description;
  final IconData icon;
}

/// Лёгкий поповер выбора темы оформления в стиле Notion.
void showThemePickerSheet(
  BuildContext context,
  WidgetRef ref, {
  GlobalKey? anchorKey,
}) {
  final overlayState = Overlay.maybeOf(context, rootOverlay: true);
  final anchorContext = anchorKey?.currentContext;
  if (anchorKey != null && anchorContext != null && overlayState != null) {
    unawaited(
      showNotionAnchoredOverlay(
        context: context,
        anchorKey: anchorKey,
        width: 248.0,
        alignRight: true,
        builder: (popoverCtx, maxHeight, close) => _buildThemePopoverCard(
          onClose: close,
          maxHeight: maxHeight,
        ),
      ),
    );
    return;
  }

  final colors = AppThemeColors.of(context);
  final renderBox = anchorContext?.findRenderObject() as RenderBox?;
  final buttonOffset = renderBox?.localToGlobal(Offset.zero);
  final buttonSize = renderBox?.size ?? const Size(120, 32);

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: buttonOffset != null
        ? Colors.transparent
        : colors.textPrimary.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 140),
    transitionBuilder: (ctx, anim1, anim2, child) {
      return FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          alignment:
              buttonOffset != null ? Alignment.topRight : Alignment.center,
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogCtx, anim1, anim2) {
      final popoverCard = _buildThemePopoverCard(
        onClose: () => Navigator.of(dialogCtx).pop(),
      );

      if (buttonOffset == null) {
        return Center(child: popoverCard);
      }

      final screenSize = MediaQuery.sizeOf(dialogCtx);
      const popoverWidth = 248.0;
      final left = math.max(
        AppSpacing.md,
        math.min(
          buttonOffset.dx + buttonSize.width - popoverWidth,
          screenSize.width - popoverWidth - AppSpacing.md,
        ),
      );
      final top = math.min(
        buttonOffset.dy + buttonSize.height + AppSpacing.xs,
        screenSize.height - 220.0,
      );

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(dialogCtx).pop(),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            width: popoverWidth,
            child: popoverCard,
          ),
        ],
      );
    },
  );
}

Widget _buildThemePopoverCard({
  required VoidCallback onClose,
  double? maxHeight,
}) {
  return Consumer(
    builder: (context, ref, _) {
      final currentMode = ref.watch(themeModeProvider);
      final colors = AppThemeColors.of(context);

      final options = <_ThemeOption>[
        _ThemeOption(
          mode: ThemeMode.system,
          title: context.l10n.themeModeSystem,
          description: context.l10n.themeModeSystemDescription,
          icon: Icons.brightness_auto_outlined,
        ),
        _ThemeOption(
          mode: ThemeMode.light,
          title: context.l10n.themeModeLight,
          description: context.l10n.themeModeLightDescription,
          icon: Icons.light_mode_outlined,
        ),
        _ThemeOption(
          mode: ThemeMode.dark,
          title: context.l10n.themeModeDark,
          description: context.l10n.themeModeDarkDescription,
          icon: Icons.dark_mode_outlined,
        ),
      ];

      return Material(
        color: Colors.transparent,
        child: Container(
          width: 248,
          constraints:
              maxHeight != null ? BoxConstraints(maxHeight: maxHeight) : null,
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: AppRadius.buttonBorder,
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: colors.isDark ? 0.36 : 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: AppRadius.buttonBorder,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final option in options)
                    _buildThemeOptionRow(
                      context: context,
                      onClose: onClose,
                      ref: ref,
                      option: option,
                      isSelected: option.mode == currentMode,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget _buildThemeOptionRow({
  required BuildContext context,
  required VoidCallback onClose,
  required WidgetRef ref,
  required _ThemeOption option,
  required bool isSelected,
}) {
  final colors = AppThemeColors.of(context);
  return InkWell(
    splashColor: Colors.transparent,
    highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
    onTap: () {
      unawaited(HapticFeedback.selectionClick());
      onClose();
      unawaited(ref.read(themeModeProvider.notifier).setThemeMode(option.mode));
    },
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Center(
                child: Icon(
                  option.icon,
                  size: 16,
                  color: isSelected ? colors.primaryAccent : colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? colors.primaryAccent : colors.textPrimary,
                    ),
                  ),
                  Text(
                    option.description,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 11,
                      color: colors.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.check_rounded,
                color: colors.primaryAccent,
                size: 16,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
