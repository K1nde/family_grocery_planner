import 'firestore_date.dart';

class ShoppingList {
  const ShoppingList({
    required this.id,
    required this.familyId,
    required this.name,
    required this.createdBy,
    this.isDone = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Семья, к которой относится список.
  final String familyId;

  /// Название списка.
  final String name;

  /// UID пользователя, создавшего список.
  final String createdBy;

  /// Статус списка (куплен / активен).
  final bool isDone;

  final DateTime createdAt;
  final DateTime updatedAt;

  factory ShoppingList.fromMap(Map<String, dynamic> map) {
    return ShoppingList(
      id: map['id'] as String? ?? '',
      familyId: map['familyId'] as String? ?? '',
      name: map['name'] as String? ?? 'Shopping List',
      createdBy: map['createdBy'] as String? ?? '',
      isDone: map['isDone'] as bool? ?? false,
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'familyId': familyId,
      'name': name,
      'createdBy': createdBy,
      'isDone': isDone,
      'createdAt': toFirestoreDate(createdAt),
      'updatedAt': toFirestoreDate(updatedAt),
    };
  }

  ShoppingList copyWith({
    String? id,
    String? familyId,
    String? name,
    String? createdBy,
    bool? isDone,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShoppingList(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      createdBy: createdBy ?? this.createdBy,
      isDone: isDone ?? this.isDone,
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
          createdBy == other.createdBy &&
          isDone == other.isDone &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(id, familyId, name, createdBy, isDone, createdAt, updatedAt);
}