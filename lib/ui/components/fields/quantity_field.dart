import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

class QuantityField extends StatelessWidget {
  const QuantityField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Quantity',
    this.errorText,
    this.enabled = true,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String label;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            _RoundIconButton(
              icon: Icons.remove,
              onPressed: enabled && value > 1 ? () => onChanged(value - 1) : null,
            ),
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: 48,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            _RoundIconButton(
              icon: Icons.add,
              onPressed: enabled ? () => onChanged(value + 1) : null,
            ),
          ],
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

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: icon == Icons.add ? 'Increase quantity' : 'Decrease quantity',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isEnabled
                  ? theme.colorScheme.outline
                  : AppColors.disabledForeground,
            ),
            color: isEnabled
                ? theme.colorScheme.surface
                : AppColors.disabledBackground,
          ),
          child: Icon(
            icon,
            size: 20,
            color: isEnabled
                ? theme.colorScheme.onSurface
                : AppColors.disabledForeground,
          ),
        ),
      ),
    );
  }
}