import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;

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
  final String? currency;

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
    this.currency,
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
    bool clearMonthlyBudget = false,
    String? currency,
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
      monthlyBudget:
          clearMonthlyBudget ? null : (monthlyBudget ?? this.monthlyBudget),
      currency: currency ?? this.currency,
      inviteCode: inviteCode ?? this.inviteCode,
      shoppingListId: shoppingListId ?? this.shoppingListId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Family &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          ownerId == other.ownerId &&
          listEquals(memberIds, other.memberIds) &&
          listEquals(customStores, other.customStores) &&
          listEquals(customTags, other.customTags) &&
          monthlyBudget == other.monthlyBudget &&
          currency == other.currency &&
          inviteCode == other.inviteCode &&
          shoppingListId == other.shoppingListId &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        ownerId,
        Object.hashAll(memberIds),
        Object.hashAll(customStores),
        Object.hashAll(customTags),
        monthlyBudget,
        currency,
        inviteCode,
        shoppingListId,
        createdAt,
        updatedAt,
      );

  factory Family.fromMap(String id, Map<String, dynamic> data) {
    return Family(
      id: id,
      name: data['name'] as String? ?? 'My Family',
      ownerId: data['ownerId'] as String? ?? '',
      memberIds: List<String>.from(data['memberIds'] as List? ?? []),
      customStores: List<String>.from(data['customStores'] as List? ?? []),
      customTags: List<String>.from(data['customTags'] as List? ?? []),
      monthlyBudget: (data['monthlyBudget'] as num?)?.toDouble(),
      currency: data['currency'] as String?,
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
      if (currency != null) 'currency': currency,
      'inviteCode': inviteCode,
      'shoppingListId': shoppingListId,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}