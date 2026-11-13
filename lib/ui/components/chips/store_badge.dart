import 'package:flutter/material.dart';

import '../../../features/stores/services/stores_service.dart';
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

  static const List<(Color bg, Color fg)> _customStorePastels = [
    (Color(0xFFEDF3EC), Color(0xFF448361)), // Notion Green
    (Color(0xFFE7F3F8), Color(0xFF337EA9)), // Notion Blue
    (Color(0xFFF4F0F7), Color(0xFF9065B0)), // Notion Purple
    (Color(0xFFFBF3DB), Color(0xFFCB912F)), // Notion Yellow
    (Color(0xFFF9F0F5), Color(0xFFC14C8A)), // Notion Pink
    (Color(0xFFF4EEEE), Color(0xFF9F6B53)), // Notion Brown
  ];

  bool _isCustomNamedStore(String? clean) {
    return clean != null &&
        clean.isNotEmpty &&
        clean != 'other' &&
        clean != 'другой' &&
        clean != 'walmart' &&
        clean != 'kroger';
  }

  (Color bg, Color fg) _resolveColors() {
    final clean = _extractedName?.trim().toLowerCase();
    if (clean == 'walmart' || store == StoreType.walmart) {
      return (const Color(0xFFE7F3F8), const Color(0xFF337EA9));
    }
    if (clean == 'kroger' || store == StoreType.kroger) {
      return (const Color(0xFFF4F0F7), const Color(0xFF9065B0));
    }
    if (_isCustomNamedStore(clean)) {
      final hash = clean!.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c).abs();
      return _customStorePastels[hash % _customStorePastels.length];
    }
    return (const Color(0xFFF1F1EF), const Color(0xFF787774));
  }

  @override
  Widget build(BuildContext context) {
    final name = _extractedName;
    final clean = name != null
        ? name.trim().toLowerCase()
        : (store == StoreType.other ? '' : store.name.toLowerCase());
    if (clean.isEmpty ||
        clean == 'without_store' ||
        clean == 'other' ||
        clean == 'другой') {
      return const SizedBox.shrink();
    }

    final label = (name != null &&
            name.isNotEmpty &&
            name.toLowerCase() != 'other' &&
            name.toLowerCase() != 'walmart' &&
            name.toLowerCase() != 'kroger')
        ? name
        : store.localizedLabel(context);
    final (bgColor, fgColor) = _resolveColors();

    return Opacity(
      opacity: muted ? 0.65 : 1,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: 6.5,
          vertical: 2.5,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: fgColor,
          ),
        ),
      ),
    );
  }
}