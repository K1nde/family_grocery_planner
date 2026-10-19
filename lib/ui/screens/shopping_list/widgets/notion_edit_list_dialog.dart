import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import 'create_list_sheet.dart';

/// Модальный экран редактирования списка покупок в стиле Notion (Modal Page Sheet).
/// Выезжает снизу с карточкой свойств и фиксированной нижней кнопкой сохранения,
/// полностью повторяя паттерн экранов редактирования товара, магазина и тега.
class NotionEditListDialog extends StatefulWidget {
  const NotionEditListDialog({
    super.key,
    required this.initialName,
    required this.initialIcon,
    this.onArchive,
    this.onDelete,
  });

  final String initialName;
  final String initialIcon;
  final VoidCallback? onArchive;
  final VoidCallback? onDelete;

  static Future<CreateListResult?> show(
    BuildContext context, {
    required String initialName,
    required String initialIcon,
    VoidCallback? onArchive,
    VoidCallback? onDelete,
  }) {
    return Navigator.of(context).push<CreateListResult>(
      MaterialPageRoute<CreateListResult>(
        fullscreenDialog: true,
        builder: (_) => NotionEditListDialog(
          initialName: initialName,
          initialIcon: initialIcon,
          onArchive: onArchive,
          onDelete: onDelete,
        ),
      ),
    );
  }

  @override
  State<NotionEditListDialog> createState() => _NotionEditListDialogState();
}

class _NotionEditListDialogState extends State<NotionEditListDialog> {
  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;
  late String _selectedIcon;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _nameFocusNode = FocusNode();
    _selectedIcon = widget.initialIcon.isNotEmpty ? widget.initialIcon : 'cart';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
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

  Widget _buildPropertyRow({
    required IconData icon,
    required String label,
    required Widget child,
    double minHeight = 46,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.textTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewName = _nameController.text.trim().isEmpty
        ? context.l10n.listNameHint
        : _nameController.text.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.close_rounded,
            size: 22,
            color: AppColors.textPrimary,
          ),
          tooltip: context.l10n.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          context.l10n.editListTitle,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.outlineVariant,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Notion Property Card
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
                            // Свойство 1: Название списка
                            _buildPropertyRow(
                              icon: Icons.edit_outlined,
                              label: context.l10n.listNameLabel,
                              child: TextField(
                                controller: _nameController,
                                focusNode: _nameFocusNode,
                                onTapOutside: (_) =>
                                    FocusManager.instance.primaryFocus?.unfocus(),
                                textCapitalization: TextCapitalization.sentences,
                                style: AppTextStyles.bodyPrimary.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                              decoration: InputDecoration(
                                hintText: context.l10n.listNameHint,
                                hintStyle: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: 14,
                                ),
                                errorText: _errorMessage,
                                errorStyle: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.error,
                                  fontSize: 11,
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (_) {
                                setState(() {
                                  if (_errorMessage != null) {
                                    _errorMessage = null;
                                  }
                                });
                              },
                              onSubmitted: (_) => _submit(),
                            ),
                          ),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.outlineVariant,
                          ),

                          // Свойство 2: Превью списка
                          _buildPropertyRow(
                            icon: Icons.remove_red_eye_outlined,
                            label: context.l10n.tagPreviewLabel,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: ListIconResolver.resolveBackgroundColor(
                                    _selectedIcon,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: ListIconResolver.resolveColor(
                                      _selectedIcon,
                                    ).withValues(alpha: 0.22),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      ListIconResolver.resolve(_selectedIcon),
                                      size: 16,
                                      color: ListIconResolver.resolveColor(
                                        _selectedIcon,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        previewName,
                                        style: AppTextStyles.bodyPrimary.copyWith(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: ListIconResolver.resolveColor(
                                            _selectedIcon,
                                          ),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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

                    const SizedBox(height: 16),

                    // Заголовок секции выбора иконки
                    Text(
                      context.l10n.listIconTitle.toUpperCase(),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Карточка сетки иконок Notion
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in ListIconResolver.availableIcons)
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                setState(() => _selectedIcon = item.id);
                                unawaited(HapticFeedback.selectionClick());
                              },
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: item.backgroundColor,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _selectedIcon == item.id
                                        ? item.color
                                        : item.color.withValues(alpha: 0.18),
                                    width: _selectedIcon == item.id ? 1.6 : 0.8,
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    item.icon,
                                    size: 20,
                                    color: item.color,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    if (widget.onArchive != null || widget.onDelete != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.0,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            if (widget.onArchive != null)
                              InkWell(
                                onTap: () {
                                  Navigator.of(context).pop();
                                  widget.onArchive?.call();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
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
                                          context.l10n.archiveListAction,
                                          style: AppTextStyles.bodyPrimary.copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (widget.onArchive != null && widget.onDelete != null)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.outlineVariant,
                              ),
                            if (widget.onDelete != null)
                              InkWell(
                                onTap: () {
                                  Navigator.of(context).pop();
                                  widget.onDelete?.call();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.error,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          context.l10n.deleteListAction,
                                          style: AppTextStyles.bodyPrimary.copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

            // Фиксированная нижняя контрастная кнопка сохранения
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(
                    color: AppColors.outlineVariant,
                    width: 1.0,
                  ),
                ),
              ),
              child: SpringyButton(
                scaleDown: 0.98,
                onTap: _submit,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: const BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.l10n.saveAction,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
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
      barrierLabel: 'IconPickerPopover',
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
        const popoverWidth = 264.0;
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
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 264,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.outlineVariant,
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
                  color: AppColors.textTertiary,
                ),
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in ListIconResolver.availableIcons)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onSelected(item.id),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: item.backgroundColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selectedIcon == item.id
                              ? item.color
                              : item.color.withValues(alpha: 0.18),
                          width: selectedIcon == item.id ? 1.5 : 0.8,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          item.icon,
                          size: 18,
                          color: item.color,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
