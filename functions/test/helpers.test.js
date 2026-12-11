'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  MAX_ATTEMPTS,
  normalizeEmail,
  validatePassword,
  sanitizeDisplayName,
  generateCode,
  hashCode,
  newSalt,
  bumpWindow,
  evaluateAttempt,
  evaluateAppCheck,
  evaluateVerifiedAuth,
} = require('../helpers');

function makeRecord(email, code, overrides = {}) {
  const salt = newSalt();
  return {
    codeHash: hashCode(email, code, salt),
    salt,
    attempts: 0,
    expiresAtMs: Date.now() + 60_000,
    ...overrides,
  };
}

test('normalizeEmail нормализует и отклоняет мусор', () => {
  assert.equal(normalizeEmail('  User@Example.COM '), 'user@example.com');
  assert.equal(normalizeEmail('not-an-email'), null);
  assert.equal(normalizeEmail('a/b@c.de'), null);
  assert.equal(normalizeEmail(42), null);
});

test('generateCode всегда 6 цифр', () => {
  for (let i = 0; i < 200; i++) {
    assert.match(generateCode(), /^\d{6}$/);
  }
});

test('evaluateAttempt: верный код', () => {
  const rec = makeRecord('u@e.com', '123456');
  assert.equal(evaluateAttempt(rec, 'u@e.com', '123456', Date.now()).status, 'ok');
});

test('evaluateAttempt: неверный код увеличивает попытки', () => {
  const rec = makeRecord('u@e.com', '123456');
  const res = evaluateAttempt(rec, 'u@e.com', '654321', Date.now());
  assert.equal(res.status, 'invalid');
  assert.equal(res.attempts, 1);
});

test('evaluateAttempt: код привязан к email', () => {
  const rec = makeRecord('u@e.com', '123456');
  assert.equal(
    evaluateAttempt(rec, 'other@e.com', '123456', Date.now()).status,
    'invalid',
  );
});

test('evaluateAttempt: просроченный код и лимит попыток', () => {
  const expired = makeRecord('u@e.com', '123456', { expiresAtMs: Date.now() - 1 });
  assert.equal(evaluateAttempt(expired, 'u@e.com', '123456', Date.now()).status, 'expired');

  const locked = makeRecord('u@e.com', '123456', { attempts: MAX_ATTEMPTS });
  assert.equal(
    evaluateAttempt(locked, 'u@e.com', '123456', Date.now()).status,
    'too-many-attempts',
  );
});

test('evaluateAttempt: нет записи', () => {
  assert.equal(evaluateAttempt(null, 'u@e.com', '123456', Date.now()).status, 'not-found');
});

test('bumpWindow: счёт внутри окна и сброс после его окончания', () => {
  const now = 1_000_000;
  assert.deepEqual(bumpWindow(undefined, undefined, now), { windowStart: now, count: 1 });
  assert.deepEqual(bumpWindow(now - 1000, 2, now), { windowStart: now - 1000, count: 3 });
  assert.deepEqual(bumpWindow(now - 4_000_000, 9, now), { windowStart: now, count: 1 });
});

test('validatePassword проверяет тип и длину пароля', () => {
  assert.equal(validatePassword('123456'), true);
  assert.equal(validatePassword('a'.repeat(128)), true);
  assert.equal(validatePassword('12345'), false);
  assert.equal(validatePassword('a'.repeat(129)), false);
  assert.equal(validatePassword(123456), false);
  assert.equal(validatePassword(null), false);
});

test('sanitizeDisplayName очищает пробелы и ограничивает длину', () => {
  assert.equal(sanitizeDisplayName('  Анна   Иванова  '), 'Анна Иванова');
  assert.equal(sanitizeDisplayName(null), '');
  assert.equal(sanitizeDisplayName(42), '');
  assert.equal(sanitizeDisplayName('a'.repeat(100)).length, 80);
});

test('evaluateAppCheck различает valid, missing и invalid в режимах мониторинга и enforcement', () => {
  const validReq = { app: { appId: '1:123:ios:abc' } };
  assert.deepEqual(evaluateAppCheck(validReq, false), {
    ok: true,
    status: 'valid',
    appId: '1:123:ios:abc',
  });
  assert.deepEqual(evaluateAppCheck(validReq, true), {
    ok: true,
    status: 'valid',
    appId: '1:123:ios:abc',
  });

  const missingReq = { rawRequest: { header: () => undefined } };
  assert.deepEqual(evaluateAppCheck(missingReq, false), {
    ok: true,
    status: 'missing',
    appId: null,
  });
  assert.deepEqual(evaluateAppCheck(missingReq, true), {
    ok: false,
    status: 'missing',
    appId: null,
  });

  const invalidReq = { rawRequest: { header: (name) => (name === 'X-Firebase-AppCheck' ? 'bad-token' : undefined) } };
  assert.deepEqual(evaluateAppCheck(invalidReq, false), {
    ok: true,
    status: 'invalid',
    appId: null,
  });
  assert.deepEqual(evaluateAppCheck(invalidReq, true), {
    ok: false,
    status: 'invalid',
    appId: null,
  });
});

test('evaluateVerifiedAuth требует uid и подтверждённый email', () => {
  assert.deepEqual(evaluateVerifiedAuth({}), {
    ok: false,
    reason: 'auth-required',
    uid: null,
  });
  assert.deepEqual(evaluateVerifiedAuth({ auth: null }), {
    ok: false,
    reason: 'auth-required',
    uid: null,
  });
  assert.deepEqual(evaluateVerifiedAuth({ auth: { uid: '   ', token: { email_verified: true } } }), {
    ok: false,
    reason: 'auth-required',
    uid: null,
  });
  assert.deepEqual(
    evaluateVerifiedAuth({ auth: { uid: 'u1', token: { email_verified: false } } }),
    {
      ok: false,
      reason: 'email-not-verified',
      uid: 'u1',
    },
  );
  assert.deepEqual(evaluateVerifiedAuth({ auth: { uid: 'u1', token: {} } }), {
    ok: false,
    reason: 'email-not-verified',
    uid: 'u1',
  });
  assert.deepEqual(
    evaluateVerifiedAuth({ auth: { uid: 'u1', token: { email_verified: true } } }),
    {
      ok: true,
      reason: null,
      uid: 'u1',
    },
  );
});
