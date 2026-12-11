import 'package:flutter/foundation.dart' show listEquals;

import 'firestore_date.dart';

class ShoppingList {
  static const int maxNameLength = 24;

  const ShoppingList({
    required this.id,
    required this.familyId,
    required this.name,
    this.emoji = '🛒',
    required this.createdBy,
    this.isDone = false,
    this.isArchived = false,
    this.totalItems,
    this.purchasedItems,
    this.totalCost,
    this.authorAvatarIndices,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Семья, к которой относится список.
  final String familyId;

  /// Название списка.
  final String name;

  /// Эмодзи-аватар списка.
  final String emoji;

  /// UID пользователя, создавшего список.
  final String createdBy;

  /// Статус списка (куплен / активен).
  final bool isDone;

  /// Помещён ли список в архив.
  final bool isArchived;

  /// Денормализованное общее число товаров в списке (если синхронизировано).
  final int? totalItems;

  /// Денормализованное число купленных товаров в списке (если синхронизировано).
  final int? purchasedItems;

  /// Денормализованная общая сумма товаров в списке (если синхронизировано).
  final double? totalCost;

  /// Денормализованный список уникальных аватаров авторов товаров.
  final List<int>? authorAvatarIndices;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Возвращает `true`, если в документе списка сохранены актуальные счётчики.
  bool get hasStoredSummary => totalItems != null && purchasedItems != null;

  factory ShoppingList.fromMap(Map<String, dynamic> map) {
    final rawAvatars = map['authorAvatarIndices'];
    List<int>? parsedAvatars;
    if (rawAvatars is List) {
      parsedAvatars = rawAvatars
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(growable: false);
    }

    return ShoppingList(
      id: map['id'] as String? ?? '',
      familyId: map['familyId'] as String? ?? '',
      name: map['name'] as String? ?? 'Shopping List',
      emoji: map['emoji'] as String? ?? '🛒',
      createdBy: map['createdBy'] as String? ?? '',
      isDone: map['isDone'] as bool? ?? false,
      isArchived: map['isArchived'] as bool? ?? false,
      totalItems: (map['totalItems'] as num?)?.toInt(),
      purchasedItems: (map['purchasedItems'] as num?)?.toInt(),
      totalCost: (map['totalCost'] as num?)?.toDouble(),
      authorAvatarIndices: parsedAvatars,
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'familyId': familyId,
      'name': name,
      'emoji': emoji,
      'createdBy': createdBy,
      'isDone': isDone,
      'isArchived': isArchived,
      if (totalItems != null) 'totalItems': totalItems,
      if (purchasedItems != null) 'purchasedItems': purchasedItems,
      if (totalCost != null) 'totalCost': totalCost,
      if (authorAvatarIndices != null)
        'authorAvatarIndices': authorAvatarIndices,
      'createdAt': toFirestoreDate(createdAt),
      'updatedAt': toFirestoreDate(updatedAt),
    };
  }

  ShoppingList copyWith({
    String? id,
    String? familyId,
    String? name,
    String? emoji,
    String? createdBy,
    bool? isDone,
    bool? isArchived,
    int? totalItems,
    int? purchasedItems,
    double? totalCost,
    List<int>? authorAvatarIndices,
    bool clearSummary = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShoppingList(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      createdBy: createdBy ?? this.createdBy,
      isDone: isDone ?? this.isDone,
      isArchived: isArchived ?? this.isArchived,
      totalItems: clearSummary ? null : (totalItems ?? this.totalItems),
      purchasedItems:
          clearSummary ? null : (purchasedItems ?? this.purchasedItems),
      totalCost: clearSummary ? null : (totalCost ?? this.totalCost),
      authorAvatarIndices: clearSummary
          ? null
          : (authorAvatarIndices ?? this.authorAvatarIndices),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShoppingList &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          familyId == other.familyId &&
          name == other.name &&
          emoji == other.emoji &&
          createdBy == other.createdBy &&
          isDone == other.isDone &&
          isArchived == other.isArchived &&
          totalItems == other.totalItems &&
          purchasedItems == other.purchasedItems &&
          totalCost == other.totalCost &&
          listEquals(authorAvatarIndices, other.authorAvatarIndices) &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
        id,
        familyId,
        name,
        emoji,
        createdBy,
        isDone,
        isArchived,
        totalItems,
        purchasedItems,
        totalCost,
        authorAvatarIndices == null
            ? null
            : Object.hashAll(authorAvatarIndices!),
        createdAt,
        updatedAt,
      );
}