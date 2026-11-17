import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/author_resolver.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/app_top_bar.dart';
import '../../components/cards/swipeable_shopping_list_card.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/feedback/sync_status_banner.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'archived_lists_screen.dart';
import 'widgets/notion_edit_list_dialog.dart';

/// Экран обзора всех списков покупок семьи.
class ShoppingListsOverviewScreen extends ConsumerStatefulWidget {
  const ShoppingListsOverviewScreen({super.key});

  @override
  ConsumerState<ShoppingListsOverviewScreen> createState() =>
      _ShoppingListsOverviewScreenState();
}

class _ShoppingListsOverviewScreenState
    extends ConsumerState<ShoppingListsOverviewScreen> {
  final Set<String> _pendingDeleteListIds = <String>{};
  final Map<String, Timer> _pendingDeleteTimers = <String, Timer>{};
  final Map<String, Future<void> Function()> _pendingDeleteCommits =
      <String, Future<void> Function()>{};

  bool _hadActiveLists = false;
  bool _shouldCelebrateAllListsDone = false;

  @override
  void dispose() {
    for (final timer in _pendingDeleteTimers.values) {
      timer.cancel();
    }
    _pendingDeleteTimers.clear();
    for (final commit in _pendingDeleteCommits.values) {
      unawaited(commit());
    }
    _pendingDeleteCommits.clear();
    super.dispose();
  }

  Future<void> _createList(String familyId) async {
    unawaited(HapticFeedback.selectionClick());
    final result = await NotionEditListDialog.show(
      context,
      initialName: '',
      initialIcon: 'cart',
      isCreate: true,
    );
    if (result == null || !mounted) return;
    final name = result.name.trim();
    if (name.isEmpty) return;

    final repo = ref.read(shoppingListsRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;

    try {
      final listId = await repo.createList(
        familyId: familyId,
        name: name,
        icon: result.icon,
        userId: userProfile?.uid ?? '',
      );

      if (mounted) {
        showAppSnackBar(context, context.l10n.listCreated);
        final newList = ShoppingList(
          id: listId,
          familyId: familyId,
          name: name,
          emoji: result.icon,
          createdBy: userProfile?.uid ?? '',
          isDone: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        // Сразу переходим в созданный список
        ref.read(activeShoppingListProvider.notifier).selectList(newList);
      }
    } catch (e, st) {
      debugPrint('Error creating list: $e\n$st');
      if (mounted) {
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
  }

  Future<void> _editList(ShoppingList list) async {
    final result = await NotionEditListDialog.show(
      context,
      initialName: list.name,
      initialIcon: list.emoji,
      onArchive: () => _archiveList(list),
      onDelete: () => _deleteList(list),
    );
    if (result == null || !mounted) return;
    if (result.name.trim() == list.name && result.icon == list.emoji) return;

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.updateList(
        familyId: list.familyId,
        listId: list.id,
        name: result.name.trim(),
        icon: result.icon,
      );
      if (mounted) {
        showAppSnackBar(context, context.l10n.listUpdated);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
    }
  }

  Future<void> _commitDeleteList(String listId) async {
    _pendingDeleteTimers.remove(listId)?.cancel();
    final commit = _pendingDeleteCommits.remove(listId);
    if (commit == null) return;

    try {
      await commit();
    } catch (_) {
      if (mounted) {
        setState(() {
          _pendingDeleteListIds.remove(listId);
        });
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
      return;
    }

    if (mounted) {
      setState(() {
        _pendingDeleteListIds.remove(listId);
      });
    }
  }

  void _deleteList(ShoppingList list) {
    final repo = ref.read(shoppingListsRepositoryProvider);
    _pendingDeleteTimers.remove(list.id)?.cancel();

    setState(() {
      _pendingDeleteListIds.add(list.id);
    });

    _pendingDeleteCommits[list.id] = () => repo.deleteList(
          familyId: list.familyId,
          listId: list.id,
        );
    _pendingDeleteTimers[list.id] = Timer(
      const Duration(milliseconds: 4500),
      () => unawaited(_commitDeleteList(list.id)),
    );

    showAppSnackBar(
      context,
      '${context.l10n.listDeleted}: ${list.name}',
      actionLabel: context.l10n.undoAction,
      onPressed: () {
        _pendingDeleteTimers.remove(list.id)?.cancel();
        _pendingDeleteCommits.remove(list.id);
        if (mounted) {
          setState(() {
            _pendingDeleteListIds.remove(list.id);
          });
        }
      },
    );
  }

  Future<void> _toggleListDone(ShoppingList list, bool currentDone) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    final currentItems =
        ref.read(familyAllItemsStreamProvider(list.familyId)).value ??
            const <ShoppingItem>[];
    final previousItemStates = <String, bool>{
      for (final item in currentItems)
        if (item.listId == list.id) item.id: item.isDone,
    };

    try {
      await repo.toggleListDone(
        familyId: list.familyId,
        listId: list.id,
        isDone: !currentDone,
      );
      if (mounted) {
        final statusText = !currentDone
            ? context.l10n.purchasedSummary
            : context.l10n.toBuyAction;
        showAppSnackBar(
          context,
          '${list.name} — $statusText',
          actionLabel: context.l10n.undoAction,
          onPressed: () async {
            try {
              await repo.restoreListDoneSnapshot(
                familyId: list.familyId,
                listId: list.id,
                previousListDone: currentDone,
                previousItemDoneStates: previousItemStates,
              );
            } catch (_) {}
          },
        );
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  Future<void> _archiveList(ShoppingList list) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.archiveList(
        familyId: list.familyId,
        listId: list.id,
        isArchived: true,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.listArchivedSuccess,
          actionLabel: context.l10n.undoAction,
          onPressed: () async {
            try {
              await repo.archiveList(
                familyId: list.familyId,
                listId: list.id,
                isArchived: false,
              );
            } catch (_) {}
          },
        );
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  Future<void> _archiveAllCompleted(List<ShoppingList> completedLists) async {
    if (completedLists.isEmpty) return;
    final ids = completedLists.map((l) => l.id).toList();
    final familyId = completedLists.first.familyId;
    final repo = ref.read(shoppingListsRepositoryProvider);

    try {
      await repo.archiveAllCompletedLists(
        familyId: familyId,
        listIds: ids,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.listsArchivedSuccess(ids.length),
          actionLabel: context.l10n.undoAction,
          onPressed: () async {
            try {
              await repo.unarchiveLists(
                familyId: familyId,
                listIds: ids,
              );
            } catch (_) {}
          },
        );
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  Widget _buildNewListDocumentRow(BuildContext context, String familyId) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        6,
        AppSpacing.screenPadding,
        8,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.transparent,
          highlightColor: AppColors.outlineVariant.withValues(alpha: 0.35),
          onTap: () => _createList(familyId),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.l10n.createListTitle,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final familyId = ref.watch(currentFamilyIdProvider);
    final listsAsync = familyId != null
        ? ref.watch(shoppingListsStreamProvider(familyId))
        : const AsyncValue<List<ShoppingList>>.loading();
    final allItems = familyId != null
        ? (ref.watch(familyAllItemsStreamProvider(familyId)).value ??
            <ShoppingItem>[])
        : <ShoppingItem>[];
    final currentUser = ref.watch(authStateProvider).value;
    final familyMembers =
        ref.watch(familyMembersStreamProvider).value ?? const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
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
              physics: (listsAsync.value ?? <ShoppingList>[]).isEmpty
                  ? const NeverScrollableScrollPhysics()
                  : const SnappyBouncingScrollPhysics(),
              slivers: [
                // Шапка экрана: только заголовок с разделительной линией снизу
                AppTopBar.wrapSliver(
                  context,
                  SliverAppBar(
                    toolbarHeight: AppTopBar.toolbarHeightFor(context),
                    title: Text(
                      context.l10n.shoppingListsTitle,
                      style: AppTextStyles.headlineSmall,
                    ),
                    centerTitle: true,
                    backgroundColor: AppColors.background,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    floating: false,
                    snap: false,
                    automaticallyImplyLeading: false,
                    bottom: const PreferredSize(
                      preferredSize: Size.fromHeight(1.0),
                      child: Divider(
                        height: 1.0,
                        thickness: 1.0,
                        color: AppColors.divider,
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(
                  child: SyncStatusBanner(),
                ),

                // Содержимое экрана
                listsAsync.when(
                  loading: () => const SliverFillRemaining(
                    child: LoadingState(),
                  ),
                  error: (error, stack) => SliverFillRemaining(
                    child: ErrorState(
                      message: context.l10n.listsLoadError,
                      onRetry: () {
                        if (familyId != null) {
                          ref.invalidate(shoppingListsStreamProvider(familyId));
                        }
                      },
                    ),
                  ),
                  data: (lists) {
                    final visibleLists = lists
                        .where((l) => !_pendingDeleteListIds.contains(l.id))
                        .toList();
                    final unarchivedLists =
                        visibleLists.where((l) => !l.isArchived).toList();
                    final archivedLists =
                        visibleLists.where((l) => l.isArchived).toList();

                    if (unarchivedLists.isEmpty && archivedLists.isEmpty) {
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: EmptyState(
                              imageAsset: MascotAssets.emptyLists,
                              title: context.l10n.emptyListsTitle,
                              message: context.l10n.emptyListsPrompt,
                              actionLabel: context.l10n.createListButton,
                              onAction: familyId != null
                                  ? () => _createList(familyId)
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }

                    final itemsByListId = <String, List<ShoppingItem>>{};
                    for (final item in allItems) {
                      itemsByListId.putIfAbsent(item.listId, () => []).add(item);
                    }

                    bool checkIsListDone(ShoppingList list) {
                      final listItems =
                          itemsByListId[list.id] ?? const <ShoppingItem>[];
                      return list.isDone ||
                          (listItems.isNotEmpty &&
                              listItems.every((i) => i.isDone));
                    }

                    final activeLists =
                        unarchivedLists.where((l) => !checkIsListDone(l)).toList();
                    final purchasedLists =
                        unarchivedLists.where((l) => checkIsListDone(l)).toList();

                    if (activeLists.isNotEmpty) {
                      _hadActiveLists = true;
                      _shouldCelebrateAllListsDone = false;
                    } else if (purchasedLists.isNotEmpty && _hadActiveLists) {
                      _hadActiveLists = false;
                      _shouldCelebrateAllListsDone =
                          ref.read(activeShoppingListProvider) == null;
                    }

                    return SliverMainAxisGroup(
                      slivers: [
                        // Секция активных списков
                        if (purchasedLists.isNotEmpty &&
                            activeLists.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                16,
                                AppSpacing.screenPadding,
                                8,
                              ),
                              child: Text(
                                '${context.l10n.toBuySection} (${activeLists.length})',
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),

                        if (activeLists.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.screenPadding,
                              purchasedLists.isEmpty ? 6 : 4,
                              AppSpacing.screenPadding,
                              4,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final list = activeLists[index];
                                  final listItems = itemsByListId[list.id] ??
                                      const <ShoppingItem>[];
                                  final totalItems = listItems.length;
                                  final purchasedItems =
                                      listItems.where((i) => i.isDone).length;
                                  double totalCost = 0.0;
                                  for (final item in listItems) {
                                    totalCost += item.estimatedTotal;
                                  }
                                  final authorAvatars = listItems
                                      .map((item) =>
                                          resolveItemAuthorAvatarIndex(
                                            item: item,
                                            currentUser: currentUser,
                                            familyMembers: familyMembers,
                                          ))
                                      .toSet()
                                      .toList();
                                  final isFirst = index == 0;
                                  final isLast =
                                      index == activeLists.length - 1;

                                  return RepaintBoundary(
                                    child: SwipeableShoppingListCard(
                                      key: ValueKey(list.id),
                                      list: list,
                                      totalItems: totalItems,
                                      purchasedItems: purchasedItems,
                                      totalCost: totalCost,
                                      authorAvatarIndices: authorAvatars,
                                      isDone: false,
                                      isFirst: isFirst,
                                      isLast: isLast,
                                      onToggle: () =>
                                          _toggleListDone(list, false),
                                      onDelete: () => _deleteList(list),
                                      onTap: () {
                                        ref
                                            .read(activeShoppingListProvider
                                                .notifier)
                                            .selectList(list);
                                      },
                                      onEdit: () => _editList(list),
                                    ),
                                  );
                                },
                                childCount: activeLists.length,
                              ),
                            ),
                          ),

                        if (activeLists.isEmpty && purchasedLists.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 24.0),
                              child: EmptyState(
                                imageAsset: MascotAssets.allListsDone,
                                title: context.l10n.allPurchasedDone,
                                celebrate: _shouldCelebrateAllListsDone,
                              ),
                            ),
                          ),

                        // Инлайн-строка быстрого добавления нового списка в потоке документа (Notion style)
                        if (familyId != null)
                          SliverToBoxAdapter(
                            child: _buildNewListDocumentRow(context, familyId),
                          ),

                        // Секция купленных списков
                        if (purchasedLists.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                16,
                                AppSpacing.screenPadding,
                                8,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${context.l10n.purchasedSection} (${purchasedLists.length})',
                                    style: AppTextStyles.bodyPrimary.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () =>
                                        _archiveAllCompleted(purchasedLists),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.archive_outlined,
                                            size: 14,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            context.l10n.archiveAllAction,
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.screenPadding,
                              4,
                              AppSpacing.screenPadding,
                              archivedLists.isEmpty ? 24 : 8,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final list = purchasedLists[index];
                                  final listItems = itemsByListId[list.id] ??
                                      const <ShoppingItem>[];
                                  final totalItems = listItems.length;
                                  final purchasedItems =
                                      listItems.where((i) => i.isDone).length;
                                  double totalCost = 0.0;
                                  for (final item in listItems) {
                                    totalCost += item.estimatedTotal;
                                  }
                                  final authorAvatars = listItems
                                      .map((item) =>
                                          resolveItemAuthorAvatarIndex(
                                            item: item,
                                            currentUser: currentUser,
                                            familyMembers: familyMembers,
                                          ))
                                      .toSet()
                                      .toList();

                                  final isFirst = index == 0;
                                  final isLast =
                                      index == purchasedLists.length - 1;

                                  return RepaintBoundary(
                                    child: SwipeableShoppingListCard(
                                      key: ValueKey(list.id),
                                      list: list,
                                      totalItems: totalItems,
                                      purchasedItems: purchasedItems,
                                      totalCost: totalCost,
                                      authorAvatarIndices: authorAvatars,
                                      isDone: true,
                                      isFirst: isFirst,
                                      isLast: isLast,
                                      onToggle: () =>
                                          _toggleListDone(list, true),
                                      onArchive: () => _archiveList(list),
                                      onDelete: () => _deleteList(list),
                                      onTap: () {
                                        ref
                                            .read(activeShoppingListProvider
                                                .notifier)
                                            .selectList(list);
                                      },
                                      onEdit: () => _editList(list),
                                    ),
                                  );
                                },
                                childCount: purchasedLists.length,
                              ),
                            ),
                          ),
                        ],

                        // Переход в Архив списков
                        if (archivedLists.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                14,
                                AppSpacing.screenPadding,
                                24,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ArchivedListsScreen(),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.outlineVariant,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.archive_outlined,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          context.l10n.archivedListsCount(
                                            archivedLists.length,
                                          ),
                                          style: AppTextStyles.bodyPrimary
                                              .copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppColors.textTertiary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
