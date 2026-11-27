import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/currency/app_currency.dart';
import '../../../core/currency/currency_provider.dart';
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
    this.authorAvatarIndex,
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
  final int? authorAvatarIndex;
  final String? purchasedBy;
  final String? imageUrl;
  final VoidCallback? onTap;
  final VoidCallback? onToggle;


  /// Размер декодирования миниатюры в пикселях (34 лог. px × запас под @3x).
  static const int _glyphCacheSize = 112;
  static const int _maxTagNameChars = 8;

  Widget _buildProductGlyph(BuildContext context, bool isPurchased) {
    final img = imageUrl?.trim();
    if (img != null && img.isNotEmpty) {
      final secureUrl =
          img.startsWith('http://') ? 'https://${img.substring(7)}' : img;
      if (secureUrl.startsWith('https://')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          // Декодируем картинку сразу в размере миниатюры (а не в полном
          // разрешении) — это резко снижает нагрузку на UI/raster потоки
          // при прокрутке длинных списков.
          child: Image.network(
            secureUrl,
            width: 34,
            height: 34,
            cacheWidth: _glyphCacheSize,
            cacheHeight: _glyphCacheSize,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.low,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _buildPlaceholderGlyph(isPurchased),
          ),
        );
      }
      // Без синхронной проверки File.existsSync() в build(): отсутствие файла
      // обрабатывается через errorBuilder, поэтому прокрутка не блокируется I/O.
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(img),
          width: 34,
          height: 34,
          cacheWidth: _glyphCacheSize,
          cacheHeight: _glyphCacheSize,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _buildPlaceholderGlyph(isPurchased),
        ),
      );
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

  Widget _buildTagChip(BuildContext context, bool isPurchased) {
    final hasTag = tagName != null && tagName!.trim().isNotEmpty;
    if (!hasTag) {
      return Container(
        width: double.infinity,
        height: 22,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(
              alpha: isPurchased ? 0.5 : 0.85,
            ),
            width: 1.0,
          ),
        ),
        child: Icon(
          Icons.label_off_outlined,
          size: 12,
          color: AppColors.textTertiary.withValues(
            alpha: isPurchased ? 0.55 : 0.75,
          ),
        ),
      );
    }

    final Color color =
        tagColor != null ? Color(tagColor!) : AppColors.textSecondary;
    final Color bgColor = isPurchased
        ? AppColors.surfaceVariant
        : color.withValues(alpha: 0.14);
    final Color textColor = isPurchased ? AppColors.textTertiary : color;
    final String label = tagName!.trim();
    final TextStyle labelStyle = AppTextStyles.labelMedium.copyWith(
      fontSize: 11,
      height: 1.1,
      fontWeight: FontWeight.w600,
      color: textColor,
    );

    return Container(
      width: double.infinity,
      height: 22,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: label.length <= _maxTagNameChars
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

  Widget _buildQuantityChip(BuildContext context, bool isPurchased) {
    return Container(
      width: double.infinity,
      height: 22,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 2),
      decoration: BoxDecoration(
        color: isPurchased
            ? AppColors.surfaceVariant
            : AppColors.notionWarmGreyBg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$quantity ${context.l10n.qtySuffix}',
          maxLines: 1,
          style: AppTextStyles.labelMedium.copyWith(
            fontSize: 11,
            height: 1.1,
            fontWeight: FontWeight.w600,
            color: AppColors.textTertiary,
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorChip(BuildContext context, bool isPurchased) {
    final hasAuthor = addedBy != null && addedBy!.trim().isNotEmpty;
    final authorLabel =
        hasAuthor ? addedBy!.trim() : context.l10n.notificationFamilyMember;
    final resolvedAvatarIndex =
        authorAvatarIndex ?? AppAvatars.indexOfIcon(authorIcon);
    final avatarColor = AppAvatars.getAvatarColor(resolvedAvatarIndex);
    final avatarBg = AppAvatars.getAvatarBackgroundColor(resolvedAvatarIndex);

    return Tooltip(
      message: authorLabel,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: isPurchased ? AppColors.surfaceVariant : avatarBg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: isPurchased
                ? AppColors.outlineVariant.withValues(alpha: 0.5)
                : avatarColor.withValues(alpha: 0.25),
            width: 1.0,
          ),
        ),
        child: Center(
          child: AppAvatarGlyph(
            avatarIndex: resolvedAvatarIndex,
            size: 19,
            color: isPurchased ? AppColors.textTertiary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  String _buildSemanticsLabel(
    BuildContext context,
    AppCurrency currency,
    bool isPurchased,
    double? displayPrice,
  ) {
    final parts = <String>[
      name,
      '$quantity ${context.l10n.qtySuffix}',
      if (displayPrice != null)
        formatCurrencySmart(displayPrice, currency: currency),
      if (storeName != null && storeName!.trim().isNotEmpty) storeName!.trim(),
      if (tagName != null && tagName!.trim().isNotEmpty) tagName!.trim(),
      if (note != null && note!.trim().isNotEmpty) note!.trim(),
      isPurchased ? context.l10n.purchasedSummary : context.l10n.toBuyAction,
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrencyScope.of(context);
    final isPurchased = status == ShoppingItemStatus.purchased;
    final price = estimatedPrice;
    final lineTotal = price == null ? null : price * quantity;

    final titleColor =
        isPurchased ? AppColors.notionWarmGrey : AppColors.textPrimary;
    final priceColor =
        isPurchased ? AppColors.textTertiary : AppColors.textPrimary;
    final noteColor =
        isPurchased ? AppColors.textTertiary : AppColors.textSecondary;

    final borderRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(14) : Radius.zero,
      bottom: isLast ? const Radius.circular(14) : Radius.zero,
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      button: onTap != null,
      checked: isPurchased,
      label: _buildSemanticsLabel(
        context,
        currency,
        isPurchased,
        lineTotal ?? price,
      ),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: 54,
        ),
        decoration: BoxDecoration(
          color: isPurchased ? AppColors.surfaceCompleted : AppColors.surface,
          borderRadius: borderRadius,
          border: Border(
            top: isFirst
                ? const BorderSide(color: AppColors.outlineVariant)
                : BorderSide.none,
            bottom: const BorderSide(color: AppColors.outlineVariant),
            left: const BorderSide(color: AppColors.outlineVariant),
            right: const BorderSide(color: AppColors.outlineVariant),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          child: InkWell(
            borderRadius: borderRadius,
            splashColor: Colors.transparent,
            highlightColor: AppColors.outlineVariant.withValues(alpha: 0.18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Компактный Notion-стиль глиф товара
                  _buildProductGlyph(context, isPurchased),
                  const SizedBox(width: 10),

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
                                  decorationColor: isPurchased
                                      ? AppColors.strikethrough
                                      : null,
                                  decorationThickness: isPurchased ? 1.1 : null,
                                  color: titleColor,
                                  fontSize: 15,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            if (price != null) ...[
                              const SizedBox(width: 8),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 76),
                                child: Tooltip(
                                  message: formatCurrencyExact(
                                    lineTotal ?? price,
                                    currency: currency,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      formatCurrencySmart(
                                        lineTotal ?? price,
                                        currency: currency,
                                      ),
                                      maxLines: 1,
                                      style: AppTextStyles.price(
                                        fontSize: 13,
                                        fontWeight: isPurchased
                                            ? FontWeight.w500
                                            : FontWeight.w600,
                                        color: priceColor,
                                      ),
                                    ),
                                  ),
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

                        // Нижняя строка свойств (Фиксированные слоты: Магазин, Тег, Количество, Автор)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 5,
                              child: StoreBadge(
                                store: store,
                                storeName: storeName,
                                muted: isPurchased,
                                showPlaceholder: true,
                                expand: true,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              flex: 5,
                              child: _buildTagChip(context, isPurchased),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              flex: 5,
                              child: _buildQuantityChip(context, isPurchased),
                            ),
                            const SizedBox(width: 6),
                            _buildAuthorChip(context, isPurchased),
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