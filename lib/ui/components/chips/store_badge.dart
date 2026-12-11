import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/stores/models/branded_store_spec.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import '../fields/store_selector.dart';

/// Иконка перечёркнутого магазина для состояния «Без магазина».
class StoreOffIcon extends StatelessWidget {
  const StoreOffIcon({
    super.key,
    this.size = 14,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppThemeColors.of(context).textTertiary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        foregroundPainter: _DiagonalStrikePainter(
          color: effectiveColor,
          strokeWidth: (size * 0.105).clamp(1.1, 1.8),
        ),
        child: Center(
          child: Icon(
            Icons.storefront_outlined,
            size: size,
            color: effectiveColor,
          ),
        ),
      ),
    );
  }
}

class _DiagonalStrikePainter extends CustomPainter {
  const _DiagonalStrikePainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.12, size.height * 0.14),
      Offset(size.width * 0.88, size.height * 0.86),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DiagonalStrikePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class StoreBadge extends ConsumerWidget {
  const StoreBadge({
    super.key,
    required this.store,
    this.storeName,
    this.muted = false,
    this.showPlaceholder = false,
    this.expand = false,
    this.storeNameAlreadySynced = false,
  });

  static const int maxStoreNameChars = 8;

  final StoreType store;
  final String? storeName;
  final bool muted;
  final bool showPlaceholder;
  final bool expand;
  final bool storeNameAlreadySynced;

  bool _isCustomNamedStore(String? clean) {
    return clean != null &&
        clean.isNotEmpty &&
        clean != 'other' &&
        clean != 'другой' &&
        clean != 'walmart' &&
        clean != 'kroger';
  }

  (Color bg, Color fg) _resolveColors(
    String? resolvedName,
    AppThemeColors colors,
  ) {
    final customStorePastels = <(Color bg, Color fg)>[
      (colors.notionGreenBg, colors.notionGreen),
      (colors.notionBlueBg, colors.notionBlue),
      (colors.notionPurpleBg, colors.notionPurple),
      (colors.notionYellowBg, colors.notionYellow),
      (colors.notionPinkBg, colors.notionPink),
      (colors.notionBrownBg, colors.notionBrown),
    ];

    final clean = resolvedName?.trim().toLowerCase();
    final branded = BrandedStoreCatalog.findByName(clean);
    if (branded != null) {
      if (colors.isDark) {
        return (
          colors.adaptIconBackground(
            branded.badgeBgColor,
            branded.badgeFgColor,
          ),
          colors.adaptIconColor(branded.badgeFgColor),
        );
      }
      return (branded.badgeBgColor, branded.badgeFgColor);
    }
    if (clean == null && store == StoreType.walmart) {
      final walmart = BrandedStoreCatalog.walmart;
      if (colors.isDark) {
        return (
          colors.adaptIconBackground(
            walmart.badgeBgColor,
            walmart.badgeFgColor,
          ),
          colors.adaptIconColor(walmart.badgeFgColor),
        );
      }
      return (walmart.badgeBgColor, walmart.badgeFgColor);
    }
    if (clean == null && store == StoreType.kroger) {
      final kroger = BrandedStoreCatalog.kroger;
      if (colors.isDark) {
        return (
          colors.adaptIconBackground(kroger.badgeBgColor, kroger.badgeFgColor),
          colors.adaptIconColor(kroger.badgeFgColor),
        );
      }
      return (kroger.badgeBgColor, kroger.badgeFgColor);
    }
    if (_isCustomNamedStore(clean)) {
      final hash = clean!.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c).abs();
      return customStorePastels[hash % customStorePastels.length];
    }
    return (colors.notionWarmGreyBg, colors.textTertiary);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppThemeColors.of(context);
    final rawName =
        storeName != null ? StoresService.extractStoreName(storeName!) : null;
    final String? name;
    if (rawName != null && rawName.trim().isNotEmpty) {
      if (storeNameAlreadySynced) {
        name = rawName.trim();
      } else {
        final storeRenames = ref.watch(storeRenamesProvider);
        final allStores = ref.watch(allStoresProvider);
        name = resolveSyncedStoreKey(rawName, storeRenames, allStores);
      }
    } else {
      name = null;
    }
    final clean = name != null
        ? name.trim().toLowerCase()
        : (store == StoreType.other ? '' : store.name.toLowerCase());
    final isNoStore = clean.isEmpty ||
        clean == 'without_store' ||
        clean == 'other' ||
        clean == 'другой';

    if (isNoStore) {
      if (!showPlaceholder) {
        return const SizedBox.shrink();
      }
      return Container(
        width: expand ? double.infinity : null,
        height: expand ? 22 : null,
        alignment: Alignment.center,
        constraints: expand ? null : const BoxConstraints(maxWidth: 150),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: AppRadius.xsBorder,
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: muted ? 0.5 : 0.85),
            width: 1.0,
          ),
        ),
        child: StoreOffIcon(
          size: 12,
          color: colors.textTertiary.withValues(alpha: muted ? 0.55 : 0.75),
        ),
      );
    }

    final effectiveStore = switch (clean) {
      'walmart' => StoreType.walmart,
      'kroger' => StoreType.kroger,
      _ => store,
    };
    final label = (name != null &&
            name.isNotEmpty &&
            clean != 'other' &&
            clean != 'walmart' &&
            clean != 'kroger')
        ? name.trim()
        : effectiveStore.localizedLabel(context);
    final (bgColor, fgColor) = _resolveColors(name, colors);
    final effectiveBgColor = muted ? colors.surfaceVariant : bgColor;
    final effectiveFgColor = muted ? colors.textTertiary : fgColor;
    final labelStyle = AppTextStyles.labelMedium.copyWith(
      fontWeight: FontWeight.w600,
      fontSize: 11,
      height: 1.1,
      color: effectiveFgColor,
    );

    return Container(
      width: expand ? double.infinity : null,
      height: expand ? 22 : null,
      alignment: expand ? Alignment.centerLeft : null,
      constraints: expand ? null : const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: effectiveBgColor,
        borderRadius: AppRadius.xsBorder,
      ),
      child: label.length <= maxStoreNameChars
          ? FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: labelStyle,
              ),
            )
          : Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context).clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.3,
              ),
              style: labelStyle,
            ),
    );
  }
}