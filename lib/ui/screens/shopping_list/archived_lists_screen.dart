import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/author_resolver.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/cards/swipeable_shopping_list_card.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Экран архива завершённых списков покупок семьи.
class ArchivedListsScreen extends ConsumerWidget {
  const ArchivedListsScreen({super.key});

  Future<void> _unarchiveList(
    BuildContext context,
    WidgetRef ref,
    ShoppingList list,
  ) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.archiveList(
        familyId: list.familyId,
        listId: list.id,
        isArchived: false,
      );
      if (context.mounted) {
        showAppSnackBar(context, context.l10n.listRestoredSuccess);
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  Future<void> _deletePermanently(
    BuildContext context,
    WidgetRef ref,
    ShoppingList list,
  ) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deletePermanentlyAction,
      message: context.l10n.deletePermanentlyConfirm,
      confirmLabel: context.l10n.deletePermanentlyAction,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true) {
      final repo = ref.read(shoppingListsRepositoryProvider);
      try {
        await repo.deleteList(
          familyId: list.familyId,
          listId: list.id,
        );
        if (context.mounted) {
          showAppSnackBar(context, context.l10n.listDeleted);
        }
      } catch (_) {
        if (context.mounted) {
          showAppSnackBar(context, context.l10n.addItemFailed);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familyId = ref.watch(currentFamilyIdProvider);

    if (familyId == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: LoadingState(),
      );
    }

    final listsAsync = ref.watch(shoppingListsStreamProvider(familyId));
    final allItems =
        ref.watch(familyAllItemsStreamProvider(familyId)).value ?? <ShoppingItem>[];
    final currentUser = ref.watch(authStateProvider).value;
    final familyMembers =
        ref.watch(familyMembersStreamProvider).value ?? const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          context.l10n.archivedListsTitle,
          style: AppTextStyles.headlineSmall,
        ),
        centerTitle: true,
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1.0),
          child: Divider(
            height: 1.0,
            thickness: 1.0,
            color: AppColors.divider,
          ),
        ),
      ),
      body: listsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => Center(
          child: Text(
            context.l10n.listsLoadError,
            style: AppTextStyles.bodySecondary,
          ),
        ),
        data: (lists) {
          final archivedLists = lists.where((l) => l.isArchived).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          if (archivedLists.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: EmptyState(
                  imageAsset: MascotAssets.emptyLists,
                  title: context.l10n.archivedListsEmptyTitle,
                  message: context.l10n.archivedListsEmptyPrompt,
                ),
              ),
            );
          }

          final Map<String, List<ShoppingItem>> itemsByListId = {};
          for (final item in allItems) {
            (itemsByListId[item.listId] ??= <ShoppingItem>[]).add(item);
          }

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: ListView.builder(
            scrollCacheExtent: const ScrollCacheExtent.pixels(600.0),
            physics: const SnappyBouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: 16,
            ),
            itemCount: archivedLists.length,
            itemBuilder: (context, index) {
              final list = archivedLists[index];
              final listItems = itemsByListId[list.id] ?? const <ShoppingItem>[];
              final totalItems = listItems.length;
              int purchasedItems = 0;
              double totalCost = 0.0;
              final Set<int> authorAvatarSet = {};
              for (final item in listItems) {
                if (item.isDone) purchasedItems++;
                totalCost += item.estimatedTotal;
                authorAvatarSet.add(
                  resolveItemAuthorAvatarIndex(
                    item: item,
                    currentUser: currentUser,
                    familyMembers: familyMembers,
                  ),
                );
              }
              final authorAvatars = authorAvatarSet.toList();

              final isFirst = index == 0;
              final isLast = index == archivedLists.length - 1;

              return RepaintBoundary(
                key: ValueKey(list.id),
                child: SwipeableShoppingListCard(
                  list: list,
                  totalItems: totalItems,
                  purchasedItems: purchasedItems,
                  totalCost: totalCost,
                  authorAvatarIndices: authorAvatars,
                  isDone: true,
                  isFirst: isFirst,
                  isLast: isLast,
                  onToggle: () => _unarchiveList(context, ref, list),
                  onDelete: () => _deletePermanently(context, ref, list),
                  onTap: () {
                    ref
                        .read(activeShoppingListProvider.notifier)
                        .selectList(list);
                    Navigator.of(context).pop();
                  },
                ),
              );
            },
          ),
        ),
      );
    },
  ),
);
  }
}
