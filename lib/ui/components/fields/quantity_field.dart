import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_text_styles.dart';

/// Прямоугольный степпер количества с вертикальными линиями границ и поддержкой ввода.
class QuantityField extends StatelessWidget {
  const QuantityField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Количество',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.authFieldLabel,
        ),
        const SizedBox(height: 4),
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppRadius.mediumBorder,
            border: Border.all(
              color: errorText != null ? AppColors.error : AppColors.divider,
            ),
          ),
          child: Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(11),
                  ),
                  onTap: enabled && value > 1 ? () => onChanged(value - 1) : null,
                  child: Container(
                    width: 38,
                    height: 44,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.remove_rounded,
                      size: 18,
                      color: enabled && value > 1
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: AppColors.divider,
              ),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      '$value',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.authFieldText.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: AppColors.divider,
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(11),
                  ),
                  onTap: enabled && value < 9999 ? () => onChanged(value + 1) : null,
                  child: Container(
                    width: 38,
                    height: 44,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: enabled && value < 9999
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: AppTextStyles.labelSmall.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}