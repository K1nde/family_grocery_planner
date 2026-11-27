import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/controllers/auth_controller.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';
import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/auth/providers/pending_invite_provider.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/items/providers/items_providers.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/stores/services/stores_service.dart';
import 'package:family_grocery_planner/features/tags/services/tags_service.dart';
import 'package:family_grocery_planner/models/shopping_list.dart';
import 'package:family_grocery_planner/models/user_profile.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockUser extends Mock implements User {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Session isolation on signOut and user switch', () {
    test('AuthController.signOut clears active list, invite code, and local stores/tags caches', () async {
      SharedPreferences.setMockInitialValues({
        'pending_invite_code': 'INV123',
        'pref_custom_stores': ['Costco'],
        'pref_store_renames': '{"target":"Walmart"}',
        'pref_custom_tags': ['{"id":"t1","name":"Еда","colorValue":4282680161}'],
      });

      final mockAuth = _MockAuthService();
      when(() => mockAuth.signOut()).thenAnswer((_) async {});

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(mockAuth),
        ],
      );
      addTearDown(container.dispose);

      container.read(activeShoppingListProvider.notifier).selectList(
            ShoppingList(
              id: 'list_old',
              familyId: 'fam_old',
              name: 'Old list',
              createdBy: 'uid_old',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          );
      await container.read(pendingInviteCodeProvider.notifier).save('INV123');
      container.read(storeRenamesProvider.notifier).recordRename('old', 'new');

      await container.read(authControllerProvider.notifier).signOut();

      expect(container.read(activeShoppingListProvider), isNull);
      expect(container.read(pendingInviteCodeProvider), isNull);
      expect(container.read(storeRenamesProvider), isEmpty);

      final storesService = StoresService();
      final tagsService = TagsService();
      expect(await storesService.getLocalCustomStores(), isEmpty);
      expect(await storesService.getLocalStoreRenames(), isEmpty);
      expect(await storesService.hasSeededDefaultStores(), isFalse);
      expect(await tagsService.getLocalCustomTags(), isEmpty);
      expect(await tagsService.hasSeededDefaultTags(), isFalse);
      verify(() => mockAuth.signOut()).called(1);
    });

    test('currentFamilyIdProvider ignores stale UserProfile from a different uid', () {
      final userB = _MockUser();
      when(() => userB.uid).thenReturn('uid_B');

      const staleProfileA = UserProfile(
        uid: 'uid_A',
        email: 'a@example.com',
        familyId: 'fam_A',
      );
      const profileB = UserProfile(
        uid: 'uid_B',
        email: 'b@example.com',
        familyId: 'fam_B',
      );

      final containerMismatched = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWith((ref) => Stream.value(userB)),
          authStateProvider.overrideWith((ref) => Stream.value(staleProfileA)),
        ],
      );
      addTearDown(containerMismatched.dispose);

      // Прогружаем stream overrides.
      containerMismatched.read(authStateChangesProvider);
      containerMismatched.read(authStateProvider);
      expect(containerMismatched.read(currentFamilyIdProvider), isNull);

      // Когда authUser и profile совпадают по uid, возвращается familyId.
      final containerSync = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWithValue(AsyncData(userB)),
          authStateProvider.overrideWithValue(const AsyncData(profileB)),
        ],
      );
      addTearDown(containerSync.dispose);
      expect(containerSync.read(currentFamilyIdProvider), 'fam_B');

      final containerSyncMismatch = ProviderContainer(
        overrides: [
          authStateChangesProvider.overrideWithValue(AsyncData(userB)),
          authStateProvider.overrideWithValue(const AsyncData(staleProfileA)),
        ],
      );
      addTearDown(containerSyncMismatch.dispose);
      expect(containerSyncMismatch.read(currentFamilyIdProvider), isNull);
    });
  });
}
