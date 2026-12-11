import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test, { after, before, beforeEach } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, serverTimestamp, setDoc } from 'firebase/firestore';
import { deleteObject, getBytes, ref, uploadBytes } from 'firebase/storage';

const PROJECT_ID = 'family-grocery-planner-d6c67';
const FIRESTORE_RULES_PATH = path.resolve(import.meta.dirname, '../../firestore.rules');
const STORAGE_RULES_PATH = path.resolve(import.meta.dirname, '../../storage.rules');

let testEnv;

function verifiedStorage(uid) {
  return testEnv
    .authenticatedContext(uid, {
      email: `${uid}@example.com`,
      email_verified: true,
    })
    .storage();
}

function unverifiedStorage(uid) {
  return testEnv
    .authenticatedContext(uid, {
      email: `${uid}@example.com`,
      email_verified: false,
    })
    .storage();
}

function unauthStorage() {
  return testEnv.unauthenticatedContext().storage();
}

async function seedFamilies() {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'families', 'fam_1'), {
      name: 'Семья 1',
      ownerId: 'owner_1',
      // owner_1 намеренно отсутствует в memberIds, чтобы проверить fallback по ownerId
      memberIds: ['member_2'],
      inviteCode: 'AAA111',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });
    await setDoc(doc(db, 'families', 'fam_2'), {
      name: 'Семья 2',
      ownerId: 'other_1',
      memberIds: ['other_1'],
      inviteCode: 'BBB222',
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    });
  });
}

before(async () => {
  const firestoreRules = fs.readFileSync(FIRESTORE_RULES_PATH, 'utf8');
  const storageRules = fs.readFileSync(STORAGE_RULES_PATH, 'utf8');
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: firestoreRules },
    storage: { rules: storageRules },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.clearStorage();
  await seedFamilies();
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

test('1. Неаутентифицированные и неподтверждённые пользователи не могут читать и загружать фото', async () => {
  const payload = new Uint8Array([1, 2, 3, 4]);
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await uploadBytes(
      ref(ctx.storage(), 'families/fam_1/item_thumbnails/seed.jpg'),
      payload,
      { contentType: 'image/jpeg' },
    );
  });

  for (const storage of [unauthStorage(), unverifiedStorage('member_2')]) {
    await assertFails(
      uploadBytes(
        ref(storage, 'families/fam_1/item_thumbnails/denied.jpg'),
        payload,
        { contentType: 'image/jpeg' },
      ),
    );
    await assertFails(
      getBytes(ref(storage, 'families/fam_1/item_thumbnails/seed.jpg')),
    );
  }
});

test('2. Посторонний пользователь и доступ к несуществующей семье блокируются', async () => {
  const payload = new Uint8Array([1, 2, 3, 4]);
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await uploadBytes(
      ref(ctx.storage(), 'families/fam_1/item_thumbnails/seed.jpg'),
      payload,
      { contentType: 'image/jpeg' },
    );
  });

  const outsider = verifiedStorage('outsider_1');
  await assertFails(
    uploadBytes(
      ref(outsider, 'families/fam_1/item_thumbnails/outsider.jpg'),
      payload,
      { contentType: 'image/jpeg' },
    ),
  );
  await assertFails(
    getBytes(ref(outsider, 'families/fam_1/item_thumbnails/seed.jpg')),
  );
  await assertFails(
    uploadBytes(
      ref(outsider, 'families/missing_fam/item_thumbnails/missing.jpg'),
      payload,
      { contentType: 'image/jpeg' },
    ),
  );
});

test('3. Подтверждённый участник и владелец семьи могут загружать, читать и удалять валидные миниатюры', async () => {
  const payload = new Uint8Array([10, 20, 30, 40]);

  const member = verifiedStorage('member_2');
  const memberFile = ref(member, 'families/fam_1/item_thumbnails/m1.jpg');
  await assertSucceeds(uploadBytes(memberFile, payload, { contentType: 'image/jpeg' }));
  await assertSucceeds(getBytes(memberFile));
  await assertSucceeds(deleteObject(memberFile));

  const owner = verifiedStorage('owner_1');
  const ownerFile = ref(owner, 'families/fam_1/item_thumbnails/o1.png');
  await assertSucceeds(uploadBytes(ownerFile, payload, { contentType: 'image/png' }));
  await assertSucceeds(getBytes(ownerFile));
  await assertSucceeds(deleteObject(ownerFile));
});

test('4. Запрещены не-изображения, файлы > 512 КБ и произвольные пути', async () => {
  const member = verifiedStorage('member_2');

  await assertFails(
    uploadBytes(
      ref(member, 'families/fam_1/item_thumbnails/bad.txt'),
      new Uint8Array([1, 2, 3]),
      { contentType: 'text/plain' },
    ),
  );

  const oversized = new Uint8Array(512 * 1024 + 1);
  await assertFails(
    uploadBytes(
      ref(member, 'families/fam_1/item_thumbnails/too_big.jpg'),
      oversized,
      { contentType: 'image/jpeg' },
    ),
  );

  await assertFails(
    uploadBytes(
      ref(member, 'other/fam_1/arbitrary.jpg'),
      new Uint8Array([1, 2, 3]),
      { contentType: 'image/jpeg' },
    ),
  );
});

test('5. Пользователи семьи могут загружать, читать и удалять иконки магазинов в store_icons, посторонние блокируются', async () => {
  const payload = new Uint8Array([10, 20, 30, 40]);

  const member = verifiedStorage('member_2');
  const memberFile = ref(member, 'families/fam_1/store_icons/store_1.jpg');
  await assertSucceeds(uploadBytes(memberFile, payload, { contentType: 'image/jpeg' }));
  await assertSucceeds(getBytes(memberFile));

  const outsider = verifiedStorage('outsider_1');
  await assertFails(
    uploadBytes(
      ref(outsider, 'families/fam_1/store_icons/outsider.jpg'),
      payload,
      { contentType: 'image/jpeg' },
    ),
  );
  await assertFails(getBytes(ref(outsider, 'families/fam_1/store_icons/store_1.jpg')));

  await assertSucceeds(deleteObject(memberFile));
});
