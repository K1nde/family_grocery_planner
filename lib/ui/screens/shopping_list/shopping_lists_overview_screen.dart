import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
import '../../../core/utils/author_resolver.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/family/presentation/providers/family_providers.dart';
import '../../../features/items/providers/items_providers.dart';
import '../../../features/items/utils/list_icon_resolver.dart';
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
  late final TextEditingController _newListController;
  late final FocusNode _newListFocusNode;
  final GlobalKey _iconAnchorKey = GlobalKey();
  bool _hasNewListText = false;
  String _selectedListIcon = 'cart';

  @override
  void initState() {
    super.initState();
    _newListController = TextEditingController()
      ..addListener(_onNewListTextChanged);
    _newListFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _newListController.removeListener(_onNewListTextChanged);
    _newListController.dispose();
    _newListFocusNode.dispose();
    super.dispose();
  }

  void _onNewListTextChanged() {
    final hasText = _newListController.text.trim().isNotEmpty;
    if (hasText != _hasNewListText) {
      setState(() => _hasNewListText = hasText);
    }
  }
  Future<void> _quickCreateList(String familyId, [String? text]) async {
    final name = (text ?? _newListController.text).trim();
    if (name.isEmpty) return;

    final repo = ref.read(shoppingListsRepositoryProvider);
    final userProfile = ref.read(authStateProvider).value;

    try {
      final icon = _selectedListIcon;
      final listId = await repo.createList(
        familyId: familyId,
        name: name,
        icon: icon,
        userId: userProfile?.uid ?? '',
      );

      _newListController.clear();
      _newListFocusNode.unfocus();
      setState(() {
        _selectedListIcon = 'cart';
      });

      if (mounted) {
        showAppSnackBar(context, context.l10n.listCreated);
        final newList = ShoppingList(
          id: listId,
          familyId: familyId,
          name: name,
          emoji: icon,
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

  Future<void> _showIconPickerSheet() async {
    final newIcon = await NotionIconPickerDialog.show(
      context,
      initialIcon: _selectedListIcon,
      anchorKey: _iconAnchorKey,
    );
    if (newIcon != null && mounted) {
      setState(() => _selectedListIcon = newIcon);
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

  Future<void> _archiveList(ShoppingList list) async {
    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.archiveList(
        familyId: list.familyId,
        listId: list.id,
        isArchived: true,
      );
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
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.updateStatusFailed);
      }
    }
  }

  Widget _buildSmartActionBar(BuildContext context, String familyId) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.background.withValues(alpha: 0.0),
              AppColors.background.withValues(alpha: 0.85),
              AppColors.background,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          bottomInset > 0
              ? bottomInset + 8
              : math.max(12.0, bottomPadding + 6),
        ),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.outlineVariant, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Левая интерактивная иконка выбранного списка (нажатие открывает выбор иконки)
              SpringyButton(
                key: _iconAnchorKey,
                scaleDown: 0.90,
                onTap: _showIconPickerSheet,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ListIconResolver.resolveBackgroundColor(
                      _selectedListIcon,
                    ),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: ListIconResolver.resolveColor(_selectedListIcon)
                          .withValues(alpha: 0.18),
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      ListIconResolver.resolve(_selectedListIcon),
                      size: 16,
                      color: ListIconResolver.resolveColor(_selectedListIcon),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Поле ввода: высота ровно 28 px, идеально отцентрировано
              Expanded(
                child: Center(
                  child: SizedBox(
                    height: 28,
                    child: TextField(
                      controller: _newListController,
                      focusNode: _newListFocusNode,
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      textInputAction: TextInputAction.done,
                      textAlignVertical: TextAlignVertical.center,
                      cursorHeight: 19,
                      cursorWidth: 1.8,
                      cursorRadius: const Radius.circular(1),
                      cursorColor: AppColors.textPrimary,
                      style: AppTextStyles.bodyPrimary.copyWith(
                        fontSize: 15.0,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        hintText: context.l10n.newListPlaceholder,
                        hintStyle: AppTextStyles.bodySecondary.copyWith(
                          color: AppColors.textTertiary,
                          fontSize: 15.0,
                          height: 1.3,
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (val) {
                        if (val.trim().isNotEmpty) {
                          _quickCreateList(familyId, val);
                        }
                      },
                    ),
                  ),
                ),
              ),

              // Правый блок действий: когда печатают — темная круглая стрелочка отправки
              if (_hasNewListText)
                SpringyButton(
                  scaleDown: 0.90,
                  onTap: () {
                    final text = _newListController.text;
                    if (text.trim().isNotEmpty) {
                      _quickCreateList(familyId, text);
                    }
                  },
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppColors.textPrimary,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.arrow_upward_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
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
    final currentUser = ref.watch(authStateProvider).value;
    final familyMembers =
        ref.watch(familyMembersStreamProvider).value ?? const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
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
                      message: context.l10n.listsLoadError,
                      onRetry: () =>
                          ref.invalidate(shoppingListsStreamProvider(familyId)),
                    ),
                  ),
                  data: (lists) {
                    final unarchivedLists =
                        lists.where((l) => !l.isArchived).toList();
                    final archivedLists =
                        lists.where((l) => l.isArchived).toList();

                    if (unarchivedLists.isEmpty && archivedLists.isEmpty) {
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              24,
                              24,
                              24,
                              24 +
                                  MediaQuery.of(context).viewPadding.bottom +
                                  76,
                            ),
                            child: EmptyState(
                              imageAsset: MascotAssets.emptyLists,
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
                        unarchivedLists.where((l) => !checkIsListDone(l)).toList();
                    final purchasedLists =
                        unarchivedLists.where((l) => checkIsListDone(l)).toList();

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
                              purchasedLists.isEmpty ? 16 : 4,
                              AppSpacing.screenPadding,
                              (purchasedLists.isEmpty && archivedLists.isEmpty)
                                  ? 85
                                  : 8,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final list = activeLists[index];
                                  final listItems = allItems
                                      .where((i) => i.listId == list.id)
                                      .toList();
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

                                  return SwipeableShoppingListCard(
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
                                imageAsset: MascotAssets.allDone,
                                title: context.l10n.allPurchasedDone,
                              ),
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
                              archivedLists.isEmpty ? 85 : 8,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final list = purchasedLists[index];
                                  final listItems = allItems
                                      .where((i) => i.listId == list.id)
                                      .toList();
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

                                  return SwipeableShoppingListCard(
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
                                85,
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

          // Умная строка добавления списка снизу экрана в Notion-стиле
          _buildSmartActionBar(context, familyId),
        ],
      ),
    );
  }
}
