import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../../features/recipes/models/parsed_recipe.dart';
import '../../../../features/recipes/services/local_recipe_parser.dart';
import '../../../../features/recipes/services/recipe_import_service.dart';
import '../../../../models/shopping_list.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../components/chips/app_segmented_control.dart';
import '../../../components/fields/app_text_field.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_scroll_physics.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import 'recipe_import_section.dart';

enum _CreateListMode {
  blank,
  recipe,
}

/// Результат выбора названия, иконки и (опционально) импортированных продуктов.
class CreateListResult {
  const CreateListResult({
    required this.name,
    required this.icon,
    this.initialItems = const [],
  });

  final String name;
  final String icon;
  final List<RecipeIngredient> initialItems;
}

/// Модальный экран редактирования списка покупок в стиле Notion (Modal Page Sheet).
/// Выезжает снизу с карточкой свойств и фиксированной нижней кнопкой сохранения,
/// полностью повторяя паттерн экранов редактирования товара, магазина и тега.
class NotionEditListDialog extends StatefulWidget {
  const NotionEditListDialog({
    super.key,
    required this.initialName,
    required this.initialIcon,
    this.isCreate = false,
    this.onDuplicate,
    this.onArchive,
    this.onDelete,
    this.recipeImportService,
  });

  final String initialName;
  final String initialIcon;
  final bool isCreate;
  final VoidCallback? onDuplicate;
  final VoidCallback? onArchive;
  final VoidCallback? onDelete;
  final RecipeImportService? recipeImportService;

  static Future<CreateListResult?> show(
    BuildContext context, {
    required String initialName,
    required String initialIcon,
    bool isCreate = false,
    VoidCallback? onDuplicate,
    VoidCallback? onArchive,
    VoidCallback? onDelete,
    RecipeImportService? recipeImportService,
  }) {
    return Navigator.of(context).push<CreateListResult>(
      MaterialPageRoute<CreateListResult>(
        fullscreenDialog: true,
        builder: (_) => NotionEditListDialog(
          initialName: initialName,
          initialIcon: initialIcon,
          isCreate: isCreate,
          onDuplicate: onDuplicate,
          onArchive: onArchive,
          onDelete: onDelete,
          recipeImportService: recipeImportService,
        ),
      ),
    );
  }

  @override
  State<NotionEditListDialog> createState() => _NotionEditListDialogState();
}

class _NotionEditListDialogState extends State<NotionEditListDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _recipeInputController;
  late final TextEditingController _customIngredientController;
  late final FocusNode _nameFocusNode;
  late String _selectedIcon;
  String? _errorMessage;

  _CreateListMode _mode = _CreateListMode.blank;
  final GlobalKey _recipeIconAnchorKey = GlobalKey();
  ParsedRecipe? _parsedRecipe;
  List<RecipeIngredient> _recipeIngredients = <RecipeIngredient>[];
  bool _isParsingRecipe = false;
  String? _recipeError;
  bool _hasRecipeInput = false;
  String? _lastAutoRecipeTitle;
  int _customSeq = 0;

  RecipeImportService? _fallbackRecipeService;
  RecipeImportService get _recipeService =>
      widget.recipeImportService ??
      (_fallbackRecipeService ??= RecipeImportService());

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _recipeInputController = TextEditingController();
    _customIngredientController = TextEditingController();
    _nameFocusNode = FocusNode();
    _selectedIcon = ListIconResolver.resolveItem(widget.initialIcon).id;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _mode == _CreateListMode.blank) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _recipeInputController.dispose();
    _customIngredientController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  void _onModeChanged(_CreateListMode nextMode) {
    if (_mode == nextMode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mode = nextMode;
      _errorMessage = null;
      _recipeError = null;
    });
  }

  Future<void> _pasteRecipeFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final clipText = data?.text ?? '';
    if (!mounted || clipText.trim().isEmpty) return;

    setState(() {
      _recipeInputController.text = clipText.trim();
      _hasRecipeInput = true;
      _recipeError = null;
    });
    unawaited(HapticFeedback.selectionClick());
  }

  void _clearRecipeInput() {
    setState(() {
      _recipeInputController.clear();
      _hasRecipeInput = false;
      _recipeError = null;
      _parsedRecipe = null;
      _recipeIngredients = <RecipeIngredient>[];
    });
  }

  Future<void> _extractRecipe() async {
    if (_isParsingRecipe) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final rawInput = _recipeInputController.text.trim();
    if (rawInput.isEmpty) {
      setState(() {
        _recipeError = context.l10n.recipeInputEmptyError;
      });
      return;
    }

    final l10n = context.l10n;
    final langCode = Localizations.localeOf(context).languageCode;

    setState(() {
      _isParsingRecipe = true;
      _recipeError = null;
      _errorMessage = null;
    });

    try {
      final parsed = await _recipeService.parse(
        input: rawInput,
        languageCode: langCode,
        fallbackTitle: l10n.recipeDefaultListTitle,
      );
      if (!mounted) return;

      final currentTitle = _nameController.text.trim();
      if (currentTitle.isEmpty || currentTitle == _lastAutoRecipeTitle) {
        _nameController.text = parsed.title;
        _lastAutoRecipeTitle = parsed.title;
      }

      setState(() {
        _isParsingRecipe = false;
        _parsedRecipe = parsed;
        _recipeIngredients = List<RecipeIngredient>.from(parsed.ingredients);
        _selectedIcon = parsed.suggestedIcon;
        _recipeError = null;
      });
      unawaited(HapticFeedback.selectionClick());
    } on RecipeImportException catch (e) {
      if (!mounted) return;
      final message = switch (e.kind) {
        RecipeImportErrorKind.emptyInput => context.l10n.recipeInputEmptyError,
        RecipeImportErrorKind.siteBlocked =>
          context.l10n.recipeSiteBlockedError,
        RecipeImportErrorKind.invalidUrl ||
        RecipeImportErrorKind.networkError =>
          context.l10n.recipeNetworkError,
        RecipeImportErrorKind.noIngredientsFound =>
          context.l10n.recipeNoIngredientsError,
      };
      setState(() {
        _isParsingRecipe = false;
        _recipeError = message;
      });
    } catch (_) {
      if (!mounted) return;
      final isUrl = LocalRecipeParser().isLikelyUrl(rawInput);
      setState(() {
        _isParsingRecipe = false;
        _recipeError = isUrl
            ? context.l10n.recipeNetworkError
            : context.l10n.recipeNoIngredientsError;
      });
    }
  }

  Future<void> _pickRecipeIcon() async {
    final picked = await NotionIconPickerDialog.show(
      context,
      initialIcon: _selectedIcon,
      anchorKey: _recipeIconAnchorKey,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedIcon = picked;
      });
    }
  }

  void _toggleSelectAll() {
    if (_recipeIngredients.isEmpty) return;
    final allSelected = _recipeIngredients.every((i) => i.selected);
    setState(() {
      _recipeIngredients = _recipeIngredients
          .map((item) => item.copyWith(selected: !allSelected))
          .toList();
      _recipeError = null;
    });
    unawaited(HapticFeedback.selectionClick());
  }

  void _toggleIngredient(int index) {
    if (index < 0 || index >= _recipeIngredients.length) return;
    final target = _recipeIngredients[index];
    setState(() {
      _recipeIngredients[index] = target.copyWith(selected: !target.selected);
      _recipeError = null;
    });
    unawaited(HapticFeedback.selectionClick());
  }

  void _stepIngredientQuantity(int index, int delta) {
    if (index < 0 || index >= _recipeIngredients.length) return;
    final target = _recipeIngredients[index];
    final nextQty = (target.quantity + delta).clamp(1, 999);
    if (nextQty == target.quantity) return;
    setState(() {
      _recipeIngredients[index] = target.copyWith(quantity: nextQty);
    });
    unawaited(HapticFeedback.selectionClick());
  }

  void _removeIngredient(int index) {
    if (index < 0 || index >= _recipeIngredients.length) return;
    setState(() {
      _recipeIngredients.removeAt(index);
    });
    unawaited(HapticFeedback.selectionClick());
  }

  void _addCustomIngredient() {
    final raw = _customIngredientController.text.trim();
    if (raw.isEmpty) return;

    final parsed = LocalRecipeParser().parseIngredientLine(raw);
    final newItem = (parsed ?? RecipeIngredient(id: '', name: raw)).copyWith(
      id: 'custom_${_customSeq++}',
      selected: true,
    );
    setState(() {
      _recipeIngredients.add(newItem);
      _customIngredientController.clear();
      _recipeError = null;
    });
    unawaited(HapticFeedback.selectionClick());
  }

  void _submitRecipe() {
    final selectedItems =
        _recipeIngredients.where((item) => item.selected).toList();
    if (selectedItems.isEmpty) {
      setState(() {
        _recipeError = context.l10n.recipeSelectAtLeastOneError;
      });
      return;
    }

    final text = _nameController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = context.l10n.listNameEmptyError;
      });
      return;
    }

    unawaited(HapticFeedback.selectionClick());
    Navigator.of(context).pop(
      CreateListResult(
        name: text,
        icon: _selectedIcon,
        initialItems: selectedItems,
      ),
    );
  }

  void _submit() {
    if (widget.isCreate && _mode == _CreateListMode.recipe) {
      if (_parsedRecipe == null || _recipeIngredients.isEmpty) {
        unawaited(_extractRecipe());
      } else {
        _submitRecipe();
      }
      return;
    }

    final text = _nameController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = context.l10n.listNameEmptyError;
      });
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    Navigator.of(context).pop(
      CreateListResult(name: text, icon: _selectedIcon),
    );
  }

  Widget _buildTitleSection() {
    final colors = AppThemeColors.of(context);
    final bgColor = ListIconResolver.resolveBackgroundColor(_selectedIcon);
    final iconColor = ListIconResolver.resolveColor(_selectedIcon);
    final effectiveBg = colors.adaptIconBackground(bgColor, iconColor);
    final effectiveFg = colors.adaptIconColor(iconColor);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: effectiveBg,
            borderRadius: AppRadius.buttonBorder,
            border: Border.all(
              color: effectiveFg.withValues(alpha: 0.25),
              width: 1.0,
            ),
          ),
          child: Center(
            child: Icon(
              ListIconResolver.resolve(_selectedIcon),
              size: 26,
              color: effectiveFg,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppTextField(
            variant: AppTextFieldVariant.title,
            controller: _nameController,
            focusNode: _nameFocusNode,
            textCapitalization: TextCapitalization.sentences,
            maxLength: ShoppingList.maxNameLength,
            inputFormatters: [
              LengthLimitingTextInputFormatter(ShoppingList.maxNameLength),
            ],
            hintText: widget.isCreate
                ? context.l10n.newListPlaceholder
                : context.l10n.listNameLabel,
            errorText: _errorMessage,
            onChanged: (_) {
              setState(() {
                if (_errorMessage != null) {
                  _errorMessage = null;
                }
              });
            },
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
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
        titleSpacing: 0,
        title: Text(
          widget.isCreate
              ? context.l10n.createListTitle
              : context.l10n.editListTitle,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const SnappyBouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.isCreate) ...[
                        AppSegmentedControl<_CreateListMode>(
                          selectedValue: _mode,
                          items: [
                            AppSegmentItem(
                              value: _CreateListMode.blank,
                              label: context.l10n.createListTabEmpty,
                              icon: Icons.edit_note_rounded,
                            ),
                            AppSegmentItem(
                              value: _CreateListMode.recipe,
                              label: context.l10n.createListTabRecipe,
                              icon: Icons.restaurant_menu_rounded,
                            ),
                          ],
                          onChanged: _onModeChanged,
                        ),
                        const SizedBox(height: 16),
                      ],

                      if (widget.isCreate && _mode == _CreateListMode.recipe)
                        RecipeImportSection(
                          inputController: _recipeInputController,
                          titleController: _nameController,
                          customIngredientController:
                              _customIngredientController,
                          selectedIcon: _selectedIcon,
                          iconAnchorKey: _recipeIconAnchorKey,
                          parsedRecipe: _parsedRecipe,
                          ingredients: _recipeIngredients,
                          isParsing: _isParsingRecipe,
                          errorMessage: _recipeError,
                          titleError: _errorMessage,
                          hasInputText: _hasRecipeInput,
                          onInputChanged: (value) {
                            final hasText = value.trim().isNotEmpty;
                            if (hasText != _hasRecipeInput ||
                                _recipeError != null) {
                              setState(() {
                                _hasRecipeInput = hasText;
                                _recipeError = null;
                              });
                            }
                          },
                          onTitleChanged: (_) {
                            if (_errorMessage != null) {
                              setState(() => _errorMessage = null);
                            }
                          },
                          onPaste: _pasteRecipeFromClipboard,
                          onClear: _clearRecipeInput,
                          onExtract: _extractRecipe,
                          onPickIcon: _pickRecipeIcon,
                          onToggleSelectAll: _toggleSelectAll,
                          onToggleIngredient: _toggleIngredient,
                          onStepQuantity: _stepIngredientQuantity,
                          onRemoveIngredient: _removeIngredient,
                          onAddCustomIngredient: _addCustomIngredient,
                        )
                      else ...[
                        // Чистый заголовок Notion: Иконка списка + Название
                        _buildTitleSection(),
                        const SizedBox(height: 16),

                        // Заголовок секции выбора иконки
                        Text(
                          context.l10n.listIconTitle.toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: colors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Карточка сетки иконок Notion
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: AppRadius.mediumBorder,
                            border: Border.all(
                              color: colors.outlineVariant,
                              width: 1.0,
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.center,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 364),
                              child: GridView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount:
                                    ListIconResolver.availableIcons.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount:
                                      MediaQuery.sizeOf(context).width <= 360
                                          ? 5
                                          : 7,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                  childAspectRatio: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final item =
                                      ListIconResolver.availableIcons[index];
                                  final isSelected = _selectedIcon == item.id;
                                  final itemBg = colors.adaptIconBackground(
                                    item.backgroundColor,
                                    item.color,
                                  );
                                  final itemFg =
                                      colors.adaptIconColor(item.color);
                                  final itemLabel = item.localizedLabel(
                                    Localizations.localeOf(context)
                                        .languageCode,
                                  );
                                  return Semantics(
                                    button: true,
                                    selected: isSelected,
                                    label: itemLabel,
                                    excludeSemantics: true,
                                    child: InkWell(
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      borderRadius: AppRadius.smallBorder,
                                      onTap: () {
                                        setState(() => _selectedIcon = item.id);
                                        unawaited(
                                          HapticFeedback.selectionClick(),
                                        );
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: itemBg,
                                          borderRadius: AppRadius.smallBorder,
                                          border: Border.all(
                                            color: isSelected
                                                ? itemFg
                                                : itemFg.withValues(alpha: 0.18),
                                            width: isSelected ? 1.6 : 0.8,
                                          ),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            item.icon,
                                            size: 20,
                                            color: itemFg,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        if (widget.onDuplicate != null ||
                            widget.onArchive != null ||
                            widget.onDelete != null) ...[
                          const SizedBox(height: 20),
                          Container(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: AppRadius.mediumBorder,
                              border: Border.all(
                                color: colors.outlineVariant,
                                width: 1.0,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                if (widget.onDuplicate != null) ...[
                                  InkWell(
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      widget.onDuplicate?.call();
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.copy_rounded,
                                              size: 18,
                                              color: colors.textSecondary,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                context.l10n.duplicateListAction,
                                                style: AppTextStyles.bodyPrimary
                                                    .copyWith(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color: colors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (widget.onArchive != null ||
                                      widget.onDelete != null)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: colors.outlineVariant,
                                    ),
                                ],
                                if (widget.onArchive != null)
                                  InkWell(
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      widget.onArchive?.call();
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.archive_outlined,
                                              size: 18,
                                              color: colors.textSecondary,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                context.l10n.archiveListAction,
                                                style: AppTextStyles.bodyPrimary
                                                    .copyWith(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color: colors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                if (widget.onArchive != null &&
                                    widget.onDelete != null)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: colors.outlineVariant,
                                  ),
                                if (widget.onDelete != null)
                                  InkWell(
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      widget.onDelete?.call();
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline_rounded,
                                              size: 18,
                                              color: colors.error,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                context.l10n.deleteListAction,
                                                style: AppTextStyles.bodyPrimary
                                                    .copyWith(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color: colors.error,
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
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Фиксированная нижняя контрастная кнопка сохранения
            _buildBottomActionBar(context),
          ],
        ),
      ),
    ),
  ),
);
  }

  Widget _buildBottomActionBar(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final isRecipeMode = widget.isCreate && _mode == _CreateListMode.recipe;
    final hasRecipePreview =
        _parsedRecipe != null && _recipeIngredients.isNotEmpty;
    final selectedCount =
        _recipeIngredients.where((item) => item.selected).length;

    final String label;
    final IconData icon;
    if (isRecipeMode) {
      if (_isParsingRecipe) {
        label = context.l10n.recipeParsingStatus;
        icon = Icons.auto_awesome_rounded;
      } else if (!hasRecipePreview) {
        label = context.l10n.recipeExtractButton;
        icon = Icons.auto_awesome_rounded;
      } else {
        label = context.l10n.recipeCreateWithCountButton(selectedCount);
        icon = Icons.add_rounded;
      }
    } else {
      label = widget.isCreate
          ? context.l10n.createListButton
          : context.l10n.saveAction;
      icon = widget.isCreate ? Icons.add_rounded : Icons.check_rounded;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SpringyButton(
        scaleDown: 0.98,
        onTap: _isParsingRecipe ? null : _submit,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: colors.textPrimary,
            borderRadius: AppRadius.mediumBorder,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isRecipeMode && _isParsingRecipe)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.surface),
                  ),
                )
              else
                Icon(icon, color: colors.surface, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: colors.surface,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Лёгкий поповер быстрого выбора иконки списка (Notion style).
/// Использует единую микроанимацию фильтра (Fade + Scale 0.95 -> 1.0, 140ms)
/// и может привязываться к кнопке через [anchorKey].
class NotionIconPickerDialog extends StatelessWidget {
  const NotionIconPickerDialog({
    super.key,
    required this.selectedIcon,
    required this.onSelected,
  });

  final String selectedIcon;
  final ValueChanged<String> onSelected;

  static Future<String?> show(
    BuildContext context, {
    required String initialIcon,
    GlobalKey? anchorKey,
  }) {
    final renderBox =
        anchorKey?.currentContext?.findRenderObject() as RenderBox?;
    final buttonOffset = renderBox?.localToGlobal(Offset.zero);
    final buttonSize = renderBox?.size ?? const Size(36, 36);

    return showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: buttonOffset != null
          ? Colors.transparent
          : Colors.black.withValues(alpha: 0.18),
      transitionDuration: const Duration(milliseconds: 140),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final isBottomAnchor = buttonOffset != null &&
            buttonOffset.dy > MediaQuery.of(ctx).size.height * 0.55;
        final scaleAlignment = buttonOffset == null
            ? Alignment.center
            : (isBottomAnchor ? Alignment.bottomLeft : Alignment.topCenter);

        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            alignment: scaleAlignment,
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, anim1, anim2) {
        final popover = NotionIconPickerDialog(
          selectedIcon: initialIcon,
          onSelected: (icon) {
            unawaited(HapticFeedback.selectionClick());
            Navigator.of(ctx).pop(icon);
          },
        );

        if (buttonOffset == null) {
          return Center(child: popover);
        }

        final screenSize = MediaQuery.of(ctx).size;
        const popoverWidth = 284.0;
        final isBottomAnchor = buttonOffset.dy > screenSize.height * 0.55;
        final left = math.max(
          12.0,
          math.min(
            buttonOffset.dx - (isBottomAnchor ? 0 : popoverWidth / 3),
            screenSize.width - popoverWidth - 12.0,
          ),
        );

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ),
            Positioned(
              left: left,
              top: isBottomAnchor
                  ? null
                  : buttonOffset.dy + buttonSize.height + 6,
              bottom: isBottomAnchor
                  ? (screenSize.height - buttonOffset.dy) + 8
                  : null,
              width: popoverWidth,
              child: popover,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final resolvedSelectedId = ListIconResolver.resolveItem(selectedIcon).id;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 284,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.buttonBorder,
          border: Border.all(
            color: colors.outlineVariant,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 8),
              child: Text(
                context.l10n.listIconTitle,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.textTertiary,
                ),
              ),
            ),
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ListIconResolver.availableIcons.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final item = ListIconResolver.availableIcons[index];
                final isSelected = resolvedSelectedId == item.id;
                final itemBg = colors.adaptIconBackground(
                  item.backgroundColor,
                  item.color,
                );
                final itemFg = colors.adaptIconColor(item.color);
                final itemLabel = item.localizedLabel(
                  Localizations.localeOf(context).languageCode,
                );
                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: itemLabel,
                  excludeSemantics: true,
                  child: InkWell(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    borderRadius: AppRadius.smallBorder,
                    onTap: () => onSelected(item.id),
                    child: Container(
                      decoration: BoxDecoration(
                        color: itemBg,
                        borderRadius: AppRadius.smallBorder,
                        border: Border.all(
                          color: isSelected
                              ? itemFg
                              : itemFg.withValues(alpha: 0.18),
                          width: isSelected ? 1.5 : 0.8,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          item.icon,
                          size: 18,
                          color: itemFg,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
