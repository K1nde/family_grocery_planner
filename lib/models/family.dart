import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_date.dart';

class Family {
  const Family({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    this.inviteCode,
    required this.primaryListId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Название семьи.
  ///
  /// Примеры:
  /// - "Smith Family"
  /// - "My Family"
  final String name;

  /// UID владельца семьи.
  final String ownerId;

  /// UID всех участников семьи.
  ///
  /// Владелец также должен находиться в этом списке.
  final List<String> memberIds;

  /// Активный invite code.
  ///
  /// Для MVP можно хранить прямо в Family.
  /// При необходимости позже можно вынести в отдельную коллекцию invite_codes.
  final String? inviteCode;

  /// ID основного списка покупок.
  ///
  /// В MVP один список на семью.
  /// Часто удобно делать primaryListId == familyId.
  final String primaryListId;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool isMember(String uid) {
    return memberIds.contains(uid);
  }

  bool isOwner(String uid) {
    return ownerId == uid;
  }

  factory Family.fromMap(Map<String, dynamic> map) {
    final id = map['id'] as String? ?? '';

    return Family(
      id: id,
      name: map['name'] as String? ?? 'My Family',
      ownerId: map['ownerId'] as String? ?? '',
      memberIds: (map['memberIds'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      inviteCode: map['inviteCode'] as String?,
      primaryListId: map['primaryListId'] as String? ?? id,
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'ownerId': ownerId,
      'memberIds': memberIds,
      'inviteCode': inviteCode,
      'primaryListId': primaryListId,
      'createdAt': toFirestoreDate(createdAt),
      'updatedAt': toFirestoreDate(updatedAt),
    };
  }

  Family copyWith({
    String? id,
    String? name,
    String? ownerId,
    List<String>? memberIds,
    String? inviteCode,
    bool clearInviteCode = false,
    String? primaryListId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Family(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      memberIds: memberIds ?? this.memberIds,
      inviteCode: clearInviteCode ? null : inviteCode ?? this.inviteCode,
      primaryListId: primaryListId ?? this.primaryListId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}