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

  final DateTime createdAt;
  final DateTime updatedAt;

  factory ShoppingList.fromMap(Map<String, dynamic> map) {
    return ShoppingList(
      id: map['id'] as String? ?? '',
      familyId: map['familyId'] as String? ?? '',
      name: map['name'] as String? ?? 'Shopping List',
      emoji: map['emoji'] as String? ?? '🛒',
      createdBy: map['createdBy'] as String? ?? '',
      isDone: map['isDone'] as bool? ?? false,
      isArchived: map['isArchived'] as bool? ?? false,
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
        createdAt,
        updatedAt,
      );
}