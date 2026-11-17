import 'package:flutter/material.dart';

import '../../../features/items/models/store_type.dart';

/// Каталог доступных встроенных иконок для магазинов
class StoreIcons {
  static const Map<String, IconData> all = {
    'storefront': Icons.storefront_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'local_grocery': Icons.local_grocery_store_rounded,
    'eco': Icons.eco_rounded,
    'apple': Icons.apple_rounded,
    'bakery': Icons.bakery_dining_rounded,
    'cafe': Icons.local_cafe_rounded,
    'restaurant': Icons.restaurant_rounded,
    'pharmacy': Icons.local_pharmacy_rounded,
    'drink': Icons.local_drink_rounded,
    'warehouse': Icons.warehouse_rounded,
    'bolt': Icons.bolt_rounded,
    'star': Icons.star_rounded,
    'favorite': Icons.favorite_rounded,
    'offer': Icons.local_offer_rounded,
  };

  static IconData getIcon(String? name) {
    if (name == null || !all.containsKey(name)) {
      return Icons.storefront_rounded;
    }
    return all[name]!;
  }
}

/// Модель магазина приложения (стандартного или созданного пользователем).
class AppStore {
  const AppStore({
    required this.id,
    required this.name,
    this.isCustom = false,
    this.storeType,
    this.iconName,
    this.customImagePath,
    this.colorValue,
    this.aliases = const [],
  });

  /// Уникальный идентификатор/ключ магазина (например, 'walmart', 'kroger', 'other', 'Costco').
  final String id;

  /// Отображаемое название магазина.
  final String name;

  /// Является ли магазин кастомным (созданным пользователем).
  final bool isCustom;

  /// Стандартный тип магазина, если применимо.
  final StoreType? storeType;

  /// Имя встроенной иконки из [StoreIcons.all].
  final String? iconName;

  /// Путь к файлу из галереи или URL изображения.
  final String? customImagePath;

  /// Цвет бейджа для кастомного магазина (ARGB int).
  final int? colorValue;

  /// Предыдущие названия магазина (в нижнем регистре), накопленные при переименовании.
  final List<String> aliases;

  Color? get color => colorValue != null ? Color(colorValue!) : null;

  IconData get iconData => StoreIcons.getIcon(iconName);

  bool get hasCustomImage =>
      customImagePath != null && customImagePath!.trim().isNotEmpty;

  /// Стандартные предустановленные магазины
  static const AppStore walmart = AppStore(
    id: 'walmart',
    name: 'Walmart',
    isCustom: false,
    storeType: StoreType.walmart,
    iconName: 'storefront',
  );

  static const AppStore kroger = AppStore(
    id: 'kroger',
    name: 'Kroger',
    isCustom: false,
    storeType: StoreType.kroger,
    iconName: 'storefront',
  );

  static const AppStore other = AppStore(
    id: 'other',
    name: 'Other',
    isCustom: false,
    storeType: StoreType.other,
    iconName: 'storefront',
  );

  static const List<AppStore> defaultStores = [
    walmart,
    kroger,
  ];

  factory AppStore.custom(
    String name, {
    String? id,
    String? iconName,
    String? customImagePath,
    int? colorValue,
    List<String> aliases = const [],
  }) {
    final cleanName = name.trim();
    final cleanId =
        (id != null && id.trim().isNotEmpty) ? id.trim() : cleanName;
    final lowerName = cleanName.toLowerCase();
    final normalizedAliases = aliases
        .map((a) => a.trim().toLowerCase())
        .where((a) => a.isNotEmpty && a != lowerName)
        .toSet()
        .toList();
    return AppStore(
      id: cleanId,
      name: cleanName,
      isCustom: true,
      storeType: StoreType.other,
      iconName: iconName ?? 'storefront',
      customImagePath: customImagePath,
      colorValue: colorValue,
      aliases: normalizedAliases,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'isCustom': isCustom,
      if (iconName != null) 'iconName': iconName,
      if (customImagePath != null) 'customImagePath': customImagePath,
      if (colorValue != null) 'colorValue': colorValue,
      if (aliases.isNotEmpty) 'aliases': aliases,
    };
  }

  factory AppStore.fromMap(Map<String, dynamic> map) {
    final id = map['id'] as String? ?? '';
    final name = map['name'] as String? ?? id;
    final isCustom = map['isCustom'] as bool? ?? true;
    final iconName = map['iconName'] as String?;
    final customImagePath = map['customImagePath'] as String?;
    final colorValue = map['colorValue'] as int?;
    final rawAliases = map['aliases'];
    final aliases = rawAliases is List
        ? rawAliases.map((e) => e.toString()).toList()
        : const <String>[];

    if (!isCustom) {
      if (id == 'walmart') return walmart;
      if (id == 'kroger') return kroger;
      if (id == 'other') return other;
    }

    return AppStore.custom(
      name,
      id: id.isNotEmpty ? id : name,
      iconName: iconName,
      customImagePath: customImagePath,
      colorValue: colorValue,
      aliases: aliases,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppStore &&
          runtimeType == other.runtimeType &&
          id.toLowerCase() == other.id.toLowerCase();

  @override
  int get hashCode => id.toLowerCase().hashCode;
}
