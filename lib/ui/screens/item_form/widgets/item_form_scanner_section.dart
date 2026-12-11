import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/media/product_image_cache.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../components/fields/store_selector.dart';
import '../../../components/media/app_cached_image.dart';
import '../../../components/media/scanner_permission_view.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../controllers/item_form_controller.dart';

/// Секция сканера штрихкодов в форме товара.
class ItemFormScannerSection extends StatelessWidget {
  const ItemFormScannerSection({
    super.key,
    required this.controller,
  });

  final ItemFormController controller;

  Widget _buildScannerOverlay(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Stack(
      children: [
        Center(
          child: Container(
            width: 160,
            height: 75,
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.2,
              ),
              borderRadius: AppRadius.xsBorder,
            ),
            child: const Center(
              child: Icon(
                Icons.barcode_reader,
                color: Colors.white24,
                size: 38,
              ),
            ),
          ),
        ),
        if (controller.scannerLaserAnim != null)
          Positioned(
            top: 0,
            left: 20,
            right: 20,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: controller.scannerLaserAnim!,
                child: Container(
                  height: 1.5,
                  decoration: BoxDecoration(
                    color: colors.notionRed,
                  ),
                ),
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(
                      0,
                      controller.scannerLaserAnim!.value * 133.5,
                    ),
                    child: child,
                  );
                },
              ),
            ),
          ),
        Positioned(
          bottom: 8,
          left: 0,
          right: 0,
          child: Text(
            context.l10n.scanBarcodePrompt,
            style: AppTextStyles.labelSmall.copyWith(
              color: Colors.white70,
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (controller.cameraController != null)
          Positioned(
            top: 6,
            right: 6,
            child: ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller.cameraController!,
              builder: (context, scannerState, _) {
                final torchOn = scannerState.torchState == TorchState.on;
                return Tooltip(
                  message: context.l10n.torchTooltip,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        unawaited(
                          controller.cameraController!
                              .toggleTorch()
                              .catchError((Object _) {}),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          torchOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          size: 18,
                          color: torchOn ? colors.notionYellow : Colors.white,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return ValueListenableBuilder<ItemFormScannerState>(
      valueListenable: controller.scannerStateNotifier,
      builder: (context, scannerState, _) {
        return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(color: colors.outlineVariant, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.notionBlueBg,
                  borderRadius: AppRadius.smallBorder,
                ),
                child: Center(
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: colors.notionBlue,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.scanBarcodePrompt,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Видоискатель сканера с реальной камерой и анимированным лазером Notion
          Center(
            child: Container(
              width: double.infinity,
              height: 135,
              decoration: BoxDecoration(
                color: colors.scannerSurface,
                borderRadius: AppRadius.buttonBorder,
                border: Border.all(
                  color: colors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.smallBorder,
                child: RepaintBoundary(
                  child: controller.cameraController != null
                      ? MobileScanner(
                          controller: controller.cameraController,
                          errorBuilder: (ctx, error) => ScannerCameraErrorView(
                            errorCode: error.errorCode,
                            deniedHint:
                                ctx.l10n.cameraPermissionDeniedBarcodeHint,
                            compact: true,
                          ),
                          overlayBuilder: (ctx, _) => _buildScannerOverlay(ctx),
                          onDetect: (capture) {
                            if (controller.isScanningLookup) return;
                            for (final barcode in capture.barcodes) {
                              if (barcode.rawValue != null &&
                                  barcode.rawValue!.isNotEmpty) {
                                controller.onBarcodeScanned(
                                  barcode.rawValue!,
                                  notFoundMessage: context.l10n.productNotFound,
                                );
                                break;
                              }
                            }
                          },
                        )
                      : _buildScannerOverlay(context),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 1. Индикатор активного поиска в базах данных (Notion Blue)
          if (controller.isScanningLookup)
            Semantics(
              liveRegion: true,
              container: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.notionBlueBg,
                  borderRadius: AppRadius.smallBorder,
                  border: Border.all(
                    color: colors.notionBlue.withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: colors.notionBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.barcodeSearchingBases,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.notionBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 2. Результат сканирования (карточка найденного товара с фото в стиле Notion)
          if (!controller.isScanningLookup &&
              controller.lastScannedProduct != null)
            Semantics(
              liveRegion: true,
              container: true,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.notionGreenBg,
                  borderRadius: AppRadius.buttonBorder,
                  border: Border.all(
                    color: colors.notionGreen.withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                ),
                child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.lastScannedProduct!.imageUrl != null &&
                      controller.lastScannedProduct!.imageUrl!.isNotEmpty)
                    ClipRRect(
                      borderRadius: AppRadius.smallBorder,
                      child: AppCachedImage(
                        imageUrl: controller.lastScannedProduct!.imageUrl,
                        width: 44,
                        height: 44,
                        memCacheWidth: ProductImageCache.scannerMemCacheSize,
                        memCacheHeight: ProductImageCache.scannerMemCacheSize,
                        fit: BoxFit.cover,
                        placeholderBuilder: (_) => Container(
                          width: 44,
                          height: 44,
                          color: colors.surfaceVariant,
                          child: Center(
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: colors.notionGreen,
                              ),
                            ),
                          ),
                        ),
                        errorBuilder: (_) => Container(
                          width: 44,
                          height: 44,
                          color: colors.surfaceVariant,
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            size: 20,
                            color: colors.textTertiary,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadius.smallBorder,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: colors.notionGreen,
                          size: 20,
                        ),
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.lastScannedProduct!.name,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.notionBlueBg,
                                borderRadius: AppRadius.checkboxBorder,
                              ),
                              child: Text(
                                (controller.lastScannedProduct!.source.toLowerCase() == 'custom' ||
                                        controller.lastScannedProduct!.source == 'Пользовательский')
                                    ? context.l10n.customSource
                                    : controller.lastScannedProduct!.source,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: colors.notionBlue,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.notionWarmGreyBg,
                                borderRadius: AppRadius.checkboxBorder,
                              ),
                              child: Text(
                                controller.lastScannedProduct!.suggestedStore
                                    .localizedLabel(context),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: colors.textTertiary,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            if (controller
                                    .lastScannedProduct!.estimatedPrice !=
                                null)
                              Text(
                                formatCurrencySmart(
                                  controller
                                      .lastScannedProduct!.estimatedPrice!,
                                  currency: AppCurrencyScope.of(context),
                                ),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ),

          // 3. Ошибка сканирования (Notion Red)
          if (!controller.isScanningLookup &&
              controller.scanErrorMessage != null)
            Semantics(
              liveRegion: true,
              container: true,
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.notionRedBg,
                  borderRadius: AppRadius.smallBorder,
                  border: Border.all(
                    color: colors.notionRed.withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: colors.notionRed,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.scanErrorMessage!,
                            style: AppTextStyles.bodyPrimary.copyWith(
                              color: colors.notionRed,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            context.l10n.barcodeNotFoundDetails,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: colors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 10),

          // Поле ручного ввода штрихкода в стиле Notion
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller.barcodeController,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (val) {
                    final trimmed = val.trim();
                    if (trimmed.isNotEmpty) {
                      controller.onBarcodeScanned(
                        trimmed,
                        notFoundMessage: context.l10n.productNotFound,
                      );
                    }
                  },
                  style: AppTextStyles.bodyPrimary.copyWith(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: context.l10n.scanBarcodeHint,
                    hintStyle: AppTextStyles.bodySecondary.copyWith(
                      color: colors.textTertiary,
                      fontSize: 13,
                    ),
                    filled: false,
                    fillColor: Colors.transparent,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 8,
                    ),
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(
                        color: colors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                        color: colors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                        color: colors.textPrimary,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SpringyButton(
                scaleDown: 0.95,
                onTap: () {
                  final code = controller.barcodeController.text.trim();
                  if (code.isNotEmpty) {
                    controller.onBarcodeScanned(
                      code,
                      notFoundMessage: context.l10n.productNotFound,
                    );
                  }
                },
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.textPrimary,
                    borderRadius: AppRadius.smallBorder,
                  ),
                  child: Text(
                    context.l10n.scanManualAction,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.surface,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }
}
