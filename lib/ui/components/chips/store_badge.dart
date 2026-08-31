import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../fields/store_selector.dart';

class StoreBadge extends StatelessWidget {
  const StoreBadge({
    super.key,
    required this.store,
    this.muted = false,
  });

  final StoreType store;
  final bool muted;

  Color _background() {
    switch (store) {
      case StoreType.walmart:
        return AppColors.walmartBackground;
      case StoreType.kroger:
        return AppColors.krogerBackground;
      case StoreType.other:
        return AppColors.otherBackground;
    }
  }

  Color _foreground() {
    switch (store) {
      case StoreType.walmart:
        return AppColors.walmartForeground;
      case StoreType.kroger:
        return AppColors.krogerForeground;
      case StoreType.other:
        return AppColors.otherForeground;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: muted ? 0.65 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 2.5,
        ),
        decoration: BoxDecoration(
          color: _background(),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          store.localizedLabel(context),
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: _foreground(),
          ),
        ),
      ),
    );
  }
}