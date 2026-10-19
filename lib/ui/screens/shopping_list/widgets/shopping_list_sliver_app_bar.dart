import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/providers/items_providers.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../../models/shopping_list.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../components/feedback/app_snackbar.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import 'notion_edit_list_dialog.dart';

/// Верхняя панель списка покупок в стиле Notion с поддержкой
/// редактирования названия и выбора иконки на месте.
class ShoppingListSliverAppBar extends ConsumerStatefulWidget {
  const ShoppingListSliverAppBar({
    super.key,
    required this.shoppingList,
    required this.onNavigateBack,
  });

  final ShoppingList shoppingList;
  final VoidCallback onNavigateBack;

  @override
  ConsumerState<ShoppingListSliverAppBar> createState() =>
      _ShoppingListSliverAppBarState();
}

class _ShoppingListSliverAppBarState
    extends ConsumerState<ShoppingListSliverAppBar> {
  bool _isEditingListName = false;
  late final TextEditingController _listNameController;
  late final FocusNode _listNameFocusNode;
  final GlobalKey _iconAnchorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _listNameController =
        TextEditingController(text: widget.shoppingList.name);
    _listNameFocusNode = FocusNode();
    _listNameFocusNode.addListener(_onListNameFocusChanged);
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
    final currentList =
        ref.read(activeShoppingListProvider) ?? widget.shoppingList;
    final newName = _listNameController.text.trim();
    if (newName.isEmpty || newName == currentList.name) {
      _listNameController.text = currentList.name;
      if (mounted) {
        setState(() => _isEditingListName = false);
      }
      return;
    }

    final repo = ref.read(shoppingListsRepositoryProvider);
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: newName,
        icon: currentList.emoji,
      );
      final updatedList = currentList.copyWith(name: newName);
      ref.read(activeShoppingListProvider.notifier).selectList(updatedList);
      if (mounted) {
        setState(() => _isEditingListName = false);
        showAppSnackBar(context, context.l10n.listUpdated);
      }
    } catch (_) {
      if (mounted) {
        _listNameController.text = currentList.name;
        setState(() => _isEditingListName = false);
        showAppSnackBar(context, context.l10n.addItemFailed);
      }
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
    try {
      await repo.updateList(
        familyId: currentList.familyId,
        listId: currentList.id,
        name: currentList.name,
        icon: selectedIcon,
      );
      final updatedList = currentList.copyWith(emoji: selectedIcon);
      ref.read(activeShoppingListProvider.notifier).selectList(updatedList);
      if (mounted) {
        showAppSnackBar(context, context.l10n.listUpdated);
      }
    } catch (_) {}
  }

  void _startEditingListName() {
    setState(() => _isEditingListName = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listNameFocusNode.requestFocus();
      _listNameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _listNameController.text.length,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final current =
        ref.watch(activeShoppingListProvider) ?? widget.shoppingList;
    if (!_isEditingListName && _listNameController.text != current.name) {
      _listNameController.text = current.name;
    }

    return SliverAppBar(
      leading: SpringyButton(
        scaleDown: 0.88,
        onTap: widget.onNavigateBack,
        child: Container(
          margin: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.divider),
          ),
          child: const Center(
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
      leadingWidth: 52,
      title: _isEditingListName
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ListIconResolver.resolveBackgroundColor(
                      current.emoji,
                    ),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: ListIconResolver.resolveColor(current.emoji)
                          .withValues(alpha: 0.18),
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      ListIconResolver.resolve(current.emoji),
                      size: 16,
                      color: ListIconResolver.resolveColor(current.emoji),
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
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                      filled: false,
                      fillColor: Colors.transparent,
                      border: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _saveEditedListName(),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: const Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  onPressed: _saveEditedListName,
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpringyButton(
                  key: _iconAnchorKey,
                  scaleDown: 0.90,
                  onTap: () => _showListIconPicker(current),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: ListIconResolver.resolveBackgroundColor(
                        current.emoji,
                      ),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: ListIconResolver.resolveColor(current.emoji)
                            .withValues(alpha: 0.18),
                        width: 0.8,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        ListIconResolver.resolve(current.emoji),
                        size: 16,
                        color: ListIconResolver.resolveColor(current.emoji),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: GestureDetector(
                    onTap: _startEditingListName,
                    child: Text(
                      current.name,
                      style: AppTextStyles.headlineSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: _startEditingListName,
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
      centerTitle: true,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      floating: false,
      snap: false,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1.0),
        child: Divider(
          height: 1.0,
          thickness: 1.0,
          color: AppColors.divider,
        ),
      ),
    );
  }
}
