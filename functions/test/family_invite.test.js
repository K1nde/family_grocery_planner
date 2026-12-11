'use strict';

const assert = require('node:assert/strict');
const test = require('node:test');

const {
  MAX_FAMILY_MEMBERS,
  INVITE_CODE_ALPHABET,
  normalizeInviteCode,
  generateInviteCode,
  joinFamilyTransaction,
  rotateFamilyInviteTransaction,
} = require('../family_invite');

function createMockDb({ invites = {}, families = {}, users = {} } = {}) {
  const updatedCalls = [];
  const setCalls = [];
  const deletedCalls = [];

  function makeDocRef(collectionName, id) {
    return { collectionName, id };
  }

  function makeDocSnap(id, data, ref) {
    return {
      id,
      ref,
      exists: data !== undefined,
      data: () => (data === undefined ? undefined : { ...data }),
    };
  }

  function getStore(collectionName) {
    if (collectionName === 'family_invites') return invites;
    if (collectionName === 'families') return families;
    if (collectionName === 'users') return users;
    throw new Error(`Unknown collection: ${collectionName}`);
  }

  const db = {
    updatedCalls,
    setCalls,
    deletedCalls,
    collection(name) {
      return {
        doc(id) {
          return makeDocRef(name, id);
        },
        where(field, op, value) {
          return {
            limit(limitCount) {
              return { __query: { name, field, op, value, limitCount } };
            },
          };
        },
      };
    },
    async runTransaction(fn) {
      let wrote = false;
      const tx = {
        async get(target) {
          assert.equal(
            wrote,
            false,
            'Firestore transactions require all reads before any write',
          );
          if (target.__query) {
            const { name, field, op, value, limitCount } = target.__query;
            assert.equal(name, 'families');
            assert.equal(op, '==');
            const matches = Object.entries(families)
              .filter(([, data]) => data[field] === value)
              .slice(0, limitCount)
              .map(([id, data]) =>
                makeDocSnap(id, data, makeDocRef('families', id)),
              );
            return {
              empty: matches.length === 0,
              docs: matches,
            };
          }
          const store = getStore(target.collectionName);
          return makeDocSnap(target.id, store[target.id], target);
        },
        update(ref, payload) {
          wrote = true;
          updatedCalls.push({ ref, payload });
        },
        set(ref, payload, options) {
          wrote = true;
          setCalls.push({ ref, payload, options });
        },
        delete(ref) {
          wrote = true;
          deletedCalls.push({ ref });
        },
      };
      return fn(tx);
    },
  };

  return db;
}

test('normalizeInviteCode тримит, переводит в верхний регистр и отклоняет неверный формат', () => {
  assert.equal(normalizeInviteCode(' ab12cd '), 'AB12CD');
  assert.equal(normalizeInviteCode('XYZ789'), 'XYZ789');
  assert.equal(normalizeInviteCode('12345'), null);
  assert.equal(normalizeInviteCode('1234567'), null);
  assert.equal(normalizeInviteCode('AB-123'), null);
  assert.equal(normalizeInviteCode(null), null);
  assert.equal(normalizeInviteCode(123456), null);
});

test('joinFamilyTransaction: успешное вступление через индекс family_invites', async () => {
  const db = createMockDb({
    invites: {
      ABC123: { familyId: 'fam_1', ownerId: 'owner_1' },
    },
    families: {
      fam_1: {
        ownerId: 'owner_1',
        inviteCode: 'ABC123',
        memberIds: ['owner_1'],
      },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_2',
    inviteCode: 'ABC123',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, {
    status: 'ok',
    familyId: 'fam_1',
    previousFamilyId: null,
  });
  assert.equal(db.updatedCalls.length, 1);
  assert.equal(db.updatedCalls[0].ref.id, 'fam_1');
  assert.deepEqual(db.updatedCalls[0].payload, {
    memberIds: ['owner_1', 'user_2'],
    updatedAt: 'SERVER_TS',
  });
  assert.equal(db.setCalls.length, 1);
  assert.equal(db.setCalls[0].ref.collectionName, 'users');
  assert.equal(db.setCalls[0].ref.id, 'user_2');
  assert.deepEqual(db.setCalls[0].payload, {
    familyId: 'fam_1',
    updatedAt: 'SERVER_TS',
  });
  assert.deepEqual(db.setCalls[0].options, { merge: true });
});

test('joinFamilyTransaction: legacy-фоллбэк без записи в family_invites', async () => {
  const db = createMockDb({
    families: {
      legacy_1: {
        ownerId: 'owner_old',
        inviteCode: 'LEG123',
        memberIds: ['owner_old'],
      },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_2',
    inviteCode: 'LEG123',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, {
    status: 'ok',
    familyId: 'legacy_1',
    previousFamilyId: null,
  });
  assert.equal(db.updatedCalls.length, 1);
  assert.deepEqual(db.updatedCalls[0].payload.memberIds, ['owner_old', 'user_2']);
  assert.equal(db.setCalls.length, 1);
  assert.equal(db.setCalls[0].ref.id, 'user_2');
  assert.equal(db.setCalls[0].payload.familyId, 'legacy_1');
});

test('joinFamilyTransaction: устаревший индекс с несовпадающим inviteCode возвращает not-found', async () => {
  const db = createMockDb({
    invites: {
      OLD123: { familyId: 'fam_1', ownerId: 'owner_1' },
    },
    families: {
      fam_1: {
        ownerId: 'owner_1',
        inviteCode: 'NEW999',
        memberIds: ['owner_1'],
      },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_2',
    inviteCode: 'OLD123',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, { status: 'not-found' });
  assert.equal(db.updatedCalls.length, 0);
});

test('joinFamilyTransaction: несуществующая семья возвращает not-found', async () => {
  const db = createMockDb({
    invites: {
      MISS11: { familyId: 'fam_missing', ownerId: 'owner_1' },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_2',
    inviteCode: 'MISS11',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, { status: 'not-found' });
  assert.equal(db.updatedCalls.length, 0);
});

test('joinFamilyTransaction: повторный вход участника или владельца возвращает already-member', async () => {
  const db = createMockDb({
    invites: {
      ABC123: { familyId: 'fam_1', ownerId: 'owner_1' },
    },
    families: {
      fam_1: {
        ownerId: 'owner_1',
        inviteCode: 'ABC123',
        memberIds: ['owner_1', 'member_2'],
      },
    },
  });

  const resMember = await joinFamilyTransaction({
    db,
    uid: 'member_2',
    inviteCode: 'ABC123',
    serverTimestamp: () => 'SERVER_TS',
  });
  const resOwner = await joinFamilyTransaction({
    db,
    uid: 'owner_1',
    inviteCode: 'ABC123',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(resMember, { status: 'already-member' });
  assert.deepEqual(resOwner, { status: 'already-member' });
  assert.equal(db.updatedCalls.length, 0);
});

test('joinFamilyTransaction: при достижении лимита участников возвращает family-full', async () => {
  const fullMembers = Array.from(
    { length: MAX_FAMILY_MEMBERS },
    (_, i) => `user_${i}`,
  );
  const db = createMockDb({
    invites: {
      FULL50: { familyId: 'fam_full', ownerId: 'user_0' },
    },
    families: {
      fam_full: {
        ownerId: 'user_0',
        inviteCode: 'FULL50',
        memberIds: fullMembers,
      },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'new_user',
    inviteCode: 'FULL50',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, { status: 'family-full' });
  assert.equal(db.updatedCalls.length, 0);
  assert.equal(db.setCalls.length, 0);
  assert.equal(db.deletedCalls.length, 0);
});

test('joinFamilyTransaction: переход из прежней семьи единственным участником удаляет её и её inviteCode', async () => {
  const db = createMockDb({
    invites: {
      OLD111: { familyId: 'fam_old', ownerId: 'user_1' },
      NEW222: { familyId: 'fam_new', ownerId: 'owner_new' },
    },
    families: {
      fam_old: {
        ownerId: 'user_1',
        inviteCode: 'OLD111',
        memberIds: ['user_1'],
      },
      fam_new: {
        ownerId: 'owner_new',
        inviteCode: 'NEW222',
        memberIds: ['owner_new'],
      },
    },
    users: {
      user_1: { familyId: 'fam_old' },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_1',
    inviteCode: 'NEW222',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, {
    status: 'ok',
    familyId: 'fam_new',
    previousFamilyId: 'fam_old',
  });
  assert.equal(db.updatedCalls.length, 1);
  assert.equal(db.updatedCalls[0].ref.id, 'fam_new');
  assert.deepEqual(db.updatedCalls[0].payload.memberIds, ['owner_new', 'user_1']);

  assert.equal(db.deletedCalls.length, 2);
  assert.deepEqual(
    db.deletedCalls.map((c) => `${c.ref.collectionName}/${c.ref.id}`),
    ['families/fam_old', 'family_invites/OLD111'],
  );

  assert.equal(db.setCalls.length, 1);
  assert.equal(db.setCalls[0].ref.id, 'user_1');
  assert.equal(db.setCalls[0].payload.familyId, 'fam_new');
});

test('joinFamilyTransaction: переход владельца при наличии других участников передаёт ownerId', async () => {
  const db = createMockDb({
    invites: {
      NEW222: { familyId: 'fam_new', ownerId: 'owner_new' },
    },
    families: {
      fam_old: {
        ownerId: 'user_1',
        inviteCode: 'OLD111',
        memberIds: ['user_1', 'member_keep'],
      },
      fam_new: {
        ownerId: 'owner_new',
        inviteCode: 'NEW222',
        memberIds: ['owner_new'],
      },
    },
    users: {
      user_1: { familyId: 'fam_old' },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_1',
    inviteCode: 'NEW222',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, {
    status: 'ok',
    familyId: 'fam_new',
    previousFamilyId: 'fam_old',
  });
  assert.equal(db.deletedCalls.length, 0);
  assert.equal(db.updatedCalls.length, 2);
  assert.equal(db.updatedCalls[0].ref.id, 'fam_new');
  assert.deepEqual(db.updatedCalls[1].ref.id, 'fam_old');
  assert.deepEqual(db.updatedCalls[1].payload, {
    memberIds: ['member_keep'],
    ownerId: 'member_keep',
    updatedAt: 'SERVER_TS',
  });
  assert.equal(db.setCalls[0].payload.familyId, 'fam_new');
});

test('joinFamilyTransaction: переход обычного участника удаляет его из прежней семьи без смены ownerId', async () => {
  const db = createMockDb({
    invites: {
      NEW222: { familyId: 'fam_new', ownerId: 'owner_new' },
    },
    families: {
      fam_old: {
        ownerId: 'owner_old',
        inviteCode: 'OLD111',
        memberIds: ['owner_old', 'user_1'],
      },
      fam_new: {
        ownerId: 'owner_new',
        inviteCode: 'NEW222',
        memberIds: ['owner_new'],
      },
    },
    users: {
      user_1: { familyId: 'fam_old' },
    },
  });

  const res = await joinFamilyTransaction({
    db,
    uid: 'user_1',
    inviteCode: 'NEW222',
    serverTimestamp: () => 'SERVER_TS',
  });

  assert.deepEqual(res, {
    status: 'ok',
    familyId: 'fam_new',
    previousFamilyId: 'fam_old',
  });
  assert.equal(db.deletedCalls.length, 0);
  assert.equal(db.updatedCalls.length, 2);
  assert.equal(db.updatedCalls[1].ref.id, 'fam_old');
  assert.deepEqual(db.updatedCalls[1].payload, {
    memberIds: ['owner_old'],
    updatedAt: 'SERVER_TS',
  });
  assert.equal(db.updatedCalls[1].payload.ownerId, undefined);
  assert.equal(db.setCalls[0].payload.familyId, 'fam_new');
});

test('rotateFamilyInviteTransaction: владелец перевыпускает код, удаляя старый индекс и создавая новый', async () => {
  const db = createMockDb({
    invites: {
      OLD123: { familyId: 'fam_1', ownerId: 'owner_1' },
    },
    families: {
      fam_1: {
        ownerId: 'owner_1',
        inviteCode: 'OLD123',
        memberIds: ['owner_1', 'member_2'],
      },
    },
  });

  const code = generateInviteCode();
  assert.equal(code.length, 6);
  for (const ch of code) {
    assert.ok(INVITE_CODE_ALPHABET.includes(ch));
  }

  const res = await rotateFamilyInviteTransaction({
    db,
    uid: 'owner_1',
    familyId: 'fam_1',
    serverTimestamp: () => 'SERVER_TS',
    generateCode: () => 'NEW789',
  });

  assert.deepEqual(res, {
    status: 'ok',
    familyId: 'fam_1',
    inviteCode: 'NEW789',
    previousInviteCode: 'OLD123',
  });
  assert.equal(db.updatedCalls.length, 1);
  assert.deepEqual(db.updatedCalls[0].payload, {
    inviteCode: 'NEW789',
    updatedAt: 'SERVER_TS',
  });
  assert.equal(db.setCalls.length, 1);
  assert.equal(db.setCalls[0].ref.collectionName, 'family_invites');
  assert.equal(db.setCalls[0].ref.id, 'NEW789');
  assert.equal(db.deletedCalls.length, 1);
  assert.equal(db.deletedCalls[0].ref.collectionName, 'family_invites');
  assert.equal(db.deletedCalls[0].ref.id, 'OLD123');
});

test('rotateFamilyInviteTransaction: отклоняет не-владельца и отсутствующую семью', async () => {
  const db = createMockDb({
    families: {
      fam_1: {
        ownerId: 'owner_1',
        inviteCode: 'OLD123',
        memberIds: ['owner_1', 'member_2'],
      },
    },
  });

  const denied = await rotateFamilyInviteTransaction({
    db,
    uid: 'member_2',
    familyId: 'fam_1',
    serverTimestamp: () => 'SERVER_TS',
  });
  assert.deepEqual(denied, { status: 'permission-denied' });

  const missing = await rotateFamilyInviteTransaction({
    db,
    uid: 'owner_1',
    familyId: 'fam_missing',
    serverTimestamp: () => 'SERVER_TS',
  });
  assert.deepEqual(missing, { status: 'not-found' });
});
