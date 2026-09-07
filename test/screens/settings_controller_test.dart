import 'package:flutter_test/flutter_test.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/ui/screens/settings/controllers/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsController Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('сохранение и переключение параметров уведомлений', () async {
      final controller = SettingsController();

      expect(controller.notifyItemAdded, isTrue);
      expect(controller.notifyItemDeleted, isTrue);

      controller.setNotifyItemAdded(false);
      expect(controller.notifyItemAdded, isFalse);

      controller.setNotifyItemDeleted(false);
      expect(controller.notifyItemDeleted, isFalse);

      controller.setNotifyItemEdited(false);
      expect(controller.notifyItemEdited, isFalse);

      controller.setNotifyItemStatusChanged(false);
      expect(controller.notifyItemStatusChanged, isFalse);

      controller.setNotifyUserJoinedFamily(false);
      expect(controller.notifyUserJoinedFamily, isFalse);

      controller.dispose();
    });

    test('выбор пресета аватара', () async {
      final controller = SettingsController();

      expect(controller.selectedPresetAvatar, 0);

      await controller.selectPresetAvatar(3);
      expect(controller.selectedPresetAvatar, 3);
      expect(controller.customAvatarFile, isNull);

      controller.dispose();
    });

    test('buildSortedMembersList корректно упорядочивает создателя семьи на первое место', () {
      final controller = SettingsController();

      final family = Family(
        id: 'fam_123',
        name: 'Кузнецовы',
        ownerId: 'user_owner',
        memberIds: ['user_member_1', 'user_owner', 'user_member_2'],
        inviteCode: 'TEST12',
        createdAt: DateTime.now(),
      );

      final rawMembers = [
        {
          'uid': 'user_member_1',
          'email': 'member1@example.com',
          'displayName': 'Анна',
          'avatarIndex': 1,
        },
        {
          'uid': 'user_owner',
          'email': 'owner@example.com',
          'displayName': 'Иван (Создатель)',
          'avatarIndex': 2,
        },
      ];

      final sorted = controller.buildSortedMembersList(
        rawMembers: rawMembers,
        family: family,
        currentUserProfile: null,
        currentAvatarIndex: 0,
      );

      expect(sorted.length, 3); // 2 из raw + 1 missing member из family.memberIds
      expect(sorted[0]['uid'], 'user_owner');
      expect(sorted[0]['displayName'], 'Иван (Создатель)');

      controller.dispose();
    });
  });
}
