import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/models/family.dart';
import 'package:family_grocery_planner/models/shopping_item.dart';
import 'package:family_grocery_planner/models/user_profile.dart';

void main() {
  group('Model Equality & copyWith clear flags', () {
    final t1 = DateTime.utc(2026, 6, 1, 10, 0);

    test('UserProfile поддерживает equality и очистку nullable полей', () {
      final profile = UserProfile(
        uid: 'u1',
        email: 'a@b.com',
        displayName: 'Alex',
        familyId: 'fam1',
        avatarIndex: 3,
        photoUrl: 'https://example.com/a.png',
        createdAt: t1,
        updatedAt: t1,
      );

      final copySame = profile.copyWith();
      expect(copySame, profile);
      expect(copySame.hashCode, profile.hashCode);

      final cleared = profile.copyWith(
        clearDisplayName: true,
        clearFamilyId: true,
        clearAvatarIndex: true,
        clearPhotoUrl: true,
      );
      expect(cleared.displayName, isNull);
      expect(cleared.familyId, isNull);
      expect(cleared.avatarIndex, isNull);
      expect(cleared.photoUrl, isNull);
      expect(cleared, isNot(profile));
    });

    test('Family поддерживает list-equality и clearMonthlyBudget', () {
      final familyA = Family(
        id: 'fam1',
        name: 'Home',
        ownerId: 'u1',
        memberIds: const ['u1', 'u2'],
        customStores: const ['Costco'],
        customTags: const ['tag1'],
        monthlyBudget: 500.0,
        inviteCode: 'ABC123',
        createdAt: t1,
        updatedAt: t1,
      );

      final familyB = Family(
        id: 'fam1',
        name: 'Home',
        ownerId: 'u1',
        memberIds: ['u1', 'u2'],
        customStores: ['Costco'],
        customTags: ['tag1'],
        monthlyBudget: 500.0,
        inviteCode: 'ABC123',
        createdAt: t1,
        updatedAt: t1,
      );

      expect(familyB, familyA);
      expect(familyB.hashCode, familyA.hashCode);

      final noBudget = familyA.copyWith(clearMonthlyBudget: true);
      expect(noBudget.monthlyBudget, isNull);
      expect(noBudget, isNot(familyA));
    });

    test('ShoppingItem поддерживает структурное равенство == и hashCode', () {
      final itemA = ShoppingItem(
        id: 'i1',
        listId: 'l1',
        familyId: 'f1',
        name: 'Milk',
        quantity: 2,
        storeKey: 'walmart',
        addedBy: 'u1',
        updatedAt: t1,
      );
      final itemB = itemA.copyWith();
      expect(itemB, itemA);
      expect(itemB.hashCode, itemA.hashCode);

      final itemC = itemA.copyWith(quantity: 3);
      expect(itemC, isNot(itemA));
    });
  });
}
