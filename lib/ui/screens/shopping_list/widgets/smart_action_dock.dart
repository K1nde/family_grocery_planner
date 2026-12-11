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
import '../../../theme/app_radius.dart';
import '../../../theme/app_scroll_physics.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';
import '../../item_form/controllers/item_form_controller.dart';

/// Нижний плавающий умный док быстрого добавления товаров в стиле Notion.
class SmartActionDock extends ConsumerStatefulWidget {
  static const double defaultPillHeight = 48.0;

  const SmartActionDock({
    super.key,
    this.contentKey,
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
    this.onOpenVoice,
    this.onOpenScanner,
  });

  final Key? contentKey;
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
  final VoidCallback? onOpenVoice;
  final VoidCallback? onOpenScanner;

  @override
  ConsumerState<SmartActionDock> createState() => _SmartActionDockState();
}

class _SmartActionDockState extends ConsumerState<SmartActionDock> {
  final GlobalKey _storeChipKey = GlobalKey();
  final GlobalKey _tagChipKey = GlobalKey();
  bool _isPickerOpen = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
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
      child: RepaintBoundary(
        child: TapRegion(
          groupId: 'smart_dock',
          child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.background.withValues(alpha: 0.0),
              colors.background.withValues(alpha: 0.85),
              colors.background,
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
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: Column(
              key: widget.contentKey,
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

            // Основная строка ввода: высота от 48 px (идеально совпадает со списком), масштабируется до 120 px
            Container(
              constraints: const BoxConstraints(
                minHeight: 48,
                maxHeight: 120,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.largeBorder,
                border: Border.all(
                  color: colors.outlineVariant,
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
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Левый индикатор строки (+) - строго отцентрирован по вертикали
                  Tooltip(
                    message: context.l10n.addItemButton,
                    child: Semantics(
                      button: true,
                      label: context.l10n.addItemButton,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => widget.focusNode.requestFocus(),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Icon(
                              Icons.add_rounded,
                              size: 20,
                              color: colors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),

                  // Поле ввода: динамически масштабируется при наборе большого текста
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: TextField(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        groupId: 'smart_dock',
                        onTapOutside: (_) => widget.focusNode.unfocus(),
                        textInputAction: TextInputAction.done,
                        keyboardType: TextInputType.text,
                        maxLength: 200,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(200),
                        ],
                        minLines: 1,
                        maxLines: 4,
                        textAlignVertical: TextAlignVertical.center,
                        cursorHeight: 19,
                        cursorWidth: 1.8,
                        cursorRadius: const Radius.circular(1),
                        cursorColor: colors.textPrimary,
                        style: AppTextStyles.bodyPrimary.copyWith(
                          fontSize: 15.0,
                          color: colors.textPrimary,
                          height: 1.3,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          counterText: '',
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 4),
                          hintText: context.l10n.addItemButton,
                          hintStyle: AppTextStyles.bodySecondary.copyWith(
                            color: colors.textTertiary,
                            fontSize: 15.0,
                            height: 1.3,
                          ),
                          border: InputBorder.none,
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

                  // Правый блок действий: единая иконка разворота или разворот + отправка
                  Row(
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
                        Tooltip(
                          message: context.l10n.addToListButton,
                          child: Semantics(
                            button: true,
                            label: context.l10n.addToListButton,
                            child: SpringyButton(
                              scaleDown: 0.90,
                              onTap: () {
                                final text = widget.controller.text.trim();
                                if (text.isNotEmpty) {
                                  unawaited(HapticFeedback.mediumImpact());
                                  widget.onQuickAdd(text);
                                  widget.controller.clear();
                                  widget.focusNode.requestFocus();
                                }
                              },
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: colors.textPrimary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        Icons.arrow_upward_rounded,
                                        size: 16,
                                        color: colors.surface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        if (widget.onOpenVoice != null)
                          _buildActionIconButton(
                            icon: Icons.mic_none_rounded,
                            tooltip: context.l10n.inputModeVoice,
                            onTap: widget.onOpenVoice!,
                          ),
                        if (widget.onOpenScanner != null)
                          _buildActionIconButton(
                            icon: Icons.qr_code_scanner_rounded,
                            tooltip: context.l10n.inputModeScan,
                            onTap: widget.onOpenScanner!,
                          ),
                        // Полная форма добавления товара в стиле Notion
                        _buildActionIconButton(
                          icon: Icons.open_in_full_rounded,
                          tooltip: context.l10n.addItemTitle,
                          onTap: widget.onOpenFullForm,
                        ),
                      ],
                    ],
                  ),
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
);
  }

  Widget _buildQuickAttributeChips(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final quickQuantity = widget.quickQuantity;
    final quickStoreName = widget.quickStoreName;
    final quickTag = widget.quickTag;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const SnappyBouncingScrollPhysics(),
      child: Row(
        children: [
          // 1. Чип количества [ -  N шт  + ]
          Container(
            constraints: const BoxConstraints(minHeight: 44),
            decoration: BoxDecoration(
              color: quickQuantity > 1
                  ? Color.alphaBlend(
                      colors.primary.withValues(alpha: 0.12),
                      colors.surface,
                    )
                  : colors.surface,
              borderRadius: AppRadius.smallBorder,
              border: Border.all(
                color: quickQuantity > 1
                    ? colors.primary
                    : colors.outlineVariant,
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: context.l10n.decreaseQuantityTooltip,
                  child: SpringyButton(
                    semanticLabel: context.l10n.decreaseQuantityTooltip,
                    scaleDown: 0.85,
                    onTap: quickQuantity > 1
                        ? () {
                            HapticFeedback.selectionClick();
                            widget.onQuantityChanged(quickQuantity - 1);
                          }
                        : null,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      alignment: Alignment.center,
                      child: ExcludeSemantics(
                        child: Icon(
                          Icons.remove_rounded,
                          size: 15,
                          color: quickQuantity > 1
                              ? colors.textPrimary
                              : colors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Text(
                    '$quickQuantity ${context.l10n.qtySuffix}',
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontSize: 12.0,
                      fontWeight:
                          quickQuantity > 1 ? FontWeight.w700 : FontWeight.w500,
                      color: quickQuantity > 1
                          ? colors.primaryText
                          : colors.textPrimary,
                    ),
                  ),
                ),
                Tooltip(
                  message: context.l10n.increaseQuantityTooltip,
                  child: SpringyButton(
                    semanticLabel: context.l10n.increaseQuantityTooltip,
                    scaleDown: 0.85,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onQuantityChanged(quickQuantity + 1);
                    },
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      alignment: Alignment.center,
                      child: ExcludeSemantics(
                        child: Icon(
                          Icons.add_rounded,
                          size: 15,
                          color: colors.textPrimary,
                        ),
                      ),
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
              constraints: const BoxConstraints(minHeight: 44),
              padding: EdgeInsets.only(
                left: 10,
                right: quickStoreName != null ? 0 : 10,
              ),
              decoration: BoxDecoration(
                color: quickStoreName != null
                    ? Color.alphaBlend(
                        colors.primary.withValues(alpha: 0.12),
                        colors.surface,
                      )
                    : colors.surface,
                borderRadius: AppRadius.smallBorder,
                border: Border.all(
                  color: quickStoreName != null
                      ? colors.primary
                      : colors.outlineVariant,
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
                        ? colors.primary
                        : colors.textSecondary,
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
                          ? colors.primary
                          : colors.textSecondary,
                    ),
                  ),
                  if (quickStoreName != null)
                    Semantics(
                      button: true,
                      label: context.l10n.clearStoreTooltip,
                      excludeSemantics: true,
                      child: Tooltip(
                        message: context.l10n.clearStoreTooltip,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onStoreChanged(null);
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: colors.textTertiary,
                    ),
                  ],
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
            child: Builder(
              builder: (context) {
                final tagPalette = quickTag != null
                    ? colors.resolveTagColors(quickTag.color, isSelected: true)
                    : null;
                return Container(
                  key: _tagChipKey,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: EdgeInsets.only(
                    left: 10,
                    right: quickTag != null ? 0 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: tagPalette?.background ?? colors.surface,
                    borderRadius: AppRadius.smallBorder,
                    border: Border.all(
                      color: tagPalette?.border ?? colors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (quickTag == null) ...[
                        Icon(
                          Icons.label_off_outlined,
                          size: 13.5,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        quickTag?.name ?? context.l10n.tagLabel,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12.0,
                          fontWeight: quickTag != null
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: tagPalette?.foreground ?? colors.textSecondary,
                        ),
                      ),
                      if (quickTag != null)
                        Semantics(
                          button: true,
                          label: context.l10n.clearTagTooltip,
                          excludeSemantics: true,
                          child: Tooltip(
                            message: context.l10n.clearTagTooltip,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onTagChanged(null);
                              },
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: tagPalette!.foreground,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: colors.textTertiary,
                        ),
                      ],
                    ],
                  ),
                );
              },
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
              semanticLabel: context.l10n.resetAll,
              scaleDown: 0.90,
              onTap: widget.onResetAll,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.error.withValues(alpha: 0.08),
                  borderRadius: AppRadius.smallBorder,
                  border: Border.all(
                    color: colors.error.withValues(alpha: 0.25),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: colors.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.resetAll,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: colors.error,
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
    final colors = AppThemeColors.of(context);
    return Tooltip(
      message: tooltip,
      child: SpringyButton(
        semanticLabel: tooltip,
        scaleDown: 0.88,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Icon(
              icon,
              size: 19,
              color: colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
