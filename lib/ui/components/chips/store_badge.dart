import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/stores/models/branded_store_spec.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/stores/services/stores_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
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
    final effectiveColor = color ?? AppColors.textTertiary;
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
  });

  static const int maxStoreNameChars = 8;

  final StoreType store;
  final String? storeName;
  final bool muted;
  final bool showPlaceholder;
  final bool expand;

  static const List<(Color bg, Color fg)> _customStorePastels = [
    (AppColors.notionGreenBg, AppColors.notionGreen),
    (AppColors.notionBlueBg, AppColors.notionBlue),
    (AppColors.notionPurpleBg, AppColors.notionPurple),
    (AppColors.notionYellowBg, AppColors.notionYellow),
    (AppColors.notionPinkBg, AppColors.notionPink),
    (AppColors.notionBrownBg, AppColors.notionBrown),
  ];

  bool _isCustomNamedStore(String? clean) {
    return clean != null &&
        clean.isNotEmpty &&
        clean != 'other' &&
        clean != 'другой' &&
        clean != 'walmart' &&
        clean != 'kroger';
  }

  (Color bg, Color fg) _resolveColors(String? resolvedName) {
    final clean = resolvedName?.trim().toLowerCase();
    final branded = BrandedStoreCatalog.findByName(clean);
    if (branded != null) {
      return (branded.badgeBgColor, branded.badgeFgColor);
    }
    if (clean == null && store == StoreType.walmart) {
      return (
        BrandedStoreCatalog.walmart.badgeBgColor,
        BrandedStoreCatalog.walmart.badgeFgColor,
      );
    }
    if (clean == null && store == StoreType.kroger) {
      return (
        BrandedStoreCatalog.kroger.badgeBgColor,
        BrandedStoreCatalog.kroger.badgeFgColor,
      );
    }
    if (_isCustomNamedStore(clean)) {
      final hash = clean!.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c).abs();
      return _customStorePastels[hash % _customStorePastels.length];
    }
    return (AppColors.notionWarmGreyBg, AppColors.textTertiary);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeRenames = ref.watch(storeRenamesProvider);
    final allStores = ref.watch(allStoresProvider);
    final rawName =
        storeName != null ? StoresService.extractStoreName(storeName!) : null;
    final name = (rawName != null && rawName.trim().isNotEmpty)
        ? resolveSyncedStoreKey(rawName, storeRenames, allStores)
        : null;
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
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: muted ? 0.5 : 0.85),
            width: 1.0,
          ),
        ),
        child: StoreOffIcon(
          size: 12,
          color: AppColors.textTertiary.withValues(alpha: muted ? 0.55 : 0.75),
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
    final (bgColor, fgColor) = _resolveColors(name);
    final labelStyle = AppTextStyles.labelMedium.copyWith(
      fontWeight: FontWeight.w600,
      fontSize: 11,
      height: 1.1,
      color: fgColor,
    );

    return Opacity(
      opacity: muted ? 0.65 : 1,
      child: Container(
        width: expand ? double.infinity : null,
        height: expand ? 22 : null,
        alignment: expand ? Alignment.centerLeft : null,
        constraints: expand ? null : const BoxConstraints(maxWidth: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: 5,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(5),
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
      ),
    );
  }
}