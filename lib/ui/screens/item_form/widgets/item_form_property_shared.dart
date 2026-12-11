import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Форматтер для удобного ввода цены с поддержкой запятой/точки и ограничением знаков после запятой.
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.decimalRange = 2})
      : assert(decimalRange >= 0),
        _pattern = decimalRange == 0
            ? RegExp(r'^\d+$')
            : RegExp('^\\d*\\.?\\d{0,$decimalRange}\$');

  final int decimalRange;
  final RegExp _pattern;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String newText = newValue.text.replaceAll(',', '.');

    if (newText.isEmpty) {
      return newValue.copyWith(text: '');
    }

    if (!_pattern.hasMatch(newText)) {
      return oldValue;
    }

    return newValue.copyWith(text: newText);
  }
}

/// Строка свойства карточки атрибутов товара (Notion Property Row).
class ItemFormPropertyRow extends StatelessWidget {
  const ItemFormPropertyRow({
    super.key,
    required this.icon,
    required this.label,
    required this.child,
  });

  final IconData icon;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 125,
            child: Row(
              children: [
                Icon(icon, size: 16, color: colors.textTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: colors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Трёхколоночная сетка для выбора опций магазина или тега.
class ItemFormThreeColumnOptionGrid extends StatelessWidget {
  const ItemFormThreeColumnOptionGrid({
    super.key,
    required this.items,
  });

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 3) {
      if (i > 0) {
        rows.add(const SizedBox(height: 8));
      }
      rows.add(
        Row(
          children: [
            Expanded(child: items[i]),
            const SizedBox(width: 6),
            Expanded(
              child: i + 1 < items.length
                  ? items[i + 1]
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: i + 2 < items.length
                  ? items[i + 2]
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}
