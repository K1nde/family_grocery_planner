import '../../../../models/family.dart';
import '../../../../models/user_profile.dart';

/// Builds a deduplicated, role-sorted list of family member maps for Settings UI.
List<Map<String, dynamic>> sortFamilyMembers({
  required List<Map<String, dynamic>> rawMembers,
  required Family? family,
  required UserProfile? currentUserProfile,
  required int currentAvatarIndex,
  String? currentPhotoUrl,
}) {
  if (family == null) return [];

  final list = rawMembers.map((m) => Map<String, dynamic>.from(m)).toList();

  final resolvedCurrentPhotoUrl = currentPhotoUrl ?? currentUserProfile?.photoUrl;
  final currentUid = currentUserProfile?.uid;

  if (currentUid != null) {
    final existingIndex = list.indexWhere((m) => m['uid'] == currentUid);
    if (existingIndex != -1) {
      list[existingIndex]['avatarIndex'] = currentAvatarIndex;
      list[existingIndex]['photoUrl'] = resolvedCurrentPhotoUrl;
    } else {
      list.add({
        'uid': currentUid,
        'email': currentUserProfile?.email ?? '',
        'displayName': currentUserProfile?.displayName ?? '',
        'avatarIndex': currentAvatarIndex,
        'photoUrl': resolvedCurrentPhotoUrl,
      });
    }
  }

  for (final memberId in family.memberIds) {
    if (!list.any((m) => m['uid'] == memberId)) {
      list.add({
        'uid': memberId,
        'email': '',
        'displayName': '',
        'avatarIndex': 0,
      });
    }
  }

  list.sort((a, b) {
    final aUid = a['uid'] as String? ?? '';
    final bUid = b['uid'] as String? ?? '';

    if (aUid == family.ownerId) return -1;
    if (bUid == family.ownerId) return 1;

    final aIndex = family.memberIds.indexOf(aUid);
    final bIndex = family.memberIds.indexOf(bUid);
    if (aIndex != -1 && bIndex != -1) {
      return aIndex.compareTo(bIndex);
    }
    return 0;
  });

  return list;
}
