import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/currency/app_currency.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../features/items/services/receipt_ocr_service.dart';
import '../../../components/buttons/app_button.dart';
import '../../../theme/app_radius.dart';
import '../../../theme/app_scroll_physics.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Prompts the user to pick camera or gallery for Receipt OCR using a compact
/// Notion-style dialog.
Future<ImageSource?> showReceiptSourceDialog(BuildContext context) {
  return showGeneralDialog<ImageSource>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.cancel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogCtx, _, _) {
      final colors = AppThemeColors.of(dialogCtx);
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: AppRadius.largeBorder,
                  border: Border.all(
                    color: colors.outlineVariant,
                    width: 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      dialogCtx.l10n.receiptPickerTitle,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dialogCtx.l10n.receiptPickerSubtitle,
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadius.mediumBorder,
                        border: Border.all(
                          color: colors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          InkWell(
                            splashColor: Colors.transparent,
                            highlightColor:
                                colors.outlineVariant.withValues(alpha: 0.15),
                            onTap: () => Navigator.of(dialogCtx)
                                .pop(ImageSource.camera),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.photo_camera_outlined,
                                      size: 18,
                                      color: colors.textSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        dialogCtx.l10n.receiptFromCamera,
                                        style: AppTextStyles.bodyPrimary
                                            .copyWith(
                                          color: colors.textPrimary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: colors.outlineVariant,
                          ),
                          InkWell(
                            splashColor: Colors.transparent,
                            highlightColor:
                                colors.outlineVariant.withValues(alpha: 0.15),
                            onTap: () => Navigator.of(dialogCtx)
                                .pop(ImageSource.gallery),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.photo_library_outlined,
                                      size: 18,
                                      color: colors.textSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        dialogCtx.l10n.receiptFromGallery,
                                        style: AppTextStyles.bodyPrimary
                                            .copyWith(
                                          color: colors.textPrimary,
                                          fontWeight: FontWeight.w500,
                                        ),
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
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        label: dialogCtx.l10n.cancel,
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        onPressed: () => Navigator.of(dialogCtx).pop(null),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Shows recognized receipt matches in a Notion-styled dialog and returns the
/// selected items to apply to the active shopping list.
Future<List<ReceiptItemMatch>?> showReceiptReviewDialog(
  BuildContext context, {
  required ParsedReceiptResult receipt,
  required List<ReceiptItemMatch> matches,
  required AppCurrency currency,
}) {
  return showGeneralDialog<List<ReceiptItemMatch>>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.cancel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogCtx, _, _) {
      return _ReceiptReviewDialogContent(
        receipt: receipt,
        matches: matches,
        currency: currency,
      );
    },
  );
}

class _ReceiptReviewDialogContent extends StatefulWidget {
  const _ReceiptReviewDialogContent({
    required this.receipt,
    required this.matches,
    required this.currency,
  });

  final ParsedReceiptResult receipt;
  final List<ReceiptItemMatch> matches;
  final AppCurrency currency;

  @override
  State<_ReceiptReviewDialogContent> createState() =>
      _ReceiptReviewDialogContentState();
}

class _ReceiptReviewDialogContentState
    extends State<_ReceiptReviewDialogContent> {
  late final Set<int> _selectedIndices;

  @override
  void initState() {
    super.initState();
    _selectedIndices = {
      for (var i = 0; i < widget.matches.length; i++) i,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final selectedCount = _selectedIndices.length;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          ),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: AppRadius.largeBorder,
                border: Border.all(
                  color: colors.outlineVariant,
                  width: 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.receipt.storeName != null &&
                                  widget.receipt.storeName!.isNotEmpty
                              ? '${context.l10n.receiptReviewTitle} · ${widget.receipt.storeName}'
                              : context.l10n.receiptReviewTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      if (widget.receipt.total != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          formatCurrencySmart(
                            widget.receipt.total!,
                            currency: widget.currency,
                          ),
                          style: AppTextStyles.price(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadius.mediumBorder,
                        border: Border.all(
                          color: colors.outlineVariant,
                          width: 1.0,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const SnappyBouncingScrollPhysics(),
                        itemCount: widget.matches.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.outlineVariant,
                        ),
                        itemBuilder: (ctx, index) {
                          final match = widget.matches[index];
                          final isSelected = _selectedIndices.contains(index);
                          final price = match.receiptItem.effectiveUnitPrice;
                          return InkWell(
                            splashColor: Colors.transparent,
                            highlightColor:
                                colors.outlineVariant.withValues(alpha: 0.15),
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedIndices.remove(index);
                                } else {
                                  _selectedIndices.add(index);
                                }
                              });
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? colors.primary
                                            : Colors.transparent,
                                        borderRadius: AppRadius.xsBorder,
                                        border: Border.all(
                                          color: isSelected
                                              ? colors.primary
                                              : colors.outline,
                                          width: 1.4,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: 13,
                                              color: colors.onPrimary,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            match.receiptItem.quantity > 1
                                                ? '${match.receiptItem.name} ×${match.receiptItem.quantity}'
                                                : match.receiptItem.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.bodyPrimary
                                                .copyWith(
                                              fontSize: 13.5,
                                              color: colors.textPrimary,
                                            ),
                                          ),
                                          if (match.matchedListItem != null)
                                            Text(
                                              match.matchedListItem!.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.bodySecondary
                                                  .copyWith(
                                                fontSize: 11.5,
                                                color: colors.textSecondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: match.isMatched
                                            ? colors.notionGreenBg
                                            : colors.notionBlueBg,
                                        borderRadius: AppRadius.xsBorder,
                                      ),
                                      child: Text(
                                        match.isMatched
                                            ? context.l10n.receiptMatchedBadge
                                            : context.l10n.receiptNewBadge,
                                        style: AppTextStyles.labelSmall.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: match.isMatched
                                              ? colors.notionGreen
                                              : colors.notionBlue,
                                        ),
                                      ),
                                    ),
                                    if (price != null) ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        formatCurrencySmart(
                                          price,
                                          currency: widget.currency,
                                        ),
                                        style: AppTextStyles.price(
                                          fontSize: 12.5,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppButton(
                        label: context.l10n.cancel,
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        onPressed: () => Navigator.of(context).pop(null),
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: context.l10n.receiptApplyButton(selectedCount),
                        variant: AppButtonVariant.primary,
                        size: AppButtonSize.small,
                        onPressed: selectedCount == 0
                            ? null
                            : () {
                                final chosen = [
                                  for (var i = 0; i < widget.matches.length; i++)
                                    if (_selectedIndices.contains(i))
                                      widget.matches[i],
                                ];
                                Navigator.of(context).pop(chosen);
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
