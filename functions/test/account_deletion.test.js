'use strict';

const assert = require('node:assert/strict');
const test = require('node:test');

const {
  RECENT_AUTH_MAX_AGE_SECONDS,
  FAMILY_SUBCOLLECTIONS,
  isAuthRecentEnough,
  cleanupDeletedFamilyResources,
  deleteUserAccountData,
} = require('../account_deletion');

function createDeletionMockDb({
  users = {},
  families = {},
  invites = {},
  subcollections = {},
  fcmTokens = {},
} = {}) {
  const deletedDocs = [];
  const deletedPrefixes = [];
  const recursiveDeleted = [];
  const familyUpdates = [];
  const deletedAuthUids = [];

  function makeSubDocRef(path) {
    return {
      path,
      async delete() {
        deletedDocs.push(path);
      },
    };
  }

  const db = {
    deletedDocs,
    recursiveDeleted,
    familyUpdates,
    collection(colName) {
      if (colName === 'users') {
        return {
          doc(uid) {
            return {
              collectionName: 'users',
              id: uid,
              async get() {
                const data = users[uid];
                return {
                  exists: data !== undefined,
                  data: () => (data === undefined ? undefined : { ...data }),
                };
              },
              async delete() {
                delete users[uid];
                deletedDocs.push(`users/${uid}`);
              },
              collection(subCol) {
                assert.equal(subCol, 'fcm_tokens');
                return {
                  async get() {
                    const docsMap = fcmTokens[uid] || {};
                    const docs = Object.keys(docsMap).map((id) => ({
                      id,
                      ref: makeSubDocRef(`users/${uid}/fcm_tokens/${id}`),
                    }));
                    return { empty: docs.length === 0, docs };
                  },
                };
              },
            };
          },
        };
      }

      if (colName === 'families') {
        return {
          doc(familyId) {
            return {
              collectionName: 'families',
              id: familyId,
              collection(subCol) {
                return {
                  async get() {
                    const list =
                      (subcollections[familyId] && subcollections[familyId][subCol]) ||
                      [];
                    const docs = list.map((id) => ({
                      id,
                      ref: makeSubDocRef(`families/${familyId}/${subCol}/${id}`),
                    }));
                    return { empty: docs.length === 0, docs };
                  },
                };
              },
            };
          },
        };
      }

      if (colName === 'family_invites') {
        return {
          doc(code) {
            return { collectionName: 'family_invites', id: code };
          },
        };
      }

      throw new Error(`Unknown collection ${colName}`);
    },
    async runTransaction(fn) {
      let wrote = false;
      const tx = {
        async get(ref) {
          assert.equal(wrote, false, 'Transaction must read before writing');
          if (ref.collectionName === 'families') {
            const data = families[ref.id];
            return {
              exists: data !== undefined,
              data: () => (data === undefined ? undefined : { ...data }),
            };
          }
          if (ref.collectionName === 'family_invites') {
            const data = invites[ref.id];
            return {
              exists: data !== undefined,
              data: () => (data === undefined ? undefined : { ...data }),
            };
          }
          throw new Error(`Unsupported tx.get for ${ref.collectionName}`);
        },
        update(ref, payload) {
          wrote = true;
          familyUpdates.push({ id: ref.id, payload });
          families[ref.id] = { ...families[ref.id], ...payload };
        },
        delete(ref) {
          wrote = true;
          deletedDocs.push(`${ref.collectionName}/${ref.id}`);
          if (ref.collectionName === 'families') delete families[ref.id];
          if (ref.collectionName === 'family_invites') delete invites[ref.id];
        },
      };
      return fn(tx);
    },
  };

  const bucket = {
    async deleteFiles({ prefix }) {
      deletedPrefixes.push(prefix);
    },
  };

  const auth = {
    async deleteUser(uid) {
      deletedAuthUids.push(uid);
    },
  };

  return {
    db,
    bucket,
    auth,
    deletedDocs,
    deletedPrefixes,
    recursiveDeleted,
    familyUpdates,
    deletedAuthUids,
  };
}

test('isAuthRecentEnough accepts auth_time within 5 minutes and rejects stale or missing values', () => {
  const now = 1_700_000_000;
  assert.equal(isAuthRecentEnough(now - 10, now), true);
  assert.equal(
    isAuthRecentEnough(now - RECENT_AUTH_MAX_AGE_SECONDS, now),
    true,
  );
  assert.equal(
    isAuthRecentEnough(now - RECENT_AUTH_MAX_AGE_SECONDS - 1, now),
    false,
  );
  assert.equal(isAuthRecentEnough(undefined, now), false);
  assert.equal(isAuthRecentEnough(0, now), false);
});

test('deleteUserAccountData: единственный участник удаляет семью, подколлекции, инвайт, Storage и Auth', async () => {
  const subcollections = { fam_1: {} };
  for (const sub of FAMILY_SUBCOLLECTIONS) {
    subcollections.fam_1[sub] = [`doc_${sub}`];
  }
  const env = createDeletionMockDb({
    users: { u1: { familyId: 'fam_1' } },
    families: {
      fam_1: {
        ownerId: 'u1',
        inviteCode: 'ABC123',
        memberIds: ['u1'],
      },
    },
    invites: { ABC123: { familyId: 'fam_1', ownerId: 'u1' } },
    subcollections,
    fcmTokens: { u1: { tok1: { token: 't1' } } },
  });

  const res = await deleteUserAccountData({
    db: env.db,
    auth: env.auth,
    bucket: env.bucket,
    uid: 'u1',
    serverTimestamp: () => 'TS',
  });

  assert.deepEqual(res, { deleted: true, deletedFamilyId: 'fam_1' });
  assert.ok(env.deletedDocs.includes('families/fam_1'));
  assert.ok(env.deletedDocs.includes('family_invites/ABC123'));
  for (const sub of FAMILY_SUBCOLLECTIONS) {
    assert.ok(env.deletedDocs.includes(`families/fam_1/${sub}/doc_${sub}`));
  }
  assert.ok(env.deletedDocs.includes('users/u1/fcm_tokens/tok1'));
  assert.ok(env.deletedDocs.includes('users/u1'));
  assert.deepEqual(env.deletedPrefixes, ['families/fam_1/', 'users/u1/']);
  assert.deepEqual(env.deletedAuthUids, ['u1']);
});

test('deleteUserAccountData: при выходе владельца семьи с другими участниками передаёт ownerId без удаления семьи', async () => {
  const families = {
    fam_1: {
      ownerId: 'u1',
      inviteCode: 'ABC123',
      memberIds: ['u1', 'u2'],
    },
  };
  const env = createDeletionMockDb({
    users: { u1: { familyId: 'fam_1' } },
    families,
    invites: { ABC123: { familyId: 'fam_1', ownerId: 'u1' } },
  });

  const res = await deleteUserAccountData({
    db: env.db,
    auth: env.auth,
    bucket: env.bucket,
    uid: 'u1',
    serverTimestamp: () => 'TS',
  });

  assert.deepEqual(res, { deleted: true, deletedFamilyId: null });
  assert.equal(env.familyUpdates.length, 1);
  assert.deepEqual(env.familyUpdates[0].payload, {
    memberIds: ['u2'],
    ownerId: 'u2',
    updatedAt: 'TS',
  });
  assert.deepEqual(env.deletedPrefixes, ['users/u1/']);
  assert.deepEqual(env.deletedAuthUids, ['u1']);
});

test('deleteUserAccountData: игнорирует auth/user-not-found для идемпотентности', async () => {
  const env = createDeletionMockDb({ users: { u1: {} } });
  const res = await deleteUserAccountData({
    db: env.db,
    auth: {
      async deleteUser() {
        const err = new Error('not found');
        err.code = 'auth/user-not-found';
        throw err;
      },
    },
    uid: 'u1',
    serverTimestamp: () => 'TS',
  });
  assert.deepEqual(res, { deleted: true, deletedFamilyId: null });
});

test('cleanupDeletedFamilyResources: удаляет подколлекции и файлы семьи и игнорирует пустой familyId', async () => {
  const env = createDeletionMockDb({
    subcollections: {
      fam_9: Object.fromEntries(
        FAMILY_SUBCOLLECTIONS.map((subCol) => [subCol, [`doc_${subCol}`]]),
      ),
    },
  });

  await cleanupDeletedFamilyResources({
    db: env.db,
    bucket: env.bucket,
    familyId: '   ',
  });
  assert.equal(env.deletedDocs.length, 0);
  assert.equal(env.deletedPrefixes.length, 0);

  await cleanupDeletedFamilyResources({
    db: env.db,
    bucket: env.bucket,
    familyId: 'fam_9',
  });

  for (const subCol of FAMILY_SUBCOLLECTIONS) {
    assert.ok(
      env.deletedDocs.some((p) => p.startsWith(`families/fam_9/${subCol}/`)),
      `Ожидалось удаление подколлекции ${subCol}`,
    );
  }
  assert.deepEqual(env.deletedPrefixes, ['families/fam_9/']);
});
