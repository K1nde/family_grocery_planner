import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/currency/currency_provider.dart';
import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/user_display_name.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/utils/onboarding_starter_items.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../../models/store_key.dart';
import '../../components/app_top_bar.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/feedback/sync_status_banner.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import 'archived_lists_screen.dart';
import 'providers/shopping_list_providers.dart';
import 'widgets/notion_edit_list_dialog.dart';
import 'widgets/overview_list_section.dart';

/// Экран обзора всех списков покупок семьи.
class ShoppingListsOverviewScreen extends ConsumerStatefulWidget {
  const ShoppingListsOverviewScreen({super.key});

  @override
  ConsumerState<ShoppingListsOverviewScreen> createState() =>
      _ShoppingListsOverviewScreenState();
}

class _ShoppingListsOverviewScreenState
    extends ConsumerState<ShoppingListsOverviewScreen> {
  final Map<String, Timer> _pendingDeleteTimers = <String, Timer>{};
  final Map<String, Future<void> Function()> _pendingDeleteCommits =
      <String, Future<void> Function()>{};

  bool _hadActiveLists = false;
  bool _shouldCelebrateAllListsDone = false;
  bool _isCreatingList = false;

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

  void _openList(ShoppingList list) {
    ref.read(activeShoppingListProvider.notifier).selectList(list);
    GoRouter.maybeOf(context)?.go(
      '/shopping-list/${Uri.encodeComponent(list.id)}',
      extra: list,
    );
  }

  Future<void> _createList(String familyId) async {
    if (_isCreatingList) return;
    _isCreatingList = true;
    try {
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

      final l10n = context.l10n;
      final repo = ref.read(shoppingListsRepositoryProvider);
      final itemsRepo = ref.read(itemsRepositoryProvider);
      final userProfile = ref.read(authStateProvider).value;
      final existingLists =
          ref.read(shoppingListsStreamProvider(familyId)).value ??
              const <ShoppingList>[];
      final family = ref.read(currentFamilyProvider).value;
      final activeCurrencyCode = ref.read(currencyProvider).code;
      final userId = userProfile?.uid ?? '';
      final isFamilyCreator = family == null ||
          userId.isEmpty ||
          family.ownerId.isEmpty ||
          family.ownerId == userId;

      final shouldSeedOnboarding =
          await OnboardingStarterItems.shouldSeedFirstList(
        userId: userId,
        familyId: familyId,
        hasExistingLists: existingLists.isNotEmpty,
        isFamilyCreator: isFamilyCreator,
      );

      final listId = await repo.createList(
        familyId: familyId,
        name: name,
        icon: result.icon,
        userId: userId,
      );

      final addedBy = resolveDisplayName(userProfile);
      final hasRecipeItems = result.initialItems.isNotEmpty;

      if (hasRecipeItems) {
        final baseTime = DateTime.now();
        final recipeItems = [
          for (var i = 0; i < result.initialItems.length; i++)
            ShoppingItem(
              id: '',
              listId: listId,
              familyId: familyId,
              name: result.initialItems[i].name,
              quantity: result.initialItems[i].quantity,
              storeKey: StoreKey.other.value,
              currency: activeCurrencyCode,
              note: result.initialItems[i].note,
              isDone: false,
              addedBy: addedBy,
              authorAvatarIndex: userProfile?.avatarIndex,
              updatedAt: baseTime.subtract(Duration(milliseconds: i)),
            ),
        ];
        await itemsRepo.addItemsBatch(recipeItems);
        if (shouldSeedOnboarding) {
          await OnboardingStarterItems.markFirstListSeeded(
            userId: userId,
            familyId: familyId,
          );
        }
      } else if (shouldSeedOnboarding) {
        final starterItems = OnboardingStarterItems.buildStarterItems(
          l10n: l10n,
          familyId: familyId,
          listId: listId,
          addedBy: addedBy,
          authorAvatarIndex: userProfile?.avatarIndex,
        );
        try {
          await itemsRepo.addItemsBatch(starterItems);
          await OnboardingStarterItems.markFirstListSeeded(
            userId: userId,
            familyId: familyId,
          );
        } catch (_) {}
      }

      if (mounted) {
        final newList = ShoppingList(
          id: listId,
          familyId: familyId,
          name: name,
          emoji: result.icon,
          createdBy: userId,
          isDone: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        // Сразу переходим в созданный список
        _openList(newList);
      }
    } catch (e, st) {
      AppLogger.error(
        'Error creating shopping list',
        tag: 'ListsOverview',
        error: e,
        stackTrace: st,
      );
      if (mounted) {
        showAppSnackBar(context, context.l10n.createListFailed, isError: true);
      }
    } finally {
      _isCreatingList = false;
    }
  }

  Future<void> _editList(ShoppingList list) async {
    final result = await NotionEditListDialog.show(
      context,
      initialName: list.name,
      initialIcon: list.emoji,
      onDuplicate: () => _duplicateList(list),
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
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateListFailed, isError: true);
      }
    }
  }

  Future<void> _duplicateList(ShoppingList list) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;
    final l10n = context.l10n;
    final copyName = l10n.listCopyName(list.name);

    try {
      await repo.duplicateList(
        sourceList: list,
        newName: copyName,
        userId: userProfile?.uid ?? '',
        addedBy: resolveDisplayName(userProfile),
        authorAvatarIndex: userProfile?.avatarIndex ?? 0,
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          l10n.duplicateListFailed,
          isError: true,
        );
      }
    }
  }

  Future<void> _commitDeleteList(String familyId, String listId) async {
    _pendingDeleteTimers.remove(listId)?.cancel();
    final commit = _pendingDeleteCommits.remove(listId);
    if (commit == null) return;

    try {
      await commit();
    } catch (_) {
      if (mounted) {
        ref
            .read(overviewPendingDeleteListIdsProvider(familyId).notifier)
            .removePendingDelete(listId);
        showAppSnackBar(context, context.l10n.deleteListFailed, isError: true);
      }
      return;
    }

    if (mounted) {
      ref
          .read(overviewPendingDeleteListIdsProvider(familyId).notifier)
          .removePendingDelete(listId);
    }
  }

  void _deleteList(ShoppingList list) {
    final repo = ref.read(shoppingListsRepositoryProvider);
    final familyId = list.familyId;
    _pendingDeleteTimers.remove(list.id)?.cancel();

    ref
        .read(overviewPendingDeleteListIdsProvider(familyId).notifier)
        .addPendingDelete(list.id);

    _pendingDeleteCommits[list.id] = () => repo.deleteList(
          familyId: familyId,
          listId: list.id,
        );
    _pendingDeleteTimers[list.id] = Timer(
      const Duration(milliseconds: 4500),
      () => unawaited(_commitDeleteList(familyId, list.id)),
    );

    showAppSnackBar(
      context,
      '${context.l10n.listDeleted}: ${list.name}',
      actionLabel: context.l10n.undoAction,
      onPressed: () {
        _pendingDeleteTimers.remove(list.id)?.cancel();
        _pendingDeleteCommits.remove(list.id);
        if (mounted) {
          ref
              .read(overviewPendingDeleteListIdsProvider(familyId).notifier)
              .removePendingDelete(list.id);
        }
      },
    );
  }

  Future<void> _toggleListDone(ShoppingList list, bool currentDone) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    final itemsRepo = ref.read(itemsRepositoryProvider);

    try {
      final currentItems = await itemsRepo.getItemsByListOnce(
        familyId: list.familyId,
        listId: list.id,
      );
      final previousItemStates = <String, bool>{
        for (final item in currentItems) item.id: item.isDone,
      };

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
        showAppSnackBar(context, context.l10n.updateStatusFailed, isError: true);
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
        showAppSnackBar(context, context.l10n.updateStatusFailed, isError: true);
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
        showAppSnackBar(context, context.l10n.updateStatusFailed, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final familyId = ref.watch(currentFamilyIdProvider);
    final overviewAsync = familyId != null
        ? ref.watch(shoppingListsOverviewProvider(familyId))
        : const AsyncValue<ShoppingListsOverviewState>.loading();
    final colors = AppThemeColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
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
              physics: const SnappyBouncingScrollPhysics(),
              slivers: [
                NotionSliverHeader(
                  title: context.l10n.shoppingListsTitle,
                ),

                const SliverToBoxAdapter(
                  child: SyncStatusBanner(),
                ),

                // Содержимое экрана
                overviewAsync.when(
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
                  data: (overview) {
                    if (!overview.hasAnyUnarchivedOrArchived) {
                      return SliverToBoxAdapter(
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              24,
                              24,
                              24,
                              MediaQuery.viewPaddingOf(context).bottom + 96,
                            ),
                            child: EmptyState(
                              imageAsset: MascotAssets.emptyLists,
                              title: context.l10n.emptyListsTitle,
                              message: context.l10n.emptyListsPrompt,
                              actionLabel: context.l10n.createListButton,
                              actionIcon: Icons.add_rounded,
                              onAction: familyId != null
                                  ? () => _createList(familyId)
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }

                    final activeLists = overview.activeLists;
                    final purchasedLists = overview.purchasedLists;
                    final archivedLists = overview.archivedLists;

                    if (activeLists.isNotEmpty) {
                      _hadActiveLists = true;
                      _shouldCelebrateAllListsDone = false;
                    } else if (purchasedLists.isNotEmpty && _hadActiveLists) {
                      _hadActiveLists = false;
                      _shouldCelebrateAllListsDone =
                          (ModalRoute.of(context)?.isCurrent ?? true) &&
                          ref.read(activeShoppingListProvider) == null;
                    }

                    void selectList(ShoppingList list) => _openList(list);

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
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                          ),

                        if (activeLists.isNotEmpty)
                          OverviewListsSliver(
                            lists: activeLists,
                            summariesByListId: overview.summariesByListId,
                            isDone: false,
                            topPadding: purchasedLists.isEmpty ? 6 : 4,
                            bottomPadding: 4,
                            onToggle: (list) => _toggleListDone(list, false),
                            onDelete: _deleteList,
                            onSelect: selectList,
                            onEdit: _editList,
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
                            child: OverviewNewListRow(
                              onTap: () => _createList(familyId),
                            ),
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
                                  Expanded(
                                    child: Text(
                                      '${context.l10n.purchasedSection} (${purchasedLists.length})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodyPrimary.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: InkWell(
                                      borderRadius: AppRadius.xsBorder,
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
                                            Icon(
                                              Icons.archive_outlined,
                                              size: 14,
                                              color: colors.textSecondary,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                context.l10n.archiveAllAction,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles.labelSmall
                                                    .copyWith(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: colors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          OverviewListsSliver(
                            lists: purchasedLists,
                            summariesByListId: overview.summariesByListId,
                            isDone: true,
                            topPadding: 4,
                            bottomPadding: archivedLists.isEmpty ? 24 : 8,
                            onToggle: (list) => _toggleListDone(list, true),
                            onArchive: _archiveList,
                            onDelete: _deleteList,
                            onSelect: selectList,
                            onEdit: _editList,
                          ),
                        ],

                        // Переход в Архив списков
                        if (archivedLists.isNotEmpty)
                          SliverToBoxAdapter(
                            child: OverviewArchiveBanner(
                              archivedCount: archivedLists.length,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const ArchivedListsScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: 96),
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
