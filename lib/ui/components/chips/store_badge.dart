import 'package:flutter/material.dart';

import '../../../features/stores/services/stores_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../fields/store_selector.dart';

class StoreBadge extends StatelessWidget {
  const StoreBadge({
    super.key,
    required this.store,
    this.storeName,
    this.muted = false,
  });

  final StoreType store;
  final String? storeName;
  final bool muted;

  String? get _extractedName =>
      storeName != null ? StoresService.extractStoreName(storeName!) : null;

  Color _background() {
    final clean = _extractedName?.trim().toLowerCase();
    if (clean == 'walmart' || store == StoreType.walmart) {
      return AppColors.walmartBackground;
    }
    if (clean == 'kroger' || store == StoreType.kroger) {
      return AppColors.krogerBackground;
    }
    return AppColors.otherBackground;
  }

  Color _foreground() {
    final clean = _extractedName?.trim().toLowerCase();
    if (clean == 'walmart' || store == StoreType.walmart) {
      return AppColors.walmartForeground;
    }
    if (clean == 'kroger' || store == StoreType.kroger) {
      return AppColors.krogerForeground;
    }
    return AppColors.otherForeground;
  }

  @override
  Widget build(BuildContext context) {
    final name = _extractedName;
    final label = (name != null &&
            name.isNotEmpty &&
            name.toLowerCase() != 'other' &&
            name.toLowerCase() != 'walmart' &&
            name.toLowerCase() != 'kroger')
        ? name
        : store.localizedLabel(context);

    return Opacity(
      opacity: muted ? 0.65 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 2.5,
        ),
        decoration: BoxDecoration(
          color: _background(),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 11,
            color: _foreground(),
          ),
        ),
      ),
    );
  }
}