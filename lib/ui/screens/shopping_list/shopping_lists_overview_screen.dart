import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations_ext.dart';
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
  late final TextEditingController _newListController;
  late final FocusNode _newListFocusNode;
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

  void _showIconPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isRussian =
            Localizations.localeOf(context).languageCode.startsWith('ru');
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isRussian ? 'Иконка списка' : 'List Icon',
                style: AppTextStyles.titleMedium
                    .copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final item in ListIconResolver.availableIcons)
                    SpringyButton(
                      scaleDown: 0.90,
                      onTap: () {
                        setState(() => _selectedListIcon = item.id);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _selectedListIcon == item.id
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _selectedListIcon == item.id
                                ? AppColors.primary
                                : AppColors.outlineVariant,
                            width: _selectedListIcon == item.id ? 1.8 : 1.0,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            item.icon,
                            size: 22,
                            color: _selectedListIcon == item.id
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _renameList(ShoppingList list) async {
    final result = await CreateListSheet.show(
      context,
      initialName: list.name,
      initialIcon: list.emoji,
    );
    if (result == null ||
        (result.name.trim() == list.name && result.icon == list.emoji) ||
        !mounted) {
      return;
    }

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

  Widget _buildSmartActionBar(BuildContext context, String familyId) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isRussian =
        Localizations.localeOf(context).languageCode.startsWith('ru');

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
                scaleDown: 0.90,
                onTap: _showIconPickerSheet,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      ListIconResolver.resolve(_selectedListIcon),
                      size: 16,
                      color: AppColors.primary,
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
                        hintText: isRussian ? 'Новый список...' : 'New list...',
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

          // Умная строка добавления списка снизу экрана в Notion-стиле
          _buildSmartActionBar(context, familyId),
        ],
      ),
    );
  }
}
