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
    // Ряд 1 — Продукты и напитки (7)
    ListIconItem(
      id: 'cart',
      icon: Icons.shopping_cart_outlined,
      labelRu: 'Продукты',
      labelEn: 'Groceries',
      color: Color(0xFF448361),
      backgroundColor: Color(0xFFEDF3EC),
    ),
    ListIconItem(
      id: 'eco',
      icon: Icons.eco_outlined,
      labelRu: 'Овощи и эко',
      labelEn: 'Fresh & Eco',
      color: Color(0xFF7A8B3C),
      backgroundColor: Color(0xFFF2F4E8),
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
      labelEn: 'Meals',
      color: Color(0xFFD9730D),
      backgroundColor: Color(0xFFFAEBDD),
    ),
    ListIconItem(
      id: 'coffee',
      icon: Icons.local_cafe_outlined,
      labelRu: 'Кофе и чай',
      labelEn: 'Coffee',
      color: Color(0xFF9F6B53),
      backgroundColor: Color(0xFFF4EEEE),
    ),
    ListIconItem(
      id: 'bbq',
      icon: Icons.outdoor_grill_outlined,
      labelRu: 'Пикник',
      labelEn: 'BBQ',
      color: Color(0xFFD44C47),
      backgroundColor: Color(0xFFFDEBEC),
    ),
    ListIconItem(
      id: 'drinks',
      icon: Icons.wine_bar_outlined,
      labelRu: 'Напитки',
      labelEn: 'Drinks',
      color: Color(0xFF9E475B),
      backgroundColor: Color(0xFFF8EEF0),
    ),
    // Ряд 2 — Дом, уход и семья (7)
    ListIconItem(
      id: 'home',
      icon: Icons.home_outlined,
      labelRu: 'Дом',
      labelEn: 'Home',
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ListIconItem(
      id: 'clean',
      icon: Icons.cleaning_services_outlined,
      labelRu: 'Быт',
      labelEn: 'Household',
      color: Color(0xFF2F8583),
      backgroundColor: Color(0xFFE9F4F3),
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
      id: 'kids',
      icon: Icons.child_friendly_outlined,
      labelRu: 'Дети',
      labelEn: 'Kids',
      color: Color(0xFFC14C8A),
      backgroundColor: Color(0xFFF9F0F5),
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
      id: 'garden',
      icon: Icons.yard_outlined,
      labelRu: 'Сад и дача',
      labelEn: 'Garden',
      color: Color(0xFF448361),
      backgroundColor: Color(0xFFEDF3EC),
    ),
    ListIconItem(
      id: 'tools',
      icon: Icons.handyman_outlined,
      labelRu: 'Ремонт',
      labelEn: 'DIY',
      color: Color(0xFF787774),
      backgroundColor: Color(0xFFF1F1EF),
    ),
    // Ряд 3 — События, стиль жизни и планы (7)
    ListIconItem(
      id: 'cake',
      icon: Icons.cake_outlined,
      labelRu: 'Праздник',
      labelEn: 'Birthday',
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
      id: 'gift',
      icon: Icons.card_giftcard_outlined,
      labelRu: 'Подарки',
      labelEn: 'Gifts',
      color: Color(0xFF9E475B),
      backgroundColor: Color(0xFFF8EEF0),
    ),
    ListIconItem(
      id: 'clothes',
      icon: Icons.checkroom_outlined,
      labelRu: 'Одежда',
      labelEn: 'Clothes',
      color: Color(0xFF5468A8),
      backgroundColor: Color(0xFFEEF0F8),
    ),
    ListIconItem(
      id: 'travel',
      icon: Icons.luggage_outlined,
      labelRu: 'Поездка',
      labelEn: 'Travel',
      color: Color(0xFF337EA9),
      backgroundColor: Color(0xFFE7F3F8),
    ),
    ListIconItem(
      id: 'car',
      icon: Icons.directions_car_outlined,
      labelRu: 'Авто',
      labelEn: 'Car',
      color: Color(0xFF37352F),
      backgroundColor: Color(0xFFEFEFED),
    ),
    ListIconItem(
      id: 'star',
      icon: Icons.star_outline_rounded,
      labelRu: 'Важное',
      labelEn: 'Important',
      color: Color(0xFFCB912F),
      backgroundColor: Color(0xFFFBF3DB),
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
      'apple' || '🍎' || '🍏' => 'eco',
      'pizza' || '🍕' || '🥩' || '🍗' => 'meat',
      'basket' || '🧺' || 'bag' || '🛍️' || 'list' || '🛒' => 'cart',
      '🥖' || '🍞' => 'bread',
      '☕' => 'coffee',
      '🍖' || '🔥' => 'bbq',
      '🍷' || '🥂' => 'drinks',
      '🎂' || '🍰' => 'cake',
      '🏠' || '🏡' => 'home',
      '💊' => 'pharmacy',
      '👶' || '🧸' => 'kids',
      '🐶' || '🐱' => 'pets',
      '🌱' || '🌿' || '🪴' => 'garden',
      '🔧' || '🛠️' => 'tools',
      '👗' || '👕' => 'clothes',
      '✈️' || '🧳' => 'travel',
      '🚗' => 'car',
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
