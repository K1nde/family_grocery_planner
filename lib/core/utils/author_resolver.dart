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
