import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_date.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    this.displayName,
    this.familyId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Firebase Auth uid.
  final String uid;

  final String email;

  /// Имя пользователя для отображения другим участникам семьи.
  final String? displayName;

  /// Семья, в которой состоит пользователь.
  ///
  /// В MVP пользователь может состоять только в одной семье.
  /// Если пользователь еще не состоит в семье, поле равно null.
  final String? familyId;

  final DateTime createdAt;
  final DateTime updatedAt;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String?,
      familyId: map['familyId'] as String?,
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'familyId': familyId,
      'createdAt': toFirestoreDate(createdAt),
      'updatedAt': toFirestoreDate(updatedAt),
    };
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? familyId,
    bool clearFamilyId = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      familyId: clearFamilyId ? null : familyId ?? this.familyId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}