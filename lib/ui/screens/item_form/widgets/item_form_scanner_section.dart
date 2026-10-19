import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant, width: 1.0),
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
                  color: const Color(0xFFE7F3F8),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Center(
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: Color(0xFF337EA9),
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

                    // Сетка видоискателя Notion
                    Center(
                      child: Container(
                        width: 160,
                        height: 75,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                          borderRadius: BorderRadius.circular(6),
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

                    // Анимированный лазерный луч
                    if (controller.scannerLaserAnim != null)
                      AnimatedBuilder(
                        animation: controller.scannerLaserAnim!,
                        builder: (context, child) {
                          return Positioned(
                            top: controller.scannerLaserAnim!.value * 135,
                            left: 20,
                            right: 20,
                            child: Container(
                              height: 1.5,
                              decoration: const BoxDecoration(
                                color: Color(0xFFD44C47),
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
                          fontSize: 11,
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

          // 1. Индикатор активного поиска в базах данных (Notion Blue)
          if (controller.isScanningLookup)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F3F8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF337EA9).withValues(alpha: 0.25),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: Color(0xFF337EA9),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.barcodeSearchingBases,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: const Color(0xFF337EA9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 2. Результат сканирования (карточка найденного товара с фото в стиле Notion)
          if (!controller.isScanningLookup &&
              controller.lastScannedProduct != null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF3EC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF448361).withValues(alpha: 0.25),
                  width: 1.0,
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
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            width: 44,
                            height: 44,
                            color: AppColors.surfaceVariant,
                            child: const Center(
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Color(0xFF448361),
                                ),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) => Container(
                          width: 44,
                          height: 44,
                          color: AppColors.surfaceVariant,
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            size: 20,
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF448361),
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
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7F3F8),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                (controller.lastScannedProduct!.source.toLowerCase() == 'custom' ||
                                        controller.lastScannedProduct!.source == 'Пользовательский')
                                    ? context.l10n.customSource
                                    : controller.lastScannedProduct!.source,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: const Color(0xFF337EA9),
                                  fontWeight: FontWeight.w600,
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
                                color: const Color(0xFFF1F1EF),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                controller
                                    .lastScannedProduct!.suggestedStore.label,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: const Color(0xFF787774),
                                  fontWeight: FontWeight.w500,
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
                                  color: AppColors.textPrimary,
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

          // 3. Ошибка сканирования (Notion Red)
          if (!controller.isScanningLookup &&
              controller.scanErrorMessage != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFDEBEC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFD44C47).withValues(alpha: 0.25),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFD44C47),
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
                            color: const Color(0xFFD44C47),
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 1),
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

          const SizedBox(height: 10),

          // Поле ручного ввода штрихкода в стиле Notion
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: TextField(
                    controller: controller.barcodeController,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.bodyPrimary.copyWith(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: context.l10n.scanBarcodeHint,
                      hintStyle: AppTextStyles.bodySecondary.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 13,
                      ),
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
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
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    context.l10n.scanManualAction,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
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
  }
}
