import 'package:flutter/material.dart';

/// Описание визуального оформления предустановленного брендированного магазина.
class BrandedStoreSpec {
  const BrandedStoreSpec({
    required this.canonicalKey,
    required this.matchNames,
    required this.assetPath,
    required this.backgroundColor,
    this.hasLightBackground = false,
    required this.badgeBgColor,
    required this.badgeFgColor,
    this.fallbackIcon = Icons.storefront_rounded,
  });

  final String canonicalKey;
  final Set<String> matchNames;
  final String assetPath;
  final Color backgroundColor;
  final bool hasLightBackground;
  final Color badgeBgColor;
  final Color badgeFgColor;
  final IconData fallbackIcon;
}

/// Каталог брендовых эмблем и пастельных цветов для предустановленных сетей.
abstract class BrandedStoreCatalog {
  BrandedStoreCatalog._();

  static const BrandedStoreSpec walmart = BrandedStoreSpec(
    canonicalKey: 'walmart',
    matchNames: {'walmart'},
    assetPath: 'lib/assets/images/walmart.png',
    backgroundColor: Color(0xFF0071DC),
    badgeBgColor: Color(0xFFE7F3F8),
    badgeFgColor: Color(0xFF337EA9),
    fallbackIcon: Icons.shopping_bag_rounded,
  );

  static const BrandedStoreSpec kroger = BrandedStoreSpec(
    canonicalKey: 'kroger',
    matchNames: {'kroger'},
    assetPath: 'lib/assets/images/Kroger.png',
    backgroundColor: Color(0xFF0C479D),
    badgeBgColor: Color(0xFFF4F0F7),
    badgeFgColor: Color(0xFF9065B0),
    fallbackIcon: Icons.shopping_cart_rounded,
  );

  static const BrandedStoreSpec target = BrandedStoreSpec(
    canonicalKey: 'target',
    matchNames: {'target'},
    assetPath: 'lib/assets/images/store_target.png',
    backgroundColor: Colors.white,
    hasLightBackground: true,
    badgeBgColor: Color(0xFFFDEBEC),
    badgeFgColor: Color(0xFFCC0000),
    fallbackIcon: Icons.adjust_rounded,
  );

  static const BrandedStoreSpec costco = BrandedStoreSpec(
    canonicalKey: 'costco',
    matchNames: {'costco'},
    assetPath: 'lib/assets/images/store_costco.png',
    backgroundColor: Colors.white,
    hasLightBackground: true,
    badgeBgColor: Color(0xFFE7F3F8),
    badgeFgColor: Color(0xFF005DAA),
    fallbackIcon: Icons.warehouse_rounded,
  );

  static const BrandedStoreSpec aldi = BrandedStoreSpec(
    canonicalKey: 'aldi',
    matchNames: {'aldi'},
    assetPath: 'lib/assets/images/store_aldi.png',
    backgroundColor: Color(0xFFFFC800),
    badgeBgColor: Color(0xFFE7F3F8),
    badgeFgColor: Color(0xFF003B8E),
    fallbackIcon: Icons.local_grocery_store_rounded,
  );

  static const BrandedStoreSpec publix = BrandedStoreSpec(
    canonicalKey: 'publix',
    matchNames: {'publix'},
    assetPath: 'lib/assets/images/store_publix.png',
    backgroundColor: Color(0xFF3F8F29),
    badgeBgColor: Color(0xFFEDF3EC),
    badgeFgColor: Color(0xFF3F8F29),
    fallbackIcon: Icons.shopping_basket_rounded,
  );

  static const BrandedStoreSpec safeway = BrandedStoreSpec(
    canonicalKey: 'safeway',
    matchNames: {'safeway'},
    assetPath: 'lib/assets/images/store_safeway.png',
    backgroundColor: Colors.white,
    hasLightBackground: true,
    badgeBgColor: Color(0xFFFDEBEC),
    badgeFgColor: Color(0xFFC91832),
    fallbackIcon: Icons.storefront_rounded,
  );

  static const BrandedStoreSpec magnit = BrandedStoreSpec(
    canonicalKey: 'magnit',
    matchNames: {'магнит', 'magnit'},
    assetPath: 'lib/assets/images/store_magnit.png',
    backgroundColor: Color(0xFFE31E24),
    badgeBgColor: Color(0xFFFDEBEC),
    badgeFgColor: Color(0xFFD44C47),
    fallbackIcon: Icons.storefront_rounded,
  );

  static const BrandedStoreSpec lenta = BrandedStoreSpec(
    canonicalKey: 'lenta',
    matchNames: {'лента', 'lenta'},
    assetPath: 'lib/assets/images/store_lenta.png',
    backgroundColor: Colors.white,
    hasLightBackground: true,
    badgeBgColor: Color(0xFFE7F3F8),
    badgeFgColor: Color(0xFF003B8E),
    fallbackIcon: Icons.wb_sunny_rounded,
  );

  static const BrandedStoreSpec vkusvill = BrandedStoreSpec(
    canonicalKey: 'vkusvill',
    matchNames: {'вкусвилл', 'vkusvill'},
    assetPath: 'lib/assets/images/store_vkusvill.png',
    backgroundColor: Color(0xFF2EA84A),
    badgeBgColor: Color(0xFFEDF3EC),
    badgeFgColor: Color(0xFF448361),
    fallbackIcon: Icons.eco_rounded,
  );

  static const BrandedStoreSpec auchan = BrandedStoreSpec(
    canonicalKey: 'auchan',
    matchNames: {'ашан', 'auchan'},
    assetPath: 'lib/assets/images/store_auchan.png',
    backgroundColor: Color(0xFFE2001A),
    hasLightBackground: false,
    badgeBgColor: Color(0xFFFDEBEC),
    badgeFgColor: Color(0xFFC1121F),
    fallbackIcon: Icons.local_grocery_store_rounded,
  );

  static const BrandedStoreSpec dixy = BrandedStoreSpec(
    canonicalKey: 'dixy',
    matchNames: {'дикси', 'dixy'},
    assetPath: 'lib/assets/images/store_dixy.png',
    backgroundColor: Colors.white,
    hasLightBackground: true,
    badgeBgColor: Color(0xFFFBF3DB),
    badgeFgColor: Color(0xFFD9730D),
    fallbackIcon: Icons.shopping_basket_rounded,
  );

  static const BrandedStoreSpec okey = BrandedStoreSpec(
    canonicalKey: 'okey',
    matchNames: {'окей', "о'кей", 'okey', "o'key"},
    assetPath: 'lib/assets/images/store_okey.png',
    backgroundColor: Colors.white,
    hasLightBackground: true,
    badgeBgColor: Color(0xFFFDEBEC),
    badgeFgColor: Color(0xFFD44C47),
    fallbackIcon: Icons.local_mall_rounded,
  );

  static const List<BrandedStoreSpec> all = [
    walmart,
    kroger,
    target,
    costco,
    aldi,
    publix,
    safeway,
    magnit,
    lenta,
    vkusvill,
    auchan,
    dixy,
    okey,
  ];

  static BrandedStoreSpec? findByName(String? storeName) {
    final clean = storeName?.trim().toLowerCase();
    if (clean == null || clean.isEmpty) return null;
    for (final spec in all) {
      if (spec.matchNames.contains(clean)) {
        return spec;
      }
    }
    return null;
  }

  static bool hasBrandedLogo(String? storeName) => findByName(storeName) != null;
}
