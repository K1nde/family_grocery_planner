import '../../models/shopping_item.dart';
import '../../models/user_profile.dart';
import 'user_display_name.dart';

/// Разрешает актуальный индекс аватара автора товара.
/// Приоритет:
/// 1. Текущий пользователь (если имя/email/uid совпадает) -> его avatarIndex.
/// 2. Член семьи (если имя/email/uid совпадает) -> его avatarIndex.
/// 3. Сохраненный в товаре authorAvatarIndex.
/// 4. Fallback на avatarIndex текущего пользователя или 0.
int resolveItemAuthorAvatarIndex({
  required ShoppingItem item,
  required UserProfile? currentUser,
  required List<Map<String, dynamic>> familyMembers,
}) {
  final currentDisplayName = resolveDisplayName(currentUser);

  // 1. Текущий пользователь
  if (currentUser != null &&
      (item.addedBy == currentDisplayName ||
          item.addedBy == currentUser.email ||
          item.addedBy == currentUser.uid ||
          item.addedBy == 'User')) {
    return currentUser.avatarIndex ?? 0;
  }

  // 2. Члены семьи
  for (final member in familyMembers) {
    final mDisplayName = member['displayName'] as String?;
    final mEmail = member['email'] as String? ?? '';
    final mUid = member['uid'] as String? ?? '';
    final memberName = (mDisplayName != null && mDisplayName.isNotEmpty)
        ? mDisplayName
        : (mEmail.isNotEmpty ? mEmail.split('@').first : '');

    if (item.addedBy == memberName ||
        item.addedBy == mEmail ||
        item.addedBy == mUid) {
      final avatarIdx = (member['avatarIndex'] as num?)?.toInt();
      return avatarIdx ?? 0;
    }
  }

  // 3. Fallback
  return item.authorAvatarIndex ?? currentUser?.avatarIndex ?? 0;
}

/// Кэшированный O(1) резолвер индекса аватара автора товара.
/// Повторяет приоритеты [resolveItemAuthorAvatarIndex] без линейного скана списка семьи на каждый элемент.
class AuthorAvatarLookup {
  AuthorAvatarLookup({
    required this.currentUser,
    required List<Map<String, dynamic>> familyMembers,
  })  : _currentDisplayName = resolveDisplayName(currentUser),
        _memberAvatarByKey = _buildMemberMap(familyMembers);

  final UserProfile? currentUser;
  final String _currentDisplayName;
  final Map<String, int> _memberAvatarByKey;

  static Map<String, int> _buildMemberMap(
    List<Map<String, dynamic>> familyMembers,
  ) {
    if (familyMembers.isEmpty) return const <String, int>{};
    final map = <String, int>{};
    for (final member in familyMembers) {
      final mDisplayName = member['displayName'] as String?;
      final mEmail = member['email'] as String? ?? '';
      final mUid = member['uid'] as String? ?? '';
      final memberName = (mDisplayName != null && mDisplayName.isNotEmpty)
          ? mDisplayName
          : (mEmail.isNotEmpty ? mEmail.split('@').first : '');
      final avatarIdx = (member['avatarIndex'] as num?)?.toInt() ?? 0;

      if (memberName.isNotEmpty) {
        map.putIfAbsent(memberName, () => avatarIdx);
      }
      if (mEmail.isNotEmpty) {
        map.putIfAbsent(mEmail, () => avatarIdx);
      }
      if (mUid.isNotEmpty) {
        map.putIfAbsent(mUid, () => avatarIdx);
      }
    }
    return map;
  }

  /// Возвращает актуальный индекс аватара автора для [item].
  int resolve(ShoppingItem item) {
    final user = currentUser;
    if (user != null &&
        (item.addedBy == _currentDisplayName ||
            item.addedBy == user.email ||
            item.addedBy == user.uid ||
            item.addedBy == 'User')) {
      return user.avatarIndex ?? 0;
    }

    final memberAvatar = _memberAvatarByKey[item.addedBy];
    if (memberAvatar != null) {
      return memberAvatar;
    }

    return item.authorAvatarIndex ?? user?.avatarIndex ?? 0;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AuthorAvatarLookup) return false;
    if (currentUser != other.currentUser ||
        _currentDisplayName != other._currentDisplayName ||
        _memberAvatarByKey.length != other._memberAvatarByKey.length) {
      return false;
    }
    for (final entry in _memberAvatarByKey.entries) {
      if (other._memberAvatarByKey[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        currentUser,
        _currentDisplayName,
        Object.hashAllUnordered(
          _memberAvatarByKey.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );
}
