import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/family/domain/family_exceptions.dart';
import 'package:family_grocery_planner/models/family.dart';

void main() {
  group('FamilyRepository Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late FamilyRepository repository;

    Future<Map<String, dynamic>> fakeJoinCloudCaller(
      String name,
      Map<String, dynamic> data, {
      String actingUid = 'user_2',
    }) async {
      expect(name, 'joinFamilyByInvite');
      final code = (data['code'] as String).trim().toUpperCase();
      final inviteSnap =
          await fakeFirestore.collection('family_invites').doc(code).get();
      if (!inviteSnap.exists) {
        throw FirebaseFunctionsException(
          code: 'not-found',
          message: 'Family not found',
          details: const {'reason': 'family-not-found'},
        );
      }
      final familyId = inviteSnap.data()!['familyId'] as String;
      final familyRef = fakeFirestore.collection('families').doc(familyId);
      final familySnap = await familyRef.get();
      final members = List<String>.from(familySnap.data()!['memberIds'] as List);
      if (members.contains(actingUid)) {
        throw FirebaseFunctionsException(
          code: 'already-exists',
          message: 'User is already a member',
          details: const {'reason': 'already-member'},
        );
      }
      await familyRef.update({
        'memberIds': FieldValue.arrayUnion([actingUid]),
      });
      return {'familyId': familyId};
    }

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repository = FamilyRepository(
        firestore: fakeFirestore,
        cloudCaller: (name, data) => fakeJoinCloudCaller(name, data),
      );
    });

    test('createFamily создаёт семью и запись в family_invites', () async {
      final family = await repository.createFamily('  Семья Тестовых  ', 'owner_1');

      expect(family.name, 'Семья Тестовых');
      expect(family.ownerId, 'owner_1');
      expect(family.memberIds, ['owner_1']);
      expect(family.inviteCode.length, 6);

      final familyDoc =
          await fakeFirestore.collection('families').doc(family.id).get();
      expect(familyDoc.exists, isTrue);
      expect(familyDoc.data()!['inviteCode'], family.inviteCode);

      final inviteDoc = await fakeFirestore
          .collection('family_invites')
          .doc(family.inviteCode)
          .get();
      expect(inviteDoc.exists, isTrue);
      expect(inviteDoc.data()!['familyId'], family.id);
      expect(inviteDoc.data()!['ownerId'], 'owner_1');
    });

    test('joinFamilyByInviteCode вызывает joinFamilyByInvite и возвращает обновлённую Family',
        () async {
      final created = await repository.createFamily('Семья', 'owner_1');
      String? calledFunction;
      Map<String, dynamic>? calledPayload;

      final repo = FamilyRepository(
        firestore: fakeFirestore,
        cloudCaller: (name, data) {
          calledFunction = name;
          calledPayload = data;
          return fakeJoinCloudCaller(name, data, actingUid: 'user_2');
        },
      );

      final joined = await repo.joinFamilyByInviteCode(
        ' ${created.inviteCode.toLowerCase()} ',
        'user_2',
      );

      expect(calledFunction, 'joinFamilyByInvite');
      expect(calledPayload, {'code': created.inviteCode});
      expect(joined.id, created.id);
      expect(joined.memberIds, containsAll(['owner_1', 'user_2']));
    });

    test('joinFamilyByInviteCode отклоняет некорректный формат кода без вызова сервера',
        () async {
      var called = false;
      final repo = FamilyRepository(
        firestore: fakeFirestore,
        cloudCaller: (_, _) async {
          called = true;
          return {};
        },
      );

      for (final badCode in ['123', 'ABCDEFG', 'AB-123', '   ']) {
        await expectLater(
          repo.joinFamilyByInviteCode(badCode, 'user_2'),
          throwsA(isA<InvalidInviteCodeException>()),
        );
      }
      expect(called, isFalse);
    });

    test('joinFamilyByInviteCode маппит ошибки Cloud Function в типизированные исключения',
        () async {
      Future<void> expectReasonMapped<T extends FamilyRepositoryException>(
        String code,
        String reason,
      ) async {
        final repo = FamilyRepository(
          firestore: fakeFirestore,
          cloudCaller: (_, _) async {
            throw FirebaseFunctionsException(
              code: code,
              message: 'err',
              details: {'reason': reason},
            );
          },
        );
        await expectLater(
          repo.joinFamilyByInviteCode('ABC123', 'user_2'),
          throwsA(isA<T>()),
        );
      }

      await expectReasonMapped<InvalidInviteCodeException>(
        'invalid-argument',
        'invalid-invite-code',
      );
      await expectReasonMapped<FamilyNotFoundException>(
        'not-found',
        'family-not-found',
      );
      await expectReasonMapped<AlreadyMemberException>(
        'already-exists',
        'already-member',
      );
      await expectReasonMapped<FamilyFullException>(
        'failed-precondition',
        'family-full',
      );
      await expectReasonMapped<TooManyJoinAttemptsException>(
        'resource-exhausted',
        'too-many-requests',
      );
      await expectReasonMapped<FamilyJoinFailedException>(
        'unavailable',
        'other-error',
      );
    });

    test('leaveFamily передаёт права владельца следующему участнику', () async {
      final created = await repository.createFamily('Семья', 'owner_1');
      await repository.joinFamilyByInviteCode(created.inviteCode, 'user_2');
      await fakeFirestore.collection('users').doc('owner_1').set({
        'email': 'o@example.com',
        'familyId': created.id,
      });

      await repository.leaveFamily(familyId: created.id, userId: 'owner_1');

      final familySnap =
          await fakeFirestore.collection('families').doc(created.id).get();
      expect(familySnap.exists, isTrue);
      expect(familySnap.data()!['ownerId'], 'user_2');
      expect(familySnap.data()!['memberIds'], ['user_2']);

      final userSnap =
          await fakeFirestore.collection('users').doc('owner_1').get();
      expect(userSnap.data()!['familyId'], isNull);

      final inviteSnap = await fakeFirestore
          .collection('family_invites')
          .doc(created.inviteCode)
          .get();
      expect(inviteSnap.exists, isTrue);
    });

    test('leaveFamily удаляет семью и инвайт при выходе последнего участника', () async {
      final created = await repository.createFamily('Одиночка', 'owner_1');

      await repository.leaveFamily(
        familyId: created.id,
        userId: 'owner_1',
        clearUserFamilyId: false,
      );

      final familySnap =
          await fakeFirestore.collection('families').doc(created.id).get();
      expect(familySnap.exists, isFalse);

      final inviteSnap = await fakeFirestore
          .collection('family_invites')
          .doc(created.inviteCode)
          .get();
      expect(inviteSnap.exists, isFalse);
    });

    test('leaveFamily корректно удаляет старую семью без документа в family_invites', () async {
      await fakeFirestore.collection('families').doc('legacy_solo').set({
        'name': 'Старая семья',
        'ownerId': 'owner_old',
        'memberIds': ['owner_old'],
        'inviteCode': 'OLD123',
        'shoppingListId': 'legacy_solo',
      });
      await fakeFirestore.collection('users').doc('owner_old').set({
        'uid': 'owner_old',
        'email': 'old@example.com',
        'familyId': 'legacy_solo',
      });

      await repository.leaveFamily(
        familyId: 'legacy_solo',
        userId: 'owner_old',
      );

      final familySnap =
          await fakeFirestore.collection('families').doc('legacy_solo').get();
      expect(familySnap.exists, isFalse);

      final userSnap =
          await fakeFirestore.collection('users').doc('owner_old').get();
      expect(userSnap.data()!['familyId'], isNull);
    });

    test('createFamily сохраняет нормализованную currency, а updateCurrency обновляет её в Firestore',
        () async {
      final created = await repository.createFamily(
        'Семья',
        'owner_1',
        currency: ' rub ',
      );

      expect(created.currency, 'RUB');

      final snapAfterCreate =
          await fakeFirestore.collection('families').doc(created.id).get();
      expect(snapAfterCreate.data()!['currency'], 'RUB');
      expect(
        Family.fromMap(snapAfterCreate.id, snapAfterCreate.data()!).currency,
        'RUB',
      );

      await repository.updateCurrency(created.id, ' eur ');

      final snapAfterUpdate =
          await fakeFirestore.collection('families').doc(created.id).get();
      expect(snapAfterUpdate.data()!['currency'], 'EUR');
      expect(
        Family.fromMap(snapAfterUpdate.id, snapAfterUpdate.data()!).currency,
        'EUR',
      );
    });
  });
}
