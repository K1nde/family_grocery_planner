import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';
import '../../components/buttons/springy_button.dart';
import '../../components/cards/swipeable_shopping_list_card.dart';
import '../../components/dialogs/confirm_dialog.dart';
import '../../components/feedback/app_snackbar.dart';
import '../../components/states/empty_state.dart';
import '../../components/states/error_state.dart';
import '../../components/states/loading_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'widgets/create_list_sheet.dart';

/// Экран обзора всех списков покупок семьи.
class ShoppingListsOverviewScreen extends ConsumerStatefulWidget {
  const ShoppingListsOverviewScreen({super.key});

  @override
  ConsumerState<ShoppingListsOverviewScreen> createState() =>
      _ShoppingListsOverviewScreenState();
}

class _ShoppingListsOverviewScreenState
    extends ConsumerState<ShoppingListsOverviewScreen> {
  Future<void> _createNewList(String familyId) async {
    final name = await CreateListSheet.show(context);
    if (name == null || name.trim().isEmpty || !mounted) return;

    final repo = ref.read(shoppingListsRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;

    try {
      final listId = await repo.createList(
        familyId: familyId,
        name: name.trim(),
        userId: userProfile?.uid ?? '',
      );

      if (mounted) {
        showAppSnackBar(context, context.l10n.listCreated);
        final newList = ShoppingList(
          id: listId,
          familyId: familyId,
          name: name.trim(),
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

  Future<void> _renameList(ShoppingList list) async {
    final newName = await CreateListSheet.show(
      context,
      initialName: list.name,
    );
    if (newName == null ||
        newName.trim().isEmpty ||
        newName == list.name ||
        !mounted) {
      return;
    }

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.updateList(
        familyId: list.familyId,
        listId: list.id,
        name: newName.trim(),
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

  Future<void> _deleteList(ShoppingList list) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: context.l10n.deleteListConfirmTitle,
      message: context.l10n.deleteListConfirmMessage,
      confirmLabel: context.l10n.deleteAction,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      final repo = ref.read(shoppingListsRepositoryProvider);
      try {
        await repo.deleteList(
          familyId: list.familyId,
          listId: list.id,
        );
        if (mounted) {
          showAppSnackBar(context, context.l10n.listDeleted);
        }
      } catch (_) {
        if (mounted) {
          showAppSnackBar(context, context.l10n.addItemFailed);
        }
      }
    }
  }

  Future<void> _toggleListDone(ShoppingList list, bool currentDone) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.toggleListDone(
        familyId: list.familyId,
        listId: list.id,
        isDone: !currentDone,
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // Шапка экрана: только заголовок с разделительной линией снизу
                SliverAppBar(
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

                // Содержимое экрана
                listsAsync.when(
                  loading: () => const SliverFillRemaining(
                    child: LoadingState(),
                  ),
                  error: (error, stack) => SliverFillRemaining(
                    child: ErrorState(
                      message: 'Error loading lists',
                      onRetry: () =>
                          ref.invalidate(shoppingListsStreamProvider(familyId)),
                    ),
                  ),
                  data: (lists) {
                    if (lists.isEmpty) {
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: EmptyState(
                              // TODO: Заглушка для состояния 1 (Нет созданных списков)
                              imageWidget: const Placeholder(fallbackHeight: 140, fallbackWidth: 140, color: Colors.grey),
                              icon: null,
                              title: context.l10n.emptyListsTitle,
                              message: context.l10n.emptyListsPrompt,
                            ),
                          ),
                        ),
                      );
                    }

                    bool checkIsListDone(ShoppingList list) {
                      final listItems =
                          allItems.where((i) => i.listId == list.id).toList();
                      return list.isDone ||
                          (listItems.isNotEmpty &&
                              listItems.every((i) => i.isDone));
                    }

                    final activeLists =
                        lists.where((l) => !checkIsListDone(l)).toList();
                    final purchasedLists =
                        lists.where((l) => checkIsListDone(l)).toList();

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
                                style: AppTextStyles.authFieldLabel.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),

                        if (activeLists.isNotEmpty)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.screenPadding,
                              purchasedLists.isEmpty ? 12 : 4,
                              AppSpacing.screenPadding,
                              purchasedLists.isEmpty ? 85 : 8,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final list = activeLists[index];
                                  final listItems = allItems
                                      .where((i) => i.listId == list.id)
                                      .toList();
                                  final totalItems = listItems.length;
                                  final authorAvatars = listItems
                                      .map((i) => i.authorAvatarIndex ?? 0)
                                      .toSet()
                                      .toList();

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: SwipeableShoppingListCard(
                                      key: ValueKey(list.id),
                                      list: list,
                                      totalItems: totalItems,
                                      authorAvatarIndices: authorAvatars,
                                      isDone: false,
                                      onToggle: () =>
                                          _toggleListDone(list, false),
                                      onDelete: () => _deleteList(list),
                                      onTap: () {
                                        ref
                                            .read(activeShoppingListProvider
                                                .notifier)
                                            .selectList(list);
                                      },
                                      onRename: () => _renameList(list),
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
                              padding: const EdgeInsets.symmetric(vertical: 24.0),
                              child: EmptyState(
                                // TODO: Заглушка для состояния 4 (Все запланированные списки куплены)
                                imageWidget: const Placeholder(fallbackHeight: 140, fallbackWidth: 140, color: Colors.grey),
                                icon: null,
                                title: context.l10n.allPurchasedDone,
                              ),
                            ),
                          ),

                        // Секция купленных списков (перенесены вниз)
                        if (purchasedLists.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                16,
                                AppSpacing.screenPadding,
                                8,
                              ),
                              child: Text(
                                '${context.l10n.purchasedSection} (${purchasedLists.length})',
                                style: AppTextStyles.authFieldLabel.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screenPadding,
                              4,
                              AppSpacing.screenPadding,
                              85,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final list = purchasedLists[index];
                                  final listItems = allItems
                                      .where((i) => i.listId == list.id)
                                      .toList();
                                  final totalItems = listItems.length;
                                  final authorAvatars = listItems
                                      .map((i) => i.authorAvatarIndex ?? 0)
                                      .toSet()
                                      .toList();

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: SwipeableShoppingListCard(
                                      key: ValueKey(list.id),
                                      list: list,
                                      totalItems: totalItems,
                                      authorAvatarIndices: authorAvatars,
                                      isDone: true,
                                      onToggle: () =>
                                          _toggleListDone(list, true),
                                      onDelete: () => _deleteList(list),
                                      onTap: () {
                                        ref
                                            .read(activeShoppingListProvider
                                                .notifier)
                                            .selectList(list);
                                      },
                                      onRename: () => _renameList(list),
                                    ),
                                  );
                                },
                                childCount: purchasedLists.length,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          // Единственная кнопка создания списка снизу экрана
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.transparent,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                8,
                AppSpacing.screenPadding,
                12,
              ),
              child: SpringyButton(
                onTap: () => _createNewList(familyId),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 50),
                  decoration: const BoxDecoration(
                    borderRadius: AppRadius.mediumBorder,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryShadow,
                        offset: Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.primaryAccent,
                      borderRadius: AppRadius.mediumBorder,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add, color: Colors.white, size: 20),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          context.l10n.createListButton,
                          style: AppTextStyles.authButtonLabel,
                        ),
                      ],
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
}
