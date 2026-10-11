import 'package:cloud_firestore/cloud_firestore.dart';

class Family {
  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final String inviteCode;

  /// В MVP один список на семью, поэтому shoppingListId == id.
  /// Поле оставлено для будущей поддержки нескольких списков.
  final String shoppingListId;
  final List<String> customStores;
  final List<String> customTags;
  final double? monthlyBudget;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Family({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.inviteCode,
    this.memberIds = const [],
    this.customStores = const [],
    this.customTags = const [],
    this.monthlyBudget,
    String? shoppingListId,
    this.createdAt,
    this.updatedAt,
  }) : shoppingListId = shoppingListId ?? id;

  Family copyWith({
    String? id,
    String? name,
    String? ownerId,
    List<String>? memberIds,
    List<String>? customStores,
    List<String>? customTags,
    double? monthlyBudget,
    String? inviteCode,
    String? shoppingListId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Family(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      memberIds: memberIds ?? this.memberIds,
      customStores: customStores ?? this.customStores,
      customTags: customTags ?? this.customTags,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      inviteCode: inviteCode ?? this.inviteCode,
      shoppingListId: shoppingListId ?? this.shoppingListId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Family.fromMap(String id, Map<String, dynamic> data) {
    return Family(
      id: id,
      name: data['name'] as String? ?? 'My Family',
      ownerId: data['ownerId'] as String? ?? '',
      memberIds: List<String>.from(data['memberIds'] as List? ?? []),
      customStores: List<String>.from(data['customStores'] as List? ?? []),
      customTags: List<String>.from(data['customTags'] as List? ?? []),
      monthlyBudget: (data['monthlyBudget'] as num?)?.toDouble(),
      inviteCode: data['inviteCode'] as String? ?? '',
      shoppingListId: data['shoppingListId'] as String? ?? id,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ownerId': ownerId,
      'memberIds': memberIds,
      'customStores': customStores,
      'customTags': customTags,
      if (monthlyBudget != null) 'monthlyBudget': monthlyBudget,
      'inviteCode': inviteCode,
      'shoppingListId': shoppingListId,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}