import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_date.dart';

class ShoppingList {
  const ShoppingList({
    required this.id,
    required this.familyId,
    required this.name,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Семья, к которой относится список.
  final String familyId;

  /// Название списка.
  ///
  /// В MVP можно всегда использовать один список на семью,
  /// поэтому название может быть "Shopping List".
  final String name;

  /// UID пользователя, который создал список.
  final String createdBy;

  final DateTime createdAt;
  final DateTime updatedAt;

  factory ShoppingList.fromMap(Map<String, dynamic> map) {
    return ShoppingList(
      id: map['id'] as String? ?? '',
      familyId: map['familyId'] as String? ?? '',
      name: map['name'] as String? ?? 'Shopping List',
      createdBy: map['createdBy'] as String? ?? '',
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
      'createdAt': toFirestoreDate(createdAt),
      'updatedAt': toFirestoreDate(updatedAt),
    };
  }

  ShoppingList copyWith({
    String? id,
    String? familyId,
    String? name,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShoppingList(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      name: name ?? this.name,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}