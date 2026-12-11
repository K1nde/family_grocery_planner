import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/stores/models/app_store.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../../models/shopping_item.dart';
import '../../../components/chips/store_badge.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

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

  bool _hasComputedOptions = false;
  List<ShoppingItem>? _cachedItems;
  List<AppStore>? _cachedWidgetStores;
  List<AppStore>? _cachedWatchedStores;
  Map<String, String>? _cachedStoreRenames;
  List<ItemTag>? _cachedAllTags;

  List<AppStore> _effectiveAllStores = const [];
  List<_FilterStoreItem> _availableStores = const [];
  int _noStoreCount = 0;
  List<ItemTag> _availableTags = const [];
  Map<String, int> _tagCountMap = const {};
  int _noTagCount = 0;
  Map<String, int> _authorCounts = const {};
  List<String> _authorsList = const [];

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
    _recomputeOptions(
      watchedStores: ref.read(allStoresProvider),
      storeRenames: ref.read(storeRenamesProvider),
      allTags: ref.read(customTagsProvider),
    );
  }

  @override
  void didUpdateWidget(covariant NotionFilterPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items) ||
        !identical(oldWidget.allStores, widget.allStores)) {
      _recomputeOptions(
        watchedStores: ref.read(allStoresProvider),
        storeRenames: ref.read(storeRenamesProvider),
        allTags: ref.read(customTagsProvider),
      );
    }
  }

  void _ensureOptionsComputed({
    required List<AppStore> watchedStores,
    required Map<String, String> storeRenames,
    required List<ItemTag> allTags,
  }) {
    if (_hasComputedOptions &&
        identical(_cachedItems, widget.items) &&
        identical(_cachedWidgetStores, widget.allStores) &&
        identical(_cachedWatchedStores, watchedStores) &&
        identical(_cachedStoreRenames, storeRenames) &&
        identical(_cachedAllTags, allTags)) {
      return;
    }
    _recomputeOptions(
      watchedStores: watchedStores,
      storeRenames: storeRenames,
      allTags: allTags,
    );
  }

  void _recomputeOptions({
    required List<AppStore> watchedStores,
    required Map<String, String> storeRenames,
    required List<ItemTag> allTags,
  }) {
    _hasComputedOptions = true;
    _cachedItems = widget.items;
    _cachedWidgetStores = widget.allStores;
    _cachedWatchedStores = watchedStores;
    _cachedStoreRenames = storeRenames;
    _cachedAllTags = allTags;

    final effectiveAllStores =
        _resolveEffectiveStores(watchedStores, storeRenames);
    final storeCache = <String, String>{};
    final storeCountMap = <String, int>{};
    final unlistedStoreNames = <String, String>{};
    var noStoreCount = 0;

    final allTagsMap = {for (final t in allTags) t.id: t};
    final tagCountMap = <String, int>{};
    final customTagMap = <String, ItemTag>{};
    var noTagCount = 0;

    final authorCounts = <String, int>{};

    for (final item in widget.items) {
      // 1. Store accumulation with local storeCache
      final rawStoreKey = item.storeKey;
      final extractedName = rawStoreKey.isEmpty
          ? ''
          : (storeCache[rawStoreKey] ??= resolveSyncedStoreKey(
              rawStoreKey,
              storeRenames,
              effectiveAllStores,
            ));
      final storeKey = extractedName.toLowerCase();
      if (storeKey.isEmpty ||
          storeKey == 'without_store' ||
          storeKey == 'other' ||
          storeKey == 'другой') {
        noStoreCount++;
      } else {
        storeCountMap[storeKey] = (storeCountMap[storeKey] ?? 0) + 1;
        unlistedStoreNames.putIfAbsent(storeKey, () => extractedName);
      }

      // 2. Tag accumulation
      final tagId = item.tagId?.trim();
      if (tagId == null || tagId.isEmpty) {
        noTagCount++;
      } else {
        tagCountMap[tagId] = (tagCountMap[tagId] ?? 0) + 1;
        if (!allTagsMap.containsKey(tagId) && !customTagMap.containsKey(tagId)) {
          customTagMap[tagId] = ItemTag(
            id: tagId,
            name: item.tagName ?? tagId,
            colorValue: item.tagColor ?? ItemTag.presetColorValues.first,
          );
        }
      }

      // 3. Author accumulation
      final author = item.addedBy.trim();
      if (author.isNotEmpty) {
        authorCounts[author] = (authorCounts[author] ?? 0) + 1;
      }
    }

    final availableStores = <_FilterStoreItem>[];
    final handledStoreKeys = <String>{};

    for (final store in effectiveAllStores) {
      final key = store.name.trim().toLowerCase();
      final count = storeCountMap[key] ?? 0;
      if (count > 0 &&
          key != 'other' &&
          key != 'другой' &&
          !handledStoreKeys.contains(key)) {
        availableStores.add(
          _FilterStoreItem(
            key: key,
            name: store.name,
            iconName: store.iconName,
            count: count,
          ),
        );
        handledStoreKeys.add(key);
      }
    }

    for (final entry in storeCountMap.entries) {
      final key = entry.key;
      if (handledStoreKeys.contains(key)) continue;
      final count = entry.value;
      if (count > 0) {
        availableStores.add(
          _FilterStoreItem(
            key: key,
            name: unlistedStoreNames[key] ?? key,
            iconName: 'store',
            count: count,
          ),
        );
        handledStoreKeys.add(key);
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

    final authorsList = authorCounts.keys.toList()..sort();

    _effectiveAllStores = effectiveAllStores;
    _availableStores = availableStores;
    _noStoreCount = noStoreCount;
    _availableTags = availableTags;
    _tagCountMap = tagCountMap;
    _noTagCount = noTagCount;
    _authorCounts = authorCounts;
    _authorsList = authorsList;
  }

  List<AppStore> _resolveEffectiveStores(
    List<AppStore> watchedStores,
    Map<String, String> renames,
  ) {
    final result = <AppStore>[...watchedStores];
    final seenNames = result.map((s) => s.name.trim().toLowerCase()).toSet();
    final watchedAliases = <String>{
      for (final s in watchedStores) ...s.aliases,
    };

    for (final s in widget.allStores) {
      final lower = s.name.trim().toLowerCase();
      if (lower.isEmpty ||
          seenNames.contains(lower) ||
          renames.containsKey(lower) ||
          watchedAliases.contains(lower)) {
        continue;
      }
      result.add(s);
      seenNames.add(lower);
    }
    return result;
  }

  void _toggleStore(String key) {
    HapticFeedback.selectionClick();
    final renames = ref.read(storeRenamesProvider);
    final effectiveStores = _resolveEffectiveStores(
      ref.read(allStoresProvider),
      renames,
    );
    setState(() {
      final current = _stores != null
          ? _stores!.map((k) {
              if (k == '__no_store__') return k;
              final synced = resolveSyncedStoreKey(k, renames, effectiveStores);
              return synced.isNotEmpty ? synced.toLowerCase() : k;
            }).toSet()
          : <String>{};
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
    final storeRenames = ref.watch(storeRenamesProvider);
    final watchedStores = ref.watch(allStoresProvider);
    final allTags = ref.watch(customTagsProvider);
    _ensureOptionsComputed(
      watchedStores: watchedStores,
      storeRenames: storeRenames,
      allTags: allTags,
    );

    final effectiveAllStores = _effectiveAllStores;
    final selectedStoreKeys = _stores?.map((k) {
      if (k == '__no_store__') return k;
      final synced = resolveSyncedStoreKey(k, storeRenames, effectiveAllStores);
      return synced.isNotEmpty ? synced.toLowerCase() : k;
    }).toSet();

    final hasActive = (selectedStoreKeys != null && selectedStoreKeys.isNotEmpty) ||
        (_tags != null && _tags!.isNotEmpty) ||
        (_authors != null && _authors!.isNotEmpty);

    final availableStores = _availableStores;
    final noStoreCount = _noStoreCount;
    final availableTags = _availableTags;
    final tagCountMap = _tagCountMap;
    final noTagCount = _noTagCount;
    final authorCounts = _authorCounts;
    final authorsList = _authorsList;

    final hasStoresSection =
        availableStores.isNotEmpty || (noStoreCount > 0 && availableStores.isNotEmpty);
    final hasTagsSection =
        availableTags.isNotEmpty || (noTagCount > 0 && availableTags.isNotEmpty);
    final hasAuthorsSection = authorsList.isNotEmpty;

    final colors = AppThemeColors.of(context);

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: AppRadius.buttonBorder,
          border: Border.all(color: colors.outlineVariant, width: 1.0),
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
                  Icon(
                    Icons.tune_rounded,
                    size: 13,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    context.l10n.filter,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: colors.textPrimary,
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
                            color: colors.error,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Divider(
              height: 1,
              thickness: 1,
              color: colors.outlineVariant,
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
                        activeCount: selectedStoreKeys?.length ?? 0,
                        onClear: selectedStoreKeys != null ? _clearStores : null,
                      ),
                      for (final store in availableStores)
                        _buildItemRow(
                          title: store.name,
                          count: store.count,
                          isChecked: selectedStoreKeys != null &&
                              selectedStoreKeys.contains(store.key),
                          leading: Icon(
                            StoreIcons.getIcon(store.iconName),
                            size: 14,
                            color: (selectedStoreKeys != null &&
                                    selectedStoreKeys.contains(store.key))
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          onTap: () => _toggleStore(store.key),
                        ),
                      if (noStoreCount > 0)
                        _buildItemRow(
                          title: context.l10n.filterNoStore,
                          count: noStoreCount,
                          isChecked: selectedStoreKeys != null &&
                              selectedStoreKeys.contains('__no_store__'),
                          leading: StoreOffIcon(
                            size: 14,
                            color: colors.textTertiary,
                          ),
                          onTap: () => _toggleStore('__no_store__'),
                        ),
                    ],

                    // SECTION 2: TAGS
                    if (hasTagsSection) ...[
                      if (hasStoresSection)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            indent: 10,
                            endIndent: 10,
                            color: colors.outlineVariant,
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
                          customTitle: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: tag.color.withValues(alpha: 0.14),
                              borderRadius: AppRadius.xsBorder,
                            ),
                            child: Text(
                              tag.name,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tag.color,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          onTap: () => _toggleTag(tag.id),
                        ),
                      if (noTagCount > 0)
                        _buildItemRow(
                          title: context.l10n.filterNoTag,
                          count: noTagCount,
                          isChecked: _tags != null && _tags!.contains(''),
                          leading: Icon(
                            Icons.label_off_outlined,
                            size: 14,
                            color: colors.textTertiary,
                          ),
                          onTap: () => _toggleTag(''),
                        ),
                    ],

                    // SECTION 3: AUTHORS
                    if (hasAuthorsSection) ...[
                      if (hasStoresSection || hasTagsSection)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            indent: 10,
                            endIndent: 10,
                            color: colors.outlineVariant,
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
                          leading: Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: colors.textSecondary,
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
                          style: AppTextStyles.bodySecondary.copyWith(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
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
    final colors = AppThemeColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 10, 4),
      child: Row(
        children: [
          Text(
            title,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: colors.textTertiary,
            ),
          ),
          if (activeCount > 0) ...[
            const SizedBox(width: 4),
            Text(
              '($activeCount)',
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
          ],
          const Spacer(),
          if (onClear != null)
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClear,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      context.l10n.filterResetSection,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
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
    Widget? leading,
    Widget? customTitle,
    required VoidCallback onTap,
  }) {
    final colors = AppThemeColors.of(context);
    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              _buildNotionCheckbox(isChecked),
              const SizedBox(width: 8),
              if (customTitle != null)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: customTitle,
                  ),
                )
              else ...[
                if (leading != null) ...[
                  leading,
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
                      color: isChecked
                          ? colors.textPrimary
                          : colors.textSecondary,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Text(
                '($count)',
                style: AppTextStyles.bodySecondary.copyWith(
                  fontSize: 11,
                  color: colors.textTertiary,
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
    final colors = AppThemeColors.of(context);
    return Semantics(
      checked: isChecked,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: isChecked ? colors.primary : Colors.transparent,
          borderRadius: AppRadius.checkboxBorder,
          border: Border.all(
            color: isChecked ? colors.primary : colors.textTertiary,
            width: 1.2,
          ),
        ),
        child: isChecked
            ? Center(
                child: Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: colors.onPrimary,
                ),
              )
            : null,
      ),
    );
  }
}
