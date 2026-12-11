import 'package:flutter/material.dart';

import '../../../core/currency/app_currency.dart';
import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/string_utils.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
import '../../../models/shopping_list.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Карточка списка покупок в минималистичном стиле Notion.
/// Единая анатомия с ShoppingItemTile: без устаревших разделителей и тяжелых блоков.
class ShoppingListCard extends StatelessWidget {
  const ShoppingListCard({
    super.key,
    required this.list,
    required this.totalItems,
    this.purchasedItems = 0,
    this.totalCost = 0.0,
    required this.authorAvatarIndices,
    this.isDone = false,
    this.isFirst = true,
    this.isLast = true,
    this.onTap,
    this.onEdit,
    this.onRename,
    this.onDelete,
  });

  final ShoppingList list;
  final int totalItems;
  final int purchasedItems;
  final double totalCost;
  final List<int> authorAvatarIndices;
  final bool isDone;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  Widget _buildListGlyph(AppThemeColors colors) {
    final accentColor = ListIconResolver.resolveColor(list.emoji);
    final bgColor = ListIconResolver.resolveBackgroundColor(list.emoji);
    final effectiveBg = isDone
        ? colors.surfaceVariant
        : colors.adaptIconBackground(bgColor, accentColor);
    final effectiveFg =
        isDone ? colors.textTertiary : colors.adaptIconColor(accentColor);

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: AppRadius.smallBorder,
        border: isDone ? null : colors.adaptIconBorder(accentColor),
      ),
      child: Center(
        child: Icon(
          isDone ? Icons.check_rounded : ListIconResolver.resolve(list.emoji),
          size: 19,
          color: effectiveFg,
        ),
      ),
    );
  }

  Widget _buildAvatarsStack(BuildContext context, AppThemeColors colors) {
    if (authorAvatarIndices.isEmpty) {
      return const SizedBox.shrink();
    }

    final brightness = Theme.of(context).brightness;
    final visibleAvatars = authorAvatarIndices.take(3).toList();
    const double avatarSize = 20.0;
    const double overlap = 4.0;

    final double width =
        avatarSize + (visibleAvatars.length - 1) * (avatarSize - overlap);

    return SizedBox(
      height: avatarSize,
      width: width,
      child: Stack(
        children: [
          for (int i = 0; i < visibleAvatars.length; i++)
            Positioned(
              left: i * (avatarSize - overlap),
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.xsBorder,
                  color: isDone
                      ? (colors.isDark
                          ? AppAvatars.mutedPortraitBg
                          : colors.surfaceVariant)
                      : AppAvatars.getAvatarBackgroundColor(
                          visibleAvatars[i],
                          brightness: brightness,
                        ),
                  border: Border.all(
                    color: isDone ? colors.surfaceCompleted : colors.surface,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: AppAvatarGlyph(
                    avatarIndex: visibleAvatars[i],
                    size: 15,
                    color: isDone
                        ? AppAvatars.mutedPortraitInk
                        : AppAvatars.portraitInk,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _buildSemanticsLabel(
    BuildContext context,
    AppCurrency currency,
    bool hasProgress,
  ) {
    final statusText = isDone
        ? context.l10n.purchasedSummary
        : (hasProgress
            ? context.l10n.listProgressBought(purchasedItems, totalItems)
            : context.l10n.itemsCount(totalItems));
    final parts = <String>[
      list.name,
      statusText,
      if (totalCost > 0) formatCurrencySmart(totalCost, currency: currency),
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final currency = AppCurrencyScope.of(context);
    final bool hasProgress = !isDone && purchasedItems > 0 && totalItems > 0;
    final double progress =
        totalItems > 0 ? (purchasedItems / totalItems).clamp(0.0, 1.0) : 0.0;

    final borderRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(AppRadius.large) : Radius.zero,
      bottom: isLast ? const Radius.circular(AppRadius.large) : Radius.zero,
    );

    final borderColor = isDone
        ? colors.outlineVariant.withValues(alpha: 0.7)
        : colors.outlineVariant;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      button: onTap != null,
      checked: isDone,
      label: _buildSemanticsLabel(context, currency, hasProgress),
      child: Container(
        decoration: BoxDecoration(
          color: isDone ? colors.surfaceCompleted : colors.surface,
          borderRadius: borderRadius,
          border: Border(
            top: isFirst
                ? BorderSide(color: borderColor, width: 1.0)
                : BorderSide.none,
            bottom: BorderSide(color: borderColor, width: 1.0),
            left: BorderSide(color: borderColor, width: 1.0),
            right: BorderSide(color: borderColor, width: 1.0),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            onLongPress: onEdit ?? onRename,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: AppSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Пастельный Notion-глиф списка (без лишних обводок)
                  _buildListGlyph(colors),
                  const SizedBox(width: AppSpacing.md),

                  // Основная информация: Название и чипы метаданных
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Название списка
                          Text(
                            list.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontSize: 16,
                              fontWeight:
                                  isDone ? FontWeight.w500 : FontWeight.w600,
                              color: isDone
                                  ? colors.notionWarmGrey
                                  : colors.textPrimary,
                              decoration:
                                  isDone ? TextDecoration.lineThrough : null,
                              decorationColor:
                                  isDone ? colors.strikethrough : null,
                              decorationThickness: isDone ? 1.1 : null,
                              height: 1.3,
                            ),
                          ),

                          const SizedBox(height: 5),

                          // Чипы: количество элементов/прогресс, общая стоимость и участники
                          Wrap(
                            spacing: 6,
                            runSpacing: AppSpacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              // Чип количества товаров / прогресса в каноничной палитре Notion
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6.5,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDone
                                      ? colors.surfaceVariant
                                      : (hasProgress
                                          ? colors.notionGreenBg
                                          : colors.notionWarmGreyBg),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  isDone
                                      ? context.l10n.purchasedSummary
                                      : (hasProgress
                                          ? context.l10n.listProgressBought(
                                              purchasedItems, totalItems)
                                          : context.l10n.itemsCount(totalItems)),
                                  style: AppTextStyles.labelMedium.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDone
                                        ? colors.textTertiary
                                        : (hasProgress
                                            ? colors.notionGreen
                                            : colors.textTertiary),
                                  ),
                                ),
                              ),

                              // Лаконичный чип общей стоимости в стиле Notion ($XX.XX)
                              if (totalCost > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? colors.surfaceVariant
                                            .withValues(alpha: 0.5)
                                        : colors.notionWarmGreyBg,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    formatCurrencySmart(
                                      totalCost,
                                      currency: currency,
                                    ),
                                    style: AppTextStyles.price(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDone
                                          ? colors.textTertiary
                                          : colors.textPrimary,
                                    ),
                                  ),
                                ),

                              if (authorAvatarIndices.isNotEmpty)
                                _buildAvatarsStack(context, colors),
                            ],
                          ),

                          // Тонкий минималистичный прогресс-бар Notion
                          if (!isDone && totalItems > 0 && purchasedItems > 0) ...[
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: SizedBox(
                                height: 3,
                                child: LinearProgressIndicator(
                                  value: progress,
                                  backgroundColor: colors.notionWarmGreyBg,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colors.primaryAccent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Единая лаконичная кнопка редактирования списка в стиле Notion
                  if (onEdit != null || onRename != null)
                    Semantics(
                      button: true,
                      excludeSemantics: true,
                      label: context.l10n.editListAction,
                      child: Tooltip(
                        message: context.l10n.editListAction,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(AppRadius.xs + 1),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.xs + 1),
                              splashColor: Colors.transparent,
                              highlightColor: colors.surfaceVariant,
                              onTap: onEdit ?? onRename,
                              child: Center(
                                child: Icon(
                                  Icons.edit_outlined,
                                  size: 16.5,
                                  color: colors.textTertiary,
                                ),
                              ),
                            ),
                          ),
                        ),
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
