import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../features/items/utils/list_icon_resolver.dart';
import '../../../components/buttons/springy_button.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';

/// Результат выбора названия и иконки списка покупок.
class CreateListResult {
  const CreateListResult({
    required this.name,
    required this.icon,
  });

  final String name;
  final String icon;
}

/// Модальная шторка создания или редактирования списка покупок
/// с выбором векторной иллюстрации в минималистичном стиле Notion.
class CreateListSheet extends StatefulWidget {
  const CreateListSheet({
    super.key,
    this.initialName,
    this.initialIcon,
  });

  final String? initialName;
  final String? initialIcon;

  static Future<CreateListResult?> show(
    BuildContext context, {
    String? initialName,
    String? initialIcon,
  }) {
    return showModalBottomSheet<CreateListResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CreateListSheet(
        initialName: initialName,
        initialIcon: initialIcon,
      ),
    );
  }

  @override
  State<CreateListSheet> createState() => _CreateListSheetState();
}

class _CreateListSheetState extends State<CreateListSheet> {
  late final TextEditingController _controller;
  late String _selectedIcon;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName ?? '');
    _selectedIcon = widget.initialIcon ?? 'cart';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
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
    final isEditing = widget.initialName != null && widget.initialName!.isNotEmpty;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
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

            // Заголовок
            Text(
              isEditing ? context.l10n.renameListAction : context.l10n.createListTitle,
              style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),

            // Секция выбора векторной иконки (Notion Style)
            Text(
              context.l10n.listIconTitle,
              style: AppTextStyles.authFieldLabel,
            ),
            const SizedBox(height: 10),

            // Горизонтальный ряд аккуратных векторных иконок
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ListIconResolver.availableIcons.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = ListIconResolver.availableIcons[index];
                  final isSelected = item.id == _selectedIcon;

                  return SpringyButton(
                    scaleDown: 0.90,
                    onTap: () {
                      setState(() {
                        _selectedIcon = item.id;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          item.icon,
                          size: 20,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),

            // Метка поля ввода названия
            Text(
              context.l10n.listNameLabel,
              style: AppTextStyles.authFieldLabel,
            ),
            const SizedBox(height: 6),

            // Поле ввода названия
            TextFormField(
              controller: _controller,
              autofocus: true,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            decoration: InputDecoration(
              hintText: context.l10n.listNameHint,
              hintStyle: AppTextStyles.authFieldHint,
              errorText: _errorMessage,
              filled: false,
              fillColor: Colors.transparent,
              isDense: true,
              border: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.outlineVariant),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.outlineVariant),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),

          // Кнопка подтверждения
          SpringyButton(
            scaleDown: 0.96,
            onTap: _submit,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  isEditing ? context.l10n.saveAction : context.l10n.createListButton,
                  style: AppTextStyles.authButtonLabel.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
),
);
  }
}
