import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
    this.amount,
  });

  final String label;
  final bool selected;
  final VoidCallback? onSelected;
  final String? amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      onSelected: onSelected == null ? null : (_) => onSelected!(),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (amount != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Text(
              amount!,
              style: theme.textTheme.labelMedium,
            ),
          ],
        ],
      ),
    );
  }
}