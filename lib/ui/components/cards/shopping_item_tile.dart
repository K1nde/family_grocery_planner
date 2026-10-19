import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/string_utils.dart';
import '../../../features/items/utils/product_icon_resolver.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_colors.dart';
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
    this.isFirst = false,
    this.isLast = false,
    this.onToggle,
  });

  final String name;
  final bool isFirst;
  final bool isLast;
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
  final VoidCallback? onToggle;


  Widget _buildProductGlyph(BuildContext context, bool isPurchased) {
    final img = imageUrl?.trim();
    if (img != null && img.isNotEmpty) {
      final secureUrl =
          img.startsWith('http://') ? 'https://${img.substring(7)}' : img;
      if (secureUrl.startsWith('https://')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            secureUrl,
            width: 34,
            height: 34,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildPlaceholderGlyph(isPurchased),
          ),
        );
      }
      final file = File(img);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            file,
            width: 34,
            height: 34,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildPlaceholderGlyph(isPurchased),
          ),
        );
      }
    }
    return _buildPlaceholderGlyph(isPurchased);
  }

  Widget _buildPlaceholderGlyph(bool isPurchased) {
    final iconInfo = ProductIconResolver.resolve(name);

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: isPurchased
            ? AppColors.surfaceVariant
            : iconInfo.backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: FaIcon(
          iconInfo.icon,
          size: 14.5,
          color: isPurchased ? AppColors.textTertiary : iconInfo.color,
        ),
      ),
    );
  }

  Widget _buildTagChip(bool isPurchased) {
    final color = tagColor != null ? Color(tagColor!) : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: isPurchased
            ? AppColors.surfaceVariant
            : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        tagName!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.labelMedium.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isPurchased ? AppColors.textTertiary : color,
        ),
      ),
    );
  }

  Widget _buildQuantityChip(BuildContext context, bool isPurchased) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: isPurchased
            ? AppColors.surfaceVariant
            : const Color(0xFFF1F1EF),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        '$quantity ${context.l10n.qtySuffix}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.labelMedium.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isPurchased ? AppColors.textTertiary : const Color(0xFF787774),
        ),
      ),
    );
  }

  Widget _buildAuthorChip(bool isPurchased) {
    final avatarColor = AppAvatars.getColorForIcon(authorIcon);
    final avatarBg = AppAvatars.getBackgroundColorForIcon(authorIcon);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 17,
          height: 17,
          decoration: BoxDecoration(
            color: isPurchased ? AppColors.surfaceVariant : avatarBg,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              authorIcon ?? Icons.face_rounded,
              size: 10.5,
              color: isPurchased ? AppColors.textTertiary : avatarColor,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          addedBy!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySecondary.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isPurchased ? AppColors.textTertiary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPurchased = status == ShoppingItemStatus.purchased;
    final price = estimatedPrice;
    final lineTotal = price == null ? null : price * quantity;

    final titleColor =
        isPurchased ? AppColors.textTertiary : AppColors.textPrimary;
    final priceColor =
        isPurchased ? AppColors.textTertiary : AppColors.textPrimary;
    final noteColor =
        isPurchased ? AppColors.textTertiary : AppColors.textSecondary;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 54,
      ),
      decoration: BoxDecoration(
        color: isPurchased ? const Color(0xFFFAFAFA) : AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(14) : Radius.zero,
          bottom: isLast ? const Radius.circular(14) : Radius.zero,
        ),
        border: Border(
          top: isFirst
              ? const BorderSide(color: AppColors.outlineVariant)
              : BorderSide.none,
          bottom: const BorderSide(color: AppColors.outlineVariant),
          left: const BorderSide(color: AppColors.outlineVariant),
          right: const BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(14) : Radius.zero,
          bottom: isLast ? const Radius.circular(14) : Radius.zero,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Компактный Notion-стиль глиф товара
                  _buildProductGlyph(context, isPurchased),
                  const SizedBox(width: 12),

                  // Основной контент: Название, Заметка, Чипы свойств
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Верхняя строка: Название и Цена
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: isPurchased
                                      ? FontWeight.w400
                                      : FontWeight.w600,
                                  decoration: isPurchased
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: titleColor,
                                  fontSize: 15,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            if (price != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                formatUsd(lineTotal ?? price),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.price(
                                  fontSize: 13,
                                  fontWeight: isPurchased
                                      ? FontWeight.w500
                                      : FontWeight.w600,
                                  color: priceColor,
                                ),
                              ),
                            ],
                          ],
                        ),

                        // Заметка (если есть)
                        if (note != null && note!.trim().isNotEmpty) ...[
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

                        const SizedBox(height: 5),

                        // Нижняя строка свойств (Properties: Магазин, Категория, Количество, Автор)
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Чип магазина
                            StoreBadge(
                              store: store,
                              storeName: storeName,
                              muted: isPurchased,
                            ),

                            // Чип тега / категории
                            if (tagName != null && tagName!.isNotEmpty)
                              _buildTagChip(isPurchased),

                            // Чип количества
                            _buildQuantityChip(context, isPurchased),

                            // Автор (если указан)
                            if (addedBy != null && addedBy!.trim().isNotEmpty)
                              _buildAuthorChip(isPurchased),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}