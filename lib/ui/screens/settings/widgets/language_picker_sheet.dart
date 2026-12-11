import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../components/popovers/notion_anchored_popover.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

class _LanguageOption {
  const _LanguageOption({
    required this.code,
    required this.title,
    required this.description,
    required this.badgeText,
    required this.icon,
  });

  final String? code;
  final String title;
  final String description;
  final String? badgeText;
  final IconData? icon;
}

/// Лёгкий поповер выбора языка приложения в стиле Notion (как у фильтра и группировки).
void showLanguagePickerSheet(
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
        builder: (popoverCtx, maxHeight, close) => _buildLanguagePopoverCard(
          onClose: close,
          maxHeight: maxHeight,
        ),
      ),
    );
    return;
  }

  final renderBox = anchorContext?.findRenderObject() as RenderBox?;
  final buttonOffset = renderBox?.localToGlobal(Offset.zero);
  final buttonSize = renderBox?.size ?? const Size(120, 32);

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: buttonOffset != null
        ? Colors.transparent
        : Colors.black.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 140),
    transitionBuilder: (ctx, anim1, anim2, child) {
      return FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          alignment: buttonOffset != null
              ? Alignment.topRight
              : Alignment.center,
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogCtx, anim1, anim2) {
      final popoverCard = _buildLanguagePopoverCard(
        onClose: () => Navigator.of(dialogCtx).pop(),
      );

      if (buttonOffset == null) {
        return Center(child: popoverCard);
      }

      final screenSize = MediaQuery.of(dialogCtx).size;
      const popoverWidth = 248.0;
      final left = math.max(
        12.0,
        math.min(
          buttonOffset.dx + buttonSize.width - popoverWidth,
          screenSize.width - popoverWidth - 12.0,
        ),
      );
      final top = math.min(
        buttonOffset.dy + buttonSize.height + 4,
        screenSize.height - 200.0,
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

Widget _buildLanguagePopoverCard({
  required VoidCallback onClose,
  double? maxHeight,
}) {
  return Consumer(
    builder: (context, ref, _) {
      final currentLocale = ref.watch(localeProvider);
      final currentCode = currentLocale?.languageCode;

      final options = [
        _LanguageOption(
          code: null,
          title: context.l10n.systemLanguage,
          description: context.l10n.systemLanguageDescription,
          badgeText: null,
          icon: Icons.smartphone_rounded,
        ),
        _LanguageOption(
          code: 'ru',
          title: context.l10n.russian,
          description: context.l10n.russianLanguageDescription,
          badgeText: 'RU',
          icon: null,
        ),
        _LanguageOption(
          code: 'en',
          title: context.l10n.english,
          description: context.l10n.englishLanguageDescription,
          badgeText: 'EN',
          icon: null,
        ),
      ];

      final colors = AppThemeColors.of(context);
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
                color: Colors.black
                    .withValues(alpha: colors.isDark ? 0.36 : 0.12),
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
                    _buildLanguageOptionRow(
                      context: context,
                      onClose: onClose,
                      ref: ref,
                      option: option,
                      isSelected: option.code == currentCode,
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

Widget _buildLanguageOptionRow({
  required BuildContext context,
  required VoidCallback onClose,
  required WidgetRef ref,
  required _LanguageOption option,
  required bool isSelected,
}) {
  final colors = AppThemeColors.of(context);
  return InkWell(
    splashColor: Colors.transparent,
    highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
    onTap: () {
      unawaited(HapticFeedback.selectionClick());
      onClose();
      ref.read(localeProvider.notifier).setLocale(
            option.code != null ? Locale(option.code!) : null,
          );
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
              child: option.icon != null
                  ? Icon(
                      option.icon,
                      size: 16,
                      color: isSelected
                          ? colors.primaryAccent
                          : colors.textSecondary,
                    )
                  : Text(
                      option.badgeText ?? '',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: isSelected
                            ? colors.primaryAccent
                            : colors.textSecondary,
                      ),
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
                    color: isSelected
                        ? colors.primaryAccent
                        : colors.textPrimary,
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
