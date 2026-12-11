'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const {
  onDocumentCreated,
  onDocumentDeleted,
} = require('firebase-functions/v2/firestore');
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
  evaluateVerifiedAuth,
} = require('./helpers');
const { sendCodeEmail } = require('./mailer');
const {
  MAX_RECIPE_PARSES_PER_HOUR,
  MAX_INPUT_CHARS,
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
const {
  MAX_RECEIPT_SCANS_PER_HOUR,
  MAX_RECEIPT_IMAGE_BASE64_CHARS,
  ALLOWED_RECEIPT_MIME_TYPES,
  callGeminiReceiptOcr,
} = require('./receipt_ocr');
const {
  MAX_JOIN_ATTEMPTS_PER_HOUR,
  MAX_ROTATE_ATTEMPTS_PER_HOUR,
  normalizeInviteCode,
  joinFamilyTransaction,
  rotateFamilyInviteTransaction,
} = require('./family_invite');
const {
  resolveIpBucketKey,
  consumeIpRateLimit,
  completeVerifiedUserCreation,
} = require('./email_verification');
const { dispatchActivityPushNotifications } = require('./notifications');
const {
  isAuthRecentEnough,
  cleanupDeletedFamilyResources,
  deleteUserAccountData,
} = require('./account_deletion');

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
  default: true,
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
 * Требует аутентификацию пользователя и подтверждённый email в токене Auth.
 */
function requireVerifiedAuth(request) {
  const verdict = evaluateVerifiedAuth(request);
  if (!verdict.ok) {
    if (verdict.reason === 'auth-required') {
      throw fail('unauthenticated', 'auth-required', 'Authentication required');
    }
    throw fail(
      'permission-denied',
      'email-not-verified',
      'Email verification required',
    );
  }
  return verdict.uid;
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
    const ipBucketKey = resolveIpBucketKey(request.rawRequest, email);

    // IP rate-limit выполняем ДО обращения к Firebase Auth, чтобы исключить перебор email.
    const ipVerdict = await consumeIpRateLimit({
      db,
      ipBucketKey,
      now: Date.now(),
    });
    if (!ipVerdict.allowed) {
      throw fail('resource-exhausted', 'too-many-requests', 'Too many requests. Try again later');
    }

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

    const code = generateCode();
    const salt = newSalt();

    // Лимиты на email и запись кода — в одной транзакции (защита от гонок).
    const limited = await db.runTransaction(async (tx) => {
      const emailSnap = await tx.get(emailRef);
      const now = Date.now();
      const prev = emailSnap.exists ? emailSnap.data() : null;

      if (prev?.lastSentAtMs && now - prev.lastSentAtMs < RESEND_COOLDOWN_MS) {
        return 'resend-too-soon';
      }
      const emailWin = bumpWindow(prev?.windowStartMs, prev?.sendCount, now);
      if (emailWin.count > MAX_SENDS_PER_EMAIL) {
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
    const txOutcome = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const recordData = snap.exists ? snap.data() : null;
      const verdict = evaluateAttempt(
        recordData,
        email,
        code,
        Date.now(),
      );
      if (verdict.status === 'invalid') {
        tx.update(ref, { attempts: verdict.attempts });
      } else if (verdict.status === 'ok') {
        tx.delete(ref);
      }
      return {
        status: verdict.status,
        consumedRecord: verdict.status === 'ok' ? recordData : null,
      };
    });

    if (txOutcome.status !== 'ok') {
      switch (txOutcome.status) {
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
    try {
      return await completeVerifiedUserCreation({
        auth: admin.auth(),
        db,
        verificationRef: ref,
        consumedRecord: txOutcome.consumedRecord,
        email,
        password: request.data.password,
        displayName,
        serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
        logger,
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
      console.error('createUser failed', e?.code || e?.name);
      throw new HttpsError('internal', 'Internal error');
    }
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
    const uid = requireVerifiedAuth(request);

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
    const uid = requireVerifiedAuth(request);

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
    const uid = requireVerifiedAuth(request);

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

/**
 * Шаг 6. Серверное транзакционное вступление в семью по инвайт-коду.
 * Исключает прямой доступ посторонних пользователей к документу семьи.
 */
exports.joinFamilyByInvite = onCall(
  {
    region: REGION,
    maxInstances: 10,
    timeoutSeconds: 15,
    // Управляется через ENFORCE_APP_CHECK (false = мониторинг, true = жёсткий отказ в guardAppCheck).
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'joinFamilyByInvite');
    const uid = requireVerifiedAuth(request);

    const inviteCode = normalizeInviteCode(request.data?.code);
    if (!inviteCode) {
      throw fail(
        'invalid-argument',
        'invalid-invite-code',
        'Invalid invite code format',
      );
    }

    const limited = await isUserRateLimited(
      'family_join_limits',
      'family_join',
      uid,
      MAX_JOIN_ATTEMPTS_PER_HOUR,
    );
    if (limited) {
      throw fail(
        'resource-exhausted',
        'too-many-requests',
        'Too many join attempts',
      );
    }

    const result = await joinFamilyTransaction({
      db,
      uid,
      inviteCode,
      serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
    });

    switch (result.status) {
      case 'not-found':
        throw fail('not-found', 'family-not-found', 'Family not found');
      case 'already-member':
        throw fail(
          'already-exists',
          'already-member',
          'User is already a member',
        );
      case 'family-full':
        throw fail(
          'failed-precondition',
          'family-full',
          'Family member limit reached',
        );
      case 'ok':
        return {
          familyId: result.familyId,
          previousFamilyId: result.previousFamilyId ?? null,
        };
      default:
        throw new HttpsError('internal', 'Unexpected join status');
    }
  },
);

/**
 * Шаг 6b. Серверная транзакционная ротация инвайт-кода семьи (owner-only).
 */
exports.rotateFamilyInviteCode = onCall(
  {
    region: REGION,
    maxInstances: 10,
    timeoutSeconds: 15,
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'rotateFamilyInviteCode');
    const uid = requireVerifiedAuth(request);

    const familyId =
      typeof request.data?.familyId === 'string'
        ? request.data.familyId.trim()
        : '';
    if (!familyId || familyId.length > 128) {
      throw fail(
        'invalid-argument',
        'invalid-family-id',
        'Invalid family id',
      );
    }

    const limited = await isUserRateLimited(
      'family_invite_rotate_limits',
      'rotate_invite',
      uid,
      MAX_ROTATE_ATTEMPTS_PER_HOUR,
    );
    if (limited) {
      throw fail(
        'resource-exhausted',
        'too-many-requests',
        'Too many invite rotation attempts',
      );
    }

    const result = await rotateFamilyInviteTransaction({
      db,
      uid,
      familyId,
      serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
    });

    switch (result.status) {
      case 'not-found':
        throw fail('not-found', 'family-not-found', 'Family not found');
      case 'permission-denied':
        throw fail(
          'permission-denied',
          'owner-only',
          'Only the family owner can reset the invite code',
        );
      case 'conflict':
        throw fail(
          'aborted',
          'invite-code-conflict',
          'Could not allocate unique invite code, please retry',
        );
      case 'ok':
        return {
          familyId: result.familyId,
          inviteCode: result.inviteCode,
        };
      default:
        throw new HttpsError('internal', 'Unexpected rotate status');
    }
  },
);

/**
 * Шаг 7. Серверный Firestore-триггер: отправка фоновых FCM push-уведомлений
 * участникам семьи при появлении нового события в families/{familyId}/activities/{activityId}.
 */
exports.onFamilyActivityCreated = onDocumentCreated(
  {
    document: 'families/{familyId}/activities/{activityId}',
    region: REGION,
    maxInstances: 10,
  },
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const { familyId, activityId } = event.params;
    await dispatchActivityPushNotifications({
      db,
      messaging: admin.messaging(),
      familyId,
      activityId,
      activity: snap.data(),
      log: logger,
    });
  },
);

/**
 * Шаг 8. Серверное удаление аккаунта пользователя, его данных в Firestore/Storage
 * и учётной записи Firebase Auth (требует недавней повторной аутентификации).
 */
exports.deleteUserAccount = onCall(
  {
    region: REGION,
    maxInstances: 10,
    timeoutSeconds: 60,
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'deleteUserAccount');
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError('unauthenticated', 'Authentication required');
    }

    if (!isAuthRecentEnough(request.auth.token?.auth_time)) {
      throw fail(
        'failed-precondition',
        'requires-recent-login',
        'Recent authentication is required before deleting this account',
      );
    }

    let bucket = null;
    try {
      bucket = admin.storage().bucket();
    } catch (_) {
      bucket = null;
    }

    return deleteUserAccountData({
      db,
      auth: admin.auth(),
      bucket,
      uid,
      serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
      log: logger,
    });
  },
);

/**
 * Шаг 9. Серверный триггер очистки всех подколлекций и Storage-объектов семьи
 * при удалении документа families/{familyId}.
 */
exports.onFamilyDeleted = onDocumentDeleted(
  {
    document: 'families/{familyId}',
    region: REGION,
    maxInstances: 10,
  },
  async (event) => {
    const { familyId } = event.params;
    let bucket = null;
    try {
      bucket = admin.storage().bucket();
    } catch (_) {
      bucket = null;
    }
    await cleanupDeletedFamilyResources({
      db,
      bucket,
      familyId,
      log: logger,
    });
  },
);

/**
 * Шаг 10. OCR распознавание бумажного чека (товары и цены) через Gemini Vision.
 */
exports.parseReceiptImage = onCall(
  {
    region: REGION,
    secrets: [GEMINI_API_KEY],
    maxInstances: 10,
    timeoutSeconds: 25,
    enforceAppCheck: false,
  },
  async (request) => {
    guardAppCheck(request, 'parseReceiptImage');
    const uid = requireVerifiedAuth(request);

    const geminiKey = readOptionalSecret(GEMINI_API_KEY);
    if (!geminiKey) {
      throw fail('unavailable', 'ai-unavailable', 'Gemini API key is not configured');
    }

    const imageBase64 = typeof request.data?.imageBase64 === 'string'
      ? request.data.imageBase64.trim()
      : '';
    const mimeType = typeof request.data?.mimeType === 'string'
      ? request.data.mimeType.trim().toLowerCase()
      : 'image/jpeg';
    const locale = request.data?.locale === 'ru' ? 'ru' : 'en';

    if (!ALLOWED_RECEIPT_MIME_TYPES.has(mimeType)) {
      throw fail('invalid-argument', 'invalid-mime-type', 'Unsupported receipt image type');
    }
    if (!imageBase64 || imageBase64.length > MAX_RECEIPT_IMAGE_BASE64_CHARS) {
      throw fail('invalid-argument', 'invalid-image', 'Provide a valid receipt image within size limits');
    }

    const limited = await isUserRateLimited(
      'receipt_ocr_limits',
      'receipt',
      uid,
      MAX_RECEIPT_SCANS_PER_HOUR,
    );
    if (limited) {
      throw fail('resource-exhausted', 'too-many-requests', 'Receipt OCR rate limit reached');
    }

    try {
      return await callGeminiReceiptOcr({
        apiKey: geminiKey,
        model: GEMINI_MODEL.value() || 'gemini-2.5-flash-lite',
        imageBase64,
        mimeType,
        locale,
      });
    } catch (e) {
      console.error('parseReceiptImage Gemini failed', e?.message);
      throw fail('unavailable', 'ocr-failed', 'Could not recognize receipt image');
    }
  },
);
