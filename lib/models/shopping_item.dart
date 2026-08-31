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
    this.authorAvatarIndex,
    this.imageUrl,
    required this.updatedAt,
  });

  final String id;

  /// Список, к которому относится товар.
  final String listId;

  /// Семья, к которой относится товар.
  final String familyId;

  /// Название товара.
  final String name;

  /// Бренд.
  final String? brand;

  /// Размер/объем/вес.
  final String? size;

  /// Количество.
  final int quantity;

  /// Ключ магазина.
  final String storeKey;

  /// Примерная цена.
  final double? estimatedPrice;

  /// Валюта.
  final String currency;

  /// Заметка.
  final String? note;

  /// Флаг покупки.
  final bool isDone;

  /// Имя/UID пользователя, который добавил товар.
  final String addedBy;

  /// Индекс иконки-аватара пользователя из профиля.
  final int? authorAvatarIndex;

  /// Ссылка на изображение или локальный путь к файлу.
  final String? imageUrl;

  /// Дата последнего обновления.
  final DateTime updatedAt;

  /// Удобный getter для UI.
  StoreKey get store => StoreKey.fromValue(storeKey);

  /// Примерная сумма по строке товара.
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
      authorAvatarIndex: (map['authorAvatarIndex'] as num?)?.toInt(),
      imageUrl: map['imageUrl'] as String?,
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
      'authorAvatarIndex': authorAvatarIndex,
      if (imageUrl != null) 'imageUrl': imageUrl,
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
    int? authorAvatarIndex,
    bool clearAuthorAvatarIndex = false,
    String? imageUrl,
    bool clearImageUrl = false,
    DateTime? updatedAt,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      brand: clearBrand ? null : (brand ?? this.brand),
      size: clearSize ? null : (size ?? this.size),
      quantity: quantity ?? this.quantity,
      storeKey: storeKey ?? this.storeKey,
      estimatedPrice: clearEstimatedPrice
          ? null
          : (estimatedPrice ?? this.estimatedPrice),
      currency: currency ?? this.currency,
      note: clearNote ? null : (note ?? this.note),
      isDone: isDone ?? this.isDone,
      addedBy: addedBy ?? this.addedBy,
      authorAvatarIndex: clearAuthorAvatarIndex
          ? null
          : (authorAvatarIndex ?? this.authorAvatarIndex),
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}