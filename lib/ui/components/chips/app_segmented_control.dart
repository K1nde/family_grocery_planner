import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';

class AppSegmentItem<T> {
  const AppSegmentItem({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.selectedValue,
    required this.items,
    required this.onChanged,
  });

  final T selectedValue;
  final List<AppSegmentItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final selectedIndex = items.indexWhere((item) => item.value == selectedValue);
    final count = items.length;
    const double padding = 3.0;
    const double radius = AppRadius.small;

    return Container(
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: colors.segmentBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: colors.outlineVariant,
          width: 1.0,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth;
          final itemWidth = count > 0 ? totalWidth / count : 0.0;
          final safeIndex = selectedIndex >= 0 ? selectedIndex : 0;

          return Stack(
            children: [
              // Sliding active pill indicator
              AnimatedPositioned(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOutCubic,
                left: safeIndex * itemWidth,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(radius - padding),
                    border: Border.all(
                      color: colors.outlineVariant,
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              // Interactive item rows
              Row(
                children: items.map((item) {
                  final isSelected = item.value == selectedValue;

                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: item.label,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            if (item.value != selectedValue) {
                              HapticFeedback.selectionClick();
                              onChanged(item.value);
                            }
                          },
                          borderRadius: BorderRadius.circular(radius - padding),
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                              horizontal: AppSpacing.xs + 2,
                            ),
                            child: ExcludeSemantics(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (item.icon != null) ...[
                                    Icon(
                                      item.icon,
                                      size: 16,
                                      color: isSelected
                                          ? colors.textPrimary
                                          : colors.textTertiary,
                                    ),
                                    const SizedBox(width: AppSpacing.xs + 2),
                                  ],
                                  Flexible(
                                    child: AnimatedDefaultTextStyle(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      style: isSelected
                                          ? AppTextStyles.authTabActive
                                              .copyWith(
                                              color: colors.textPrimary,
                                            )
                                          : AppTextStyles.authTabInactive
                                              .copyWith(
                                              color: colors.textTertiary,
                                            ),
                                      child: Text(
                                        item.label,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}