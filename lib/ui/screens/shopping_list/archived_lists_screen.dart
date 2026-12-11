import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/data/shopping_lists_repository.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_list.dart';
import '../../components/buttons/app_button.dart';
import '../../components/cards/swipeable_shopping_list_card.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_scroll_physics.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

/// Экран архива завершённых списков покупок семьи.
class ArchivedListsScreen extends ConsumerStatefulWidget {
  const ArchivedListsScreen({super.key, this.pageSize});

  /// Размер страницы пагинации (по умолчанию [ShoppingListsRepository.defaultArchivedPageSize]).
  final int? pageSize;

  @override
  ConsumerState<ArchivedListsScreen> createState() =>
      _ArchivedListsScreenState();
}

class _ArchivedListsScreenState extends ConsumerState<ArchivedListsScreen> {
  late int _limit;

  int get _pageSize =>
      widget.pageSize ?? ShoppingListsRepository.defaultArchivedPageSize;

  @override
  void initState() {
    super.initState();
    _limit = _pageSize;
  }

  Future<void> _unarchiveList(ShoppingList list) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.archiveList(
        familyId: list.familyId,
        listId: list.id,
        isArchived: false,
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed, isError: true);
      }
    }
  }

  Future<void> _deletePermanently(ShoppingList list) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deletePermanentlyAction,
      message: context.l10n.deletePermanentlyConfirm,
      confirmLabel: context.l10n.deletePermanentlyAction,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed != true || !mounted) return;

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.deleteList(
        familyId: list.familyId,
        listId: list.id,
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.deleteListFailed,
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final familyId = ref.watch(currentFamilyIdProvider);

    if (familyId == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const LoadingState(),
      );
    }

    final archivedQuery = (familyId: familyId, limit: _limit);
    final archivedAsync = ref.watch(archivedListsStreamProvider(archivedQuery));

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(
          context.l10n.archivedListsTitle,
          style: AppTextStyles.headlineSmall,
        ),
        centerTitle: true,
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: colors.textPrimary,
          ),
          tooltip: context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Divider(
            height: 1.0,
            thickness: 1.0,
            color: colors.divider,
          ),
        ),
      ),
      body: archivedAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => ErrorState(
          title: context.l10n.somethingWentWrong,
          message: context.l10n.listsLoadError,
          retryLabel: context.l10n.retryButton,
          onRetry: () => ref.invalidate(archivedListsStreamProvider(archivedQuery)),
        ),
        data: (archivedLists) {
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

          final hasMore = archivedLists.length >= _limit;
          final itemCount = archivedLists.length + (hasMore ? 1 : 0);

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
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  if (index >= archivedLists.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 20),
                      child: Center(
                        child: AppButton(
                          variant: AppButtonVariant.secondary,
                          size: AppButtonSize.medium,
                          label: context.l10n.loadMoreButton,
                          onPressed: () {
                            setState(() {
                              _limit += _pageSize;
                            });
                          },
                        ),
                      ),
                    );
                  }

                  final list = archivedLists[index];
                  final isFirst = index == 0;
                  final isLast = index == archivedLists.length - 1;

                  return RepaintBoundary(
                    key: ValueKey(list.id),
                    child: SwipeableShoppingListCard(
                      list: list,
                      totalItems: list.totalItems ?? 0,
                      purchasedItems: list.purchasedItems ?? 0,
                      totalCost: list.totalCost ?? 0.0,
                      authorAvatarIndices:
                          list.authorAvatarIndices ?? const <int>[],
                      isDone: true,
                      isFirst: isFirst,
                      isLast: isLast,
                      rightSwipeLabel: context.l10n.unarchiveAction,
                      onToggle: () => _unarchiveList(list),
                      onDelete: () => _deletePermanently(list),
                      onTap: () {
                        final router = GoRouter.maybeOf(context);
                        ref
                            .read(activeShoppingListProvider.notifier)
                            .selectList(list);
                        Navigator.of(context).pop();
                        router?.go(
                          '/shopping-list/${Uri.encodeComponent(list.id)}',
                          extra: list,
                        );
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
