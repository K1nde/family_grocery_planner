import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Профиль пользователя. В MVP один пользователь = одна семья.
class UserProfile {
  final String uid;
  final String email;
  final String? displayName;
  final String? familyId; // id семьи, в которой состоит пользователь
  final int? avatarIndex;
  final String? photoUrl;
  final Map<String, bool>? notificationPrefs;
  final String? preferredLocale;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.uid,
    required this.email,
    this.displayName,
    this.familyId,
    this.avatarIndex,
    this.photoUrl,
    this.notificationPrefs,
    this.preferredLocale,
    this.createdAt,
    this.updatedAt,
  });

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    bool clearDisplayName = false,
    String? familyId,
    bool clearFamilyId = false,
    int? avatarIndex,
    bool clearAvatarIndex = false,
    String? photoUrl,
    bool clearPhotoUrl = false,
    Map<String, bool>? notificationPrefs,
    bool clearNotificationPrefs = false,
    String? preferredLocale,
    bool clearPreferredLocale = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: clearDisplayName ? null : (displayName ?? this.displayName),
      familyId: clearFamilyId ? null : (familyId ?? this.familyId),
      avatarIndex: clearAvatarIndex ? null : (avatarIndex ?? this.avatarIndex),
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      notificationPrefs: clearNotificationPrefs
          ? null
          : (notificationPrefs ?? this.notificationPrefs),
      preferredLocale: clearPreferredLocale
          ? null
          : (preferredLocale ?? this.preferredLocale),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          email == other.email &&
          displayName == other.displayName &&
          familyId == other.familyId &&
          avatarIndex == other.avatarIndex &&
          photoUrl == other.photoUrl &&
          mapEquals(notificationPrefs, other.notificationPrefs) &&
          preferredLocale == other.preferredLocale &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
        uid,
        email,
        displayName,
        familyId,
        avatarIndex,
        photoUrl,
        notificationPrefs == null
            ? null
            : Object.hashAllUnordered(
                notificationPrefs!.entries.map(
                  (entry) => Object.hash(entry.key, entry.value),
                ),
              ),
        preferredLocale,
        createdAt,
        updatedAt,
      );

  static Map<String, bool>? _parseNotificationPrefs(Object? raw) {
    if (raw is! Map) return null;
    final parsed = <String, bool>{};
    for (final entry in raw.entries) {
      if (entry.key is String && entry.value is bool) {
        parsed[entry.key as String] = entry.value as bool;
      }
    }
    return parsed.isEmpty ? null : Map.unmodifiable(parsed);
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String?,
      familyId: data['familyId'] as String?,
      avatarIndex: (data['avatarIndex'] as num?)?.toInt(),
      photoUrl: data['photoUrl'] as String?,
      notificationPrefs: _parseNotificationPrefs(data['notificationPrefs']),
      preferredLocale: data['preferredLocale'] as String?,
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
      if (notificationPrefs != null) 'notificationPrefs': notificationPrefs,
      if (preferredLocale != null) 'preferredLocale': preferredLocale,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}