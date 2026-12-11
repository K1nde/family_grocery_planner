import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/currency/app_currency.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../models/shopping_item.dart';
import '../../../components/popovers/notion_anchored_popover.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import 'group_header_delegate.dart';
import 'notion_filter_popover.dart';

/// Верхняя панель фильтрации, группировки и отображения бюджета списка покупок в стиле Notion.
class ShoppingListFilterBar extends StatefulWidget {
  const ShoppingListFilterBar({
    super.key,
    required this.items,
    required this.allStores,
    required this.currentGrouping,
    required this.onGroupingChanged,
    required this.selectedStores,
    required this.selectedTags,
    required this.selectedAuthors,
    required this.onStoresChanged,
    required this.onTagsChanged,
    required this.onAuthorsChanged,
    required this.onResetFilters,
    this.totalListPrice = 0.0,
  });

  final List<ShoppingItem> items;
  final List<AppStore> allStores;
  final GroupingMode currentGrouping;
  final ValueChanged<GroupingMode> onGroupingChanged;
  final Set<String>? selectedStores;
  final Set<String>? selectedTags;
  final Set<String>? selectedAuthors;
  final ValueChanged<Set<String>?> onStoresChanged;
  final ValueChanged<Set<String>?> onTagsChanged;
  final ValueChanged<Set<String>?> onAuthorsChanged;
  final VoidCallback onResetFilters;
  final double totalListPrice;

  @override
  State<ShoppingListFilterBar> createState() => _ShoppingListFilterBarState();
}

class _ShoppingListFilterBarState extends State<ShoppingListFilterBar> {
  final GlobalKey _groupingButtonKey = GlobalKey();
  final GlobalKey _filterButtonKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrencyScope.of(context);
    final groupingLabel = switch (widget.currentGrouping) {
      GroupingMode.none => context.l10n.groupingNoGroups,
      GroupingMode.tag => context.l10n.groupingByTags,
      GroupingMode.store => context.l10n.groupingByStores,
    };

    int activeFiltersCount = 0;
    if (widget.selectedStores != null && widget.selectedStores!.isNotEmpty) {
      activeFiltersCount += widget.selectedStores!.length;
    }
    if (widget.selectedTags != null && widget.selectedTags!.isNotEmpty) {
      activeFiltersCount += widget.selectedTags!.length;
    }
    if (widget.selectedAuthors != null && widget.selectedAuthors!.isNotEmpty) {
      activeFiltersCount += widget.selectedAuthors!.length;
    }
    final hasActiveFilters = activeFiltersCount > 0;

    final filtersLabel = hasActiveFilters
        ? context.l10n.filterCountLabel(activeFiltersCount)
        : context.l10n.filter;

    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final useStackedLayout =
              textScale >= 1.5 || constraints.maxWidth < 300;
          final maxPillWidth = useStackedLayout ? constraints.maxWidth : null;

          final groupingPill = _buildNotionDropdownPill<GroupingMode>(
            context: context,
            anchorKey: _groupingButtonKey,
            icon: widget.currentGrouping != GroupingMode.none
                ? Icons.grid_view_rounded
                : Icons.format_list_bulleted_rounded,
            label: groupingLabel,
            isActive: widget.currentGrouping != GroupingMode.none,
            maxWidth: maxPillWidth,
            items: [
              NotionDropdownMenuItem(
                value: GroupingMode.none,
                title: context.l10n.groupingNoGrouping,
                icon: Icons.format_list_bulleted_rounded,
                isSelected: widget.currentGrouping == GroupingMode.none,
              ),
              NotionDropdownMenuItem(
                value: GroupingMode.tag,
                title: context.l10n.groupingByTags,
                icon: Icons.label_outline_rounded,
                isSelected: widget.currentGrouping == GroupingMode.tag,
              ),
              NotionDropdownMenuItem(
                value: GroupingMode.store,
                title: context.l10n.groupingByStores,
                icon: Icons.storefront_outlined,
                isSelected: widget.currentGrouping == GroupingMode.store,
              ),
            ],
            onSelected: widget.onGroupingChanged,
            onClear: widget.currentGrouping != GroupingMode.none
                ? () => widget.onGroupingChanged(GroupingMode.none)
                : null,
          );

          final filterPill = _buildFilterPill(
            context: context,
            filtersLabel: filtersLabel,
            hasActiveFilters: hasActiveFilters,
            maxWidth: maxPillWidth,
          );

          final totalWidget = widget.totalListPrice > 0
              ? _buildTotalPriceBadge(
                  context,
                  currency: currency,
                  maxWidth: useStackedLayout ? constraints.maxWidth : 148,
                )
              : null;

          if (useStackedLayout) {
            return Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                groupingPill,
                filterPill,
                if (totalWidget != null) totalWidget,
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      groupingPill,
                      const SizedBox(width: 8),
                      filterPill,
                    ],
                  ),
                ),
              ),
              if (totalWidget != null) ...[
                const SizedBox(width: 8),
                totalWidget,
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _wrapFlexibleIfBounded(bool isBounded, Widget child) {
    return isBounded ? Flexible(child: child) : child;
  }

  Widget _buildFilterPill({
    required BuildContext context,
    required String filtersLabel,
    required bool hasActiveFilters,
    double? maxWidth,
  }) {
    final colors = AppThemeColors.of(context);
    final isBounded = maxWidth != null;

    return Container(
      key: _filterButtonKey,
      constraints: BoxConstraints(
        minHeight: 32,
        maxWidth: maxWidth ?? double.infinity,
      ),
      decoration: BoxDecoration(
        color: hasActiveFilters
            ? colors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: AppRadius.smallBorder,
        border: Border.all(
          color: hasActiveFilters ? colors.primary : colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _wrapFlexibleIfBounded(
            isBounded,
            Semantics(
              container: true,
              excludeSemantics: true,
              button: true,
              selected: hasActiveFilters,
              label: filtersLabel,
              child: InkWell(
                borderRadius: AppRadius.smallBorder,
                splashColor: Colors.transparent,
                highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
                onTap: () => NotionFilterPopover.show(
                  context: context,
                  anchorKey: _filterButtonKey,
                  items: widget.items,
                  allStores: widget.allStores,
                  selectedStores: widget.selectedStores,
                  selectedTags: widget.selectedTags,
                  selectedAuthors: widget.selectedAuthors,
                  onStoresChanged: widget.onStoresChanged,
                  onTagsChanged: widget.onTagsChanged,
                  onAuthorsChanged: widget.onAuthorsChanged,
                  onResetAll: widget.onResetFilters,
                ),
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 9,
                    right: hasActiveFilters ? 3 : 8,
                    top: 5,
                    bottom: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 14,
                        color: hasActiveFilters
                            ? colors.primaryText
                            : colors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      _wrapFlexibleIfBounded(
                        isBounded,
                        Text(
                          filtersLabel,
                          maxLines: isBounded ? 1 : null,
                          overflow: isBounded ? TextOverflow.ellipsis : null,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: hasActiveFilters
                                ? colors.primaryText
                                : colors.textPrimary,
                            fontWeight: hasActiveFilters
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: hasActiveFilters
                            ? colors.primaryText
                            : colors.textTertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (hasActiveFilters)
            Semantics(
              button: true,
              label: context.l10n.resetFilter,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onResetFilters();
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 2, right: 8),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTotalPriceBadge(
    BuildContext context, {
    required AppCurrency currency,
    required double maxWidth,
  }) {
    final colors = AppThemeColors.of(context);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${context.l10n.estimatedTotal}: ${formatCurrencySmart(widget.totalListPrice, currency: currency)}',
      child: Tooltip(
        message:
            '${context.l10n.estimatedTotal}: ${formatCurrencyExact(widget.totalListPrice, currency: currency)}',
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  context.l10n.listTotalPrefix,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.textTertiary,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  formatCurrencySmart(
                    widget.totalListPrice,
                    currency: currency,
                  ),
                  style: AppTextStyles.price(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotionDropdownPill<T>({
    required BuildContext context,
    required GlobalKey anchorKey,
    required IconData icon,
    required String label,
    required bool isActive,
    required List<NotionDropdownMenuItem<T>> items,
    required ValueChanged<T> onSelected,
    VoidCallback? onClear,
    double? maxWidth,
  }) {
    final colors = AppThemeColors.of(context);
    final isBounded = maxWidth != null;

    return Container(
      key: anchorKey,
      constraints: BoxConstraints(
        minHeight: 32,
        maxWidth: maxWidth ?? double.infinity,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? colors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: AppRadius.smallBorder,
        border: Border.all(
          color: isActive ? colors.primary : colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _wrapFlexibleIfBounded(
            isBounded,
            Semantics(
              button: true,
              excludeSemantics: true,
              selected: isActive,
              label: label,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: AppRadius.smallBorder,
                  splashColor: Colors.transparent,
                  highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    showNotionDropdownPopover<T>(
                      context: context,
                      anchorKey: anchorKey,
                      items: items,
                      width: 200,
                      onSelected: onSelected,
                    );
                  },
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 9,
                      right: onClear != null ? 3 : 8,
                      top: 5,
                      bottom: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 14,
                          color: isActive
                              ? colors.primary
                              : colors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        _wrapFlexibleIfBounded(
                          isBounded,
                          Text(
                            label,
                            maxLines: isBounded ? 1 : null,
                            overflow: isBounded ? TextOverflow.ellipsis : null,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: isActive
                                  ? colors.primary
                                  : colors.textPrimary,
                              fontWeight: isActive
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: isActive
                              ? colors.primary
                              : colors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (onClear != null)
            Semantics(
              button: true,
              label: context.l10n.resetFilter,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onClear();
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 2, right: 8),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
