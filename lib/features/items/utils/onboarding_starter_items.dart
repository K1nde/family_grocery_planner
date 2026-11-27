import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/shopping_item.dart';

/// Генератор стартовых интерактивных карточек-подсказок для самого первого
/// списка покупок, созданного владельцем новой семьи.
class OnboardingStarterItems {
  OnboardingStarterItems._();

  static const String itemIdPrefix = 'onboarding_';
  static const String _userPrefPrefix = 'onboarding_first_list_seeded_user_';
  static const String _familyPrefPrefix =
      'onboarding_first_list_seeded_family_';

  /// Возвращает `true`, если карточка является стартовой обучающей подсказкой
  /// и не должна попадать в подсказки быстрого добавления или статистику.
  static bool isOnboardingItem(ShoppingItem item) {
    return item.id.startsWith(itemIdPrefix);
  }

  static Future<bool> shouldSeedFirstList({
    required String userId,
    required String familyId,
    required bool hasExistingLists,
    required bool isFamilyCreator,
  }) async {
    if (hasExistingLists || !isFamilyCreator) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId.isNotEmpty &&
          (prefs.getBool('$_userPrefPrefix$userId') ?? false)) {
        return false;
      }
      if (familyId.isNotEmpty &&
          (prefs.getBool('$_familyPrefPrefix$familyId') ?? false)) {
        return false;
      }
    } catch (_) {}

    return true;
  }

  static Future<void> markFirstListSeeded({
    required String userId,
    required String familyId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId.isNotEmpty) {
        await prefs.setBool('$_userPrefPrefix$userId', true);
      }
      if (familyId.isNotEmpty) {
        await prefs.setBool('$_familyPrefPrefix$familyId', true);
      }
    } catch (_) {}
  }

  static List<ShoppingItem> buildStarterItems({
    required AppLocalizations l10n,
    required String familyId,
    required String listId,
    required String addedBy,
    int? authorAvatarIndex,
    DateTime? baseTime,
  }) {
    final now = baseTime ?? DateTime.now();
    final defs = [
      (
        id: 'onboarding_swipe_right',
        name: l10n.onboardingItemSwipeRightTitle,
        note: l10n.onboardingItemSwipeRightNote,
        tagName: l10n.onboardingItemSwipeRightTag,
        tagColor: 0xFF448361,
      ),
      (
        id: 'onboarding_swipe_left',
        name: l10n.onboardingItemSwipeLeftTitle,
        note: l10n.onboardingItemSwipeLeftNote,
        tagName: l10n.onboardingItemSwipeLeftTag,
        tagColor: 0xFFD44C47,
      ),
      (
        id: 'onboarding_tap_details',
        name: l10n.onboardingItemTapDetailsTitle,
        note: l10n.onboardingItemTapDetailsNote,
        tagName: l10n.onboardingItemTapDetailsTag,
        tagColor: 0xFF337EA9,
      ),
      (
        id: 'onboarding_add_items',
        name: l10n.onboardingItemAddBarTitle,
        note: l10n.onboardingItemAddBarNote,
        tagName: l10n.onboardingItemAddBarTag,
        tagColor: 0xFF9065B0,
      ),
    ];

    return [
      for (var i = 0; i < defs.length; i++)
        ShoppingItem(
          id: defs[i].id,
          listId: listId,
          familyId: familyId,
          name: defs[i].name,
          note: defs[i].note,
          quantity: 1,
          storeKey: '',
          isDone: false,
          addedBy: addedBy,
          authorAvatarIndex: authorAvatarIndex,
          tagName: defs[i].tagName,
          tagColor: defs[i].tagColor,
          updatedAt: now.subtract(Duration(seconds: i)),
        ),
    ];
  }
}
