'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const adminPath = require.resolve('firebase-admin');
const fakeFirestoreDoc = {
  get: async () => ({ exists: false, data: () => undefined }),
  set: async () => {},
  update: async () => {},
  delete: async () => {},
};
const fakeCollection = {
  doc: () => fakeFirestoreDoc,
  where: () => ({ limit: () => ({ get: async () => ({ empty: true, docs: [] }) }) }),
};
const fakeDb = {
  collection: () => fakeCollection,
  runTransaction: async (fn) => fn({ get: async () => ({ exists: false, data: () => ({}) }), set: () => {}, update: () => {} }),
};
const fakeFirestoreFn = () => fakeDb;
fakeFirestoreFn.FieldValue = {
  serverTimestamp: () => 'SERVER_TS',
  arrayUnion: (...args) => ({ arrayUnion: args }),
  arrayRemove: (...args) => ({ arrayRemove: args }),
};

const fakeAdmin = {
  initializeApp: () => {},
  firestore: fakeFirestoreFn,
  auth: () => ({
    getUserByEmail: async () => {
      const err = new Error('not found');
      err.code = 'auth/user-not-found';
      throw err;
    },
    deleteUser: async () => {},
  }),
  storage: () => ({
    bucket: () => ({}),
  }),
};

// Isolate handlers in test worker without Firebase emulator network calls.
require.cache[adminPath] = {
  id: adminPath,
  filename: adminPath,
  loaded: true,
  exports: fakeAdmin,
};
process.env.ENFORCE_APP_CHECK = 'true';
process.env.GEMINI_API_KEY = 'test-gemini-key';
process.env.SENDER_EMAIL = 'noreply@sambag.app';

const handlers = require('../index');

function mockVerifiedRequest({ data = {}, appValid = true, uid = 'user-1', emailVerified = true, authTime } = {}) {
  return {
    data,
    app: appValid ? { appId: 'app-1' } : undefined,
    auth: uid
      ? {
          uid,
          token: {
            email_verified: emailVerified,
            auth_time: authTime ?? Math.floor(Date.now() / 1000),
          },
        }
      : undefined,
    rawRequest: {
      headers: { 'x-forwarded-for': '203.0.113.10' },
      ip: '203.0.113.10',
    },
  };
}

test('guardAppCheck отклоняет callable-вызовы без валидного App Check токена', async () => {
  await assert.rejects(
    () => handlers.parseVoiceItems.run(mockVerifiedRequest({ appValid: false, data: { transcript: 'milk' } })),
    (err) => err?.code === 'unauthenticated' && err?.details?.reason === 'app-check-failed',
  );
});

test('requireVerifiedAuth требует авторизацию и подтверждённый email', async () => {
  await assert.rejects(
    () => handlers.joinFamilyByInvite.run(mockVerifiedRequest({ uid: null, data: { code: 'ABC123' } })),
    (err) => err?.code === 'unauthenticated' && err?.details?.reason === 'auth-required',
  );

  await assert.rejects(
    () => handlers.joinFamilyByInvite.run(mockVerifiedRequest({ emailVerified: false, data: { code: 'ABC123' } })),
    (err) => err?.code === 'permission-denied' && err?.details?.reason === 'email-not-verified',
  );
});

test('parseVoiceItems отклоняет пустой транскрипт с invalid-argument', async () => {
  await assert.rejects(
    () => handlers.parseVoiceItems.run(mockVerifiedRequest({ data: { transcript: '   ' } })),
    (err) => err?.code === 'invalid-argument' && err?.details?.reason === 'empty-input',
  );
});

test('parseReceiptImage валидирует MIME type и наличие/размер изображения', async () => {
  await assert.rejects(
    () =>
      handlers.parseReceiptImage.run(
        mockVerifiedRequest({
          data: { imageBase64: 'ZmFrZQ==', mimeType: 'application/pdf' },
        }),
      ),
    (err) => err?.code === 'invalid-argument' && err?.details?.reason === 'invalid-mime-type',
  );

  await assert.rejects(
    () =>
      handlers.parseReceiptImage.run(
        mockVerifiedRequest({
          data: { imageBase64: '', mimeType: 'image/jpeg' },
        }),
      ),
    (err) => err?.code === 'invalid-argument' && err?.details?.reason === 'invalid-image',
  );
});

test('joinFamilyByInvite отклоняет некорректный инвайт-код', async () => {
  await assert.rejects(
    () => handlers.joinFamilyByInvite.run(mockVerifiedRequest({ data: { code: 'bad' } })),
    (err) => err?.code === 'invalid-argument' && err?.details?.reason === 'invalid-invite-code',
  );
});

test('deleteUserAccount требует свежую аутентификацию (recent auth_time)', async () => {
  const staleAuthTime = Math.floor(Date.now() / 1000) - 3600;
  await assert.rejects(
    () =>
      handlers.deleteUserAccount.run(
        mockVerifiedRequest({ authTime: staleAuthTime }),
      ),
    (err) =>
      err?.code === 'failed-precondition' &&
      err?.details?.reason === 'requires-recent-login',
  );
});
