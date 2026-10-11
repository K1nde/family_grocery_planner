import 'package:flutter/material.dart';

/// Элемент каталога векторных иконок для списков покупок (в стиле Notion).
class ListIconItem {
  const ListIconItem({
    required this.id,
    required this.icon,
    required this.labelRu,
    required this.labelEn,
  });

  final String id;
  final IconData icon;
  final String labelRu;
  final String labelEn;

  String localizedLabel(String languageCode) =>
      languageCode.startsWith('ru') ? labelRu : labelEn;
}

/// Единый резолвер векторных иконок для списков покупок.
/// Поддерживает как новые идентификаторы векторных иконок, так и исторические эмодзи.
abstract class ListIconResolver {
  ListIconResolver._();

  static const List<ListIconItem> availableIcons = [
    ListIconItem(id: 'cart', icon: Icons.shopping_cart_outlined, labelRu: 'Корзина', labelEn: 'Cart'),
    ListIconItem(id: 'basket', icon: Icons.shopping_basket_outlined, labelRu: 'Маркет', labelEn: 'Basket'),
    ListIconItem(id: 'bag', icon: Icons.shopping_bag_outlined, labelRu: 'Пакет', labelEn: 'Bag'),
    ListIconItem(id: 'apple', icon: Icons.apple_rounded, labelRu: 'Фрукты', labelEn: 'Fruits'),
    ListIconItem(id: 'bread', icon: Icons.bakery_dining_outlined, labelRu: 'Выпечка', labelEn: 'Bakery'),
    ListIconItem(id: 'meat', icon: Icons.restaurant_outlined, labelRu: 'Еда', labelEn: 'Food'),
    ListIconItem(id: 'coffee', icon: Icons.local_cafe_outlined, labelRu: 'Кафе', labelEn: 'Cafe'),
    ListIconItem(id: 'pizza', icon: Icons.local_pizza_outlined, labelRu: 'Пицца', labelEn: 'Pizza'),
    ListIconItem(id: 'cake', icon: Icons.cake_outlined, labelRu: 'Праздник', labelEn: 'Cake'),
    ListIconItem(id: 'home', icon: Icons.home_outlined, labelRu: 'Дом', labelEn: 'Home'),
    ListIconItem(id: 'pharmacy', icon: Icons.medication_outlined, labelRu: 'Аптека', labelEn: 'Pharmacy'),
    ListIconItem(id: 'clean', icon: Icons.cleaning_services_outlined, labelRu: 'Быт', labelEn: 'Household'),
    ListIconItem(id: 'pets', icon: Icons.pets_outlined, labelRu: 'Питомцы', labelEn: 'Pets'),
    ListIconItem(id: 'gift', icon: Icons.card_giftcard_rounded, labelRu: 'Подарки', labelEn: 'Gifts'),
    ListIconItem(id: 'celebration', icon: Icons.celebration_outlined, labelRu: 'Вечеринка', labelEn: 'Party'),
    ListIconItem(id: 'eco', icon: Icons.eco_outlined, labelRu: 'Эко', labelEn: 'Eco'),
    ListIconItem(id: 'star', icon: Icons.star_outline_rounded, labelRu: 'Важное', labelEn: 'Favorite'),
    ListIconItem(id: 'list', icon: Icons.format_list_bulleted_rounded, labelRu: 'Список', labelEn: 'List'),
  ];

  static IconData resolve(String? key) {
    if (key == null || key.isEmpty) {
      return Icons.shopping_cart_outlined;
    }
    // Проверяем идентификаторы из каталога
    for (final item in availableIcons) {
      if (item.id == key) return item.icon;
    }
    // Обратная совместимость с историческими системными эмодзи
    switch (key.trim()) {
      case '🛒': return Icons.shopping_cart_outlined;
      case '🧺': return Icons.shopping_basket_outlined;
      case '🛍️': return Icons.shopping_bag_outlined;
      case '🍎':
      case '🍏': return Icons.apple_rounded;
      case '🥖':
      case '🍞': return Icons.bakery_dining_outlined;
      case '🥩':
      case '🍗': return Icons.restaurant_outlined;
      case '☕': return Icons.local_cafe_outlined;
      case '🍕': return Icons.local_pizza_outlined;
      case '🎂':
      case '🍰': return Icons.cake_outlined;
      case '🏠':
      case '🏡': return Icons.home_outlined;
      case '💊': return Icons.medication_outlined;
      case '🐶':
      case '🐱': return Icons.pets_outlined;
      case '🎁': return Icons.card_giftcard_rounded;
      case '🎉': return Icons.celebration_outlined;
      case '⭐': return Icons.star_outline_rounded;
      default: return Icons.shopping_cart_outlined;
    }
  }
}
