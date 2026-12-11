import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'product_icon_patterns.dart';

/// Категории продуктов питания и товаров со схематическими иконками.
enum ProductCategory {
  dairy,
  bakery,
  vegetables,
  fruits,
  meat,
  fish,
  beverages,
  coffeeTea,
  grocery,
  sweets,
  frozen,
  canned,
  sauces,
  household,
  baby,
  pets,
  pharmacy,
  other,
}

/// Информация о категории товара, включая схематическую иконку и цвет.
class ProductCategoryInfo {
  const ProductCategoryInfo({
    required this.category,
    required this.nameRu,
    required this.nameEn,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  final ProductCategory category;
  final String nameRu;
  final String nameEn;
  final FaIconData icon;
  final Color color;
  final Color backgroundColor;

  String localizedName(String languageCode) =>
      languageCode.startsWith('ru') ? nameRu : nameEn;

  ProductCategoryInfo copyWith({
    ProductCategory? category,
    String? nameRu,
    String? nameEn,
    FaIconData? icon,
    Color? color,
    Color? backgroundColor,
  }) {
    return ProductCategoryInfo(
      category: category ?? this.category,
      nameRu: nameRu ?? this.nameRu,
      nameEn: nameEn ?? this.nameEn,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      backgroundColor: backgroundColor ?? this.backgroundColor,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductCategoryInfo &&
          runtimeType == other.runtimeType &&
          category == other.category &&
          nameRu == other.nameRu &&
          nameEn == other.nameEn &&
          icon == other.icon &&
          color == other.color &&
          backgroundColor == other.backgroundColor;

  @override
  int get hashCode =>
      Object.hash(category, nameRu, nameEn, icon, color, backgroundColor);
}

/// Единый движок сопоставления текстового названия товара со схематической иконкой и категорией.
/// Включает базу из 200+ точных иконок для конкретных товаров с откатом к общим категориям.
abstract class ProductIconResolver {
  ProductIconResolver._();

  static const Map<ProductCategory, ProductCategoryInfo> _categories = {
    ProductCategory.dairy: ProductCategoryInfo(
      category: ProductCategory.dairy,
      nameRu: 'Молочные продукты',
      nameEn: 'Dairy',
      icon: FontAwesomeIcons.cheese,
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ProductCategory.bakery: ProductCategoryInfo(
      category: ProductCategory.bakery,
      nameRu: 'Хлеб и выпечка',
      nameEn: 'Bakery',
      icon: FontAwesomeIcons.breadSlice,
      color: Color(0xFFCB912F),
      backgroundColor: Color(0xFFFBF3DB),
    ),
    ProductCategory.vegetables: ProductCategoryInfo(
      category: ProductCategory.vegetables,
      nameRu: 'Овощи и зелень',
      nameEn: 'Vegetables',
      icon: FontAwesomeIcons.carrot,
      color: Color(0xFF448361),
      backgroundColor: Color(0xFFEDF3EC),
    ),
    ProductCategory.fruits: ProductCategoryInfo(
      category: ProductCategory.fruits,
      nameRu: 'Фрукты и ягоды',
      nameEn: 'Fruits & Berries',
      icon: FontAwesomeIcons.appleWhole,
      color: Color(0xFFD9730D),
      backgroundColor: Color(0xFFFAEBDD),
    ),
    ProductCategory.meat: ProductCategoryInfo(
      category: ProductCategory.meat,
      nameRu: 'Мясо и птица',
      nameEn: 'Meat & Poultry',
      icon: FontAwesomeIcons.drumstickBite,
      color: Color(0xFFD44C47),
      backgroundColor: Color(0xFFFDEBEC),
    ),
    ProductCategory.fish: ProductCategoryInfo(
      category: ProductCategory.fish,
      nameRu: 'Рыба и морепродукты',
      nameEn: 'Fish & Seafood',
      icon: FontAwesomeIcons.fish,
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ProductCategory.beverages: ProductCategoryInfo(
      category: ProductCategory.beverages,
      nameRu: 'Напитки',
      nameEn: 'Beverages',
      icon: FontAwesomeIcons.bottleWater,
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ProductCategory.coffeeTea: ProductCategoryInfo(
      category: ProductCategory.coffeeTea,
      nameRu: 'Чай и кофе',
      nameEn: 'Tea & Coffee',
      icon: FontAwesomeIcons.mugHot,
      color: Color(0xFF9F6B53),
      backgroundColor: Color(0xFFF4EEEE),
    ),
    ProductCategory.grocery: ProductCategoryInfo(
      category: ProductCategory.grocery,
      nameRu: 'Бакалея и крупы',
      nameEn: 'Grains & Pasta',
      icon: FontAwesomeIcons.bowlRice,
      color: Color(0xFFCB912F),
      backgroundColor: Color(0xFFFBF3DB),
    ),
    ProductCategory.sweets: ProductCategoryInfo(
      category: ProductCategory.sweets,
      nameRu: 'Сладости и снеки',
      nameEn: 'Sweets & Snacks',
      icon: FontAwesomeIcons.cookie,
      color: Color(0xFFC14C8A),
      backgroundColor: Color(0xFFF9F0F5),
    ),
    ProductCategory.frozen: ProductCategoryInfo(
      category: ProductCategory.frozen,
      nameRu: 'Заморозка',
      nameEn: 'Frozen Foods',
      icon: FontAwesomeIcons.snowflake,
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ProductCategory.canned: ProductCategoryInfo(
      category: ProductCategory.canned,
      nameRu: 'Консервы',
      nameEn: 'Canned Goods',
      icon: FontAwesomeIcons.boxArchive,
      color: Color(0xFF787774),
      backgroundColor: Color(0xFFF1F1EF),
    ),
    ProductCategory.sauces: ProductCategoryInfo(
      category: ProductCategory.sauces,
      nameRu: 'Соусы и специи',
      nameEn: 'Sauces & Spices',
      icon: FontAwesomeIcons.pepperHot,
      color: Color(0xFFD44C47),
      backgroundColor: Color(0xFFFDEBEC),
    ),
    ProductCategory.household: ProductCategoryInfo(
      category: ProductCategory.household,
      nameRu: 'Бытовая химия',
      nameEn: 'Household',
      icon: FontAwesomeIcons.pumpSoap,
      color: Color(0xFF9065B0),
      backgroundColor: Color(0xFFF4F0F7),
    ),
    ProductCategory.baby: ProductCategoryInfo(
      category: ProductCategory.baby,
      nameRu: 'Детские товары',
      nameEn: 'Baby',
      icon: FontAwesomeIcons.baby,
      color: Color(0xFF9065B0),
      backgroundColor: Color(0xFFF4F0F7),
    ),
    ProductCategory.pets: ProductCategoryInfo(
      category: ProductCategory.pets,
      nameRu: 'Зоотовары',
      nameEn: 'Pet Supplies',
      icon: FontAwesomeIcons.paw,
      color: Color(0xFF9F6B53),
      backgroundColor: Color(0xFFF4EEEE),
    ),
    ProductCategory.pharmacy: ProductCategoryInfo(
      category: ProductCategory.pharmacy,
      nameRu: 'Аптека и здоровье',
      nameEn: 'Pharmacy',
      icon: FontAwesomeIcons.pills,
      color: Color(0xFFD44C47),
      backgroundColor: Color(0xFFFDEBEC),
    ),
    ProductCategory.other: ProductCategoryInfo(
      category: ProductCategory.other,
      nameRu: 'Другое',
      nameEn: 'Other',
      icon: FontAwesomeIcons.basketShopping,
      color: Color(0xFF787774),
      backgroundColor: Color(0xFFF1F1EF),
    ),
  };


  static const int maxCacheSize = 500;
  static final Map<String, ProductCategoryInfo> _resolveCache = {};

  /// Количество записей в LRU-кэше иконок товаров (для тестов).
  @visibleForTesting
  static int get debugCacheLength => _resolveCache.length;

  /// Очищает LRU-кэш иконок товаров (для изоляции тестов).
  @visibleForTesting
  static void clearCache() => _resolveCache.clear();

  /// Проверяет наличие ключа в кэше без изменения порядка LRU (для тестов).
  @visibleForTesting
  static bool debugContainsCachedKey(String itemName) =>
      _resolveCache.containsKey(itemName.trim().toLowerCase());

  static ProductCategoryInfo _putCache(String key, ProductCategoryInfo value) {
    if (_resolveCache.containsKey(key)) {
      _resolveCache.remove(key);
    } else if (_resolveCache.length >= maxCacheSize) {
      _resolveCache.remove(_resolveCache.keys.first);
    }
    _resolveCache[key] = value;
    return value;
  }

  /// Определяет схематическую иконку и категорию товара по его названию.
  static ProductCategoryInfo resolve(String? itemName) {
    if (itemName == null || itemName.trim().isEmpty) {
      return _categories[ProductCategory.other]!;
    }

    final lower = itemName.trim().toLowerCase();
    final cached = _resolveCache[lower];
    if (cached != null) {
      // Обновляем позицию в LinkedHashMap для соблюдения LRU-порядка.
      _resolveCache.remove(lower);
      _resolveCache[lower] = cached;
      return cached;
    }

    // 1. Поиск в точечных правилах (200+ точных товаров)
    for (final pattern in productItemPatterns) {
      for (final keyword in pattern.keywords) {
        if (lower.contains(keyword)) {
          final baseCat = _categories[pattern.category]!;
          final result = ProductCategoryInfo(
            category: pattern.category,
            nameRu: baseCat.nameRu,
            nameEn: baseCat.nameEn,
            icon: pattern.icon,
            color: pattern.color ?? baseCat.color,
            backgroundColor: pattern.backgroundColor ?? baseCat.backgroundColor,
          );
          return _putCache(lower, result);
        }
      }
    }

    // 2. Поиск совпадений в общих категориях
    for (final pattern in productCategoryPatterns) {
      for (final keyword in pattern.keywords) {
        if (lower.contains(keyword)) {
          return _putCache(lower, _categories[pattern.category]!);
        }
      }
    }

    // 3. Если категория не найдена, возвращаем 'other' со схематической корзиной
    return _putCache(lower, _categories[ProductCategory.other]!);
  }

  /// Возвращает базовую информацию о категории по enum.
  static ProductCategoryInfo getInfo(ProductCategory category) {
    return _categories[category] ?? _categories[ProductCategory.other]!;
  }

  /// Все поддерживаемые категории
  static List<ProductCategoryInfo> get allCategories =>
      _categories.values.toList();
}
