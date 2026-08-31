import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

enum StoreType {
  walmart,
  kroger,
  other,
}

extension StoreTypeX on StoreType {
  String get label {
    switch (this) {
      case StoreType.walmart:
        return 'Walmart';
      case StoreType.kroger:
        return 'Kroger';
      case StoreType.other:
        return 'Other';
    }
  }

  String localizedLabel(BuildContext context) {
    switch (this) {
      case StoreType.walmart:
        return 'Walmart';
      case StoreType.kroger:
        return 'Kroger';
      case StoreType.other:
        return context.l10n.storeOther;
    }
  }

  String description(BuildContext context) {
    switch (this) {
      case StoreType.walmart:
        return 'Крупнейшая торговая сеть';
      case StoreType.kroger:
        return 'Сеть продуктовых супермаркетов';
      case StoreType.other:
        return 'Любой другой магазин или рынок';
    }
  }
}

/// Фирменный логотип Walmart с использованием изображения из lib/assets/images/walmart.png (walmart.jpg).
class WalmartLogo extends StatelessWidget {
  const WalmartLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0071DC),
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0071DC).withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.12),
      child: Center(
        child: Image.asset(
          'lib/assets/images/walmart.png',
          width: size * 0.76,
          height: size * 0.76,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            'lib/assets/images/walmart.jpg',
            fit: BoxFit.contain,
            errorBuilder: (context2, error2, stackTrace2) => Icon(
              Icons.shopping_bag_rounded,
              color: Colors.white,
              size: size * 0.6,
            ),
          ),
        ),
      ),
    );
  }
}

/// Фирменный логотип Kroger с использованием изображения из lib/assets/images/Kroger.png (kroger.jpg).
class KrogerLogo extends StatelessWidget {
  const KrogerLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0C479D),
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C479D).withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.12),
      child: Center(
        child: Image.asset(
          'lib/assets/images/Kroger.png',
          width: size * 0.76,
          height: size * 0.76,
          fit: BoxFit.contain,
          color: Colors.white,
          errorBuilder: (context, error, stackTrace) => Image.asset(
            'lib/assets/images/kroger.jpg',
            fit: BoxFit.contain,
            color: Colors.white,
            errorBuilder: (context2, error2, stackTrace2) => Image.asset(
              'lib/assets/images/kroger.png',
              fit: BoxFit.contain,
              color: Colors.white,
              errorBuilder: (context3, error3, stackTrace3) => Icon(
                Icons.shopping_cart_rounded,
                color: Colors.white,
                size: size * 0.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Иконка для других / кастомных магазинов.
class OtherStoreLogo extends StatelessWidget {
  const OtherStoreLogo({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryAccent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          color: AppColors.primaryShadow,
          size: size * 0.60,
        ),
      ),
    );
  }
}

/// Выбор магазина в стиле полей авторизации и модальных шторок приложения.
class StoreSelector extends StatelessWidget {
  const StoreSelector({
    super.key,
    required this.selected,
    this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  final StoreType selected;
  final ValueChanged<StoreType>? onChanged;
  final String? errorText;
  final bool enabled;

  static Widget buildStoreLogo(StoreType store, {double size = 26}) {
    switch (store) {
      case StoreType.walmart:
        return WalmartLogo(size: size);
      case StoreType.kroger:
        return KrogerLogo(size: size);
      case StoreType.other:
        return OtherStoreLogo(size: size);
    }
  }

  static void showStorePicker(
    BuildContext context, {
    required StoreType currentStore,
    required ValueChanged<StoreType> onSelect,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                // Верхний индикатор перетаскивания (drag handle)
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),

                // Шапка шторки
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.storefront_rounded,
                              size: 20,
                              color: AppColors.primaryShadow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            context.l10n.storeLabel,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),

                // Список доступных магазинов
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    children: StoreType.values.map((store) {
                      final isSelected = store == currentStore;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: AppRadius.mediumBorder,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            onSelect(store);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryAccent
                                      .withValues(alpha: 0.08)
                                  : AppColors.background,
                              borderRadius: AppRadius.mediumBorder,
                              border: Border.all(
                                color: isSelected
                                  ? AppColors.primaryAccent
                                  : AppColors.divider,
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                buildStoreLogo(store, size: 32),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        store.localizedLabel(context),
                                        style:
                                            AppTextStyles.bodyPrimary.copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        store.description(context),
                                        style: AppTextStyles.bodySecondary
                                            .copyWith(
                                          color: AppColors.textTertiary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primaryShadow,
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.storeLabel,
          style: AppTextStyles.authFieldLabel,
        ),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: AppRadius.mediumBorder,
          onTap: enabled && onChanged != null
              ? () => showStorePicker(
                    context,
                    currentStore: selected,
                    onSelect: onChanged!,
                  )
              : null,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mediumBorder,
              border: Border.all(
                color: errorText != null
                    ? AppColors.error
                    : AppColors.divider,
              ),
            ),
            child: Row(
              children: [
                buildStoreLogo(selected, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selected.localizedLabel(context),
                    style: AppTextStyles.authFieldText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTextStyles.labelSmall.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}