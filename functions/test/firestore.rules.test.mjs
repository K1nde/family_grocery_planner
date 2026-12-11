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
    'family_join_limits',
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

  // Список всех инвайтов, список семей и точечный get инвайта посторонними закрыты (только владелец)
  await assertFails(getDocs(collection(joinerDb, 'family_invites')));
  await assertFails(
    getDocs(query(collection(joinerDb, 'families'), where('inviteCode', '==', 'XYZ789'))),
  );
  await assertFails(getDoc(doc(joinerDb, 'families', 'fam_new')));
  await assertFails(getDoc(doc(joinerDb, 'family_invites', 'XYZ789')));
  const ownerInviteSnap = await assertSucceeds(getDoc(doc(ownerDb, 'family_invites', 'XYZ789')));
  assert.equal(ownerInviteSnap.data().familyId, 'fam_new');

  // Сквоттинг / подмена family_invites для чужой семьи запрещены
  await assertFails(
    setDoc(doc(strangerDb, 'family_invites', 'HACK99'), {
      familyId: 'fam_new',
      ownerId: 'stranger_4',
      createdAt: serverTimestamp(),
    }),
  );

  // Прямое добавление себя в семью со стороны клиента (IDOR-обход) запрещено,
  // в том числе при попытке менять сопутствующие поля или состав
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      name: 'Hijacked',
      memberIds: arrayUnion('joiner_3'),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: ['joiner_3'],
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: arrayUnion('joiner_3'),
      updatedAt: serverTimestamp(),
    }),
  );

  // Вступление происходит исключительно через Cloud Function (Admin SDK)
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const adminDb = ctx.firestore();
    await updateDoc(doc(adminDb, 'families', 'fam_new'), {
      memberIds: arrayUnion('joiner_3'),
      updatedAt: serverTimestamp(),
    });
  });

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

  // Исключённый / вышедший участник не может вернуть себя в семью напрямую
  await assertFails(
    updateDoc(doc(joinerDb, 'families', 'fam_new'), {
      memberIds: arrayUnion('joiner_3'),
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
  // imageUrl в items: допустимы https://, http://, null, ''; локальные пути запрещены
  await assertSucceeds(
    updateDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_1'), {
      imageUrl: 'https://example.com/milk.jpg',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    updateDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_1'), {
      imageUrl: null,
      updatedAt: serverTimestamp(),
    }),
  );
  for (const badImageUrl of ['/tmp/local.jpg', 'file:///var/photo.jpg']) {
    await assertFails(
      updateDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_1'), {
        imageUrl: badImageUrl,
        updatedAt: serverTimestamp(),
      }),
    );
    await assertFails(
      setDoc(doc(memberDb, 'families', 'fam_sub', 'items', 'item_bad_img'), {
        id: 'item_bad_img',
        listId: 'list_1',
        familyId: 'fam_sub',
        name: 'Bad Image',
        quantity: 1,
        storeKey: 'walmart',
        currency: 'USD',
        isDone: false,
        addedBy: 'member_2',
        imageUrl: badImageUrl,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      }),
    );
  }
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
  // barcode_cache.imageUrl: допустимы https:// и null, локальные пути запрещены
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'barcode_cache', '0123456789014'), {
      barcode: '0123456789014',
      name: 'With HTTPS Image',
      suggestedStore: 'walmart',
      imageUrl: 'https://example.com/product.jpg',
      source: 'walmart_api',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'barcode_cache', '0123456789015'), {
      barcode: '0123456789015',
      name: 'With Null Image',
      suggestedStore: 'kroger',
      imageUrl: null,
      source: 'kroger_api',
      updatedAt: serverTimestamp(),
    }),
  );
  for (const badImageUrl of ['/tmp/local.jpg', 'file:///var/photo.jpg']) {
    await assertFails(
      setDoc(doc(memberDb, 'families', 'fam_sub', 'barcode_cache', '0123456789016'), {
        barcode: '0123456789016',
        name: 'Bad Image',
        suggestedStore: 'other',
        imageUrl: badImageUrl,
        source: 'test',
        updatedAt: serverTimestamp(),
      }),
    );
    await assertFails(
      updateDoc(doc(memberDb, 'families', 'fam_sub', 'barcode_cache', '0123456789012'), {
        imageUrl: badImageUrl,
        updatedAt: serverTimestamp(),
      }),
    );
  }

  // transactions
  await assertSucceeds(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'transactions', 'tx_1'), {
      id: 'tx_1',
      itemId: 'tx_1',
      familyId: 'fam_sub',
      listId: 'list_1',
      name: 'Milk',
      quantity: 2,
      estimatedPrice: 7.0,
      createdAt: serverTimestamp(),
      purchasedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(memberDb, 'families', 'fam_sub', 'transactions', 'tx_bad'), {
      id: 'tx_bad',
      familyId: 'fam_sub',
      unknownField: 1,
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

  // Корректный поток leaveFamily: для несуществующего инвайта get отклоняется permission-denied
  // (FamilyRepository.leaveFamily ловит это исключение) и удаляет только существующую семью
  await assertFails(getDoc(doc(ownerDb, 'family_invites', 'OLD999')));

  const okBatch = writeBatch(ownerDb);
  okBatch.delete(doc(ownerDb, 'families', 'fam_legacy'));
  okBatch.set(
    doc(ownerDb, 'users', 'owner_1'),
    { familyId: null, updatedAt: serverTimestamp() },
    { merge: true },
  );
  await assertSucceeds(okBatch.commit());
});

test('9. Настройки уведомлений (notificationPrefs, preferredLocale) и приватная подколлекция fcm_tokens', async () => {
  await seedFamily({
    familyId: 'fam_fcm',
    ownerId: 'owner_1',
    memberIds: ['owner_1', 'member_2'],
  });
  const ownerDb = verifiedDb('owner_1');
  const memberDb = verifiedDb('member_2');
  const strangerDb = verifiedDb('stranger');

  // Позитив: владелец обновляет users/{uid} с частичным и полным notificationPrefs и preferredLocale ('ru', 'en', null)
  await assertSucceeds(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      notificationPrefs: {
        itemAdded: true,
        itemStatusChanged: false,
      },
      preferredLocale: 'ru',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      notificationPrefs: {
        itemAdded: true,
        itemDeleted: false,
        itemEdited: true,
        itemStatusChanged: true,
        userJoined: false,
      },
      preferredLocale: 'en',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      notificationPrefs: null,
      preferredLocale: null,
      updatedAt: serverTimestamp(),
    }),
  );

  // Негатив: неизвестный ключ или не-boolean в notificationPrefs отклоняются
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      notificationPrefs: {
        itemAdded: true,
        unknownKey: true,
      },
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      notificationPrefs: {
        itemAdded: 'yes',
      },
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      notificationPrefs: 'all',
      updatedAt: serverTimestamp(),
    }),
  );

  // Негатив: недопустимый preferredLocale ('fr' или не-строка) отклоняется
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      preferredLocale: 'fr',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'owner_1'), {
      preferredLocale: 123,
      updatedAt: serverTimestamp(),
    }),
  );

  // Позитив: владелец создаёт, читает, обновляет и удаляет fcm_tokens
  const ownerTokenRef = doc(ownerDb, 'users', 'owner_1', 'fcm_tokens', 'tok_ios_1');
  await assertSucceeds(
    setDoc(ownerTokenRef, {
      token: 'fcm-device-token-abc123',
      platform: 'ios',
      locale: 'ru',
      updatedAt: serverTimestamp(),
    }),
  );
  const tokenSnap = await assertSucceeds(getDoc(ownerTokenRef));
  assert.equal(tokenSnap.data().platform, 'ios');
  const tokensList = await assertSucceeds(
    getDocs(collection(ownerDb, 'users', 'owner_1', 'fcm_tokens')),
  );
  assert.equal(tokensList.size, 1);

  await assertSucceeds(
    updateDoc(ownerTokenRef, {
      token: 'fcm-device-token-xyz789',
      platform: 'macos',
      locale: 'en-US',
      updatedAt: serverTimestamp(),
    }),
  );

  // Негатив: другой участник той же семьи и посторонний не могут читать, создавать, обновлять или удалять fcm_tokens владельца
  const memberViewOfOwnerToken = doc(memberDb, 'users', 'owner_1', 'fcm_tokens', 'tok_ios_1');
  await assertFails(getDoc(memberViewOfOwnerToken));
  await assertFails(getDocs(collection(memberDb, 'users', 'owner_1', 'fcm_tokens')));
  await assertFails(
    setDoc(doc(memberDb, 'users', 'owner_1', 'fcm_tokens', 'tok_hijack'), {
      token: 'hijacked-token',
      platform: 'android',
      locale: 'en',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(memberViewOfOwnerToken, {
      locale: 'en',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(deleteDoc(memberViewOfOwnerToken));
  await assertFails(getDoc(doc(strangerDb, 'users', 'owner_1', 'fcm_tokens', 'tok_ios_1')));

  // Негатив: невалидная платформа, отсутствующее обязательное поле или лишнее поле в fcm_tokens отклоняются
  await assertFails(
    setDoc(doc(ownerDb, 'users', 'owner_1', 'fcm_tokens', 'tok_bad_platform'), {
      token: 'fcm-token',
      platform: 'windows',
      locale: 'en',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(ownerDb, 'users', 'owner_1', 'fcm_tokens', 'tok_missing_field'), {
      token: 'fcm-token',
      platform: 'android',
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(ownerDb, 'users', 'owner_1', 'fcm_tokens', 'tok_extra_field'), {
      token: 'fcm-token',
      platform: 'web',
      locale: 'en',
      extra: true,
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(ownerTokenRef, {
      platform: 'linux',
      updatedAt: serverTimestamp(),
    }),
  );

  // Позитив: владелец может удалить свой токен
  await assertSucceeds(deleteDoc(ownerTokenRef));
});

test('10. activities: валидация listId и ограничение update/delete автором или владельцем семьи', async () => {
  await seedFamily({
    familyId: 'fam_act',
    ownerId: 'owner_1',
    memberIds: ['owner_1', 'member_2', 'member_3'],
  });
  const ownerDb = verifiedDb('owner_1');
  const member2Db = verifiedDb('member_2');
  const member3Db = verifiedDb('member_3');

  const baseActivity = (id, authorId = 'member_2', extra = {}) => ({
    id,
    familyId: 'fam_act',
    authorId,
    authorName: 'Мария',
    authorAvatarIndex: 1,
    type: 'itemAdded',
    itemId: 'item_1',
    itemTitle: 'Хлеб',
    details: '1',
    createdAt: serverTimestamp(),
    ...extra,
  });

  // Позитив: создание с валидным listId (строка <= 128 или null)
  await assertSucceeds(
    setDoc(
      doc(member2Db, 'families', 'fam_act', 'activities', 'act_with_list'),
      baseActivity('act_with_list', 'member_2', { listId: 'list_1' }),
    ),
  );
  await assertSucceeds(
    setDoc(
      doc(member2Db, 'families', 'fam_act', 'activities', 'act_null_list'),
      baseActivity('act_null_list', 'member_2', { listId: null }),
    ),
  );
  await assertSucceeds(
    setDoc(
      doc(member2Db, 'families', 'fam_act', 'activities', 'act_max_list'),
      baseActivity('act_max_list', 'member_2', { listId: 'a'.repeat(128) }),
    ),
  );

  // Негатив: невалидный listId (не-строка, пустая строка, > 128 символов) отклоняется
  for (const [idx, badListId] of [123, true, '', 'a'.repeat(129)].entries()) {
    await assertFails(
      setDoc(
        doc(member2Db, 'families', 'fam_act', 'activities', `act_bad_list_${idx}`),
        baseActivity(`act_bad_list_${idx}`, 'member_2', { listId: badListId }),
      ),
    );
  }

  // Другой участник семьи (не автор и не владелец) не может обновлять или удалять чужое событие
  await assertFails(
    updateDoc(doc(member3Db, 'families', 'fam_act', 'activities', 'act_with_list'), {
      details: 'tampered',
    }),
  );
  await assertFails(
    deleteDoc(doc(member3Db, 'families', 'fam_act', 'activities', 'act_with_list')),
  );

  // Автор может обновлять своё событие (но не immutable-поля) и удалять его
  await assertSucceeds(
    updateDoc(doc(member2Db, 'families', 'fam_act', 'activities', 'act_with_list'), {
      details: '2',
      listId: 'list_2',
    }),
  );
  await assertFails(
    updateDoc(doc(member2Db, 'families', 'fam_act', 'activities', 'act_with_list'), {
      authorId: 'member_3',
    }),
  );

  // Владелец семьи может обновлять и удалять событие другого участника
  await assertSucceeds(
    updateDoc(doc(ownerDb, 'families', 'fam_act', 'activities', 'act_with_list'), {
      details: 'edited by owner',
    }),
  );
  await assertSucceeds(
    deleteDoc(doc(ownerDb, 'families', 'fam_act', 'activities', 'act_null_list')),
  );

  // Автор может удалить своё событие
  await assertSucceeds(
    deleteDoc(doc(member2Db, 'families', 'fam_act', 'activities', 'act_with_list')),
  );
});
