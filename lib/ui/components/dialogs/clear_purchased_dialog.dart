import 'package:flutter/material.dart';

import 'confirm_dialog.dart';

Future<bool?> showClearPurchasedDialog(
  BuildContext context, {
  required int purchasedCount,
}) {
  final message = purchasedCount == 1
      ? '1 purchased item will be removed from the list.'
      : '$purchasedCount purchased items will be removed from the list.';

  return showAppConfirmDialog(
    context,
    title: 'Clear purchased items?',
    message: message,
    confirmLabel: 'Clear',
    isDestructive: true,
  );
}