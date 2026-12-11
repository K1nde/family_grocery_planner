import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/currency_provider.dart';
import '../../../../core/localization/app_localizations_ext.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Section header for pending ("To Buy") or purchased ("Purchased") item zones.
class ListZoneHeader extends ConsumerWidget {
  const ListZoneHeader({
    super.key,
    required this.title,
    required this.count,
    required this.total,
    required this.isPurchasedZone,
    this.onClearPurchased,
  });

  final String title;
  final int count;
  final double total;
  final bool isPurchasedZone;
  final VoidCallback? onClearPurchased;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppThemeColors.of(context);
    final currency = ref.watch(currencyProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        16,
        AppSpacing.screenPadding + 14,
        8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: AppTextStyles.bodyPrimary.copyWith(
                      color: isPurchasedZone
                          ? colors.textSecondary
                          : colors.textPrimary,
                      fontWeight:
                          isPurchasedZone ? FontWeight.w600 : FontWeight.w700,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '($count)',
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: colors.textTertiary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (total > 0) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message:
                      '${context.l10n.estimatedTotal}: ${formatCurrencyExact(total, currency: currency)}',
                  child: Text(
                    formatCurrencySmart(
                      total,
                      currency: currency,
                    ),
                    style: AppTextStyles.price(
                      fontSize: 13,
                      fontWeight:
                          isPurchasedZone ? FontWeight.w500 : FontWeight.w600,
                      color: isPurchasedZone
                          ? colors.textTertiary
                          : colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (isPurchasedZone &&
                  onClearPurchased != null &&
                  count > 0) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: context.l10n.clearPurchasedTooltip,
                  child: TextButton(
                    onPressed: onClearPurchased,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(48, 48),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: Text(
                      context.l10n.clearPurchased,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Disables pointer events on a sliver while an inline focusable input is active.
class FocusSliverIgnorePointer extends StatefulWidget {
  const FocusSliverIgnorePointer({
    super.key,
    required this.ignoringListenable,
    required this.sliver,
  });

  final ValueListenable<bool> ignoringListenable;
  final Widget sliver;

  @override
  State<FocusSliverIgnorePointer> createState() =>
      _FocusSliverIgnorePointerState();
}

class _FocusSliverIgnorePointerState extends State<FocusSliverIgnorePointer> {
  void _onChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.ignoringListenable.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant FocusSliverIgnorePointer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ignoringListenable != widget.ignoringListenable) {
      oldWidget.ignoringListenable.removeListener(_onChanged);
      widget.ignoringListenable.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.ignoringListenable.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverIgnorePointer(
      ignoring: widget.ignoringListenable.value,
      sliver: widget.sliver,
    );
  }
}
