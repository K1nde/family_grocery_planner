import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../../features/recipes/models/parsed_recipe.dart';
import '../../../../models/shopping_list.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

/// Вкладка «Из рецепта» на экране создания нового списка покупок (Notion style).
class RecipeImportSection extends StatelessWidget {
  const RecipeImportSection({
    super.key,
    required this.inputController,
    required this.titleController,
    required this.customIngredientController,
    required this.selectedIcon,
    required this.iconAnchorKey,
    required this.parsedRecipe,
    required this.ingredients,
    required this.isParsing,
    required this.errorMessage,
    required this.titleError,
    required this.hasInputText,
    required this.onInputChanged,
    required this.onTitleChanged,
    required this.onPaste,
    required this.onClear,
    required this.onExtract,
    required this.onPickIcon,
    required this.onToggleSelectAll,
    required this.onToggleIngredient,
    required this.onStepQuantity,
    required this.onRemoveIngredient,
    required this.onAddCustomIngredient,
  });

  final TextEditingController inputController;
  final TextEditingController titleController;
  final TextEditingController customIngredientController;
  final String selectedIcon;
  final GlobalKey iconAnchorKey;
  final ParsedRecipe? parsedRecipe;
  final List<RecipeIngredient> ingredients;
  final bool isParsing;
  final String? errorMessage;
  final String? titleError;
  final bool hasInputText;
  final ValueChanged<String> onInputChanged;
  final ValueChanged<String> onTitleChanged;
  final VoidCallback onPaste;
  final VoidCallback onClear;
  final VoidCallback onExtract;
  final VoidCallback onPickIcon;
  final VoidCallback onToggleSelectAll;
  final ValueChanged<int> onToggleIngredient;
  final void Function(int index, int delta) onStepQuantity;
  final ValueChanged<int> onRemoveIngredient;
  final VoidCallback onAddCustomIngredient;

  @override
  Widget build(BuildContext context) {
    final hasPreview = parsedRecipe != null && ingredients.isNotEmpty;
    final selectedCount = ingredients.where((i) => i.selected).length;
    final allSelected =
        ingredients.isNotEmpty && selectedCount == ingredients.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.recipeInputSectionLabel,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),

        // Карточка ввода ссылки или текста рецепта
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: TextField(
                  controller: inputController,
                  minLines: 4,
                  maxLines: 7,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  onChanged: onInputChanged,
                  style: AppTextStyles.bodyPrimary.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: context.l10n.recipeInputHint,
                    hintStyle: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textTertiary,
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.outlineVariant,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    _NotionMiniAction(
                      icon: Icons.content_paste_rounded,
                      label: context.l10n.recipePasteAction,
                      onTap: isParsing ? null : onPaste,
                    ),
                    if (hasInputText) ...[
                      const SizedBox(width: 4),
                      Semantics(
                        button: true,
                        label: context.l10n.recipeClearAction,
                        child: Tooltip(
                          message: context.l10n.recipeClearAction,
                          child: InkResponse(
                            splashColor: Colors.transparent,
                            highlightColor: Colors.transparent,
                            radius: 22,
                            onTap: isParsing ? null : onClear,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              child: Center(
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.outlineVariant,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          onTap: isParsing ? null : onExtract,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.textPrimary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isParsing) ...[
                                    const SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      context.l10n.recipeParsingStatus,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ] else ...[
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      hasPreview
                                          ? context.l10n.recipeReextractButton
                                          : context.l10n.recipeExtractButton,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.35),
                width: 1.0,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.onErrorContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.5,
                      color: AppColors.onErrorContainer,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (hasPreview) ...[
          const SizedBox(height: 18),
          _buildPreviewHeader(context),
          const SizedBox(height: 16),

          // Заголовок секции ингредиентов + Выбрать все / Снять все
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.recipeIngredientsHeader(
                    selectedCount,
                    ingredients.length,
                  ),
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: allSelected
                    ? context.l10n.recipeDeselectAllAction
                    : context.l10n.recipeSelectAllAction,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 36,
                  ),
                  child: Center(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      onTap: onToggleSelectAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Text(
                          allSelected
                              ? context.l10n.recipeDeselectAllAction
                              : context.l10n.recipeSelectAllAction,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Карточка предпросмотра ингредиентов в стиле чеклиста Notion
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < ingredients.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.outlineVariant,
                    ),
                  _IngredientChecklistRow(
                    ingredient: ingredients[i],
                    onToggle: () => onToggleIngredient(i),
                    onDecrement: () => onStepQuantity(i, -1),
                    onIncrement: () => onStepQuantity(i, 1),
                    onRemove: () => onRemoveIngredient(i),
                  ),
                ],
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.outlineVariant,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customIngredientController,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => onAddCustomIngredient(),
                          style: AppTextStyles.bodyPrimary.copyWith(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: context.l10n.recipeAddCustomIngredientHint,
                            hintStyle: AppTextStyles.bodySecondary.copyWith(
                              fontSize: 13,
                              color: AppColors.textTertiary,
                            ),
                            filled: false,
                            fillColor: Colors.transparent,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Semantics(
                        button: true,
                        label: context.l10n.addItemTitle,
                        child: Tooltip(
                          message: context.l10n.addItemTitle,
                          child: InkResponse(
                            splashColor: Colors.transparent,
                            highlightColor: Colors.transparent,
                            radius: 22,
                            onTap: onAddCustomIngredient,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              child: Center(
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.outlineVariant,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 17,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPreviewHeader(BuildContext context) {
    final bgColor = ListIconResolver.resolveBackgroundColor(selectedIcon);
    final iconColor = ListIconResolver.resolveColor(selectedIcon);
    final isAi = parsedRecipe?.source == RecipeParseSource.ai;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              key: iconAnchorKey,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              onTap: onPickIcon,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: iconColor.withValues(alpha: 0.28),
                    width: 1.0,
                  ),
                ),
                child: Center(
                  child: Icon(
                    ListIconResolver.resolve(selectedIcon),
                    size: 23,
                    color: iconColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: titleController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: ShoppingList.maxNameLength,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(ShoppingList.maxNameLength),
                ],
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  height: 1.25,
                ),
                decoration: InputDecoration(
                  hintText: context.l10n.newListPlaceholder,
                  hintStyle: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.textTertiary,
                  ),
                  errorText: titleError,
                  errorStyle: AppTextStyles.bodySecondary.copyWith(
                    color: AppColors.error,
                    fontSize: 11,
                  ),
                  filled: false,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  isDense: true,
                  counterText: '',
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
                ),
                onChanged: onTitleChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isAi
                ? AppColors.notionGreenBg
                : AppColors.notionWarmGreyBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isAi
                  ? AppColors.notionGreen.withValues(alpha: 0.25)
                  : AppColors.outlineVariant,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isAi ? Icons.auto_awesome_rounded : Icons.bolt_rounded,
                size: 12,
                color: isAi
                    ? AppColors.notionGreen
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                isAi
                    ? context.l10n.recipeParsedBadgeAi
                    : context.l10n.recipeParsedBadgeLocal,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isAi
                      ? AppColors.notionGreen
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NotionMiniAction extends StatelessWidget {
  const _NotionMiniAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 30),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.outlineVariant,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IngredientChecklistRow extends StatelessWidget {
  const _IngredientChecklistRow({
    required this.ingredient,
    required this.onToggle,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final RecipeIngredient ingredient;
  final VoidCallback onToggle;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isSelected = ingredient.selected;
    final semanticsLabel = ingredient.note != null &&
            ingredient.note!.isNotEmpty
        ? '${ingredient.name}, ${ingredient.note}, ${ingredient.quantity} ${context.l10n.qtySuffix}'
        : '${ingredient.name}, ${ingredient.quantity} ${context.l10n.qtySuffix}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              container: true,
              excludeSemantics: true,
              button: true,
              checked: isSelected,
              label: semanticsLabel,
              child: InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                onTap: onToggle,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.outline,
                              width: 1.3,
                            ),
                          ),
                          child: isSelected
                              ? const Center(
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                ingredient.name,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                  decoration: isSelected
                                      ? null
                                      : TextDecoration.lineThrough,
                                  decorationColor: AppColors.textTertiary,
                                ),
                              ),
                              if (ingredient.note != null &&
                                  ingredient.note!.isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  ingredient.note!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySecondary.copyWith(
                                    fontSize: 11.5,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  top: 8,
                  bottom: 8,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      button: true,
                      enabled: ingredient.quantity > 1,
                      label: '${context.l10n.quantityLabel}: -1',
                      child: InkResponse(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        radius: 18,
                        onTap: ingredient.quantity > 1 ? onDecrement : null,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.remove_rounded,
                              size: 14,
                              color: ingredient.quantity > 1
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        '${ingredient.quantity}',
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      enabled: ingredient.quantity < 999,
                      label: '${context.l10n.quantityLabel}: +1',
                      child: InkResponse(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        radius: 18,
                        onTap: ingredient.quantity < 999 ? onIncrement : null,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: ingredient.quantity < 999
                                  ? AppColors.textPrimary
                                  : AppColors.textTertiary.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            excludeSemantics: true,
            label: context.l10n.delete,
            child: Tooltip(
              message: context.l10n.delete,
              child: InkResponse(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                radius: 18,
                onTap: onRemove,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppColors.textTertiary,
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
