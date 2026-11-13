import 'package:flutter/material.dart';

/// Элемент каталога векторных иконок для списков покупок (в стиле Notion).
class ListIconItem {
  const ListIconItem({
    required this.id,
    required this.icon,
    required this.labelRu,
    required this.labelEn,
    required this.color,
    required this.backgroundColor,
  });

  final String id;
  final IconData icon;
  final String labelRu;
  final String labelEn;
  final Color color;
  final Color backgroundColor;

  String localizedLabel(String languageCode) =>
      languageCode.startsWith('ru') ? labelRu : labelEn;
}

/// Единый резолвер векторных иконок и пастельной палитры для списков покупок.
/// Поддерживает как новые идентификаторы векторных иконок, так и исторические эмодзи.
abstract class ListIconResolver {
  ListIconResolver._();

  static const List<ListIconItem> availableIcons = [
    ListIconItem(
      id: 'cart',
      icon: Icons.shopping_cart_outlined,
      labelRu: 'Корзина',
      labelEn: 'Cart',
      color: Color(0xFF448361),
      backgroundColor: Color(0xFFEDF3EC),
    ),
    ListIconItem(
      id: 'basket',
      icon: Icons.shopping_basket_outlined,
      labelRu: 'Маркет',
      labelEn: 'Basket',
      color: Color(0xFF448361),
      backgroundColor: Color(0xFFEDF3EC),
    ),
    ListIconItem(
      id: 'bag',
      icon: Icons.shopping_bag_outlined,
      labelRu: 'Пакет',
      labelEn: 'Bag',
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ListIconItem(
      id: 'apple',
      icon: Icons.apple_rounded,
      labelRu: 'Фрукты',
      labelEn: 'Fruits',
      color: Color(0xFFD44C47),
      backgroundColor: Color(0xFFFDEBEC),
    ),
    ListIconItem(
      id: 'bread',
      icon: Icons.bakery_dining_outlined,
      labelRu: 'Выпечка',
      labelEn: 'Bakery',
      color: Color(0xFFCB912F),
      backgroundColor: Color(0xFFFBF3DB),
    ),
    ListIconItem(
      id: 'meat',
      icon: Icons.restaurant_outlined,
      labelRu: 'Еда',
      labelEn: 'Food',
      color: Color(0xFFD9730D),
      backgroundColor: Color(0xFFFAEBDD),
    ),
    ListIconItem(
      id: 'coffee',
      icon: Icons.local_cafe_outlined,
      labelRu: 'Кафе',
      labelEn: 'Cafe',
      color: Color(0xFF9F6B53),
      backgroundColor: Color(0xFFF4EEEE),
    ),
    ListIconItem(
      id: 'pizza',
      icon: Icons.local_pizza_outlined,
      labelRu: 'Пицца',
      labelEn: 'Pizza',
      color: Color(0xFFD9730D),
      backgroundColor: Color(0xFFFAEBDD),
    ),
    ListIconItem(
      id: 'cake',
      icon: Icons.cake_outlined,
      labelRu: 'Праздник',
      labelEn: 'Cake',
      color: Color(0xFFC14C8A),
      backgroundColor: Color(0xFFF9F0F5),
    ),
    ListIconItem(
      id: 'home',
      icon: Icons.home_outlined,
      labelRu: 'Дом',
      labelEn: 'Home',
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ListIconItem(
      id: 'pharmacy',
      icon: Icons.medication_outlined,
      labelRu: 'Аптека',
      labelEn: 'Pharmacy',
      color: Color(0xFFD44C47),
      backgroundColor: Color(0xFFFDEBEC),
    ),
    ListIconItem(
      id: 'clean',
      icon: Icons.cleaning_services_outlined,
      labelRu: 'Быт',
      labelEn: 'Household',
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ListIconItem(
      id: 'pets',
      icon: Icons.pets_outlined,
      labelRu: 'Питомцы',
      labelEn: 'Pets',
      color: Color(0xFF9F6B53),
      backgroundColor: Color(0xFFF4EEEE),
    ),
    ListIconItem(
      id: 'gift',
      icon: Icons.card_giftcard_rounded,
      labelRu: 'Подарки',
      labelEn: 'Gifts',
      color: Color(0xFFC14C8A),
      backgroundColor: Color(0xFFF9F0F5),
    ),
    ListIconItem(
      id: 'celebration',
      icon: Icons.celebration_outlined,
      labelRu: 'Вечеринка',
      labelEn: 'Party',
      color: Color(0xFF9065B0),
      backgroundColor: Color(0xFFF4F0F7),
    ),
    ListIconItem(
      id: 'eco',
      icon: Icons.eco_outlined,
      labelRu: 'Эко',
      labelEn: 'Eco',
      color: Color(0xFF448361),
      backgroundColor: Color(0xFFEDF3EC),
    ),
    ListIconItem(
      id: 'star',
      icon: Icons.star_outline_rounded,
      labelRu: 'Важное',
      labelEn: 'Favorite',
      color: Color(0xFFCB912F),
      backgroundColor: Color(0xFFFBF3DB),
    ),
    ListIconItem(
      id: 'list',
      icon: Icons.format_list_bulleted_rounded,
      labelRu: 'Список',
      labelEn: 'List',
      color: Color(0xFF787774),
      backgroundColor: Color(0xFFF1F1EF),
    ),
  ];

  static final Map<String, ListIconItem> _cache = {};

  static ListIconItem resolveItem(String? key) {
    if (key == null || key.isEmpty) {
      return availableIcons.first;
    }
    final cached = _cache[key];
    if (cached != null) return cached;

    for (final item in availableIcons) {
      if (item.id == key) {
        _cache[key] = item;
        return item;
      }
    }
    final mappedId = switch (key.trim()) {
      '🛒' => 'cart',
      '🧺' => 'basket',
      '🛍️' => 'bag',
      '🍎' || '🍏' => 'apple',
      '🥖' || '🍞' => 'bread',
      '🥩' || '🍗' => 'meat',
      '☕' => 'coffee',
      '🍕' => 'pizza',
      '🎂' || '🍰' => 'cake',
      '🏠' || '🏡' => 'home',
      '💊' => 'pharmacy',
      '🐶' || '🐱' => 'pets',
      '🎁' => 'gift',
      '🎉' => 'celebration',
      '⭐' => 'star',
      _ => 'cart',
    };
    for (final item in availableIcons) {
      if (item.id == mappedId) {
        _cache[key] = item;
        return item;
      }
    }
    final fallback = availableIcons.first;
    _cache[key] = fallback;
    return fallback;
  }

  static IconData resolve(String? key) => resolveItem(key).icon;

  static Color resolveColor(String? key) => resolveItem(key).color;

  static Color resolveBackgroundColor(String? key) =>
      resolveItem(key).backgroundColor;
}
