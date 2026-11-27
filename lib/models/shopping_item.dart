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
    this.tagId,
    this.tagName,
    this.tagColor,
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

  /// Идентификатор выбранного тега.
  final String? tagId;

  /// Название тега (до 10 символов).
  final String? tagName;

  /// Цвет тега в формате ARGB int.
  final int? tagColor;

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
      tagId: map['tagId'] as String?,
      tagName: map['tagName'] as String?,
      tagColor: (map['tagColor'] as num?)?.toInt(),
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
      if (tagId != null) 'tagId': tagId,
      if (tagName != null) 'tagName': tagName,
      if (tagColor != null) 'tagColor': tagColor,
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
    String? tagId,
    String? tagName,
    int? tagColor,
    bool clearTag = false,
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
      tagId: clearTag ? null : (tagId ?? this.tagId),
      tagName: clearTag ? null : (tagName ?? this.tagName),
      tagColor: clearTag ? null : (tagColor ?? this.tagColor),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShoppingItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          listId == other.listId &&
          familyId == other.familyId &&
          name == other.name &&
          brand == other.brand &&
          size == other.size &&
          quantity == other.quantity &&
          storeKey == other.storeKey &&
          estimatedPrice == other.estimatedPrice &&
          currency == other.currency &&
          note == other.note &&
          isDone == other.isDone &&
          addedBy == other.addedBy &&
          authorAvatarIndex == other.authorAvatarIndex &&
          imageUrl == other.imageUrl &&
          tagId == other.tagId &&
          tagName == other.tagName &&
          tagColor == other.tagColor &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
        id,
        listId,
        familyId,
        name,
        brand,
        size,
        quantity,
        storeKey,
        estimatedPrice,
        currency,
        note,
        isDone,
        addedBy,
        authorAvatarIndex,
        imageUrl,
        tagId,
        tagName,
        tagColor,
        updatedAt,
      );
}