'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  extractClientIp,
  resolveIpBucketKey,
  consumeIpRateLimit,
  completeVerifiedUserCreation,
} = require('../email_verification');
const { sha256Hex } = require('../helpers');

function createFakeDb(initial = {}) {
  const store = new Map(Object.entries(initial));

  const docRef = (col, id) => {
    const path = `${col}/${id}`;
    return {
      path,
      async set(data) {
        store.set(path, { ...data });
      },
      async get() {
        const data = store.get(path);
        return { exists: data !== undefined, data: () => (data ? { ...data } : undefined) };
      },
    };
  };

  return {
    store,
    collection(col) {
      return {
        doc: (id) => docRef(col, id),
      };
    },
    async runTransaction(fn) {
      const writes = [];
      const tx = {
        async get(ref) {
          return ref.get();
        },
        set(ref, data) {
          writes.push({ type: 'set', ref, data });
        },
      };
      const res = await fn(tx);
      for (const w of writes) {
        if (w.type === 'set') {
          await w.ref.set(w.data);
        }
      }
      return res;
    },
  };
}

test('extractClientIp & resolveIpBucketKey isolate missing-IP requests per email', () => {
  assert.equal(extractClientIp({ ip: '198.51.100.10' }), '198.51.100.10');
  assert.equal(
    extractClientIp({ headers: { 'x-forwarded-for': '203.0.113.5, 10.0.0.1' } }),
    '203.0.113.5',
  );
  assert.equal(extractClientIp({ ip: 'unknown' }), null);

  assert.equal(
    resolveIpBucketKey({ ip: '198.51.100.10' }, 'a@example.com'),
    'ip:198.51.100.10',
  );
  const k1 = resolveIpBucketKey({}, 'a@example.com');
  const k2 = resolveIpBucketKey({}, 'b@example.com');
  assert.ok(k1.startsWith('no-ip:'));
  assert.notEqual(k1, k2);
});

test('consumeIpRateLimit blocks once MAX_SENDS_PER_IP is exceeded', async () => {
  const db = createFakeDb();
  const now = 1_700_000_000_000;

  for (let i = 0; i < 3; i++) {
    const v = await consumeIpRateLimit({
      db,
      ipBucketKey: 'ip:203.0.113.9',
      now,
      maxSendsPerIp: 3,
    });
    assert.equal(v.allowed, true);
  }

  const blocked = await consumeIpRateLimit({
    db,
    ipBucketKey: 'ip:203.0.113.9',
    now: now + 1000,
    maxSendsPerIp: 3,
  });
  assert.equal(blocked.allowed, false);
});

test('completeVerifiedUserCreation succeeds, handles profile write failure gracefully, and restores OTP on transient Auth outage', async () => {
  const verificationPath = `email_verifications/${sha256Hex('user@example.com')}`;
  const db = createFakeDb();
  const verificationRef = db.collection('email_verifications').doc(sha256Hex('user@example.com'));
  const consumedRecord = { codeHash: 'abc', salt: 's', attempts: 0, expiresAtMs: 9999999999999 };

  // 1. Transient Auth outage -> restores OTP document
  await assert.rejects(
    () =>
      completeVerifiedUserCreation({
        auth: {
          async createUser() {
            const err = new Error('unavailable');
            err.code = 'auth/internal-error';
            throw err;
          },
        },
        db,
        verificationRef,
        consumedRecord,
        email: 'user@example.com',
        password: 'password123',
        displayName: 'Alex',
        serverTimestamp: () => 'SERVER_TS',
      }),
    /unavailable/,
  );
  assert.deepEqual(db.store.get(verificationPath), consumedRecord);

  // 2. Auth succeeds, Firestore profile write fails -> still returns userCreated: true, profileCreated: false
  const logs = [];
  const partialRes = await completeVerifiedUserCreation({
    auth: {
      async createUser() {
        return { uid: 'uid_partial' };
      },
    },
    db: {
      collection() {
        return {
          doc() {
            return {
              async set() {
                const err = new Error('firestore unavailable');
                err.code = 'unavailable';
                throw err;
              },
            };
          },
        };
      },
    },
    verificationRef,
    consumedRecord,
    email: 'user@example.com',
    password: 'password123',
    displayName: 'Alex',
    serverTimestamp: () => 'SERVER_TS',
    logger: { error: (...args) => logs.push(args) },
  });
  assert.deepEqual(partialRes, {
    verified: true,
    userCreated: true,
    uid: 'uid_partial',
    profileCreated: false,
  });
  assert.equal(logs.length, 1);

  // 3. Happy path
  const okDb = createFakeDb();
  const okRes = await completeVerifiedUserCreation({
    auth: {
      async createUser() {
        return { uid: 'uid_ok' };
      },
    },
    db: okDb,
    verificationRef,
    consumedRecord,
    email: 'user@example.com',
    password: 'password123',
    displayName: 'Alex',
    serverTimestamp: () => 'SERVER_TS',
  });
  assert.deepEqual(okRes, {
    verified: true,
    userCreated: true,
    uid: 'uid_ok',
    profileCreated: true,
  });
  assert.equal(okDb.store.get('users/uid_ok').uid, 'uid_ok');
});
