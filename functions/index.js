'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret, defineString } = require('firebase-functions/params');
const admin = require('firebase-admin');

const {
  CODE_TTL_MS,
  RESEND_COOLDOWN_MS,
  MAX_SENDS_PER_EMAIL,
  MAX_SENDS_PER_IP,
  normalizeEmail,
  validatePassword,
  sanitizeDisplayName,
  generateCode,
  sha256Hex,
  hashCode,
  newSalt,
  bumpWindow,
  evaluateAttempt,
} = require('./helpers');
const { sendCodeEmail } = require('./mailer');

admin.initializeApp();
const db = admin.firestore();

// Секрет: firebase functions:secrets:set BREVO_API_KEY
const BREVO_API_KEY = defineSecret('BREVO_API_KEY');
// Не секретные параметры: functions/.env (см. functions/.env.example)
const SENDER_EMAIL = defineString('SENDER_EMAIL');
const SENDER_NAME = defineString('SENDER_NAME', {
  default: 'Sambag',
});

const REGION = 'us-central1';

/**
 * Клиент различает ошибки по details.reason (а не по тексту):
 * invalid-email | email-already-in-use | resend-too-soon | too-many-requests |
 * send-failed | invalid-code | code-expired | too-many-attempts.
 */
function fail(code, reason, message) {
  return new HttpsError(code, message, { reason });
}

/**
 * Шаг 1. Генерирует код, сохраняет его хэш и отправляет письмо.
 * Код клиенту НЕ возвращается.
 */
exports.requestEmailCode = onCall(
  {
    region: REGION,
    secrets: [BREVO_API_KEY],
    maxInstances: 10,
    // enforceAppCheck: true, // включить после подключения Firebase App Check
  },
  async (request) => {
    const email = normalizeEmail(request.data?.email);
    if (!email) {
      throw fail('invalid-argument', 'invalid-email', 'Invalid email address');
    }
    const locale = request.data?.locale === 'ru' ? 'ru' : 'en';
    const ip = request.rawRequest?.ip || 'unknown';

    // Email уже зарегистрирован? Источник правды — Firebase Auth.
    let exists = true;
    try {
      await admin.auth().getUserByEmail(email);
    } catch (e) {
      if (e?.code === 'auth/user-not-found') {
        exists = false;
      } else {
        console.error('getUserByEmail failed', e?.code);
        throw new HttpsError('internal', 'Internal error');
      }
    }
    if (exists) {
      throw fail('already-exists', 'email-already-in-use', 'Email already registered');
    }

    const emailRef = db.collection('email_verifications').doc(sha256Hex(email));
    const ipRef = db
      .collection('email_verification_limits')
      .doc(sha256Hex(`ip:${ip}`));

    const code = generateCode();
    const salt = newSalt();

    // Лимиты и запись кода — в одной транзакции (защита от гонок).
    const limited = await db.runTransaction(async (tx) => {
      const [emailSnap, ipSnap] = await Promise.all([
        tx.get(emailRef),
        tx.get(ipRef),
      ]);
      const now = Date.now();
      const prev = emailSnap.exists ? emailSnap.data() : null;
      const prevIp = ipSnap.exists ? ipSnap.data() : null;

      if (prev?.lastSentAtMs && now - prev.lastSentAtMs < RESEND_COOLDOWN_MS) {
        return 'resend-too-soon';
      }
      const emailWin = bumpWindow(prev?.windowStartMs, prev?.sendCount, now);
      const ipWin = bumpWindow(prevIp?.windowStartMs, prevIp?.sendCount, now);
      if (emailWin.count > MAX_SENDS_PER_EMAIL || ipWin.count > MAX_SENDS_PER_IP) {
        return 'too-many-requests';
      }

      tx.set(emailRef, {
        codeHash: hashCode(email, code, salt),
        salt,
        attempts: 0,
        createdAtMs: now,
        expiresAtMs: now + CODE_TTL_MS,
        lastSentAtMs: now,
        windowStartMs: emailWin.windowStart,
        sendCount: emailWin.count,
      });
      tx.set(ipRef, {
        windowStartMs: ipWin.windowStart,
        sendCount: ipWin.count,
      });
      return null;
    });

    if (limited === 'resend-too-soon') {
      throw fail('resource-exhausted', 'resend-too-soon', 'Please wait before requesting a new code');
    }
    if (limited === 'too-many-requests') {
      throw fail('resource-exhausted', 'too-many-requests', 'Too many requests. Try again later');
    }

    let sent = false;
    try {
      sent = await sendCodeEmail({
        apiKey: BREVO_API_KEY.value(),
        senderEmail: SENDER_EMAIL.value(),
        senderName: SENDER_NAME.value(),
        to: email,
        code,
        locale,
      });
    } catch (e) {
      console.error('Sending email failed', e?.name);
    }

    if (!sent) {
      // Снимаем кулдаун, чтобы пользователь мог сразу повторить попытку.
      await emailRef.update({ lastSentAtMs: 0 }).catch(() => {});
      throw fail('unavailable', 'send-failed', 'Could not send the email');
    }

    return { ok: true, resendAfterSeconds: RESEND_COOLDOWN_MS / 1000 };
  },
);

/**
 * Шаг 2. Проверяет код. Считает попытки, учитывает срок жизни,
 * при успехе одноразово удаляет запись и (если передан password)
 * создаёт верифицированного пользователя в Firebase Auth и профиль в Firestore.
 */
exports.verifyEmailCode = onCall(
  {
    region: REGION,
    maxInstances: 10,
    // enforceAppCheck: true,
  },
  async (request) => {
    const email = normalizeEmail(request.data?.email);
    const code = request.data?.code;
    const hasPassword =
      request.data?.password !== undefined && request.data?.password !== null;

    if (!email) {
      throw fail('invalid-argument', 'invalid-email', 'Invalid email address');
    }
    if (typeof code !== 'string' || !/^\d{6}$/.test(code)) {
      throw fail('invalid-argument', 'invalid-code', 'Invalid verification code');
    }
    if (hasPassword && !validatePassword(request.data.password)) {
      throw fail(
        'invalid-argument',
        'weak-password',
        'Password must be at least 6 characters',
      );
    }

    const ref = db.collection('email_verifications').doc(sha256Hex(email));

    // Результат возвращаем из транзакции, а ошибку бросаем уже снаружи:
    // иначе откатится и увеличение счётчика неверных попыток.
    const result = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const verdict = evaluateAttempt(
        snap.exists ? snap.data() : null,
        email,
        code,
        Date.now(),
      );
      if (verdict.status === 'invalid') {
        tx.update(ref, { attempts: verdict.attempts });
      } else if (verdict.status === 'ok') {
        tx.delete(ref);
      }
      return verdict.status;
    });

    if (result !== 'ok') {
      switch (result) {
        case 'too-many-attempts':
          throw fail('resource-exhausted', 'too-many-attempts', 'Too many failed attempts');
        case 'expired':
          throw fail('failed-precondition', 'code-expired', 'Code has expired');
        default:
          // 'invalid' и 'not-found' неотличимы для клиента.
          throw fail('permission-denied', 'invalid-code', 'Invalid verification code');
      }
    }

    if (!hasPassword) {
      return { verified: true, userCreated: false };
    }

    const displayName = sanitizeDisplayName(request.data?.displayName);
    let userRecord;
    try {
      userRecord = await admin.auth().createUser({
        email,
        password: request.data.password,
        emailVerified: true,
        ...(displayName ? { displayName } : {}),
      });
    } catch (e) {
      if (e?.code === 'auth/email-already-exists') {
        throw fail('already-exists', 'email-already-in-use', 'Email already registered');
      }
      if (e?.code === 'auth/invalid-password' || e?.code === 'auth/weak-password') {
        throw fail(
          'invalid-argument',
          'weak-password',
          'Password must be at least 6 characters',
        );
      }
      console.error('createUser failed', e?.code);
      throw new HttpsError('internal', 'Internal error');
    }

    await db.collection('users').doc(userRecord.uid).set({
      uid: userRecord.uid,
      email,
      displayName,
      familyId: null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { verified: true, userCreated: true, uid: userRecord.uid };
  },
);
