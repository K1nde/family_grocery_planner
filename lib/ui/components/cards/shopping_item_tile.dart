import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/string_utils.dart';
import '../../../features/items/utils/product_icon_resolver.dart';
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
    this.tagName,
    this.tagColor,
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
  final String? tagName;
  final int? tagColor;
  final double? estimatedPrice;
  final String? note;
  final ShoppingItemStatus status;
  final String? addedBy;
  final IconData? authorIcon;
  final String? purchasedBy;
  final String? imageUrl;
  final VoidCallback? onTap;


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
    final iconInfo = ProductIconResolver.resolve(name);

    return Container(
      color: isPurchased
          ? iconInfo.backgroundColor.withValues(alpha: 0.35)
          : iconInfo.backgroundColor,
      child: Center(
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isPurchased
                ? Colors.white.withValues(alpha: 0.5)
                : Colors.white,
            shape: BoxShape.circle,
            boxShadow: isPurchased
                ? null
                : [
                    BoxShadow(
                      color: iconInfo.color.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: Center(
            child: FaIcon(
              iconInfo.icon,
              size: 17,
              color: isPurchased
                  ? iconInfo.color.withValues(alpha: 0.5)
                  : iconInfo.color,
            ),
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
                                  formatUsd(lineTotal ?? price),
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

                              // Слот 4: Тег (если есть, после автора)
                              if (tagName != null && tagName!.isNotEmpty) ...[
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_offer_outlined,
                                        size: 13,
                                        color: isPurchased ? metaColor : (tagColor != null ? Color(tagColor!) : metaColor),
                                      ),
                                      const SizedBox(width: 2),
                                      Flexible(
                                        child: Text(
                                          tagName!,
                                          style: isPurchased ? metaStyle : metaStyle.copyWith(
                                            color: tagColor != null ? Color(tagColor!) : metaColor,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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