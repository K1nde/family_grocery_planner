import 'firestore_date.dart';

enum FamilyEventType {
  itemAdded,
  itemDeleted,
  itemEdited,
  itemStatusChanged,
  userJoined;

  String get value {
    switch (this) {
      case FamilyEventType.itemAdded:
        return 'itemAdded';
      case FamilyEventType.itemDeleted:
        return 'itemDeleted';
      case FamilyEventType.itemEdited:
        return 'itemEdited';
      case FamilyEventType.itemStatusChanged:
        return 'itemStatusChanged';
      case FamilyEventType.userJoined:
        return 'userJoined';
    }
  }

  static FamilyEventType fromString(String? val) {
    switch (val) {
      case 'itemDeleted':
        return FamilyEventType.itemDeleted;
      case 'itemEdited':
        return FamilyEventType.itemEdited;
      case 'itemStatusChanged':
        return FamilyEventType.itemStatusChanged;
      case 'userJoined':
        return FamilyEventType.userJoined;
      case 'itemAdded':
      default:
        return FamilyEventType.itemAdded;
    }
  }
}

class FamilyEvent {
  const FamilyEvent({
    required this.id,
    required this.familyId,
    required this.authorId,
    required this.authorName,
    this.authorAvatarIndex = 0,
    required this.type,
    this.listId,
    this.itemId,
    this.itemTitle,
    this.details,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String authorId;
  final String authorName;
  final int authorAvatarIndex;
  final FamilyEventType type;
  final String? listId;
  final String? itemId;
  final String? itemTitle;
  final String? details;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    final trimmedListId = listId?.trim();
    return {
      'id': id,
      'familyId': familyId,
      'authorId': authorId,
      'authorName': authorName,
      'authorAvatarIndex': authorAvatarIndex,
      'type': type.value,
      if (trimmedListId != null && trimmedListId.isNotEmpty)
        'listId': trimmedListId,
      if (itemId != null) 'itemId': itemId,
      if (itemTitle != null) 'itemTitle': itemTitle,
      if (details != null) 'details': details,
      'createdAt': toFirestoreDate(createdAt),
    };
  }

  factory FamilyEvent.fromMap(String id, Map<String, dynamic> map) {
    return FamilyEvent(
      id: map['id'] as String? ?? id,
      familyId: map['familyId'] as String? ?? '',
      authorId: map['authorId'] as String? ?? '',
      authorName: map['authorName'] as String? ?? 'User',
      authorAvatarIndex: (map['authorAvatarIndex'] as num?)?.toInt() ?? 0,
      type: FamilyEventType.fromString(map['type'] as String?),
      listId: map['listId'] as String?,
      itemId: map['itemId'] as String?,
      itemTitle: map['itemTitle'] as String?,
      details: map['details'] as String?,
      createdAt: parseFirestoreDate(map['createdAt']),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyEvent &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          familyId == other.familyId &&
          authorId == other.authorId &&
          authorName == other.authorName &&
          authorAvatarIndex == other.authorAvatarIndex &&
          type == other.type &&
          listId == other.listId &&
          itemId == other.itemId &&
          itemTitle == other.itemTitle &&
          details == other.details &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        familyId,
        authorId,
        authorName,
        authorAvatarIndex,
        type,
        listId,
        itemId,
        itemTitle,
        details,
        createdAt,
      );
}
