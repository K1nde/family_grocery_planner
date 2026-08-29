import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations_ext.dart';
import 'confirm_dialog.dart';

Future<bool?> showClearPurchasedDialog(
  BuildContext context, {
  required int purchasedCount,
}) {
  return showAppConfirmDialog(
    context,
    title: context.l10n.clearPurchasedDialogTitle,
    message: context.l10n.clearPurchasedDialogMessage(purchasedCount),
    confirmLabel: context.l10n.clearPurchased,
    cancelLabel: context.l10n.cancel,
    isDestructive: true,
  );
}