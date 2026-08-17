import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_date.dart';
import 'store_key.dart';

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.listId,
    required this.familyId,
    required this.name,
    this.brand,
    this.size,
    this.quantity = 1,
    required this.storeKey,
    this.estimatedPrice,
    this.currency = 'USD',
    this.note,
    this.isDone = false,
    required this.addedBy,
    required this.updatedAt,
  });

  final String id;

  /// Список, к которому относится товар.
  final String listId;

  /// Семья, к которой относится товар.
  ///
  /// Поле удобно хранить денормализованно,
  /// чтобы упрощать security rules и запросы.
  final String familyId;

  /// Название товара.
  ///
  /// Пример:
  /// "Milk"
  final String name;

  /// Бренд.
  ///
  /// Пример:
  /// "Horizon"
  final String? brand;

  /// Размер/объем/вес.
  ///
  /// Пример:
  /// "1 gal"
  /// "2 lb bag"
  final String? size;

  /// Количество.
  ///
  /// Минимальное значение в UI должно быть 1.
  final int quantity;

  /// Ключ магазина.
  ///
  /// Хранится как строка из [StoreKey]:
  /// - "walmart"
  /// - "kroger"
  /// - "other"
  final String storeKey;

  /// Примерная цена.
  ///
  /// Для MVP используем double.
  /// Если позже захочется более строгой точности,
  /// лучше перевести в estimatedPriceCents: int.
  final double? estimatedPrice;

  /// Валюта.
  ///
  /// В MVP рынок US, поэтому дефолт USD.
  final String currency;

  /// Заметка.
  ///
  /// Пример:
  /// "2% milk"
  final String? note;

  /// Флаг покупки.
  ///
  /// false -> Planned
  /// true  -> Purchased
  final bool isDone;

  /// UID пользователя, который добавил товар.
  final String addedBy;

  /// Дата последнего обновления.
  ///
  /// В репозитории при записи лучше использовать
  /// FieldValue.serverTimestamp() вместо локального времени.
  final DateTime updatedAt;

  /// Удобный getter для UI.
  StoreKey get store => StoreKey.fromValue(storeKey);

  /// Примерная сумма по строке товара.
  ///
  /// Если цена не указана, возвращает 0.
  double get estimatedTotal {
    final price = estimatedPrice;
    if (price == null) return 0;
    return price * quantity;
  }

  factory ShoppingItem.fromMap(Map<String, dynamic> map) {
    return ShoppingItem(
      id: map['id'] as String? ?? '',
      listId: map['listId'] as String? ?? '',
      familyId: map['familyId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      brand: map['brand'] as String?,
      size: map['size'] as String?,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      storeKey: map['storeKey'] as String? ?? StoreKey.other.value,
      estimatedPrice: (map['estimatedPrice'] as num?)?.toDouble(),
      currency: map['currency'] as String? ?? 'USD',
      note: map['note'] as String?,
      isDone: map['isDone'] as bool? ?? false,
      addedBy: map['addedBy'] as String? ?? '',
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'listId': listId,
      'familyId': familyId,
      'name': name,
      'brand': brand,
      'size': size,
      'quantity': quantity,
      'storeKey': storeKey,
      'estimatedPrice': estimatedPrice,
      'currency': currency,
      'note': note,
      'isDone': isDone,
      'addedBy': addedBy,
      'updatedAt': toFirestoreDate(updatedAt),
    };
  }

  ShoppingItem copyWith({
    String? id,
    String? listId,
    String? familyId,
    String? name,
    String? brand,
    bool clearBrand = false,
    String? size,
    bool clearSize = false,
    int? quantity,
    String? storeKey,
    double? estimatedPrice,
    bool clearEstimatedPrice = false,
    String? currency,
    String? note,
    bool clearNote = false,
    bool? isDone,
    String? addedBy,
    DateTime? updatedAt,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      brand: clearBrand ? null : brand ?? this.brand,
      size: clearSize ? null : size ?? this.size,
      quantity: quantity ?? this.quantity,
      storeKey: storeKey ?? this.storeKey,
      estimatedPrice: clearEstimatedPrice
          ? null
          : estimatedPrice ?? this.estimatedPrice,
      currency: currency ?? this.currency,
      note: clearNote ? null : note ?? this.note,
      isDone: isDone ?? this.isDone,
      addedBy: addedBy ?? this.addedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}