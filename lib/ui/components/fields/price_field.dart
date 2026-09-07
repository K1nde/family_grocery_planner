import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_fonts.dart';
import '../../theme/app_spacing.dart';
import 'app_text_field.dart';

class PriceField extends StatelessWidget {
  const PriceField({
    super.key,
    this.controller,
    this.initialValue,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  static final TextInputFormatter _formatter =
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppTextField(
      controller: controller,
      initialValue: initialValue,
      label: 'Estimated price',
      hint: '0.00',
      helper: helperText ?? 'Optional',
      errorText: errorText,
      enabled: enabled,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [_formatter],
      prefix: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.md),
        child: Text(
          r'$',
          style: AppFonts.body(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}