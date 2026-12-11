import '../../../core/currency/app_currency.dart';
import '../../../core/utils/string_utils.dart';
import '../../../models/shopping_item.dart';
import '../../../models/shopping_list.dart';

/// Formats a [ShoppingList] and its items into a plain-text checklist suitable
/// for sharing in messengers (Telegram, WhatsApp, SMS, clipboard).
String formatShoppingListAsChecklist({
  required ShoppingList list,
  required List<ShoppingItem> pendingItems,
  required List<ShoppingItem> purchasedItems,
  required String toBuyLabel,
  required String purchasedLabel,
  required String emptyLabel,
  required AppCurrency currency,
}) {
  final buffer = StringBuffer()..writeln(list.name.trim());

  if (pendingItems.isEmpty && purchasedItems.isEmpty) {
    buffer
      ..writeln()
      ..write(emptyLabel);
    return buffer.toString();
  }

  void writeSection(
    String title,
    List<ShoppingItem> items, {
    required bool checked,
  }) {
    if (items.isEmpty) return;
    final box = checked ? '☑' : '☐';
    buffer
      ..writeln()
      ..writeln('$title (${items.length}):');
    for (final item in items) {
      final line = StringBuffer('$box ${item.name.trim()}');
      if (item.quantity > 1) {
        line.write(' ×${item.quantity}');
      }
      if (!checked && item.estimatedPrice != null) {
        final itemCurrency = item.currency.isNotEmpty
            ? AppCurrency.fromCode(item.currency)
            : currency;
        line.write(
          ' — ${formatCurrencySmart(item.estimatedTotal, currency: itemCurrency)}',
        );
      }
      final note = item.note?.trim();
      if (note != null && note.isNotEmpty) {
        line.write(' ($note)');
      }
      buffer.writeln(line.toString());
    }
  }

  writeSection(toBuyLabel, pendingItems, checked: false);
  writeSection(purchasedLabel, purchasedItems, checked: true);

  return buffer.toString().trimRight();
}
