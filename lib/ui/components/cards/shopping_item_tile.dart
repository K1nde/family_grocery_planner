import 'dart:io';
import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';
import '../chips/store_badge.dart';
import '../fields/store_selector.dart';

enum ShoppingItemStatus {
  planned,
  purchased,
}

class ShoppingItemTile extends StatelessWidget {
  const ShoppingItemTile({
    super.key,
    required this.name,
    required this.store,
    this.storeName,
    required this.quantity,
    required this.status,
    this.estimatedPrice,
    this.note,
    this.addedBy,
    this.authorIcon,
    this.purchasedBy,
    this.imageUrl,
    this.onTap,
  });

  final String name;
  final StoreType store;
  final String? storeName;
  final int quantity;
  final double? estimatedPrice;
  final String? note;
  final ShoppingItemStatus status;
  final String? addedBy;
  final IconData? authorIcon;
  final String? purchasedBy;
  final String? imageUrl;
  final VoidCallback? onTap;

  String _formatUsd(double value) {
    return '\$${value.toStringAsFixed(2)}';
  }

  Widget _buildImageBlock(BuildContext context, bool isPurchased) {
    final img = imageUrl?.trim();
    if (img != null && img.isNotEmpty) {
      final secureUrl =
          img.startsWith('http://') ? 'https://${img.substring(7)}' : img;
      if (secureUrl.startsWith('https://')) {
        return Container(
          color: isPurchased
              ? const Color(0xFFF3F4F6)
              : const Color(0xFFF8FAFC),
          padding: const EdgeInsets.all(6),
          child: Center(
            child: Image.network(
              secureUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryAccent,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) =>
                  _buildPlaceholder(isPurchased),
            ),
          ),
        );
      }
      final file = File(img);
      if (file.existsSync()) {
        return Container(
          color: isPurchased
              ? const Color(0xFFF3F4F6)
              : const Color(0xFFF8FAFC),
          padding: const EdgeInsets.all(6),
          child: Center(
            child: Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  _buildPlaceholder(isPurchased),
            ),
          ),
        );
      }
    }
    return _buildPlaceholder(isPurchased);
  }

  Widget _buildPlaceholder(bool isPurchased) {
    IconData iconData = Icons.shopping_basket_outlined;
    final lowerName = name.toLowerCase();

    if (lowerName.contains('молок') ||
        lowerName.contains('milk') ||
        lowerName.contains('сыр') ||
        lowerName.contains('cheese') ||
        lowerName.contains('масло') ||
        lowerName.contains('butter') ||
        lowerName.contains('йогурт')) {
      iconData = Icons.local_drink_outlined;
    } else if (lowerName.contains('хлеб') ||
        lowerName.contains('bread') ||
        lowerName.contains('выпеч') ||
        lowerName.contains('булк') ||
        lowerName.contains('батон')) {
      iconData = Icons.bakery_dining_outlined;
    } else if (lowerName.contains('яблок') ||
        lowerName.contains('фрукт') ||
        lowerName.contains('apple') ||
        lowerName.contains('банан') ||
        lowerName.contains('banana') ||
        lowerName.contains('овощ') ||
        lowerName.contains('томат') ||
        lowerName.contains('помидор') ||
        lowerName.contains('огурец') ||
        lowerName.contains('картоф')) {
      iconData = Icons.eco_outlined;
    } else if (lowerName.contains('мясо') ||
        lowerName.contains('meat') ||
        lowerName.contains('куриц') ||
        lowerName.contains('chicken') ||
        lowerName.contains('рыб') ||
        lowerName.contains('fish') ||
        lowerName.contains('говядин') ||
        lowerName.contains('свинин') ||
        lowerName.contains('фарш')) {
      iconData = Icons.restaurant_outlined;
    } else if (lowerName.contains('вод') ||
        lowerName.contains('water') ||
        lowerName.contains('сок') ||
        lowerName.contains('juice') ||
        lowerName.contains('напит') ||
        lowerName.contains('чай') ||
        lowerName.contains('tea') ||
        lowerName.contains('кофе') ||
        lowerName.contains('coffee')) {
      iconData = Icons.local_cafe_outlined;
    } else if (lowerName.contains('сладост') ||
        lowerName.contains('конфет') ||
        lowerName.contains('шоколад') ||
        lowerName.contains('chocolate') ||
        lowerName.contains('торт') ||
        lowerName.contains('печень')) {
      iconData = Icons.cake_outlined;
    }

    return Container(
      color: isPurchased
          ? AppColors.segmentBackground.withValues(alpha: 0.4)
          : AppColors.segmentBackground,
      child: Center(
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isPurchased
                ? AppColors.background.withValues(alpha: 0.5)
                : AppColors.background,
            shape: BoxShape.circle,
            border: Border.all(
              color: isPurchased
                  ? AppColors.divider.withValues(alpha: 0.4)
                  : AppColors.divider,
            ),
          ),
          child: Icon(
            iconData,
            size: 20,
            color: isPurchased
                ? const Color(0xFFA2AAB7)
                : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPurchased = status == ShoppingItemStatus.purchased;

    final price = estimatedPrice;
    final lineTotal = price == null ? null : price * quantity;

    // Нижняя кромка (3D-тень снизу карточки):
    // «нужно купить» -> цвет кнопки «вернуть в список» (AppColors.secondaryShadow)
    // «куплено» -> цвет кнопки «куплено» (AppColors.primaryShadow)
    final bottomEdgeColor =
        isPurchased ? AppColors.primaryShadow : AppColors.secondaryShadow;

    // Контрастное разделение:
    // «Нужно купить» -> глубокий насыщенный темный цвет надписей (0xFF0A0F1D / 0xFF334155)
    // «Куплено» -> явно осветленный оттенок (0xFF8891A0 / 0xFFA2AAB7)
    final titleColor =
        isPurchased ? const Color(0xFF8891A0) : const Color(0xFF0A0F1D);
    final priceColor =
        isPurchased ? const Color(0xFF8891A0) : const Color(0xFF0A0F1D);
    final noteColor =
        isPurchased ? const Color(0xFFA2AAB7) : const Color(0xFF334155);
    final metaColor =
        isPurchased ? const Color(0xFFA2AAB7) : const Color(0xFF334155);
    final metaStyle = AppTextStyles.bodySecondary.copyWith(
      color: metaColor,
      fontWeight: isPurchased ? FontWeight.w500 : FontWeight.w600,
    );

    return Container(
      constraints: const BoxConstraints(
        minHeight: 74,
        maxHeight: 96,
      ),
      decoration: BoxDecoration(
        color: isPurchased
            ? const Color(0xFFF9FAFB)
            : AppColors.background,
        borderRadius: AppRadius.mediumBorder,
        border: Border.all(
          color: isPurchased
              ? AppColors.divider.withValues(alpha: 0.7)
              : AppColors.divider,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: bottomEdgeColor,
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.mediumBorder,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Левый блок с изображением товара (фиксированная ширина, не раздувает высоту карточки)
              SizedBox(
                width: 76,
                child: _buildImageBlock(context, isPurchased),
              ),

              // Вертикальная разделительная линия между картинкой и описанием
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: isPurchased
                    ? AppColors.divider.withValues(alpha: 0.7)
                    : AppColors.divider,
              ),

              // Правый блок с описанием товара
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontWeight: isPurchased
                                        ? FontWeight.w600
                                        : FontWeight.w700,
                                    color: titleColor,
                                    fontSize: 14,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              if (price != null) ...[
                                const SizedBox(width: 6),
                                Text(
                                  _formatUsd(lineTotal ?? price),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleSmall.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: priceColor,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (note != null && note!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              note!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySecondary.copyWith(
                                color: noteColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),

                          // Нижний ряд с компактными фиксированными слотами (Магазин, Количество, Автор)
                          Row(
                            children: [
                              // Слот 1: Магазин (компактная фиксированная ширина)
                              SizedBox(
                                width: 68,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: StoreBadge(
                                    store: store,
                                    storeName: storeName,
                                    muted: isPurchased,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),

                              // Слот 2: Количество (компактная фиксированная ширина, без лишних зазоров)
                              SizedBox(
                                width: 64,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.inventory_2_outlined,
                                      size: 13,
                                      color: metaColor,
                                    ),
                                    const SizedBox(width: 2),
                                    Flexible(
                                      child: Text(
                                        '$quantity ${context.l10n.qtySuffix}',
                                        style: metaStyle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),

                              // Слот 3: Автор (расположен сразу справа от количества)
                              if (addedBy != null && addedBy!.isNotEmpty)
                                Expanded(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        authorIcon ?? Icons.face_rounded,
                                        size: 13,
                                        color: metaColor,
                                      ),
                                      const SizedBox(width: 3),
                                      Flexible(
                                        child: Text(
                                          addedBy!,
                                          style: metaStyle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}