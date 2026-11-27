import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/features/family/data/family_repository.dart';
import 'package:family_grocery_planner/features/family/domain/family_exceptions.dart';
import 'package:family_grocery_planner/models/family.dart';

void main() {
  group('FamilyRepository Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late FamilyRepository repository;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repository = FamilyRepository(firestore: fakeFirestore);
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

    test('getFamilyByInviteCode находит семью через индекс family_invites', () async {
      final created = await repository.createFamily('Дом', 'owner_1');

      final found = await repository.getFamilyByInviteCode(
        ' ${created.inviteCode.toLowerCase()} ',
      );

      expect(found.id, created.id);
      expect(found.name, 'Дом');
    });

    test('getFamilyByInviteCode поддерживает legacy-семьи без индекса', () async {
      await fakeFirestore.collection('families').doc('legacy_fam').set({
        'name': 'Старая семья',
        'ownerId': 'owner_old',
        'memberIds': ['owner_old'],
        'inviteCode': 'LEG123',
        'shoppingListId': 'legacy_fam',
      });

      final found = await repository.getFamilyByInviteCode('leg123');

      expect(found.id, 'legacy_fam');
      expect(found.name, 'Старая семья');
    });

    test('getFamilyByInviteCode выбрасывает исключения при неверном или несуществующем коде', () async {
      await expectLater(
        repository.getFamilyByInviteCode('123'),
        throwsA(isA<InvalidInviteCodeException>()),
      );

      await expectLater(
        repository.getFamilyByInviteCode('ZZZZZZ'),
        throwsA(isA<FamilyNotFoundException>()),
      );
    });

    test('joinFamilyByInviteCode добавляет участника и возвращает обновлённую Family', () async {
      final created = await repository.createFamily('Семья', 'owner_1');

      final joined = await repository.joinFamilyByInviteCode(
        created.inviteCode.toLowerCase(),
        'user_2',
      );

      expect(joined.id, created.id);
      expect(joined.memberIds, containsAll(['owner_1', 'user_2']));
    });

    test('joinFamilyByInviteCode выбрасывает AlreadyMemberException при повторном входе', () async {
      final created = await repository.createFamily('Семья', 'owner_1');

      await expectLater(
        repository.joinFamilyByInviteCode(created.inviteCode, 'owner_1'),
        throwsA(isA<AlreadyMemberException>()),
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
