import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import 'create_list_sheet.dart';

/// Компактный плавающий диалог редактирования списка покупок в стиле Notion.
/// Заменяет тяжелые модальные шторки (bottom sheets) на минималистичную карточку.
class NotionEditListDialog extends StatefulWidget {
  const NotionEditListDialog({
    super.key,
    required this.initialName,
    required this.initialIcon,
    this.onDelete,
  });

  final String initialName;
  final String initialIcon;
  final VoidCallback? onDelete;

  static Future<CreateListResult?> show(
    BuildContext context, {
    required String initialName,
    required String initialIcon,
    VoidCallback? onDelete,
  }) {
    return showGeneralDialog<CreateListResult>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.40),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, anim1, anim2) {
        return Center(
          child: NotionEditListDialog(
            initialName: initialName,
            initialIcon: initialIcon,
            onDelete: onDelete,
          ),
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curvedValue = Curves.easeOutCubic.transform(anim1.value);
        return Transform.scale(
          scale: 0.94 + 0.06 * curvedValue,
          child: Opacity(
            opacity: anim1.value,
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<NotionEditListDialog> createState() => _NotionEditListDialogState();
}

class _NotionEditListDialogState extends State<NotionEditListDialog> {
  late final TextEditingController _nameController;
  late String _selectedIcon;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _selectedIcon = widget.initialIcon.isNotEmpty ? widget.initialIcon : 'cart';
  }

  @override
  void dispose() {
    _nameController.dispose();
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
    Navigator.of(context).pop(
      CreateListResult(name: text, icon: _selectedIcon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = math.min(MediaQuery.of(context).size.width - 36, 360.0);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: maxWidth,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.outlineVariant,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Заголовок диалога с кнопкой закрытия
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.editListTitle,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
            const SizedBox(height: 14),

            // Блок: превью выбранной иконки + текстовое поле названия списка
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Иконка списка в Notion-стиле
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1.0,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      ListIconResolver.resolve(_selectedIcon),
                      size: 22,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Негромоздкое поле ввода названия списка (Notion style)
                Expanded(
                  child: TextFormField(
                    controller: _nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: context.l10n.listNameHint,
                      hintStyle: AppTextStyles.authFieldHint.copyWith(fontSize: 15),
                      errorText: _errorMessage,
                      errorStyle: const TextStyle(fontSize: 11),
                      filled: false,
                      border: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.outlineVariant),
                      ),
                      enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.outlineVariant),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    onChanged: (_) {
                      if (_errorMessage != null) {
                        setState(() => _errorMessage = null);
                      }
                    },
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Заголовок выбора иконки
            Text(
              context.l10n.listIconTitle,
              style: AppTextStyles.labelMedium.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 8),

            // Сетка иконок Notion
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in ListIconResolver.availableIcons)
                  SpringyButton(
                    scaleDown: 0.90,
                    onTap: () {
                      setState(() => _selectedIcon = item.id);
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _selectedIcon == item.id
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _selectedIcon == item.id
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                          width: _selectedIcon == item.id ? 1.6 : 1.0,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          item.icon,
                          size: 19,
                          color: _selectedIcon == item.id
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Нижняя панель действий (Удаление слева, Отмена и Сохранить справа)
            Row(
              children: [
                if (widget.onDelete != null)
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () {
                      Navigator.of(context).pop();
                      widget.onDelete?.call();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 15,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            context.l10n.deleteAction,
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: AppColors.error,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const Spacer(),

                // Отмена
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      context.l10n.cancel,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Сохранить (аккуратная плоская Notion-кнопка)
                SpringyButton(
                  scaleDown: 0.95,
                  onTap: _submit,
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n.saveAction,
                        style: AppTextStyles.authButtonLabel.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
    );
  }
}

/// Компактный плавающий диалог выбора иконки списка (Notion style).
/// Используется для быстрой смены иконки списка без открытия шторки.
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
  }) {
    return showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.40),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, anim1, anim2) {
        return Center(
          child: NotionIconPickerDialog(
            selectedIcon: initialIcon,
            onSelected: (icon) => Navigator.of(ctx).pop(icon),
          ),
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curvedValue = Curves.easeOutCubic.transform(anim1.value);
        return Transform.scale(
          scale: 0.94 + 0.06 * curvedValue,
          child: Opacity(
            opacity: anim1.value,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = math.min(MediaQuery.of(context).size.width - 36, 340.0);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: maxWidth,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.outlineVariant,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.listIconTitle,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in ListIconResolver.availableIcons)
                  SpringyButton(
                    scaleDown: 0.90,
                    onTap: () => onSelected(item.id),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: selectedIcon == item.id
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selectedIcon == item.id
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                          width: selectedIcon == item.id ? 1.6 : 1.0,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          item.icon,
                          size: 20,
                          color: selectedIcon == item.id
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
      ),
    );
  }
}
