import 'package:flutter/material.dart';

import '../../../features/items/models/store_type.dart';

/// Каталог доступных встроенных иконок для магазинов.
class StoreIcons {
  /// 14 основных отличительных ключей категорий магазинов для пикера.
  static const List<String> pickerKeys = [
    'storefront', // Магазин у дома / витрина
    'shopping_cart', // Супермаркет / гипермаркет
    'warehouse', // Оптовый / склад-клуб / дискаунтер
    'delivery', // Доставка / маркетплейс
    'eco', // Фермерский / эко / овощи и фрукты
    'bakery', // Пекарня / кондитерская
    'restaurant', // Кулинария / гастроном / мясная
    'cafe', // Кофейня / чай и кофе
    'liquor', // Напитки / винотека
    'pharmacy', // Аптека / здоровье
    'pets', // Зоомагазин
    'hardware', // Строймаркет / хозтовары / ремонт
    'home_goods', // Дом / мебель / декор
    'mall', // Универмаг / одежда / ТЦ
  ];

  static const Map<String, IconData> all = {
    // 14 активных иконок пикера
    'storefront': Icons.storefront_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'warehouse': Icons.warehouse_rounded,
    'delivery': Icons.local_shipping_rounded,
    'eco': Icons.eco_rounded,
    'bakery': Icons.bakery_dining_rounded,
    'restaurant': Icons.restaurant_rounded,
    'cafe': Icons.local_cafe_rounded,
    'liquor': Icons.liquor_rounded,
    'pharmacy': Icons.local_pharmacy_rounded,
    'pets': Icons.pets_rounded,
    'hardware': Icons.handyman_rounded,
    'home_goods': Icons.chair_rounded,
    'mall': Icons.local_mall_rounded,
    // Устаревшие ключи и алиасы для обратной совместимости
    'shopping_bag': Icons.shopping_bag_rounded,
    'local_grocery': Icons.local_grocery_store_rounded,
    'local_grocery_store': Icons.local_grocery_store_rounded,
    'shopping_basket': Icons.shopping_basket_rounded,
    'local_mall': Icons.local_mall_rounded,
    'local_convenience_store': Icons.local_convenience_store_rounded,
    'local_pharmacy': Icons.local_pharmacy_rounded,
    'bakery_dining': Icons.bakery_dining_rounded,
    'store': Icons.store_rounded,
    'apple': Icons.apple_rounded,
    'drink': Icons.local_drink_rounded,
    'bolt': Icons.bolt_rounded,
    'star': Icons.star_rounded,
    'favorite': Icons.favorite_rounded,
    'offer': Icons.local_offer_rounded,
  };

  /// Приводит сохранённый ключ (включая устаревшие алиасы) к актуальному ключу пикера.
  static String resolvePickerKey(String? name) {
    if (name != null && pickerKeys.contains(name)) {
      return name;
    }
    return switch (name) {
      'local_pharmacy' => 'pharmacy',
      'bakery_dining' => 'bakery',
      'local_mall' || 'shopping_bag' => 'mall',
      'local_grocery' ||
      'local_grocery_store' ||
      'shopping_basket' =>
        'shopping_cart',
      'drink' => 'liquor',
      'apple' => 'eco',
      'local_convenience_store' || 'store' => 'storefront',
      _ => 'storefront',
    };
  }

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
    final inferredStoreType = switch (lowerName) {
      'walmart' => StoreType.walmart,
      'kroger' => StoreType.kroger,
      _ => StoreType.other,
    };
    final normalizedAliases = aliases
        .map((a) => a.trim().toLowerCase())
        .where((a) => a.isNotEmpty && a != lowerName)
        .toSet()
        .toList();
    return AppStore(
      id: cleanId,
      name: cleanName,
      isCustom: true,
      storeType: inferredStoreType,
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
