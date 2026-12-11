'use strict';

const {
  RATE_WINDOW_MS,
  MAX_SENDS_PER_IP,
  sha256Hex,
  bumpWindow,
} = require('./helpers');

/**
 * Извлекает IP клиента из rawRequest (ip или первый адрес X-Forwarded-For).
 * Возвращает непустую строку или null.
 */
function extractClientIp(rawRequest) {
  if (!rawRequest || typeof rawRequest !== 'object') return null;

  const directIp = typeof rawRequest.ip === 'string' ? rawRequest.ip.trim() : '';
  if (directIp.length > 0 && directIp.toLowerCase() !== 'unknown') {
    return directIp;
  }

  let forwarded = null;
  if (typeof rawRequest.header === 'function') {
    forwarded = rawRequest.header('x-forwarded-for');
  } else if (rawRequest.headers && typeof rawRequest.headers === 'object') {
    forwarded =
      rawRequest.headers['x-forwarded-for'] ??
      rawRequest.headers['X-Forwarded-For'] ??
      null;
  }

  if (typeof forwarded === 'string' && forwarded.trim().length > 0) {
    const first = forwarded.split(',')[0].trim();
    if (first.length > 0 && first.toLowerCase() !== 'unknown') {
      return first;
    }
  }

  return null;
}

/**
 * Формирует ключ бакета для IP rate-limit.
 * При отсутствии IP изолирует запросы по хэшу email, чтобы разные клиенты без IP
 * не делили общий лимит `unknown`.
 */
function resolveIpBucketKey(rawRequest, email) {
  const ip = extractClientIp(rawRequest);
  if (ip) {
    return `ip:${ip}`;
  }
  return `no-ip:${sha256Hex(String(email || ''))}`;
}

/**
 * Транзакционно списывает попытку из IP rate-limit ДО обращения к Firebase Auth.
 */
async function consumeIpRateLimit({
  db,
  ipBucketKey,
  now = Date.now(),
  maxSendsPerIp = MAX_SENDS_PER_IP,
  windowMs = RATE_WINDOW_MS,
}) {
  const ipRef = db
    .collection('email_verification_limits')
    .doc(sha256Hex(ipBucketKey));

  const allowed = await db.runTransaction(async (tx) => {
    const ipSnap = await tx.get(ipRef);
    const prevIp = ipSnap.exists ? ipSnap.data() : null;
    const ipWin = bumpWindow(prevIp?.windowStartMs, prevIp?.sendCount, now, windowMs);
    if (ipWin.count > maxSendsPerIp) {
      return false;
    }
    tx.set(ipRef, {
      windowStartMs: ipWin.windowStart,
      sendCount: ipWin.count,
    });
    return true;
  });

  return { allowed };
}

/**
 * Создаёт пользователя Firebase Auth и профиль `users/{uid}` после успешной проверки OTP.
 * - При транзиентном сбое `createUser` восстанавливает удалённый OTP-документ.
 * - При сбое записи `users/{uid}` не откатывает успех Auth, логирует ошибку и
 *   возвращает `profileCreated: false`, чтобы клиентский `ensureUserProfile` восстановил профиль.
 */
async function completeVerifiedUserCreation({
  auth,
  db,
  verificationRef,
  consumedRecord,
  email,
  password,
  displayName,
  serverTimestamp,
  logger,
}) {
  let userRecord;
  try {
    userRecord = await auth.createUser({
      email,
      password,
      emailVerified: true,
      ...(displayName ? { displayName } : {}),
    });
  } catch (e) {
    const isPermanentInputError =
      e?.code === 'auth/email-already-exists' ||
      e?.code === 'auth/invalid-password' ||
      e?.code === 'auth/weak-password';
    if (!isPermanentInputError && consumedRecord && verificationRef) {
      await verificationRef.set(consumedRecord).catch(() => {});
    }
    throw e;
  }

  let profileCreated = true;
  try {
    const now = serverTimestamp();
    await db.collection('users').doc(userRecord.uid).set({
      uid: userRecord.uid,
      email,
      displayName,
      familyId: null,
      createdAt: now,
      updatedAt: now,
    });
  } catch (e) {
    profileCreated = false;
    const logErr = logger && typeof logger.error === 'function'
      ? logger.error.bind(logger)
      : console.error;
    logErr('Failed to initialize Firestore user profile after createUser', {
      uid: userRecord.uid,
      code: e?.code || e?.name || 'unknown',
    });
  }

  return {
    verified: true,
    userCreated: true,
    uid: userRecord.uid,
    profileCreated,
  };
}

module.exports = {
  extractClientIp,
  resolveIpBucketKey,
  consumeIpRateLimit,
  completeVerifiedUserCreation,
};
