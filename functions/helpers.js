'use strict';

const crypto = require('node:crypto');

/** Срок жизни кода. */
const CODE_TTL_MS = 10 * 60 * 1000;
/** Максимум неверных попыток ввода кода. */
const MAX_ATTEMPTS = 5;
/** Минимальный интервал между отправками кода на один email. */
const RESEND_COOLDOWN_MS = 60 * 1000;
/** Окно подсчёта отправок для лимитов. */
const RATE_WINDOW_MS = 60 * 60 * 1000;
/** Максимум отправок кода на один email в окно. */
const MAX_SENDS_PER_EMAIL = 5;
/** Максимум отправок кода с одного IP в окно. */
const MAX_SENDS_PER_IP = 20;
/** Минимальная и максимальная длина пароля при регистрации. */
const MIN_PASSWORD_LENGTH = 6;
const MAX_PASSWORD_LENGTH = 128;

const EMAIL_RE = /^[^\s@/]+@[^\s@/]+\.[^\s@/]+$/;

/** Проверяет корректность пароля (строка от 6 до 128 символов). */
function validatePassword(value) {
  return (
    typeof value === 'string' &&
    value.length >= MIN_PASSWORD_LENGTH &&
    value.length <= MAX_PASSWORD_LENGTH
  );
}

/** Нормализует отображаемое имя (тримминг, сжатие пробелов, максимум 80 символов). */
function sanitizeDisplayName(value) {
  if (typeof value !== 'string') return '';
  return value.trim().replace(/\s+/g, ' ').slice(0, 80);
}

/** Приводит email к нижнему регистру; возвращает null, если формат неверный. */
function normalizeEmail(value) {
  if (typeof value !== 'string') return null;
  const email = value.trim().toLowerCase();
  if (email.length < 5 || email.length > 254 || !EMAIL_RE.test(email)) {
    return null;
  }
  return email;
}

/** Криптостойкий 6-значный код (100000–999999). */
function generateCode() {
  return String(crypto.randomInt(100000, 1000000));
}

function sha256Hex(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

/** Хэш кода с солью и привязкой к email — в базе сам код не хранится. */
function hashCode(email, code, salt) {
  return sha256Hex(`${email}:${code}:${salt}`);
}

function newSalt() {
  return crypto.randomBytes(16).toString('hex');
}

/** Сравнение хэшей за постоянное время. */
function safeEqualHex(a, b) {
  const bufA = Buffer.from(String(a), 'hex');
  const bufB = Buffer.from(String(b), 'hex');
  if (bufA.length === 0 || bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

/**
 * Обновляет счётчик «окна»: если окно истекло — начинает новое.
 * Возвращает { windowStart, count } с учётом текущей отправки.
 */
function bumpWindow(prevStart, prevCount, now, windowMs = RATE_WINDOW_MS) {
  if (typeof prevStart !== 'number' || now - prevStart >= windowMs) {
    return { windowStart: now, count: 1 };
  }
  return { windowStart: prevStart, count: (prevCount || 0) + 1 };
}

/**
 * Чистая проверка введённого кода по сохранённой записи.
 * Возвращает { status, attempts }, где status:
 * 'ok' | 'not-found' | 'too-many-attempts' | 'expired' | 'invalid'.
 */
function evaluateAttempt(record, email, code, now) {
  if (!record) return { status: 'not-found', attempts: 0 };
  const attempts = Number(record.attempts) || 0;
  if (attempts >= MAX_ATTEMPTS) {
    return { status: 'too-many-attempts', attempts };
  }
  if (typeof record.expiresAtMs !== 'number' || now > record.expiresAtMs) {
    return { status: 'expired', attempts };
  }
  const expected = hashCode(email, code, record.salt);
  if (!safeEqualHex(expected, record.codeHash)) {
    return { status: 'invalid', attempts: attempts + 1 };
  }
  return { status: 'ok', attempts };
}

/**
 * Оценивает результат проверки Firebase App Check для callable-функции.
 * Возвращает { ok, status, appId }, где status: 'valid' | 'missing' | 'invalid'.
 */
function evaluateAppCheck(request, enforce) {
  const appId = request?.app?.appId;
  if (typeof appId === 'string' && appId.length > 0) {
    return { ok: true, status: 'valid', appId };
  }
  const rawHeader =
    typeof request?.rawRequest?.header === 'function'
      ? request.rawRequest.header('X-Firebase-AppCheck')
      : request?.rawRequest?.headers?.['x-firebase-appcheck'];
  const hasHeader =
    typeof rawHeader === 'string' && rawHeader.trim().length > 0;
  return {
    ok: !enforce,
    status: hasHeader ? 'invalid' : 'missing',
    appId: null,
  };
}

/**
 * Проверяет наличие аутентификации и подтверждённого email в токене Firebase Auth.
 * Возвращает { ok, reason, uid }, где reason: null | 'auth-required' | 'email-not-verified'.
 */
function evaluateVerifiedAuth(request) {
  const uid = request?.auth?.uid;
  if (typeof uid !== 'string' || uid.trim().length === 0) {
    return { ok: false, reason: 'auth-required', uid: null };
  }
  if (request?.auth?.token?.email_verified !== true) {
    return { ok: false, reason: 'email-not-verified', uid };
  }
  return { ok: true, reason: null, uid };
}

module.exports = {
  CODE_TTL_MS,
  MAX_ATTEMPTS,
  RESEND_COOLDOWN_MS,
  RATE_WINDOW_MS,
  MAX_SENDS_PER_EMAIL,
  MAX_SENDS_PER_IP,
  MIN_PASSWORD_LENGTH,
  MAX_PASSWORD_LENGTH,
  normalizeEmail,
  validatePassword,
  sanitizeDisplayName,
  generateCode,
  sha256Hex,
  hashCode,
  newSalt,
  safeEqualHex,
  bumpWindow,
  evaluateAttempt,
  evaluateAppCheck,
  evaluateVerifiedAuth,
};
