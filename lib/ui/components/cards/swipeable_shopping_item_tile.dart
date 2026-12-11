import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../theme/app_avatars.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import '../fields/store_selector.dart';
import 'shopping_item_tile.dart';
import 'swipe_drag_controller.dart';

class SwipeableShoppingItemTile extends ConsumerStatefulWidget {
  const SwipeableShoppingItemTile({
    super.key,
    required this.item,
    this.isFirst = false,
    this.isLast = false,
    required this.onToggle,
    required this.onDelete,
    required this.onTap,
    this.authorIcon,
    this.authorAvatarIndex,
    this.metadataAlreadySynced = false,
  });

  final ShoppingItem item;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final IconData? authorIcon;
  final int? authorAvatarIndex;
  final bool metadataAlreadySynced;

  @override
  ConsumerState<SwipeableShoppingItemTile> createState() =>
      _SwipeableShoppingItemTileState();
}

class _SwipeableShoppingItemTileState
    extends ConsumerState<SwipeableShoppingItemTile>
    with SingleTickerProviderStateMixin {
  final SwipeDragController _drag = SwipeDragController();

  @visibleForTesting
  bool get hasAllocatedAnimationController => _drag.hasAllocatedController;

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _drag.handleDragStart();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    _drag.handleDragUpdate(details.primaryDelta ?? 0.0);
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _drag.handleDragEnd(
      vsync: this,
      isMounted: () => mounted,
      onRightTriggered: widget.onToggle,
      onLeftTriggered: widget.onDelete,
    );
  }

  StoreType _storeKeyToType(String key) => switch (key.toLowerCase()) {
    'walmart' => StoreType.walmart,
    'kroger' => StoreType.kroger,
    _ => StoreType.other,
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final item = widget.item;
    final String effectiveStoreKey;
    final String? effectiveTagName;
    final int? effectiveTagColor;

    if (widget.metadataAlreadySynced) {
      effectiveStoreKey = item.storeKey;
      effectiveTagName = item.tagName;
      effectiveTagColor = item.tagColor;
    } else {
      final tagId = item.tagId?.trim();
      final liveTag = (tagId != null && tagId.isNotEmpty)
          ? ref.watch(tagsByIdProvider.select((map) => map[tagId]))
          : null;
      final storeRenames = ref.watch(storeRenamesProvider);
      final allStores = ref.watch(allStoresProvider);
      effectiveStoreKey =
          resolveSyncedStoreKey(item.storeKey, storeRenames, allStores);
      effectiveTagName = liveTag?.name ?? item.tagName;
      effectiveTagColor = liveTag?.colorValue ?? item.tagColor;
    }

    final isDone = item.isDone;
    final rightActionLabel =
        isDone ? context.l10n.toBuyAction : context.l10n.purchasedSummary;
    final deleteLabel = context.l10n.deleteAction;
    final customActions = <CustomSemanticsAction, VoidCallback>{
      CustomSemanticsAction(label: rightActionLabel): widget.onToggle,
      CustomSemanticsAction(label: deleteLabel): widget.onDelete,
    };

    final tile = ShoppingItemTile(
      name: item.name,
      store: _storeKeyToType(effectiveStoreKey),
      storeName: effectiveStoreKey,
      storeNameAlreadySynced: true,
      tagName: effectiveTagName,
      tagColor: effectiveTagColor,
      quantity: item.quantity,
      estimatedPrice: item.estimatedPrice,
      note: item.note,
      status: isDone
          ? ShoppingItemStatus.purchased
          : ShoppingItemStatus.planned,
      addedBy: item.addedBy,
      authorIcon: widget.authorIcon ??
          AppAvatars.getAvatarIcon(item.authorAvatarIndex),
      authorAvatarIndex: widget.authorAvatarIndex ??
          (widget.authorIcon != null
              ? AppAvatars.indexOfIcon(widget.authorIcon)
              : item.authorAvatarIndex),
      imageUrl: item.imageUrl,
      isFirst: widget.isFirst,
      isLast: widget.isLast,
      onTap: widget.onTap,
      onToggle: widget.onToggle,
    );

    final borderRadius = BorderRadius.vertical(
      top: widget.isFirst ? const Radius.circular(AppRadius.large) : Radius.zero,
      bottom:
          widget.isLast ? const Radius.circular(AppRadius.large) : Radius.zero,
    );

    return Semantics(
      customSemanticsActions: customActions,
      child: GestureDetector(
        onHorizontalDragStart: _onHorizontalDragStart,
        onHorizontalDragUpdate: _onHorizontalDragUpdate,
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: ValueListenableBuilder<double>(
          valueListenable: _drag.extent,
          child: tile,
          builder: (context, dragExtent, child) {
            final isRightSwipe = dragExtent > 1.0;
            final isLeftSwipe = dragExtent < -1.0;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Фоновая кнопка действия с красивым скруглением и тенью
                Positioned.fill(
                  child: isRightSwipe
                      ? Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: isDone
                                ? colors.notionBlueBg
                                : colors.notionGreenBg,
                            borderRadius: borderRadius,
                            border: Border.all(
                              color: isDone
                                  ? colors.notionBlue.withValues(alpha: 0.25)
                                  : colors.notionGreen.withValues(alpha: 0.25),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDone
                                    ? Icons.replay_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: isDone
                                    ? colors.notionBlue
                                    : colors.notionGreen,
                                size: 22,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                rightActionLabel,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDone
                                      ? colors.notionBlue
                                      : colors.notionGreen,
                                ),
                              ),
                            ],
                          ),
                        )
                      : isLeftSwipe
                          ? Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              decoration: BoxDecoration(
                                color: colors.notionRedBg,
                                borderRadius: borderRadius,
                                border: Border.all(
                                  color: colors.notionRed.withValues(alpha: 0.25),
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    deleteLabel,
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.notionRed,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    color: colors.notionRed,
                                    size: 22,
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                ),

                // Сдвигаемая карточка товара без перестройки дочернего виджета
                Transform.translate(
                  offset: Offset(dragExtent, 0),
                  child: child,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
