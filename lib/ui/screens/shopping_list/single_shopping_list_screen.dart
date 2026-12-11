import 'dart:async';
import 'dart:math' as math;

import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:animated_list_plus/transitions.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/media/product_image_cache.dart';
import '../../../core/utils/author_resolver.dart';
import '../../../core/utils/invite_share_service.dart';
import '../../../core/utils/user_display_name.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/data/family_activity_repository.dart';
import '../../../features/items/data/shopping_lists_repository.dart';
import '../../../features/items/providers/item_suggestions_provider.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/services/receipt_ocr_service.dart';
import '../../../features/items/utils/shopping_list_exporter.dart';
import '../../../features/stores/providers/stores_provider.dart';
import '../../../features/tags/models/item_tag.dart';
import '../../../features/tags/providers/tags_provider.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/buttons/app_button.dart';
import '../../components/cards/swipeable_shopping_item_tile.dart';
import '../../components/dialogs/clear_purchased_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/feedback/sync_status_banner.dart';
import '../../components/fields/store_selector.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import '../item_form/item_form_screen.dart';
import 'providers/shopping_list_providers.dart';
import 'widgets/frequent_purchases_section.dart';
import 'widgets/group_header_delegate.dart';
import 'widgets/list_zone_header.dart';
import 'widgets/receipt_ocr_dialog.dart';
import 'widgets/shopping_list_filter_bar.dart';
import 'widgets/shopping_list_sliver_app_bar.dart';
import 'widgets/smart_action_dock.dart';

export 'shopping_list_detail_route_screen.dart';

part 'single_shopping_list_actions_part.dart';

class SingleShoppingListScreen extends ConsumerStatefulWidget {
  const SingleShoppingListScreen({
    super.key,
    required this.shoppingList,
    this.showOverflowActions = false,
    this.showQuickVoiceAndScan = false,
  });

  final ShoppingList shoppingList;
  final bool showOverflowActions;
  final bool showQuickVoiceAndScan;

  @override
  ConsumerState<SingleShoppingListScreen> createState() =>
      _SingleShoppingListScreenState();
}

class _SingleShoppingListScreenState
    extends ConsumerState<SingleShoppingListScreen> {
  late final TextEditingController _inlineAddController;
  late final FocusNode _inlineAddFocusNode;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  final ValueNotifier<bool> _hasInlineTextNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isInlineAddFocusedNotifier =
      ValueNotifier<bool>(false);

  static const Duration _searchDebounceDuration = Duration(milliseconds: 180);

  bool _isSearchVisible = false;
  Timer? _searchDebounceTimer;
  final Set<String> _addingSuggestionKeys = <String>{};
  final Set<String> _togglingItemIds = <String>{};
  bool _isClearingPurchased = false;
  bool _isRestoringArchive = false;
  bool _restoredFromArchive = false;

  final ValueNotifier<int> _quickQuantityNotifier = ValueNotifier<int>(1);
  final ValueNotifier<String?> _quickStoreNameNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<ItemTag?> _quickTagNotifier = ValueNotifier<ItemTag?>(null);
  late final Listenable _quickAddListenable = Listenable.merge([
    _hasInlineTextNotifier,
    _isInlineAddFocusedNotifier,
    _quickQuantityNotifier,
    _quickStoreNameNotifier,
    _quickTagNotifier,
  ]);

  final GlobalKey _dockContentKey = GlobalKey();
  final Map<String, Timer> _pendingDeleteItemTimers = <String, Timer>{};
  final Map<String, Future<void> Function()> _pendingDeleteItemCommits =
      <String, Future<void> Function()>{};

  double _resolveDockBottomClearance(BuildContext overlayContext) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(overlayContext).bottom;
    final viewPaddingBottom = MediaQuery.viewPaddingOf(overlayContext).bottom;
    final dockBottomPadding = viewInsetsBottom > 0
        ? viewInsetsBottom + 8.0
        : math.max(12.0, viewPaddingBottom + 6.0);
    final renderObject = _dockContentKey.currentContext?.findRenderObject();
    final pillHeight = renderObject is RenderBox &&
            renderObject.hasSize &&
            renderObject.attached
        ? renderObject.size.height
        : SmartActionDock.defaultPillHeight;
    return dockBottomPadding + pillHeight;
  }

  void _showListSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onPressed,
    Duration? duration,
    bool isError = false,
  }) {
    showAppSnackBar(
      context,
      message,
      actionLabel: actionLabel,
      onPressed: onPressed,
      bottomClearanceResolver: _resolveDockBottomClearance,
      duration: duration,
      isError: isError,
    );
  }

  static const Duration _summarySyncDebounceDuration =
      Duration(milliseconds: 500);

  Timer? _summarySyncDebounceTimer;
  Future<void> Function()? _pendingSummarySyncCommit;

  bool _hadUnpurchasedItems = false;
  bool _shouldCelebrateCompletion = false;
  List<ShoppingItem>? _lastPrecachedItems;
  List<ShoppingItem>? _lastSummaryCheckedItems;
  ({
    int totalItems,
    int purchasedItems,
    double totalCost,
    List<int> authorAvatarIndices,
  })? _lastSyncedListSummary;

  void _flushPendingSummarySync() {
    _summarySyncDebounceTimer?.cancel();
    _summarySyncDebounceTimer = null;
    final commit = _pendingSummarySyncCommit;
    _pendingSummarySyncCommit = null;
    if (commit != null) {
      unawaited(commit());
    }
  }

  ShoppingListKey get _listKey => (
        familyId: widget.shoppingList.familyId,
        listId: widget.shoppingList.id,
      );

  void _scheduleSummarySyncIfNeeded(ShoppingListViewState viewState) {
    if (viewState.isFiltered || viewState.searchQuery.trim().isNotEmpty) return;

    final familyId = widget.shoppingList.familyId;
    final listId = widget.shoppingList.id;
    if (familyId.isEmpty || listId.isEmpty) return;

    final avatarLookup = ref.read(authorAvatarLookupProvider);
    final seenAvatars = <int>{};
    final avatars = <int>[];
    for (final item in viewState.allActiveItems) {
      final idx = avatarLookup.resolve(item);
      if (seenAvatars.add(idx) && avatars.length < 50) {
        avatars.add(idx);
      }
    }

    final totalItems =
        viewState.unfilteredPendingCount + viewState.unfilteredPurchasedCount;
    final purchasedItems = viewState.unfilteredPurchasedCount;
    final totalCost = viewState.unfilteredTotalCost;

    List<ShoppingList>? lists;
    try {
      lists = ref.read(shoppingListsStreamProvider(familyId)).value;
    } catch (_) {
      lists = null;
    }
    ShoppingList currentList = widget.shoppingList;
    if (lists != null) {
      for (final l in lists) {
        if (l.id == listId) {
          currentList = l;
          break;
        }
      }
    }

    final alreadyMatchesDoc = currentList.hasStoredSummary &&
        currentList.totalItems == totalItems &&
        currentList.purchasedItems == purchasedItems &&
        ((currentList.totalCost ?? 0.0) - totalCost).abs() <= 0.005 &&
        listEquals(
          currentList.authorAvatarIndices ?? const <int>[],
          avatars,
        );
    if (alreadyMatchesDoc) {
      _summarySyncDebounceTimer?.cancel();
      _summarySyncDebounceTimer = null;
      _pendingSummarySyncCommit = null;
      _lastSyncedListSummary = (
        totalItems: totalItems,
        purchasedItems: purchasedItems,
        totalCost: totalCost,
        authorAvatarIndices: avatars,
      );
      return;
    }

    final lastSynced = _lastSyncedListSummary;
    if (lastSynced != null &&
        lastSynced.totalItems == totalItems &&
        lastSynced.purchasedItems == purchasedItems &&
        (lastSynced.totalCost - totalCost).abs() <= 0.005 &&
        listEquals(lastSynced.authorAvatarIndices, avatars)) {
      return;
    }

    final ShoppingListsRepository listsRepo;
    try {
      listsRepo = ref.read(shoppingListsRepositoryProvider);
    } catch (_) {
      return;
    }

    final frozenAvatars = List<int>.unmodifiable(avatars);
    _lastSyncedListSummary = (
      totalItems: totalItems,
      purchasedItems: purchasedItems,
      totalCost: totalCost,
      authorAvatarIndices: frozenAvatars,
    );

    _pendingSummarySyncCommit = () => Future.sync(
          () => listsRepo.syncListSummary(
            familyId: familyId,
            listId: listId,
            totalItems: totalItems,
            purchasedItems: purchasedItems,
            totalCost: totalCost,
            authorAvatarIndices: frozenAvatars,
          ),
        ).catchError((_) {});

    _summarySyncDebounceTimer?.cancel();
    _summarySyncDebounceTimer = Timer(
      _summarySyncDebounceDuration,
      _flushPendingSummarySync,
    );
  }

  @override
  void didUpdateWidget(covariant SingleShoppingListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shoppingList.id != widget.shoppingList.id) {
      _flushPendingSummarySync();
      _searchDebounceTimer?.cancel();
      _hadUnpurchasedItems = false;
      _shouldCelebrateCompletion = false;
      _lastPrecachedItems = null;
      _lastSummaryCheckedItems = null;
      _lastSyncedListSummary = null;
      _isSearchVisible = false;
      _searchController.clear();
    }
  }

  @override
  void initState() {
    super.initState();
    _inlineAddController = TextEditingController();
    _inlineAddFocusNode = FocusNode();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _inlineAddController.addListener(_onInlineTextChanged);
    _inlineAddFocusNode.addListener(_onInlineFocusChanged);
  }

  @override
  void dispose() {
    _flushPendingSummarySync();
    _searchDebounceTimer?.cancel();
    for (final timer in _pendingDeleteItemTimers.values) {
      timer.cancel();
    }
    _pendingDeleteItemTimers.clear();
    for (final commit in _pendingDeleteItemCommits.values) {
      unawaited(commit());
    }
    _pendingDeleteItemCommits.clear();
    _inlineAddFocusNode.removeListener(_onInlineFocusChanged);
    _inlineAddController.removeListener(_onInlineTextChanged);
    _inlineAddController.dispose();
    _inlineAddFocusNode.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _hasInlineTextNotifier.dispose();
    _isInlineAddFocusedNotifier.dispose();
    _quickQuantityNotifier.dispose();
    _quickStoreNameNotifier.dispose();
    _quickTagNotifier.dispose();
    super.dispose();
  }

  void _updateScreenState(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    }
  }

  DateTime? _lastInlineAddUnfocusTime;

  void _onInlineFocusChanged() {
    final hasFocus = _inlineAddFocusNode.hasFocus;
    if (_isInlineAddFocusedNotifier.value != hasFocus) {
      if (_isInlineAddFocusedNotifier.value && !hasFocus) {
        _lastInlineAddUnfocusTime = DateTime.now();
      }
      _isInlineAddFocusedNotifier.value = hasFocus;
    }
  }

  void _dismissKeyboard() {
    _inlineAddFocusNode.unfocus();
    _searchFocusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _toggleSearch() {
    unawaited(HapticFeedback.selectionClick());
    final currentlyVisible = _isSearchVisible ||
        ref.read(shoppingListViewFilterProvider(_listKey)).hasSearchQuery;
    if (currentlyVisible) {
      _clearSearch();
      return;
    }
    setState(() => _isSearchVisible = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  void _onSearchQueryChanged(String value) {
    _searchDebounceTimer?.cancel();
    if (value.trim().isEmpty) {
      ref
          .read(shoppingListViewFilterProvider(_listKey).notifier)
          .clearSearchQuery();
      return;
    }
    _searchDebounceTimer = Timer(_searchDebounceDuration, () {
      if (!mounted) return;
      ref
          .read(shoppingListViewFilterProvider(_listKey).notifier)
          .setSearchQuery(value);
    });
  }

  void _clearSearch() {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    _searchFocusNode.unfocus();
    ref.read(shoppingListViewFilterProvider(_listKey).notifier).clearSearchQuery();
    if (_isSearchVisible) {
      setState(() => _isSearchVisible = false);
    }
  }

  bool get _isKeyboardOrInputActive {
    if (_isInlineAddFocusedNotifier.value || _inlineAddFocusNode.hasFocus) {
      return true;
    }
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return true;
    }
    if (_lastInlineAddUnfocusTime != null) {
      final elapsed = DateTime.now()
          .difference(_lastInlineAddUnfocusTime!)
          .inMilliseconds;
      if (elapsed < 350) {
        return true;
      }
    }
    return false;
  }

  void _onInlineTextChanged() {
    final hasText = _inlineAddController.text.trim().isNotEmpty;
    if (hasText != _hasInlineTextNotifier.value) {
      _hasInlineTextNotifier.value = hasText;
    }
  }

  String _storeTypeToKey(StoreType type) => switch (type) {
        StoreType.kroger => 'kroger',
        StoreType.other => 'other',
        StoreType.walmart => 'walmart',
      };

  void _navigateBack() {
    _dismissKeyboard();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/shopping-list');
      }
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      return;
    }
    if (ref.read(activeShoppingListProvider)?.id == widget.shoppingList.id) {
      ref.read(activeShoppingListProvider.notifier).clear();
    }
  }

  Widget _buildItemTransition(Animation<double> animation, Widget child) {
    if (animation == kAlwaysCompleteAnimation) {
      return child;
    }
    return SizeFadeTransition(
      sizeFraction: 0.7,
      curve: Curves.easeInOut,
      animation: animation,
      child: child,
    );
  }

  static const int _animatedListThreshold = 100;

  Widget _buildItemsSliver({
    required List<ShoppingItem> items,
    required bool disableImplicitAnimation,
    required AuthorAvatarLookup avatarLookup,
  }) {
    if (disableImplicitAnimation) {
      return SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return _buildDismissibleItemTile(
            item,
            index == 0,
            index == items.length - 1,
            avatarLookup,
          );
        },
      );
    }
    return SliverImplicitlyAnimatedList<ShoppingItem>(
      items: items,
      areItemsTheSame: (a, b) => a.id == b.id,
      itemBuilder: (context, animation, item, index) {
        return _buildItemTransition(
          animation,
          _buildDismissibleItemTile(
            item,
            index == 0,
            index == items.length - 1,
            avatarLookup,
          ),
        );
      },
    );
  }

  List<Widget> _buildGroupedSlivers(
    ShoppingListViewState viewState,
    AuthorAvatarLookup avatarLookup,
  ) {
    final disableImplicitAnimation =
        viewState.searchQuery.trim().isNotEmpty ||
        viewState.pendingItems.length > _animatedListThreshold;

    if (viewState.grouping == GroupingMode.none) {
      final items = viewState.pendingItems;
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          sliver: _buildItemsSliver(
            items: items,
            disableImplicitAnimation: disableImplicitAnimation,
            avatarLookup: avatarLookup,
          ),
        ),
      ];
    }

    final colors = AppThemeColors.of(context);
    return viewState.pendingGroups.map((group) {
      final String groupTitle;
      final Color? dotColor;
      switch (group.kind) {
        case ShoppingItemGroupKind.untagged:
          groupTitle = context.l10n.untagged;
          dotColor = colors.textTertiary;
        case ShoppingItemGroupKind.tag:
          groupTitle = group.title ?? context.l10n.tagLabel;
          dotColor = group.dotColorValue != null
              ? colors.adaptIconColor(Color(group.dotColorValue!))
              : colors.textTertiary;
        case ShoppingItemGroupKind.noStore:
          groupTitle = context.l10n.noStoreLabel;
          dotColor = null;
        case ShoppingItemGroupKind.store:
          groupTitle = group.title ?? group.key;
          dotColor = null;
      }

      final groupItems = group.items;
      return SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: false,
            delegate: GroupHeaderDelegate(
              title: groupTitle,
              dotColor: dotColor,
              itemCount: groupItems.length,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            sliver: _buildItemsSliver(
              items: groupItems,
              disableImplicitAnimation: disableImplicitAnimation,
              avatarLookup: avatarLookup,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
        ],
      );
    }).toList(growable: false);
  }

  Widget _buildDismissibleItemTile(
    ShoppingItem item,
    bool isFirst,
    bool isLast,
    AuthorAvatarLookup avatarLookup,
  ) {
    return RepaintBoundary(
      child: ValueListenableBuilder<bool>(
        valueListenable: _isInlineAddFocusedNotifier,
        child: SwipeableShoppingItemTile(
          key: ValueKey(item.id),
          item: item,
          isFirst: isFirst,
          isLast: isLast,
          metadataAlreadySynced: true,
          authorAvatarIndex: avatarLookup.resolve(item),
          onToggle: () => _toggleItem(item),
          onDelete: () => _deleteItemWithUndo(item),
          onTap: () => _editItem(item),
        ),
        builder: (context, isFocused, child) {
          return IgnorePointer(
            ignoring: isFocused,
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final listKey = _listKey;
    final viewStateAsync = ref.watch(shoppingListViewStateProvider(listKey));

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop || !mounted) return;
        _dismissKeyboard();
        if (ref.read(activeShoppingListProvider)?.id ==
            widget.shoppingList.id) {
          ref.read(activeShoppingListProvider.notifier).clear();
        }
      },
      child: AppToastBottomAnchor(
        bottomClearanceResolver: _resolveDockBottomClearance,
        child: Scaffold(
          backgroundColor: colors.background,
          body: viewStateAsync.when(
            loading: () => const LoadingState(),
            error: (error, stack) => ErrorState(
              message: context.l10n.itemsLoadError,
              onRetry: () => ref.invalidate(itemsByListStreamProvider(listKey)),
            ),
            data: (viewState) {
              if (!identical(_lastSummaryCheckedItems, viewState.allActiveItems)) {
                _lastSummaryCheckedItems = viewState.allActiveItems;
                _scheduleSummarySyncIfNeeded(viewState);
              }
              if (!identical(_lastPrecachedItems, viewState.visibleItems)) {
                _lastPrecachedItems = viewState.visibleItems;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    unawaited(
                      ProductImageCache.precacheListThumbnails(
                        context,
                        viewState.visibleItems.map((i) => i.imageUrl),
                      ),
                    );
                  }
                });
              }
              return _buildContent(viewState);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ShoppingListViewState viewState) {
    final colors = AppThemeColors.of(context);
    final allStores = ref.watch(allStoresProvider);
    final avatarLookup = ref.watch(authorAvatarLookupProvider);
    final filterNotifier =
        ref.read(shoppingListViewFilterProvider(_listKey).notifier);

    if (viewState.unfilteredPendingCount > 0) {
      _hadUnpurchasedItems = true;
      _shouldCelebrateCompletion = false;
    } else if (viewState.unfilteredPurchasedCount > 0 && _hadUnpurchasedItems) {
      _hadUnpurchasedItems = false;
      _shouldCelebrateCompletion = true;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _dismissKeyboard,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxContentWidth,
                ),
                child: CustomScrollView(
                  primary: false,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const SnappyBouncingScrollPhysics(),
                  slivers: [
                          FocusSliverIgnorePointer(
                            ignoringListenable: _isInlineAddFocusedNotifier,
                            sliver: ShoppingListSliverAppBar(
                              shoppingList: widget.shoppingList,
                              onNavigateBack: _navigateBack,
                              showSearchAction:
                                  viewState.allActiveItems.isNotEmpty,
                              isSearchActive: _isSearchVisible ||
                                  viewState.searchQuery.trim().isNotEmpty,
                              onToggleSearch: _toggleSearch,
                              onExportChecklist: widget.showOverflowActions
                                  ? () => _exportChecklist(viewState)
                                  : null,
                              onDuplicateList: widget.showOverflowActions
                                  ? _duplicateCurrentList
                                  : null,
                              onScanReceipt: widget.showOverflowActions
                                  ? () => _scanReceipt(viewState)
                                  : null,
                            ),
                          ),

                          const SliverToBoxAdapter(
                            child: SyncStatusBanner(),
                          ),

                          if (widget.shoppingList.isArchived &&
                              !_restoredFromArchive)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  AppSpacing.xs,
                                  AppSpacing.screenPadding,
                                  AppSpacing.xs,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: colors.outlineVariant,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.inventory_2_outlined,
                                        size: 18,
                                        color: colors.textSecondary,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          context.l10n.archivedListBanner,
                                          style: AppTextStyles.bodySecondary
                                              .copyWith(
                                            color: colors.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      TextButton(
                                        onPressed: _restoreArchivedList,
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm,
                                            vertical: 6,
                                          ),
                                          minimumSize: const Size(44, 36),
                                          tapTargetSize:
                                              MaterialTapTargetSize.padded,
                                        ),
                                        child: Text(
                                          context.l10n.unarchiveAction,
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            color: colors.primaryText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                          if (_isSearchVisible ||
                              viewState.searchQuery.trim().isNotEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  AppSpacing.xs,
                                  AppSpacing.screenPadding,
                                  AppSpacing.xs,
                                ),
                                child: TextField(
                                  key: const ValueKey('list_search_field'),
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  textInputAction: TextInputAction.search,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    color: colors.textPrimary,
                                    fontSize: 15,
                                  ),
                                  decoration: InputDecoration(
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.sm,
                                    ),
                                    hintText: context.l10n.searchItemsHint,
                                    hintStyle:
                                        AppTextStyles.bodySecondary.copyWith(
                                      color: colors.textTertiary,
                                      fontSize: 15,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      size: 19,
                                      color: colors.textSecondary,
                                    ),
                                    prefixIconConstraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    suffixIcon: IconButton(
                                      key: const ValueKey(
                                        'list_search_clear_button',
                                      ),
                                      tooltip: context.l10n.clearSearchTooltip,
                                      constraints: const BoxConstraints(
                                        minWidth: 44,
                                        minHeight: 44,
                                      ),
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: colors.textSecondary,
                                      ),
                                      onPressed: _clearSearch,
                                    ),
                                    border: UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: colors.outlineVariant,
                                      ),
                                    ),
                                    enabledBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: colors.outlineVariant,
                                      ),
                                    ),
                                    focusedBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: colors.primary,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  onChanged: _onSearchQueryChanged,
                                  onSubmitted: (value) {
                                    _searchDebounceTimer?.cancel();
                                    ref
                                        .read(
                                          shoppingListViewFilterProvider(
                                            _listKey,
                                          ).notifier,
                                        )
                                        .setSearchQuery(value);
                                  },
                                ),
                              ),
                            ),

                          // Панель фильтрации и группировки Notion
                          if (viewState.allActiveItems.isNotEmpty)
                            SliverToBoxAdapter(
                              child: RepaintBoundary(
                                child: ValueListenableBuilder<bool>(
                                  valueListenable: _isInlineAddFocusedNotifier,
                                  child: ShoppingListFilterBar(
                                    items: viewState.allActiveItems,
                                    allStores: allStores,
                                    currentGrouping: viewState.grouping,
                                    onGroupingChanged:
                                        filterNotifier.setGrouping,
                                    selectedStores:
                                        viewState.normalizedSelectedStores,
                                    selectedTags: viewState.selectedTagIds,
                                    selectedAuthors: viewState.selectedAuthors,
                                    onStoresChanged:
                                        filterNotifier.setSelectedStores,
                                    onTagsChanged:
                                        filterNotifier.setSelectedTagIds,
                                    onAuthorsChanged:
                                        filterNotifier.setSelectedAuthors,
                                    onResetFilters: filterNotifier.resetFilters,
                                    totalListPrice: viewState.totalListPrice,
                                  ),
                                  builder: (context, isFocused, child) {
                                    return IgnorePointer(
                                      ignoring: isFocused,
                                      child: child,
                                    );
                                  },
                                ),
                              ),
                            ),

                          // Пустое состояние списка (естественная прокрутка без переполнения на 320dp/2.0x)
                          if (viewState.visibleItems.isEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  MediaQuery.viewPaddingOf(context).bottom +
                                      96,
                                ),
                                child: viewState.searchQuery.trim().isNotEmpty
                                    ? EmptyState(
                                        icon: Icons.search_off_rounded,
                                        title:
                                            context.l10n.noSearchResultsTitle,
                                        message:
                                            context.l10n.noSearchResultsPrompt,
                                        actionLabel:
                                            context.l10n.clearSearchAction,
                                        actionVariant:
                                            AppButtonVariant.secondary,
                                        onAction: _clearSearch,
                                      )
                                    : viewState.isFiltered
                                        ? EmptyState(
                                            icon:
                                                Icons.filter_alt_off_outlined,
                                            title: context
                                                .l10n.noFilterResultsTitle,
                                            message: context
                                                .l10n.noFilterResultsPrompt,
                                            actionLabel:
                                                context.l10n.resetFiltersAction,
                                            actionVariant:
                                                AppButtonVariant.secondary,
                                            onAction:
                                                filterNotifier.resetFilters,
                                          )
                                        : Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              EmptyState(
                                                imageAsset:
                                                    MascotAssets.emptyBag,
                                                imageHeight: 164,
                                                title: context.l10n
                                                    .emptyShoppingListTitle,
                                                message: context.l10n
                                                    .emptyShoppingListPrompt,
                                              ),
                                              FrequentPurchasesSection(
                                                familyId: widget
                                                    .shoppingList.familyId,
                                                existingItemNames: viewState
                                                    .allActiveItems
                                                    .map(
                                                      (item) => item.name
                                                          .trim()
                                                          .toLowerCase(),
                                                    )
                                                    .toSet(),
                                                addingKeys:
                                                    _addingSuggestionKeys,
                                                onAddSuggestion:
                                                    _quickAddSuggestion,
                                              ),
                                            ],
                                          ),
                              ),
                            )
                          else ...[
                            // Zone 1: К ПОКУПКЕ
                            SliverToBoxAdapter(
                              child: ListZoneHeader(
                                title: context.l10n.toBuySection,
                                count: viewState.pendingItems.length,
                                total: viewState.pendingTotal,
                                isPurchasedZone: false,
                              ),
                            ),

                            if (viewState.pendingItems.isEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 24.0,
                                  ),
                                  child: EmptyState(
                                    imageAsset: MascotAssets.allDone,
                                    title: context.l10n.allPurchasedDone,
                                    celebrate: _shouldCelebrateCompletion &&
                                        !viewState.isFiltered,
                                  ),
                                ),
                              )
                            else
                              ..._buildGroupedSlivers(
                                viewState,
                                avatarLookup,
                              ),

                            // Zone 2: КУПЛЕНО
                            if (viewState.purchasedItems.isNotEmpty) ...[
                              SliverToBoxAdapter(
                                child: ListZoneHeader(
                                  title: context.l10n.purchasedSection,
                                  count: viewState.purchasedItems.length,
                                  total: viewState.purchasedTotal,
                                  isPurchasedZone: true,
                                  onClearPurchased: () => _clearPurchasedItems(
                                    viewState.purchasedItems,
                                  ),
                                ),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.screenPadding,
                                ),
                                sliver: _buildItemsSliver(
                                  items: viewState.purchasedItems,
                                  disableImplicitAnimation:
                                      viewState.searchQuery.trim().isNotEmpty ||
                                      viewState.purchasedItems.length >
                                          _animatedListThreshold,
                                  avatarLookup: avatarLookup,
                                ),
                              ),
                            ],

                            // Нижний отступ под док быстрого ввода
                            SliverToBoxAdapter(
                              child: Builder(
                                builder: (ctx) => SizedBox(
                                  height: MediaQuery.paddingOf(ctx).bottom + 110,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),

        // Умный док быстрого ввода в стиле Notion (изолирован от ребилда списка)
        ListenableBuilder(
          listenable: _quickAddListenable,
          builder: (context, _) {
            return Consumer(
              builder: (context, dockRef, _) {
                final storeRenames = dockRef.watch(storeRenamesProvider);
                final allStores = dockRef.watch(allStoresProvider);
                final tagsMap = dockRef.watch(tagsByIdProvider);
                final quickTag = _quickTagNotifier.value;
                final quickStoreName = _quickStoreNameNotifier.value;
                final effectiveQuickTag =
                    quickTag != null ? (tagsMap[quickTag.id] ?? quickTag) : null;
                final effectiveQuickStoreName =
                    (quickStoreName != null && quickStoreName.isNotEmpty)
                        ? resolveSyncedStoreKey(
                            quickStoreName,
                            storeRenames,
                            allStores,
                          )
                        : quickStoreName;
                final hasInlineText = _hasInlineTextNotifier.value;

                return SmartActionDock(
                  contentKey: _dockContentKey,
                  controller: _inlineAddController,
                  focusNode: _inlineAddFocusNode,
                  hasInlineText: hasInlineText,
                  isInlineAddFocused: _isInlineAddFocusedNotifier.value,
                  quickQuantity: _quickQuantityNotifier.value,
                  quickStoreName: effectiveQuickStoreName,
                  quickTag: effectiveQuickTag,
                  onQuantityChanged: (qty) =>
                      _quickQuantityNotifier.value = qty,
                  onStoreChanged: (store) =>
                      _quickStoreNameNotifier.value = store,
                  onTagChanged: (tag) => _quickTagNotifier.value = tag,
                  onResetAll: _resetQuickAdd,
                  onQuickAdd: _quickAddText,
                  onOpenFullForm: () => _addItem(
                    mode: ItemInputMode.manual,
                    initialName:
                        hasInlineText ? _inlineAddController.text : null,
                  ),
                  onOpenVoice: widget.showQuickVoiceAndScan
                      ? () => _addItem(mode: ItemInputMode.voice)
                      : null,
                  onOpenScanner: widget.showQuickVoiceAndScan
                      ? () => _addItem(mode: ItemInputMode.scan)
                      : null,
                );
              },
            );
          },
        ),
      ],
    );
  }
}
