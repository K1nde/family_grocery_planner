import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_grocery_planner/features/auth/providers/auth_providers.dart';
import 'package:family_grocery_planner/features/family/data/family_activity_repository.dart';
import 'package:family_grocery_planner/features/family/presentation/providers/family_providers.dart';
import 'package:family_grocery_planner/features/stores/providers/stores_provider.dart';
import 'package:family_grocery_planner/features/tags/models/item_tag.dart';
import 'package:family_grocery_planner/features/tags/providers/tags_provider.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/family_event.dart';
import 'package:family_grocery_planner/models/user_profile.dart';
import 'package:family_grocery_planner/ui/components/feedback/in_app_notification_overlay.dart';
import 'package:family_grocery_planner/ui/screens/settings/settings_screen.dart';
import 'package:family_grocery_planner/ui/screens/settings/widgets/settings_profile_card.dart';

class _StubStoresNotifier extends CustomStoresNotifier {
  @override
  List<String> build() => const <String>[];
}

class _StubTagsNotifier extends CustomTagsNotifier {
  @override
  List<ItemTag> build() => const <ItemTag>[];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Deep-equality Family slices for CustomStoresNotifier & CustomTagsNotifier', () {
    test('selectFamilyStoresSlice compares customStores structurally and ignores budget/name edits', () {
      final famA = Family(
        id: 'fam_1',
        name: 'Family A',
        ownerId: 'u1',
        inviteCode: 'AAA111',
        memberIds: const ['u1'],
        customStores: ['Walmart', 'Costco'],
        customTags: ['tag_1'],
        monthlyBudget: 500,
        currency: 'USD',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      // Отдельный экземпляр List<String> с тем же содержимым и изменённым бюджетом/именем/валютой.
      final famB = Family(
        id: 'fam_1',
        name: 'Family B renamed',
        ownerId: 'u1',
        inviteCode: 'AAA111',
        memberIds: const ['u1', 'u2'],
        customStores: <String>['Walmart', 'Costco'],
        customTags: ['tag_2'],
        monthlyBudget: 1200,
        currency: 'RUB',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 2, 1),
      );
      final famC = Family(
        id: 'fam_1',
        name: 'Family B renamed',
        ownerId: 'u1',
        inviteCode: 'AAA111',
        memberIds: const ['u1', 'u2'],
        customStores: ['Walmart', 'Target'],
        customTags: ['tag_2'],
        monthlyBudget: 1200,
        currency: 'RUB',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 2, 1),
      );

      final sliceA = selectFamilyStoresSlice(AsyncData<Family?>(famA));
      final sliceB = selectFamilyStoresSlice(AsyncData<Family?>(famB));
      final sliceC = selectFamilyStoresSlice(AsyncData<Family?>(famC));

      expect(sliceA, equals(sliceB));
      expect(sliceA.hashCode, equals(sliceB.hashCode));
      expect(sliceA, isNot(equals(sliceC)));

      final tagSliceA = selectFamilyTagsSlice(AsyncData<Family?>(famA));
      final famASameTagsNewList = Family(
        id: 'fam_1',
        name: 'Different Name',
        ownerId: 'u1',
        inviteCode: 'AAA111',
        memberIds: const ['u1'],
        customStores: ['Different Store'],
        customTags: <String>['tag_1'],
        monthlyBudget: 999,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 3, 1),
      );
      final tagSliceSame =
          selectFamilyTagsSlice(AsyncData<Family?>(famASameTagsNewList));
      final tagSliceChanged = selectFamilyTagsSlice(AsyncData<Family?>(famB));

      expect(tagSliceA, equals(tagSliceSame));
      expect(tagSliceA.hashCode, equals(tagSliceSame.hashCode));
      expect(tagSliceA, isNot(equals(tagSliceChanged)));
    });
  });

  group('InAppNotificationOverlay narrowed authState selector', () {
    testWidgets(
      'ignores profile displayName/avatar edits for same (uid, familyId) and stays stable in widget tree',
      (tester) async {
        final profileController = StreamController<UserProfile?>.broadcast();
        addTearDown(profileController.close);

        var scopeUpdates = 0;

        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith((ref) => profileController.stream),
            familyActivitiesStreamProvider('fam_1').overrideWith(
              (ref) => Stream.value(const <FamilyEvent>[]),
            ),
          ],
        );
        addTearDown(container.dispose);

        final selectorSub = container.listen(
          authStateProvider.select(
            (async) => (async.value?.uid ?? '', async.value?.familyId ?? ''),
          ),
          (_, _) => scopeUpdates++,
        );
        addTearDown(selectorSub.close);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('en'),
              home: InAppNotificationOverlay(
                child: Scaffold(body: Text('overlay_child')),
              ),
            ),
          ),
        );

        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            displayName: 'Alex',
            avatarIndex: 1,
            familyId: 'fam_1',
          ),
        );
        await tester.pump();
        expect(scopeUpdates, 1);

        // Обновление имени и аватара не меняет (uid, familyId).
        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            displayName: 'Alex Updated',
            avatarIndex: 4,
            familyId: 'fam_1',
          ),
        );
        await tester.pump();
        expect(scopeUpdates, 1);
        expect(tester.takeException(), isNull);
        expect(find.text('overlay_child'), findsOneWidget);

        // Смена familyId обновляет подписку.
        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            displayName: 'Alex Updated',
            avatarIndex: 4,
            familyId: 'fam_2',
          ),
        );
        await tester.pump();
        expect(scopeUpdates, 2);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('SettingsScreen.build() without notifyListeners', () {
    testWidgets(
      'transitions from avatarIndex=null to avatarIndex=3 mid-session with zero setState-during-build exceptions',
      (tester) async {
        final profileController = StreamController<UserProfile?>.broadcast();
        addTearDown(profileController.close);

        final family = Family(
          id: 'fam_1',
          name: 'Test Family',
          ownerId: 'u1',
          inviteCode: 'ABC123',
          memberIds: const ['u1'],
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => profileController.stream),
              currentFamilyProvider.overrideWithValue(AsyncData(family)),
              familyMembersStreamProvider.overrideWithValue(
                const AsyncData(<Map<String, dynamic>>[]),
              ),
              customStoresProvider.overrideWith(_StubStoresNotifier.new),
              customTagsProvider.overrideWith(_StubTagsNotifier.new),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('en'),
              home: SettingsScreen(isTab: false),
            ),
          ),
        );

        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            displayName: 'Alex',
            avatarIndex: null,
            familyId: 'fam_1',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SettingsProfileCard), findsOneWidget);
        expect(tester.takeException(), isNull);

        profileController.add(
          const UserProfile(
            uid: 'u1',
            email: 'u1@example.com',
            displayName: 'Alex',
            avatarIndex: 3,
            familyId: 'fam_1',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        final card = tester.widget<SettingsProfileCard>(
          find.byType(SettingsProfileCard),
        );
        expect(card.controller.selectedPresetAvatar, 3);
      },
    );
  });
}
