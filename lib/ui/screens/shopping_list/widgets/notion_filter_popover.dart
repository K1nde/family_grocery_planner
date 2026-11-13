import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/stores/services/stores_service.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../../models/shopping_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Всплывающее карточное меню фильтрации товаров по магазинам, тегам и авторам в стиле Notion.
class NotionFilterPopover extends ConsumerStatefulWidget {
  const NotionFilterPopover({
    super.key,
    required this.items,
    required this.allStores,
    required this.maxHeight,
    this.selectedStores,
    this.selectedTags,
    this.selectedAuthors,
    required this.onStoresChanged,
    required this.onTagsChanged,
    required this.onAuthorsChanged,
    required this.onResetAll,
  });

  final List<ShoppingItem> items;
  final List<AppStore> allStores;
  final double maxHeight;
  final Set<String>? selectedStores;
  final Set<String>? selectedTags;
  final Set<String>? selectedAuthors;
  final ValueChanged<Set<String>?> onStoresChanged;
  final ValueChanged<Set<String>?> onTagsChanged;
  final ValueChanged<Set<String>?> onAuthorsChanged;
  final VoidCallback onResetAll;

  /// Показывает карточный поповер фильтрации, привязанный к кнопке [anchorKey].
  static void show({
    required BuildContext context,
    required GlobalKey anchorKey,
    required List<ShoppingItem> items,
    required List<AppStore> allStores,
    required Set<String>? selectedStores,
    required Set<String>? selectedTags,
    required Set<String>? selectedAuthors,
    required ValueChanged<Set<String>?> onStoresChanged,
    required ValueChanged<Set<String>?> onTagsChanged,
    required ValueChanged<Set<String>?> onAuthorsChanged,
    required VoidCallback onResetAll,
  }) {
    final renderBox =
        anchorKey.currentContext?.findRenderObject() as RenderBox?;
    final buttonOffset =
        renderBox?.localToGlobal(Offset.zero) ?? const Offset(120, 100);
    final buttonSize = renderBox?.size ?? const Size(100, 32);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.l10n.filter,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 140),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            alignment: Alignment.topLeft,
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, anim1, anim2) {
        final screenWidth = MediaQuery.of(ctx).size.width;
        final screenHeight = MediaQuery.of(ctx).size.height;
        const popoverWidth = 280.0;
        final left = math.max(
          12.0,
          math.min(buttonOffset.dx, screenWidth - popoverWidth - 12.0),
        );
        final top = buttonOffset.dy + buttonSize.height + 4;
        final maxHeight = math.max(220.0, screenHeight - top - 32.0);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ),
            Positioned(
              left: left,
              top: top,
              width: math.min(popoverWidth, screenWidth - 24.0),
              child: NotionFilterPopover(
                items: items,
                allStores: allStores,
                maxHeight: maxHeight,
                selectedStores: selectedStores,
                selectedTags: selectedTags,
                selectedAuthors: selectedAuthors,
                onStoresChanged: onStoresChanged,
                onTagsChanged: onTagsChanged,
                onAuthorsChanged: onAuthorsChanged,
                onResetAll: onResetAll,
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  ConsumerState<NotionFilterPopover> createState() =>
      _NotionFilterPopoverState();
}

class _FilterStoreItem {
  const _FilterStoreItem({
    required this.key,
    required this.name,
    this.iconName,
    required this.count,
  });

  final String key;
  final String name;
  final String? iconName;
  final int count;
}

class _NotionFilterPopoverState extends ConsumerState<NotionFilterPopover> {
  late Set<String>? _stores;
  late Set<String>? _tags;
  late Set<String>? _authors;

  @override
  void initState() {
    super.initState();
    _stores = widget.selectedStores != null
        ? Set<String>.from(widget.selectedStores!)
        : null;
    _tags = widget.selectedTags != null
        ? Set<String>.from(widget.selectedTags!)
        : null;
    _authors = widget.selectedAuthors != null
        ? Set<String>.from(widget.selectedAuthors!)
        : null;
  }

  void _toggleStore(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      final current =
          _stores != null ? Set<String>.from(_stores!) : <String>{};
      if (current.contains(key)) {
        current.remove(key);
      } else {
        current.add(key);
      }
      _stores = current.isEmpty ? null : current;
    });
    widget.onStoresChanged(_stores);
  }

  void _clearStores() {
    HapticFeedback.selectionClick();
    setState(() => _stores = null);
    widget.onStoresChanged(null);
  }

  void _toggleTag(String tagId) {
    HapticFeedback.selectionClick();
    setState(() {
      final current = _tags != null ? Set<String>.from(_tags!) : <String>{};
      if (current.contains(tagId)) {
        current.remove(tagId);
      } else {
        current.add(tagId);
      }
      _tags = current.isEmpty ? null : current;
    });
    widget.onTagsChanged(_tags);
  }

  void _clearTags() {
    HapticFeedback.selectionClick();
    setState(() => _tags = null);
    widget.onTagsChanged(null);
  }

  void _toggleAuthor(String author) {
    HapticFeedback.selectionClick();
    setState(() {
      final current =
          _authors != null ? Set<String>.from(_authors!) : <String>{};
      if (current.contains(author)) {
        current.remove(author);
      } else {
        current.add(author);
      }
      _authors = current.isEmpty ? null : current;
    });
    widget.onAuthorsChanged(_authors);
  }

  void _clearAuthors() {
    HapticFeedback.selectionClick();
    setState(() => _authors = null);
    widget.onAuthorsChanged(null);
  }

  void _resetAll() {
    HapticFeedback.selectionClick();
    setState(() {
      _stores = null;
      _tags = null;
      _authors = null;
    });
    widget.onResetAll();
  }

  @override
  Widget build(BuildContext context) {
    final hasActive = (_stores != null && _stores!.isNotEmpty) ||
        (_tags != null && _tags!.isNotEmpty) ||
        (_authors != null && _authors!.isNotEmpty);

    // 1. Доступные магазины (только те, которые реально есть у товаров в списке)
    final storeCountMap = <String, int>{};
    for (final item in widget.items) {
      final rawKey = item.storeKey.trim();
      final extractedName = rawKey.isNotEmpty
          ? StoresService.extractStoreName(rawKey).trim()
          : '';
      final key = extractedName.toLowerCase();
      if (key.isNotEmpty &&
          key != 'without_store' &&
          key != 'other' &&
          key != 'другой') {
        storeCountMap[key] = (storeCountMap[key] ?? 0) + 1;
      }
    }

    final availableStores = <_FilterStoreItem>[];
    final handledStoreKeys = <String>{};

    for (final store in widget.allStores) {
      final key = store.id.trim().toLowerCase();
      final count = storeCountMap[key] ?? 0;
      if (count > 0 &&
          key != 'other' &&
          key != 'другой' &&
          !handledStoreKeys.contains(key)) {
        availableStores.add(_FilterStoreItem(
          key: key,
          name: store.name,
          iconName: store.iconName,
          count: count,
        ));
        handledStoreKeys.add(key);
      }
    }

    for (final item in widget.items) {
      final rawKey = item.storeKey.trim();
      final extractedName = rawKey.isNotEmpty
          ? StoresService.extractStoreName(rawKey).trim()
          : '';
      final key = extractedName.toLowerCase();
      if (key.isNotEmpty &&
          key != 'other' &&
          key != 'другой' &&
          key != 'without_store' &&
          !handledStoreKeys.contains(key)) {
        final count = storeCountMap[key] ?? 0;
        if (count > 0) {
          availableStores.add(_FilterStoreItem(
            key: key,
            name: extractedName,
            iconName: 'store',
            count: count,
          ));
          handledStoreKeys.add(key);
        }
      }
    }

    final noStoreCount = widget.items.where((i) {
      final raw = i.storeKey.trim();
      final extracted = raw.isNotEmpty
          ? StoresService.extractStoreName(raw).trim()
          : '';
      final key = extracted.toLowerCase();
      return key.isEmpty ||
          key == 'without_store' ||
          key == 'other' ||
          key == 'другой';
    }).length;

    // 2. Доступные теги (только те, которые реально есть у товаров в списке)
    final allTags = ref.watch(customTagsProvider);
    final allTagsMap = {for (final t in allTags) t.id: t};

    final tagCountMap = <String, int>{};
    final customTagMap = <String, ItemTag>{};

    for (final item in widget.items) {
      final tagId = item.tagId?.trim();
      if (tagId != null && tagId.isNotEmpty) {
        tagCountMap[tagId] = (tagCountMap[tagId] ?? 0) + 1;
        if (!allTagsMap.containsKey(tagId) &&
            !customTagMap.containsKey(tagId)) {
          customTagMap[tagId] = ItemTag(
            id: tagId,
            name: item.tagName ?? tagId,
            colorValue: item.tagColor ?? ItemTag.presetColorValues.first,
          );
        }
      }
    }

    final availableTags = <ItemTag>[];
    for (final tagId in tagCountMap.keys) {
      final tag = allTagsMap[tagId] ?? customTagMap[tagId];
      if (tag != null) {
        availableTags.add(tag);
      }
    }
    availableTags
        .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final noTagCount = widget.items
        .where((i) => i.tagId == null || i.tagId!.trim().isEmpty)
        .length;

    // 3. Доступные авторы
    final authorCounts = <String, int>{};
    for (final item in widget.items) {
      final name = item.addedBy.trim();
      if (name.isNotEmpty) {
        authorCounts[name] = (authorCounts[name] ?? 0) + 1;
      }
    }
    final authorsList = authorCounts.keys.toList()..sort();

    final hasStoresSection =
        availableStores.isNotEmpty || (noStoreCount > 0 && availableStores.isNotEmpty);
    final hasTagsSection =
        availableTags.isNotEmpty || (noTagCount > 0 && availableTags.isNotEmpty);
    final hasAuthorsSection = authorsList.isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.outlineVariant, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Popover Header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 10, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    context.l10n.filter,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (hasActive)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _resetAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          context.l10n.filterResetAll,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),

            // Scrollable Sections
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // SECTION 1: STORES
                    if (hasStoresSection) ...[
                      _buildSectionHeader(
                        title: context.l10n.filterSectionStores,
                        activeCount: _stores?.length ?? 0,
                        onClear: _stores != null ? _clearStores : null,
                      ),
                      for (final store in availableStores)
                        _buildItemRow(
                          title: store.name,
                          count: store.count,
                          isChecked:
                              _stores != null && _stores!.contains(store.key),
                          leading: Icon(
                            StoreIcons.getIcon(store.iconName),
                            size: 14,
                            color: (_stores != null &&
                                    _stores!.contains(store.key))
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          onTap: () => _toggleStore(store.key),
                        ),
                      if (noStoreCount > 0)
                        _buildItemRow(
                          title: context.l10n.filterNoStore,
                          count: noStoreCount,
                          isChecked: _stores != null &&
                              _stores!.contains('__no_store__'),
                          leading: const Icon(
                            Icons.storefront_outlined,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                          onTap: () => _toggleStore('__no_store__'),
                        ),
                    ],

                    // SECTION 2: TAGS
                    if (hasTagsSection) ...[
                      if (hasStoresSection)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            indent: 10,
                            endIndent: 10,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                      _buildSectionHeader(
                        title: context.l10n.filterSectionTags,
                        activeCount: _tags?.length ?? 0,
                        onClear: _tags != null ? _clearTags : null,
                      ),
                      for (final tag in availableTags)
                        _buildItemRow(
                          title: tag.name,
                          count: tagCountMap[tag.id] ?? 0,
                          isChecked: _tags != null && _tags!.contains(tag.id),
                          leading: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: tag.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          onTap: () => _toggleTag(tag.id),
                        ),
                      if (noTagCount > 0)
                        _buildItemRow(
                          title: context.l10n.filterNoTag,
                          count: noTagCount,
                          isChecked: _tags != null && _tags!.contains(''),
                          leading: const Icon(
                            Icons.label_off_outlined,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                          onTap: () => _toggleTag(''),
                        ),
                    ],

                    // SECTION 3: AUTHORS
                    if (hasAuthorsSection) ...[
                      if (hasStoresSection || hasTagsSection)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 4),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            indent: 10,
                            endIndent: 10,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                      _buildSectionHeader(
                        title: context.l10n.filterSectionAuthors,
                        activeCount: _authors?.length ?? 0,
                        onClear: _authors != null ? _clearAuthors : null,
                      ),
                      for (final author in authorsList)
                        _buildItemRow(
                          title: author,
                          count: authorCounts[author] ?? 0,
                          isChecked:
                              _authors != null && _authors!.contains(author),
                          leading: const Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          onTap: () => _toggleAuthor(author),
                        ),
                    ],

                    if (!hasStoresSection &&
                        !hasTagsSection &&
                        !hasAuthorsSection)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Text(
                          context.l10n.filterEmptyOptions,
                          style:
                              AppTextStyles.bodySecondary.copyWith(fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required int activeCount,
    VoidCallback? onClear,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 10, 4),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textTertiary,
            ),
          ),
          if (activeCount > 0) ...[
            const SizedBox(width: 4),
            Text(
              '($activeCount)',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          const Spacer(),
          if (onClear != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClear,
              child: Text(
                context.l10n.filterResetSection,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemRow({
    required String title,
    required int count,
    required bool isChecked,
    required Widget leading,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: AppColors.outlineVariant.withValues(alpha: 0.15),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              _buildNotionCheckbox(isChecked),
              const SizedBox(width: 8),
              leading,
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
                    color: isChecked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '($count)',
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotionCheckbox(bool isChecked) {
    return Semantics(
      checked: isChecked,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: isChecked ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(3.5),
          border: Border.all(
            color: isChecked ? AppColors.primary : AppColors.outlineVariant,
            width: 1.2,
          ),
        ),
        child: isChecked
            ? const Center(
                child: Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              )
            : null,
      ),
    );
  }
}
