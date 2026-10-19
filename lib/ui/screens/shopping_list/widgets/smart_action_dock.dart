import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/stores/providers/stores_provider.dart';
import '../../../../features/tags/models/item_tag.dart';
import '../../../../features/tags/providers/tags_provider.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../components/fields/store_selector.dart';
import '../../../components/fields/tag_selector.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../item_form/controllers/item_form_controller.dart';

/// Нижний плавающий умный док быстрого добавления товаров в стиле Notion.
class SmartActionDock extends ConsumerStatefulWidget {
  const SmartActionDock({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasInlineText,
    required this.isInlineAddFocused,
    required this.quickQuantity,
    required this.quickStoreName,
    required this.quickTag,
    required this.onQuantityChanged,
    required this.onStoreChanged,
    required this.onTagChanged,
    this.onResetAll,
    required this.onQuickAdd,
    required this.onOpenFullForm,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasInlineText;
  final bool isInlineAddFocused;
  final int quickQuantity;
  final String? quickStoreName;
  final ItemTag? quickTag;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<String?> onStoreChanged;
  final ValueChanged<ItemTag?> onTagChanged;
  final VoidCallback? onResetAll;
  final ValueChanged<String> onQuickAdd;
  final VoidCallback onOpenFullForm;

  @override
  ConsumerState<SmartActionDock> createState() => _SmartActionDockState();
}

class _SmartActionDockState extends ConsumerState<SmartActionDock> {
  final GlobalKey _storeChipKey = GlobalKey();
  final GlobalKey _tagChipKey = GlobalKey();
  bool _isPickerOpen = false;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final showQuickChips = widget.isInlineAddFocused ||
        _isPickerOpen ||
        widget.hasInlineText ||
        widget.quickQuantity > 1 ||
        widget.quickTag != null ||
        widget.quickStoreName != null;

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
          8,
          16,
          bottomInset > 0
              ? bottomInset + 8
              : math.max(12.0, bottomPadding + 6),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Панель быстрых атрибутов (чипы) над строкой ввода
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: showQuickChips
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildQuickAttributeChips(context),
                    )
                  : const SizedBox.shrink(),
            ),

            // Основная строка ввода: масштабируется от 1 до 4 строк (minHeight: 48, maxHeight: 120)
            Container(
              constraints: const BoxConstraints(
                minHeight: 48,
                maxHeight: 120,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.outlineVariant,
                  width: 1.0,
                ),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Левая функциональная кнопка добавления / активации ввода
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SpringyButton(
                      scaleDown: 0.88,
                      onTap: () {
                        final text = widget.controller.text.trim();
                        if (text.isNotEmpty) {
                          unawaited(HapticFeedback.mediumImpact());
                          widget.onQuickAdd(text);
                          widget.controller.clear();
                          widget.focusNode.requestFocus();
                        } else {
                          unawaited(HapticFeedback.selectionClick());
                          widget.focusNode.requestFocus();
                        }
                      },
                      child: Tooltip(
                        message: context.l10n.addItemButton,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.add_rounded,
                              size: 17,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Поле ввода: динамически масштабируется при наборе большого текста
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: TextField(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        textInputAction: TextInputAction.done,
                        keyboardType: TextInputType.text,
                        minLines: 1,
                        maxLines: 4,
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
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 2),
                          hintText: context.l10n.addItemButton,
                          hintStyle: AppTextStyles.bodySecondary.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 15.0,
                            height: 1.3,
                          ),
                          border: InputBorder.none,
                          suffixIcon: widget.hasInlineText
                              ? SpringyButton(
                                  scaleDown: 0.85,
                                  onTap: () {
                                    unawaited(HapticFeedback.selectionClick());
                                    widget.controller.clear();
                                    widget.focusNode.requestFocus();
                                  },
                                  child: const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 4),
                                    child: Icon(
                                      Icons.cancel_rounded,
                                      size: 16,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                )
                              : null,
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 24,
                            minHeight: 24,
                          ),
                        ),
                        onSubmitted: (val) {
                          if (val.trim().isNotEmpty) {
                            widget.onQuickAdd(val);
                            widget.controller.clear();
                            widget.focusNode.requestFocus();
                          }
                        },
                      ),
                    ),
                  ),

                  // Правый блок действий: единая иконка разворота (Icons.open_in_full_rounded)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.hasInlineText) ...[
                          // Кнопка разворота в полную форму
                          _buildActionIconButton(
                            icon: Icons.open_in_full_rounded,
                            tooltip: context.l10n.detailsTooltip,
                            onTap: widget.onOpenFullForm,
                          ),
                          const SizedBox(width: 4),

                          // Кнопка быстрого добавления в спокойном Notion-стиле (темный круг)
                          SpringyButton(
                            scaleDown: 0.90,
                            onTap: () {
                              final text = widget.controller.text.trim();
                              if (text.isNotEmpty) {
                                widget.onQuickAdd(text);
                                widget.controller.clear();
                                widget.focusNode.requestFocus();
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
                        ] else ...[
                          // Полная форма добавления товара в стиле Notion
                          _buildActionIconButton(
                            icon: Icons.open_in_full_rounded,
                            tooltip: context.l10n.addItemTitle,
                            onTap: widget.onOpenFullForm,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAttributeChips(BuildContext context) {
    final quickQuantity = widget.quickQuantity;
    final quickStoreName = widget.quickStoreName;
    final quickTag = widget.quickTag;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          // 1. Чип количества [ -  N шт  + ]
          Container(
            height: 28,
            decoration: BoxDecoration(
              color: quickQuantity > 1
                  ? Color.alphaBlend(
                      AppColors.primary.withValues(alpha: 0.12),
                      AppColors.surface,
                    )
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: quickQuantity > 1
                    ? AppColors.primary
                    : AppColors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SpringyButton(
                  scaleDown: 0.85,
                  onTap: quickQuantity > 1
                      ? () {
                          HapticFeedback.selectionClick();
                          widget.onQuantityChanged(quickQuantity - 1);
                        }
                      : null,
                  child: Container(
                    width: 26,
                    height: 28,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.remove_rounded,
                      size: 14,
                      color: quickQuantity > 1
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    '$quickQuantity ${context.l10n.qtySuffix}',
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight:
                          quickQuantity > 1 ? FontWeight.w700 : FontWeight.w500,
                      color: quickQuantity > 1
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                SpringyButton(
                  scaleDown: 0.85,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onQuantityChanged(quickQuantity + 1);
                  },
                  child: Container(
                    width: 26,
                    height: 28,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_rounded,
                      size: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // 2. Чип выбора магазина
          SpringyButton(
            scaleDown: 0.92,
            onTap: () async {
              unawaited(HapticFeedback.selectionClick());
              final wasFocused = widget.focusNode.hasFocus;
              setState(() => _isPickerOpen = true);
              final customStores = ref.read(customStoresProvider);
              await StoreSelector.showStorePicker(
                context,
                anchorKey: _storeChipKey,
                hasSelection: quickStoreName != null,
                currentStore: quickStoreName != null
                    ? ItemFormController.storeKeyToType(quickStoreName)
                    : null,
                currentStoreName: quickStoreName,
                customStores: customStores,
                onSelect: (type) => widget.onStoreChanged(type?.name),
                onSelectName: widget.onStoreChanged,
                onClear: () => widget.onStoreChanged(null),
              );
              if (!mounted) return;
              setState(() => _isPickerOpen = false);
              if (wasFocused && !widget.focusNode.hasFocus) {
                widget.focusNode.requestFocus();
              }
            },
            child: Container(
              key: _storeChipKey,
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: quickStoreName != null
                    ? Color.alphaBlend(
                        AppColors.primary.withValues(alpha: 0.12),
                        AppColors.surface,
                      )
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: quickStoreName != null
                      ? AppColors.primary
                      : AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 14,
                    color: quickStoreName != null
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    quickStoreName ?? context.l10n.storeLabel,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight: quickStoreName != null
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: quickStoreName != null
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (quickStoreName != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onStoreChanged(null);
                      },
                      child: const Padding(
                        padding: EdgeInsets.only(left: 2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 3. Чип выбора тега / категории
          SpringyButton(
            scaleDown: 0.92,
            onTap: () async {
              unawaited(HapticFeedback.selectionClick());
              final wasFocused = widget.focusNode.hasFocus;
              setState(() => _isPickerOpen = true);
              final tags = ref.read(customTagsProvider);
              await TagSelector.showTagPicker(
                context,
                anchorKey: _tagChipKey,
                currentTag: quickTag,
                availableTags: tags,
                onSelect: widget.onTagChanged,
              );
              if (!mounted) return;
              setState(() => _isPickerOpen = false);
              if (wasFocused && !widget.focusNode.hasFocus) {
                widget.focusNode.requestFocus();
              }
            },
            child: Container(
              key: _tagChipKey,
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: quickTag != null
                    ? Color.alphaBlend(
                        quickTag.color.withValues(alpha: 0.14),
                        AppColors.surface,
                      )
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: quickTag != null
                      ? quickTag.color
                      : AppColors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    size: 13,
                    color: quickTag != null
                        ? quickTag.color
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    quickTag?.name ?? context.l10n.tagLabel,
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight:
                          quickTag != null ? FontWeight.w600 : FontWeight.w500,
                      color: quickTag != null
                          ? quickTag.color
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (quickTag != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onTagChanged(null);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: quickTag.color,
                        ),
                      ),
                    )
                  else
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                ],
              ),
            ),
          ),

          // 4. Кнопка сброса всех параметров (появляется, если что-то выбрано или набран текст)
          if ((quickQuantity > 1 ||
                  quickStoreName != null ||
                  quickTag != null ||
                  widget.hasInlineText) &&
              widget.onResetAll != null) ...[
            const SizedBox(width: 8),
            SpringyButton(
              scaleDown: 0.90,
              onTap: widget.onResetAll,
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.resetAll,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return SpringyButton(
      scaleDown: 0.88,
      onTap: onTap,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Center(
          child: Icon(
            icon,
            size: 19,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
