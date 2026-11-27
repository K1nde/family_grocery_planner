'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { logger } = require('firebase-functions');
const {
  defineBoolean,
  defineSecret,
  defineString,
} = require('firebase-functions/params');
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
  evaluateAppCheck,
} = require('./helpers');
const { sendCodeEmail } = require('./mailer');
const {
  MAX_RECIPE_PARSES_PER_HOUR,
  MAX_INPUT_CHARS,
  assertSafePublicUrl,
  fetchSafeUrlHtml,
  extractJsonLdRecipe,
  htmlToCleanText,
  callGeminiRecipeParser,
} = require('./recipe_parser');
const {
  MAX_BARCODE_LOOKUPS_PER_HOUR,
  normalizeBarcode,
  lookupKrogerProduct,
  lookupWalmartProduct,
} = require('./barcode_lookup');
const {
  MAX_VOICE_PARSES_PER_HOUR,
  MAX_VOICE_TRANSCRIPT_CHARS,
  callGeminiVoiceParser,
} = require('./voice_parser');

admin.initializeApp();
const db = admin.firestore();

// Секрет: firebase functions:secrets:set BREVO_API_KEY
const BREVO_API_KEY = defineSecret('BREVO_API_KEY');
// Секрет: firebase functions:secrets:set GEMINI_API_KEY
const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');
// Секреты каталогов штрихкодов (хранятся только в Secret Manager):
const KROGER_CLIENT_ID = defineSecret('KROGER_CLIENT_ID');
const KROGER_CLIENT_SECRET = defineSecret('KROGER_CLIENT_SECRET');
const WALMART_API_KEY = defineSecret('WALMART_API_KEY');
// Не секретные параметры: functions/.env (см. functions/.env.example)
const SENDER_EMAIL = defineString('SENDER_EMAIL');
const SENDER_NAME = defineString('SENDER_NAME', {
  default: 'Sambag',
});
const GEMINI_MODEL = defineString('GEMINI_MODEL', {
  default: 'gemini-2.5-flash-lite',
});
// Режим Firebase App Check для всех callable-функций:
// false — мониторинг (логирует отсутствие/невалидность токена, не блокирует);
// true  — жёсткий enforcement (отклоняет запросы без валидного токена App Check).
const ENFORCE_APP_CHECK = defineBoolean('ENFORCE_APP_CHECK', {
  default: false,
});

const REGION = 'us-central1';

/**
 * Клиент различает ошибки по details.reason (а не по тексту):
 * invalid-email | email-already-in-use | resend-too-soon | too-many-requests |
 * send-failed | invalid-code | code-expired | too-many-attempts | app-check-failed.
 */
function fail(code, reason, message) {
  return new HttpsError(code, message, { reason });
}

/**
 * Проверяет наличие/валидность токена Firebase App Check, проверенного слоем onCall.
 * В режиме мониторинга (ENFORCE_APP_CHECK=false) пишет предупреждение в лог и пропускает вызов;
 * при ENFORCE_APP_CHECK=true отклоняет запрос с unauthenticated / app-check-failed.
 */
function guardAppCheck(request, functionName) {
  const enforce = ENFORCE_APP_CHECK.value();
  const verdict = evaluateAppCheck(request, enforce);
  if (verdict.status === 'valid') {
    return;
  }
  const logContext = {
    event: 'app_check_verification',
    functionName,
    status: verdict.status,
    enforced: enforce,
    hasAuth: Boolean(request.auth?.uid),
  };
  if (!verdict.ok) {
    logger.warn('Blocking callable request without valid App Check token', logContext);
    throw fail(
      'unauthenticated',
      'app-check-failed',
      'Valid App Check token is required',
    );
  }
  logger.warn(
    'Allowing callable request without valid App Check token (monitoring mode)',
    logContext,
  );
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
    // Управляется через ENFORCE_APP_CHECK (false = мониторинг, true = жёсткий отказ в guardAppCheck).
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'requestEmailCode');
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
    // Управляется через ENFORCE_APP_CHECK (false = мониторинг, true = жёсткий отказ в guardAppCheck).
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'verifyEmailCode');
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

/**
 * Шаг 3. Серверный разбор ссылки или текста рецепта с помощью Gemini AI.
 * Защищён авторизацией Firebase, лимитом на пользователя и SSRF-проверкой URL.
 */
exports.parseRecipe = onCall(
  {
    region: REGION,
    secrets: [GEMINI_API_KEY],
    maxInstances: 10,
    timeoutSeconds: 30,
    // Управляется через ENFORCE_APP_CHECK (false = мониторинг, true = жёсткий отказ в guardAppCheck).
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'parseRecipe');
    const uid = request.auth?.uid;
    if (!uid) {
      throw fail('unauthenticated', 'auth-required', 'Authentication required');
    }

    const geminiKey = GEMINI_API_KEY.value();
    if (!geminiKey) {
      throw fail('unavailable', 'ai-unavailable', 'Gemini API key is not configured');
    }

    const rawUrl = typeof request.data?.url === 'string' ? request.data.url.trim() : '';
    const rawText = typeof request.data?.text === 'string' ? request.data.text.trim() : '';
    const locale = request.data?.locale === 'ru' ? 'ru' : 'en';

    if (!rawUrl && !rawText) {
      throw fail('invalid-argument', 'empty-input', 'Provide recipe url or text');
    }

    // Лимит вызовов Gemini на пользователя (защита от злоупотребления квотой)
    const limitRef = db.collection('recipe_parse_limits').doc(sha256Hex(`recipe:${uid}`));
    const isLimited = await db.runTransaction(async (tx) => {
      const snap = await tx.get(limitRef);
      const prev = snap.exists ? snap.data() : null;
      const win = bumpWindow(prev?.windowStartMs, prev?.count, Date.now());
      if (win.count > MAX_RECIPE_PARSES_PER_HOUR) {
        return true;
      }
      tx.set(limitRef, {
        windowStartMs: win.windowStart,
        count: win.count,
      });
      return false;
    });

    if (isLimited) {
      throw fail('resource-exhausted', 'too-many-requests', 'Recipe parsing rate limit reached');
    }

    let contentForAi = '';
    if (rawUrl) {
      try {
        await assertSafePublicUrl(rawUrl);
        const html = await fetchSafeUrlHtml(rawUrl);
        const ldRecipe = extractJsonLdRecipe(html);
        if (ldRecipe) {
          contentForAi = [
            ldRecipe.name ? `Title: ${ldRecipe.name}` : '',
            'Ingredients:',
            ...ldRecipe.ingredients.map((line) => `- ${line}`),
          ]
            .filter(Boolean)
            .join('\n');
        } else {
          contentForAi = htmlToCleanText(html);
        }
      } catch (e) {
        console.error('parseRecipe URL fetch failed', e?.message);
        if (e?.code === 'site-blocked') {
          throw fail(
            'permission-denied',
            'site-blocked',
            `Site blocked automated fetch (HTTP ${e.httpStatus})`,
          );
        }
        throw fail('invalid-argument', 'url-fetch-failed', 'Could not fetch recipe URL');
      }
    } else {
      contentForAi = rawText.slice(0, MAX_INPUT_CHARS);
    }

    if (!contentForAi) {
      throw fail('not-found', 'no-ingredients', 'No recipe content found');
    }

    try {
      const parsed = await callGeminiRecipeParser({
        apiKey: geminiKey,
        model: GEMINI_MODEL.value() || 'gemini-2.5-flash-lite',
        content: contentForAi,
        locale,
      });
      return parsed;
    } catch (e) {
      console.error('parseRecipe Gemini failed', e?.message);
      throw fail('unavailable', 'ai-parse-failed', 'Could not parse recipe with AI');
    }
  },
);

async function isUserRateLimited(collectionName, keyPrefix, uid, maxPerHour) {
  const limitRef = db.collection(collectionName).doc(sha256Hex(`${keyPrefix}:${uid}`));
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(limitRef);
    const prev = snap.exists ? snap.data() : null;
    const win = bumpWindow(prev?.windowStartMs, prev?.count, Date.now());
    if (win.count > maxPerHour) {
      return true;
    }
    tx.set(limitRef, {
      windowStartMs: win.windowStart,
      count: win.count,
    });
    return false;
  });
}

function readOptionalSecret(secretParam) {
  try {
    const val = secretParam.value();
    return typeof val === 'string' ? val.trim() : '';
  } catch (_) {
    return '';
  }
}

/**
 * Шаг 4. Серверный поиск товара по штрихкоду через Kroger / Walmart API.
 * Ключи OAuth2/Affiliate хранятся только в Firebase Secret Manager.
 */
exports.lookupStoreBarcode = onCall(
  {
    region: REGION,
    secrets: [KROGER_CLIENT_ID, KROGER_CLIENT_SECRET, WALMART_API_KEY],
    maxInstances: 10,
    timeoutSeconds: 15,
    // Управляется через ENFORCE_APP_CHECK (false = мониторинг, true = жёсткий отказ в guardAppCheck).
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'lookupStoreBarcode');
    const uid = request.auth?.uid;
    if (!uid) {
      throw fail('unauthenticated', 'auth-required', 'Authentication required');
    }

    const provider = typeof request.data?.provider === 'string'
      ? request.data.provider.trim().toLowerCase()
      : '';
    if (provider !== 'kroger' && provider !== 'walmart') {
      throw fail('invalid-argument', 'invalid-provider', 'Provider must be kroger or walmart');
    }

    const barcode = normalizeBarcode(request.data?.barcode);
    if (!barcode) {
      throw fail('invalid-argument', 'invalid-barcode', 'Invalid numeric barcode');
    }

    const limited = await isUserRateLimited(
      'barcode_lookup_limits',
      'barcode',
      uid,
      MAX_BARCODE_LOOKUPS_PER_HOUR,
    );
    if (limited) {
      throw fail('resource-exhausted', 'too-many-requests', 'Barcode lookup rate limit reached');
    }

    const product = provider === 'kroger'
      ? await lookupKrogerProduct({
          barcode,
          clientId: readOptionalSecret(KROGER_CLIENT_ID),
          clientSecret: readOptionalSecret(KROGER_CLIENT_SECRET),
        })
      : await lookupWalmartProduct({
          barcode,
          apiKey: readOptionalSecret(WALMART_API_KEY),
        });

    return { product };
  },
);

/**
 * Шаг 5. Серверный разбор голосовой/текстовой диктовки товаров через Gemini AI.
 */
exports.parseVoiceItems = onCall(
  {
    region: REGION,
    secrets: [GEMINI_API_KEY],
    maxInstances: 10,
    timeoutSeconds: 20,
    // Управляется через ENFORCE_APP_CHECK (false = мониторинг, true = жёсткий отказ в guardAppCheck).
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'parseVoiceItems');
    const uid = request.auth?.uid;
    if (!uid) {
      throw fail('unauthenticated', 'auth-required', 'Authentication required');
    }

    const geminiKey = readOptionalSecret(GEMINI_API_KEY);
    if (!geminiKey) {
      throw fail('unavailable', 'ai-unavailable', 'Gemini API key is not configured');
    }

    const rawTranscript = typeof request.data?.transcript === 'string'
      ? request.data.transcript.trim().slice(0, MAX_VOICE_TRANSCRIPT_CHARS)
      : '';
    const locale = request.data?.locale === 'ru' ? 'ru' : 'en';
    if (!rawTranscript) {
      throw fail('invalid-argument', 'empty-input', 'Provide voice transcript');
    }

    const limited = await isUserRateLimited(
      'voice_parse_limits',
      'voice',
      uid,
      MAX_VOICE_PARSES_PER_HOUR,
    );
    if (limited) {
      throw fail('resource-exhausted', 'too-many-requests', 'Voice parsing rate limit reached');
    }

    try {
      return await callGeminiVoiceParser({
        apiKey: geminiKey,
        model: GEMINI_MODEL.value() || 'gemini-2.5-flash-lite',
        transcript: rawTranscript,
        locale,
      });
    } catch (e) {
      console.error('parseVoiceItems Gemini failed', e?.message);
      throw fail('unavailable', 'ai-parse-failed', 'Could not parse voice items with AI');
    }
  },
);
