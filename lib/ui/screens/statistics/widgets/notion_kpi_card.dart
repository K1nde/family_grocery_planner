import 'package:flutter/material.dart';

import '../../../theme/app_radius.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_theme.dart';

/// Лаконичная карточка ключевого показателя (KPI) в стиле Notion.
class NotionKpiCard extends StatelessWidget {
  const NotionKpiCard({
    super.key,
    required this.label,
    required this.value,
    this.badgeText,
    this.badgeIcon,
    this.badgeColor,
    this.onTap,
  });

  final String label;
  final String value;
  final String? badgeText;
  final IconData? badgeIcon;
  final Color? badgeColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final effectiveBadgeColor = badgeColor ?? colors.notionGreen;
    final effectiveBadgeBg = effectiveBadgeColor.withValues(alpha: 0.12);

    return Semantics(
      container: true,
      excludeSemantics: true,
      button: onTap != null,
      label: badgeText != null ? '$label: $value, $badgeText' : '$label: $value',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mediumBorder,
          border: Border.all(
            color: colors.outlineVariant,
            width: 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.mediumBorder,
          child: InkWell(
            borderRadius: AppRadius.mediumBorder,
            splashColor: Colors.transparent,
            highlightColor: colors.outlineVariant.withValues(alpha: 0.15),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Спокойный микро-лейбл в стиле Notion
                  Text(
                    label,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: colors.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // Крупное строковое значение
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: AppTextStyles.headlineMedium.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),

                  if (badgeText != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.5,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveBadgeBg,
                        borderRadius: AppRadius.xsBorder,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (badgeIcon != null) ...[
                            Icon(
                              badgeIcon,
                              size: 11.5,
                              color: effectiveBadgeColor,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              badgeText!,
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: effectiveBadgeColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
