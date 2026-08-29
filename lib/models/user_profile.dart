import 'package:cloud_firestore/cloud_firestore.dart';

/// Профиль пользователя. В MVP один пользователь = одна семья.
class UserProfile {
  final String uid;
  final String email;
  final String? displayName;
  final String? familyId; // id семьи, в которой состоит пользователь
  final int? avatarIndex;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.uid,
    required this.email,
    this.displayName,
    this.familyId,
    this.avatarIndex,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? familyId,
    int? avatarIndex,
    String? photoUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      familyId: familyId ?? this.familyId,
      avatarIndex: avatarIndex ?? this.avatarIndex,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String?,
      familyId: data['familyId'] as String?,
      avatarIndex: (data['avatarIndex'] as num?)?.toInt(),
      photoUrl: data['photoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'familyId': familyId,
      'avatarIndex': avatarIndex,
      'photoUrl': photoUrl,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}