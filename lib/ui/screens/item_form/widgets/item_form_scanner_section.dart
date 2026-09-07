import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/item_form_controller.dart';

/// Секция сканера штрихкодов в форме товара.
class ItemFormScannerSection extends StatelessWidget {
  const ItemFormScannerSection({
    super.key,
    required this.controller,
  });

  final ItemFormController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.largeBorder,
        border: Border.all(color: AppColors.divider),
        boxShadow: const [
          BoxShadow(
            color: AppColors.divider,
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 16,
                  color: AppColors.primaryShadow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.scanBarcodePrompt,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Видоискатель сканера с реальной камерой и анимированным лазером
          Center(
            child: Container(
              width: double.infinity,
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: AppRadius.largeBorder,
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.largeBorder,
                child: Stack(
                  children: [
                    // Реальный видоискатель камеры MobileScanner
                    if (controller.cameraController != null)
                      MobileScanner(
                        controller: controller.cameraController,
                        onDetect: (capture) {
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
                      ),

                    // Сетка видоискателя
                    Center(
                      child: Container(
                        width: 170,
                        height: 80,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.barcode_reader,
                            color: Colors.white30,
                            size: 44,
                          ),
                        ),
                      ),
                    ),

                    // Анимированный лазерный луч
                    if (controller.scannerLaserAnim != null)
                      AnimatedBuilder(
                        animation: controller.scannerLaserAnim!,
                        builder: (context, child) {
                          return Positioned(
                            top: controller.scannerLaserAnim!.value * 140,
                            left: 20,
                            right: 20,
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.error.withValues(alpha: 0.8),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                    // Подсказка снизу
                    Positioned(
                      bottom: 8,
                      left: 0,
                      right: 0,
                      child: Text(
                        context.l10n.scanBarcodePrompt,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: Colors.white70,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 1. Индикатор активного поиска в базах данных
          if (controller.isScanningLookup)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.08),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.barcodeSearchingBases,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryShadow,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 2. Результат сканирования (карточка найденного товара с фото)
          if (!controller.isScanningLookup &&
              controller.lastScannedProduct != null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.lastScannedProduct!.imageUrl != null &&
                      controller.lastScannedProduct!.imageUrl!.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        controller.lastScannedProduct!.imageUrl!
                                .startsWith('http://')
                            ? 'https://${controller.lastScannedProduct!.imageUrl!.substring(7)}'
                            : controller.lastScannedProduct!.imageUrl!,
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            width: 46,
                            height: 46,
                            color: AppColors.segmentBackground,
                            child: const Center(
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: AppColors.primaryAccent,
                                ),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) => Container(
                          width: 46,
                          height: 46,
                          color: AppColors.segmentBackground,
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            size: 22,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                        size: 22,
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
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                (controller.lastScannedProduct!.source.toLowerCase() == 'custom' ||
                                        controller.lastScannedProduct!.source == 'Пользовательский')
                                    ? context.l10n.customSource
                                    : controller.lastScannedProduct!.source,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primaryShadow,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.segmentBackground,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                controller
                                    .lastScannedProduct!.suggestedStore.label,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            if (controller
                                    .lastScannedProduct!.estimatedPrice !=
                                null) ...[
                              const SizedBox(width: 6),
                              Text(
                                '\$${controller.lastScannedProduct!.estimatedPrice!.toStringAsFixed(2)}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // 3. Ошибка сканирования (Указанного товара нет)
          if (!controller.isScanningLookup &&
              controller.scanErrorMessage != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: AppRadius.mediumBorder,
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.scanErrorMessage!,
                          style: AppTextStyles.bodyPrimary.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.l10n.barcodeNotFoundDetails,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // Поле ручного ввода штрихкода
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: controller.barcodeController,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.bodyPrimary,
                    decoration: InputDecoration(
                      hintText: context.l10n.scanBarcodeHint,
                      hintStyle: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      filled: true,
                      fillColor: AppColors.segmentBackground,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.mediumBorder,
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SpringyButton(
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
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  child: Text(
                    context.l10n.scanManualAction,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
