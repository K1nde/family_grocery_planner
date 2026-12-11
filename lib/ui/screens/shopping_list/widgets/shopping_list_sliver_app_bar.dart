import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../features/items/providers/items_providers.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../../models/shopping_list.dart';
import '../../../components/app_top_bar.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import 'notion_edit_list_dialog.dart';

enum _ListAppBarAction {
  exportChecklist,
  duplicateList,
  scanReceipt,
}

/// Верхняя панель списка покупок в стиле Notion с поддержкой
/// редактирования названия и выбора иконки на месте.
class ShoppingListSliverAppBar extends ConsumerStatefulWidget {
  const ShoppingListSliverAppBar({
    super.key,
    required this.shoppingList,
    required this.onNavigateBack,
    this.showSearchAction = false,
    this.isSearchActive = false,
    this.onToggleSearch,
    this.onExportChecklist,
    this.onDuplicateList,
    this.onScanReceipt,
  });

  final ShoppingList shoppingList;
  final VoidCallback onNavigateBack;
  final bool showSearchAction;
  final bool isSearchActive;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onExportChecklist;
  final VoidCallback? onDuplicateList;
  final VoidCallback? onScanReceipt;

  @override
  ConsumerState<ShoppingListSliverAppBar> createState() =>
      _ShoppingListSliverAppBarState();
}

class _ShoppingListSliverAppBarState
    extends ConsumerState<ShoppingListSliverAppBar> {
  bool _isEditingListName = false;
  bool _isSavingListName = false;
  late final TextEditingController _listNameController;
  late final FocusNode _listNameFocusNode;
  final GlobalKey _iconAnchorKey = GlobalKey();
  ShoppingList? _localOverride;

  ShoppingList get _currentList => _localOverride ?? widget.shoppingList;

  @override
  void initState() {
    super.initState();
    _listNameController =
        TextEditingController(text: widget.shoppingList.name);
    _listNameFocusNode = FocusNode();
    _listNameFocusNode.addListener(_onListNameFocusChanged);
  }

  @override
  void didUpdateWidget(covariant ShoppingListSliverAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shoppingList.id != widget.shoppingList.id ||
        oldWidget.shoppingList.name != widget.shoppingList.name ||
        oldWidget.shoppingList.emoji != widget.shoppingList.emoji) {
      _localOverride = null;
    }
  }

  @override
  void dispose() {
    _listNameFocusNode.removeListener(_onListNameFocusChanged);
    _listNameController.dispose();
    _listNameFocusNode.dispose();
    super.dispose();
  }

  void _onListNameFocusChanged() {
    if (!_listNameFocusNode.hasFocus && _isEditingListName) {
      _saveEditedListName();
    }
  }

  Future<void> _saveEditedListName() async {
    if (_isSavingListName) return;
    final currentList = _currentList;
    final newName = _listNameController.text.trim();
    if (newName.isEmpty || newName == currentList.name) {
      _listNameController.text = currentList.name;
      if (mounted) {
        setState(() => _isEditingListName = false);
      }
      return;
    }

    _isSavingListName = true;
    final repo = ref.read(shoppingListsRepositoryProvider);
    final activeListNotifier = ref.read(activeShoppingListProvider.notifier);
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: newName,
        icon: currentList.emoji,
      );
      if (!mounted) return;
      final updatedList = currentList.copyWith(name: newName);
      if (ref.read(activeShoppingListProvider)?.id == currentList.id) {
        activeListNotifier.selectList(updatedList);
      }
      setState(() {
        _localOverride = updatedList;
        _isEditingListName = false;
      });
    } catch (e, stack) {
      AppLogger.warning(
        'Failed to rename shopping list',
        tag: 'ShoppingListSliverAppBar',
        error: e,
        stackTrace: stack,
      );
      if (mounted) {
        _listNameController.text = currentList.name;
        setState(() => _isEditingListName = false);
        showAppSnackBar(
          context,
          context.l10n.updateListFailed,
          isError: true,
        );
      }
    } finally {
      _isSavingListName = false;
    }
  }

  Future<void> _showListIconPicker(ShoppingList currentList) async {
    final selectedIcon = await NotionIconPickerDialog.show(
      context,
      initialIcon: currentList.emoji,
      anchorKey: _iconAnchorKey,
    );
    if (selectedIcon == null ||
        selectedIcon == currentList.emoji ||
        !mounted) {
      return;
    }

    final repo = ref.read(shoppingListsRepositoryProvider);
    final activeListNotifier = ref.read(activeShoppingListProvider.notifier);
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: currentList.name,
        icon: selectedIcon,
      );
      if (!mounted) return;
      final updatedList = currentList.copyWith(emoji: selectedIcon);
      if (ref.read(activeShoppingListProvider)?.id == currentList.id) {
        activeListNotifier.selectList(updatedList);
      }
      setState(() => _localOverride = updatedList);
    } catch (_) {}
  }

  void _startEditingListName() {
    setState(() => _isEditingListName = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _listNameFocusNode.requestFocus();
      _listNameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _listNameController.text.length,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentList;
    if (!_isEditingListName && _listNameController.text != current.name) {
      _listNameController.text = current.name;
    }

    final colors = AppThemeColors.of(context);
    final accentColor = ListIconResolver.resolveColor(current.emoji);
    final bgColor = ListIconResolver.resolveBackgroundColor(current.emoji);
    final iconBg = colors.adaptIconBackground(bgColor, accentColor);
    final iconFg = colors.adaptIconColor(accentColor);

    return SliverAppBar(
      toolbarHeight: 48.0,
      leading: IconButton(
        tooltip: context.l10n.backButtonTooltip,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 18,
          color: colors.textPrimary,
        ),
        onPressed: widget.onNavigateBack,
      ),
      leadingWidth: 48,
      title: _isEditingListName
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: AppRadius.smallBorder,
                    border: Border.all(
                      color: iconFg.withValues(alpha: 0.18),
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      ListIconResolver.resolve(current.emoji),
                      size: 16,
                      color: iconFg,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: TextField(
                    controller: _listNameController,
                    focusNode: _listNameFocusNode,
                    autofocus: true,
                    onTapOutside: (_) => _saveEditedListName(),
                    style: AppTextStyles.headlineSmall,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: ShoppingList.maxNameLength,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        ShoppingList.maxNameLength,
                      ),
                    ],
                    decoration: InputDecoration(
                      isDense: true,
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      filled: false,
                      fillColor: Colors.transparent,
                      border: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.5,
                        ),
                      ),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _saveEditedListName(),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: context.l10n.saveAction,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: colors.primary,
                  ),
                  onPressed: _saveEditedListName,
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: context.l10n.changeListIconAction,
                  child: SpringyButton(
                    key: _iconAnchorKey,
                    semanticLabel: context.l10n.changeListIconAction,
                    scaleDown: 0.90,
                    onTap: () => _showListIconPicker(current),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: iconBg,
                            borderRadius: AppRadius.smallBorder,
                            border: Border.all(
                              color: iconFg.withValues(alpha: 0.18),
                              width: 0.8,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              ListIconResolver.resolve(current.emoji),
                              size: 16,
                              color: iconFg,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: Semantics(
                    button: true,
                    label: '${current.name}, ${context.l10n.editListNameTooltip}',
                    excludeSemantics: true,
                    child: InkWell(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      borderRadius: AppRadius.smallBorder,
                      onTap: _startEditingListName,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                current.name,
                                style: AppTextStyles.headlineSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: colors.textTertiary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
      centerTitle: true,
      actions: (!_isEditingListName &&
              ((widget.showSearchAction && widget.onToggleSearch != null) ||
                  widget.onExportChecklist != null ||
                  widget.onDuplicateList != null ||
                  widget.onScanReceipt != null))
          ? [
              if (widget.showSearchAction && widget.onToggleSearch != null)
                Tooltip(
                  message: widget.isSearchActive
                      ? context.l10n.clearSearchTooltip
                      : context.l10n.searchItemsTooltip,
                  child: IconButton(
                    key: const ValueKey('list_search_toggle_button'),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      widget.isSearchActive
                          ? Icons.search_off_rounded
                          : Icons.search_rounded,
                      size: 20,
                      color: widget.isSearchActive
                          ? colors.primary
                          : colors.textSecondary,
                    ),
                    onPressed: widget.onToggleSearch,
                  ),
                ),
              if (widget.onExportChecklist != null ||
                  widget.onDuplicateList != null ||
                  widget.onScanReceipt != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: PopupMenuButton<_ListAppBarAction>(
                    key: const ValueKey('list_more_actions_button'),
                    tooltip: context.l10n.listActionsTooltip,
                    color: colors.surface,
                    elevation: 2,
                    surfaceTintColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mediumBorder,
                      side: BorderSide(
                        color: colors.outlineVariant,
                        width: 1.0,
                      ),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case _ListAppBarAction.exportChecklist:
                          widget.onExportChecklist?.call();
                        case _ListAppBarAction.duplicateList:
                          widget.onDuplicateList?.call();
                        case _ListAppBarAction.scanReceipt:
                          widget.onScanReceipt?.call();
                      }
                    },
                    itemBuilder: (menuCtx) => [
                      if (widget.onScanReceipt != null)
                        PopupMenuItem<_ListAppBarAction>(
                          value: _ListAppBarAction.scanReceipt,
                          child: Row(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  menuCtx.l10n.scanReceiptAction,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (widget.onExportChecklist != null)
                        PopupMenuItem<_ListAppBarAction>(
                          value: _ListAppBarAction.exportChecklist,
                          child: Row(
                            children: [
                              Icon(
                                Icons.ios_share_rounded,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  menuCtx.l10n.exportChecklistAction,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (widget.onDuplicateList != null)
                        PopupMenuItem<_ListAppBarAction>(
                          value: _ListAppBarAction.duplicateList,
                          child: Row(
                            children: [
                              Icon(
                                Icons.copy_rounded,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  menuCtx.l10n.duplicateListAction,
                                  style: AppTextStyles.bodyPrimary.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
            ]
          : null,
      backgroundColor: colors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      pinned: false,
      floating: true,
      snap: true,
      bottom: const NotionSliverScrollUnderDivider(),
    );
  }
}
