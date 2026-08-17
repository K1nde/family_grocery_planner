import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

enum StoreType {
  walmart,
  kroger,
  other,
}

extension StoreTypeX on StoreType {
  String get label {
    switch (this) {
      case StoreType.walmart:
        return 'Walmart';
      case StoreType.kroger:
        return 'Kroger';
      case StoreType.other:
        return 'Other';
    }
  }
}

class StoreSelector extends StatelessWidget {
  const StoreSelector({
    super.key,
    required this.selected,
    this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  final StoreType? selected;
  final ValueChanged<StoreType>? onChanged;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Store',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: StoreType.values.map((store) {
            return ChoiceChip(
              label: Text(store.label),
              selected: selected == store,
              showCheckmark: false,
              onSelected: enabled && onChanged != null
                  ? (_) => onChanged!(store)
                  : null,
            );
          }).toList(),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
      ],
    );
  }
}