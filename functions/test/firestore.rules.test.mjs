import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test, { after, before, beforeEach } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayRemove,
  arrayUnion,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'family-grocery-planner-d6c67';
const RULES_PATH = path.resolve(import.meta.dirname, '../../firestore.rules');

let testEnv;

function verifiedDb(uid, extraClaims = {}) {
  return testEnv
    .authenticatedContext(uid, {
      email: `${uid}@example.com`,
      email_verified: true,
      ...extraClaims,
    })
    .firestore();
}

function unverifiedDb(uid) {
  return testEnv
    .authenticatedContext(uid, {
      email: `${uid}@example.com`,
      email_verified: false,
    })
    .firestore();
}

function unauthDb() {
  return testEnv.unauthenticatedContext().firestore();
}

async function seedFamily({
  familyId = 'fam_1',
  name = 'Семья Ивановых',
  ownerId = 'owner_1',
  memberIds = ['owner_1', 'member_2'],
  inviteCode = 'ABC123',
  withInviteDoc = true,
} = {}) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'families', familyId), {
      name,
      ownerId,
      memberIds,
      inviteCode,
      shoppingListId: familyId,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });
    if (withInviteDoc) {
      await setDoc(doc(db, 'family_invites', inviteCode), {
        familyId,
        ownerId,
        createdAt: serverTimestamp(),
      });
    }
    for (const uid of memberIds) {
      await setDoc(doc(db, 'users', uid), {
        uid,
        email: `${uid}@example.com`,
        displayName: `User ${uid}`,
        familyId,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
    }
  });
}

before(async () => {
  setLogLevel('error');
  const rules = fs.readFileSync(RULES_PATH, 'utf8');
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

test('1. Неаутентифицированные и неподтверждённые аккаунты блокируются везде', async () => {
  await seedFamily();

  for (const db of [unauthDb(), unverifiedDb('owner_1')]) {
    await assertFails(getDoc(doc(db, 'users', 'owner_1')));
    await assertFails(getDoc(doc(db, 'family_invites', 'ABC123')));
    await assertFails(getDoc(doc(db, 'families', 'fam_1')));
    await assertFails(getDocs(collection(db, 'families', 'fam_1', 'items')));
    await assertFails(
      setDoc(doc(db, 'users', 'owner_1'), {
        uid: 'owner_1',
        email: 'owner_1@example.com',
        familyId: null,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      }),
    );
  }
});

test('2. Серверные коллекции и catch-all закрыты даже для верифицированных пользователей', async () => {
  const db = verifiedDb('owner_1');
  for (const col of [
    'email_verifications',
    'email_verification_limits',
    'registered_emails',
    'mail',
    'arbitrary_collection',
  ]) {
    await assertFails(getDoc(doc(db, col, 'doc_1')));
    await assertFails(setDoc(doc(db, col, 'doc_1'), { test: true }));
  }
});

test('3. Защита от обхода членства через подделку users/{uid}.familyId', async () => {
  await seedFamily({ familyId: 'fam_victim', ownerId: 'victim', memberIds: ['victim'] });
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // Даже если у атакующего в профиле записан чужой familyId, доступ запрещён
    await setDoc(doc(db, 'users', 'attacker'), {
      uid: 'attacker',
      email: 'attacker@example.com',
      familyId: 'fam_victim',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'users', 'attacker_clean'), {
      uid: 'attacker_clean',
      email: 'attacker_clean@example.com',
      familyId: null,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });
  });

  const attackerDb = verifiedDb('attacker');
  await assertFails(getDoc(doc(attackerDb, 'families', 'fam_victim')));
  await assertFails(getDocs(collection(attackerDb, 'families', 'fam_victim', 'items')));
  await assertFails(
    getDocs(query(collection(attackerDb, 'users'), where('familyId', '==', 'fam_victim'))),
  );

  // Попытка прописать себе чужой familyId через update отклоняется правилами
  const cleanAttackerDb = verifiedDb('attacker_clean');
  await assertFails(
    updateDoc(doc(cleanAttackerDb, 'users', 'attacker_clean'), {
      familyId: 'fam_victim',
      updatedAt: serverTimestamp(),
    }),
  );
});

test('4. Коллекция users: свой профиль, участники семьи, запрет глобального листинга и removeMember', async () => {
  const dbUser1 = verifiedDb('user_1');
  await assertSucceeds(
    setDoc(doc(dbUser1, 'users', 'user_1'), {
      uid: 'user_1',
      email: 'user_1@example.com',
      displayName: 'Анна',
      familyId: null,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
  );

  // Попытка сразу записать чужую семью при создании профиля отклоняется
  const dbUserX = verifiedDb('user_x');
  await assertFails(
    setDoc(doc(dbUserX, 'users', 'user_x'), {
      uid: 'user_x',
      email: 'user_x@example.com',
      familyId: 'fam_1',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
  );

  // Нельзя менять uid или createdAt
  await assertFails(
    updateDoc(doc(dbUser1, 'users', 'user_1'), {
      uid: 'other_uid',
      updatedAt: serverTimestamp(),
    }),
  );

  await seedFamily({
    familyId: 'fam_1',
    ownerId: 'owner_1',
    memberIds: ['owner_1', 'member_2'],
  });
  const ownerDb = verifiedDb('owner_1');
  const memberDb = verifiedDb('member_2');
  const strangerDb = verifiedDb('stranger');

  // Глобальный list без фильтрации запрещён, с фильтром familyId участнику разрешён
  await assertFails(getDocs(collection(ownerDb, 'users')));
  await assertFails(
    getDocs(query(collection(strangerDb, 'users'), where('familyId', '==', 'fam_1'))),
  );
  const membersSnap = await assertSucceeds(
    getDocs(query(collection(memberDb, 'users'), where('familyId', '==', 'fam_1'))),
  );
  assert.equal(membersSnap.size, 2);

  // Владелец может отвязать member_2 (removeMember), а не-владелец и посторонний — нет
  await assertFails(
    updateDoc(doc(strangerDb, 'users', 'member_2'), {
      familyId: null,
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'member_2'), {
      displayName: 'Hacked',
      familyId: null,
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    updateDoc(doc(ownerDb, 'users', 'member_2'), {
      familyId: null,
      updatedAt: serverTimestamp(),
    }),
  );
});

test('5. Семья и индекс family_invites: создание batch, поиск по коду, join и leave', async () => {
  const ownerDb = verifiedDb('owner_1');
  const joinerDb = verifiedDb('joiner_3');
  const strangerDb = verifiedDb('stranger_4');

  // Атомарное создание семьи и family_invites/{code}
  const createBatch = writeBatch(ownerDb);
  createBatch.set(doc(ownerDb, 'families', 'fam_new'), {
    name: 'Наша Семья',
    ownerId: 'owner_1',
    memberIds: ['owner_1'],
    customStores: [],
    customTags: [],
    inviteCode: 'XYZ789',
    shoppingListId: 'fam_new',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  createBatch.set(doc(ownerDb, 'family_invites', 'XYZ789'), {
    familyId: 'fam_new',
    ownerId: 'owner_1',
    createdAt: serverTimestamp(),
  });
  await assertSucceeds(createBatch.commit());

  // Список всех инвайтов и список семей закрыты; точечный get инвайта разрешён
  await assertFails(getDocs(collection(joinerDb, 'family_invites')));
  await assertFails(
    getDocs(query(collection(joinerDb, 'families'), where('inviteCode', '==', 'XYZ789'))),
  );
  await assertFails(getDoc(doc(joinerDb, 'families', 'fam_new')));
  const inviteSnap = await assertSucceeds(getDoc(doc(joinerDb, 'family_invites', 'XYZ789')));
  assert.equal(inviteSnap.data().familyId, 'fam_new');

  // При попытке join нельзя менять ничего кроме memberIds (+себя) и updatedAt
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      name: 'Hijacked',
      memberIds: arrayUnion('joiner_3'),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: ['joiner_3'], // попытка выкинуть владельца
      updatedAt: serverTimestamp(),
    }),
  );

  // Валидный join по инвайту проходит, и сразу после этого joiner может читать семью и привязать свой профиль
  await assertSucceeds(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: arrayUnion('joiner_3'),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(getDoc(doc(joinerDb, 'families', 'fam_new')));
  await assertFails(getDoc(doc(strangerDb, 'families', 'fam_new')));

  // Обычный участник не может сменить ownerId, inviteCode или кикнуть владельца
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      ownerId: 'joiner_3',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      inviteCode: 'NEW999',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: arrayRemove('owner_1'),
      updatedAt: serverTimestamp(),
    }),
  );

  // Обычный участник может обновить бюджет семьи и затем сам выйти (self-leave)
  await assertSucceeds(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      monthlyBudget: 1200,
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: arrayRemove('joiner_3'),
      updatedAt: serverTimestamp(),
    }),
  );

  // Владелец может удалить семью и инвайт при выходе последнего участника
  const leaveLastBatch = writeBatch(ownerDb);
  leaveLastBatch.delete(doc(ownerDb, 'families', 'fam_new'));
  leaveLastBatch.delete(doc(ownerDb, 'family_invites', 'XYZ789'));
  await assertSucceeds(leaveLastBatch.commit());
});

test('6. Передача прав владельца и удаление инвайта новым владельцем при последнем leaveFamily', async () => {
  await seedFamily({
    familyId: 'fam_xfer',
    ownerId: 'owner_1',
    memberIds: ['owner_1', 'member_2'],
    inviteCode: 'TRF456',
  });
  const ownerDb = verifiedDb('owner_1');
  const member2Db = verifiedDb('member_2');

  // Бывший владелец передаёт права member_2 и выходит
  await assertSucceeds(
    updateDoc(doc(ownerDb, 'families', 'fam_xfer'), {
      memberIds: ['member_2'],
      ownerId: 'member_2',
      updatedAt: serverTimestamp(),
    }),
  );

  // Новый владелец (хотя family_invites.ownerId остался прежним) может удалить и семью, и инвайт
  const cleanupBatch = writeBatch(member2Db);
  cleanupBatch.delete(doc(member2Db, 'families', 'fam_xfer'));
  cleanupBatch.delete(doc(member2Db, 'family_invites', 'TRF456'));
  await assertSucceeds(cleanupBatch.commit());
});

test('7. Подколлекции lists, items, transactions, activities и barcode_cache', async () => {
  await seedFamily({
    familyId: 'fam_sub',
    ownerId: 'owner_1',
    memberIds: ['owner_1', 'member_2'],
  });
  const memberDb = verifiedDb('member_2');
  const strangerDb = verifiedDb('stranger');

  // lists: создание, обновление, запрет чужим и невалидным именам
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'lists', 'list_1'), {
      id: 'list_1',
      familyId: 'fam_sub',
      name: 'На неделю',
      emoji: 'cart',
      createdBy: 'member_2',
      isDone: false,
      isArchived: false,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(strangerDb, 'families', 'fam_sub', 'lists', 'list_hack'), {
      id: 'list_hack',
      familyId: 'fam_sub',
      name: 'Hack',
      createdBy: 'stranger',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(memberDb, 'families', 'fam_sub', 'lists', 'list_1'), {
      createdBy: 'someone_else',
      updatedAt: serverTimestamp(),
    }),
  );

  // items: создание, отметка покупки, валидация лимитов
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_1'), {
      id: 'item_1',
      listId: 'list_1',
      familyId: 'fam_sub',
      name: 'Молоко',
      brand: null,
      size: null,
      quantity: 2,
      storeKey: 'walmart',
      estimatedPrice: 3.5,
      currency: 'USD',
      note: null,
      isDone: false,
      addedBy: 'member_2',
      authorAvatarIndex: 1,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    updateDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_1'), {
      isDone: true,
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_1'), {
      quantity: -1,
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(getDoc(doc(strangerDb, 'families', 'fam_sub', 'items', 'item_1')));

  // activities: проверка authorId == auth.uid и enum type
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'activities', 'act_1'), {
      id: 'act_1',
      familyId: 'fam_sub',
      authorId: 'member_2',
      authorName: 'Мария',
      authorAvatarIndex: 1,
      type: 'itemAdded',
      itemId: 'item_1',
      itemTitle: 'Молоко',
      details: '2',
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'activities', 'act_spoof'), {
      id: 'act_spoof',
      familyId: 'fam_sub',
      authorId: 'owner_1',
      authorName: 'Fake',
      authorAvatarIndex: 0,
      type: 'itemAdded',
      createdAt: serverTimestamp(),
    }),
  );

  // barcode_cache: валидация suggestedStore
  await assertSucceeds(
    setDoc(
      doc(memberDb, 'families', 'fam_sub', 'barcode_cache', '0123456789012'),
      {
        barcode: '0123456789012',
        name: 'Whole Milk',
        suggestedStore: 'walmart',
        source: 'walmart_api',
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    ),
  );
  await assertFails(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'barcode_cache', '0123456789013'), {
      barcode: '0123456789013',
      name: 'Bad',
      suggestedStore: 'invalid_store',
      source: 'test',
      updatedAt: serverTimestamp(),
    }),
  );

  // transactions
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'transactions', 'tx_1'), {
      id: 'tx_1',
      familyId: 'fam_sub',
      amount: 7.0,
      createdAt: serverTimestamp(),
    }),
  );
  await assertFails(getDoc(doc(strangerDb, 'families', 'fam_sub', 'transactions', 'tx_1')));
});

test('8. Выход последнего участника из старой семьи без документа в family_invites', async () => {
  await seedFamily({
    familyId: 'fam_legacy',
    ownerId: 'owner_1',
    memberIds: ['owner_1'],
    inviteCode: 'OLD999',
    withInviteDoc: false,
  });
  const ownerDb = verifiedDb('owner_1');

  // Прямое удаление несуществующего family_invites/OLD999 отклоняется правилами
  const failingBatch = writeBatch(ownerDb);
  failingBatch.delete(doc(ownerDb, 'families', 'fam_legacy'));
  failingBatch.delete(doc(ownerDb, 'family_invites', 'OLD999'));
  failingBatch.set(
    doc(ownerDb, 'users', 'owner_1'),
    { familyId: null, updatedAt: serverTimestamp() },
    { merge: true },
  );
  await assertFails(failingBatch.commit());

  // Корректный поток leaveFamily: проверяем существование инвайта и удаляем только существующий
  const inviteSnap = await assertSucceeds(getDoc(doc(ownerDb, 'family_invites', 'OLD999')));
  assert.equal(inviteSnap.exists(), false);

  const okBatch = writeBatch(ownerDb);
  okBatch.delete(doc(ownerDb, 'families', 'fam_legacy'));
  okBatch.set(
    doc(ownerDb, 'users', 'owner_1'),
    { familyId: null, updatedAt: serverTimestamp() },
    { merge: true },
  );
  await assertSucceeds(okBatch.commit());
});
