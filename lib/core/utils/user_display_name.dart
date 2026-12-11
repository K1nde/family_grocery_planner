import '../../models/user_profile.dart';

/// Возвращает отображаемое имя пользователя по приоритету:
/// displayName → часть email до '@' → 'User'.
///
/// Используется в нескольких местах: ShoppingListScreen,
/// JoinFamilyNotifier и т.д.
String resolveDisplayName(
  UserProfile? profile, {
  String fallbackName = 'User',
}) {
  final name = profile?.displayName;
  if (name != null && name.isNotEmpty) return name;
  final email = profile?.email ?? '';
  if (email.isNotEmpty) return email.split('@').first;
  return fallbackName;
}
