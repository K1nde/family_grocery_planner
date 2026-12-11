'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  CHANNEL_ID,
  MAX_MULTICAST_TOKENS,
  normalizeLocale,
  isEventTypeEnabled,
  isStaleTokenErrorCode,
  formatActivityPushPayload,
  dispatchActivityPushNotifications,
} = require('../notifications');

function createMockDb({ families = {}, users = {}, tokensByUser = {} }) {
  return {
    collection(colName) {
      if (colName === 'families') {
        return {
          doc(familyId) {
            return {
              async get() {
                const data = families[familyId];
                return {
                  exists: Boolean(data),
                  data: () => data,
                };
              },
            };
          },
        };
      }
      if (colName === 'users') {
        return {
          doc(uid) {
            return {
              async get() {
                const data = users[uid];
                return {
                  exists: Boolean(data),
                  data: () => data,
                };
              },
              collection(subCol) {
                assert.equal(subCol, 'fcm_tokens');
                return {
                  async get() {
                    const tokenMap = tokensByUser[uid] || {};
                    const docs = Object.entries(tokenMap).map(([docId, tokenData]) => ({
                      id: docId,
                      data: () => tokenData,
                      ref: {
                        id: docId,
                        async delete() {
                          delete tokenMap[docId];
                        },
                      },
                    }));
                    return {
                      empty: docs.length === 0,
                      docs,
                    };
                  },
                };
              },
            };
          },
        };
      }
      throw new Error(`Unexpected collection ${colName}`);
    },
  };
}

test('normalizeLocale and isEventTypeEnabled behave deterministically', () => {
  assert.equal(normalizeLocale('ru'), 'ru');
  assert.equal(normalizeLocale('ru_RU'), 'ru');
  assert.equal(normalizeLocale('en-US'), 'en');
  assert.equal(normalizeLocale(null), 'en');

  assert.equal(isEventTypeEnabled(undefined, 'itemAdded'), true);
  assert.equal(isEventTypeEnabled(null, 'itemDeleted'), true);
  assert.equal(isEventTypeEnabled({ itemAdded: true }, 'itemAdded'), true);
  assert.equal(isEventTypeEnabled({ itemAdded: false }, 'itemAdded'), false);
  assert.equal(isEventTypeEnabled({ itemAdded: false }, 'itemEdited'), true);
});

test('isStaleTokenErrorCode detects only permanent invalid token errors', () => {
  assert.equal(
    isStaleTokenErrorCode('messaging/registration-token-not-registered'),
    true,
  );
  assert.equal(
    isStaleTokenErrorCode('messaging/invalid-registration-token'),
    true,
  );
  assert.equal(isStaleTokenErrorCode('messaging/internal-error'), false);
  assert.equal(isStaleTokenErrorCode(undefined), false);
});

test('formatActivityPushPayload formats all 5 types in ru and en with fallbacks', () => {
  const types = [
    'itemAdded',
    'itemDeleted',
    'itemEdited',
    'itemStatusChanged',
    'userJoined',
  ];

  for (const type of types) {
    const ru = formatActivityPushPayload(
      {
        id: 'act1',
        familyId: 'fam1',
        type,
        authorName: 'Анна',
        itemTitle: 'Молоко',
        itemId: 'item1',
      },
      'ru',
    );
    assert.ok(ru.title.length > 0);
    assert.ok(ru.body.includes('Анна'));
    if (type !== 'userJoined') {
      assert.ok(ru.body.includes('Молоко'));
    }
    assert.deepEqual(ru.data, {
      familyId: 'fam1',
      activityId: 'act1',
      type,
      itemId: 'item1',
      listId: '',
      route: '/shopping-list',
    });

    const en = formatActivityPushPayload({ type }, 'en');
    assert.ok(en.title.length > 0);
    assert.ok(en.body.includes('Someone'));
  }
});

test('dispatchActivityPushNotifications excludes author, respects prefs, groups by locale, and prunes stale tokens', async () => {
  const tokensByUser = {
    author_1: {
      tok_author: { token: 'token_author', platform: 'ios', locale: 'ru' },
    },
    user_ru: {
      tok_ru_ok: { token: 'token_ru_ok', platform: 'android', locale: 'ru' },
      tok_ru_stale: { token: 'token_ru_stale', platform: 'ios', locale: 'ru' },
    },
    user_en: {
      tok_en_ok: { token: 'token_en_ok', platform: 'ios', locale: 'en' },
      tok_en_err: { token: 'token_en_err', platform: 'android', locale: 'en' },
    },
    user_muted: {
      tok_muted: { token: 'token_muted', platform: 'ios', locale: 'en' },
    },
  };

  const db = createMockDb({
    families: {
      fam_1: {
        ownerId: 'author_1',
        memberIds: ['author_1', 'user_ru', 'user_en', 'user_muted'],
      },
    },
    users: {
      user_ru: { notificationPrefs: { itemAdded: true }, preferredLocale: 'ru' },
      user_en: { notificationPrefs: { itemAdded: true }, preferredLocale: 'en' },
      user_muted: { notificationPrefs: { itemAdded: false }, preferredLocale: 'en' },
    },
    tokensByUser,
  });

  const sentMessages = [];
  const messaging = {
    async sendEachForMulticast(msg) {
      sentMessages.push(msg);
      return {
        successCount: msg.tokens.includes('token_ru_ok') ? 1 : 1,
        failureCount: 1,
        responses: msg.tokens.map((t) => {
          if (t === 'token_ru_stale') {
            return {
              success: false,
              error: { code: 'messaging/registration-token-not-registered' },
            };
          }
          if (t === 'token_en_err') {
            return {
              success: false,
              error: { code: 'messaging/internal-error' },
            };
          }
          return { success: true };
        }),
      };
    },
  };

  const result = await dispatchActivityPushNotifications({
    db,
    messaging,
    familyId: 'fam_1',
    activityId: 'act_1',
    activity: {
      id: 'act_1',
      familyId: 'fam_1',
      authorId: 'author_1',
      authorName: 'Мария',
      type: 'itemAdded',
      itemId: 'item_99',
      itemTitle: 'Хлеб',
    },
    log: { info() {} },
  });

  assert.equal(sentMessages.length, 2);
  const ruMsg = sentMessages.find((m) => m.tokens.includes('token_ru_ok'));
  const enMsg = sentMessages.find((m) => m.tokens.includes('token_en_ok'));
  assert.ok(ruMsg);
  assert.ok(enMsg);
  assert.equal(ruMsg.android.notification.channelId, CHANNEL_ID);
  assert.equal(ruMsg.notification.title, 'Новый товар в списке');
  assert.equal(enMsg.notification.title, 'New item added');

  // Author and muted user were never sent to.
  const allTokensSent = sentMessages.flatMap((m) => m.tokens);
  assert.equal(allTokensSent.includes('token_author'), false);
  assert.equal(allTokensSent.includes('token_muted'), false);

  // Stale token was pruned; transient error token was kept.
  assert.equal(result.pruned, 1);
  assert.equal(tokensByUser.user_ru.tok_ru_stale, undefined);
  assert.ok(tokensByUser.user_ru.tok_ru_ok);
  assert.ok(tokensByUser.user_en.tok_en_err);
});

test('dispatchActivityPushNotifications chunks >500 tokens into multiple multicast batches', async () => {
  const tokenMap = {};
  for (let i = 0; i < MAX_MULTICAST_TOKENS + 25; i += 1) {
    tokenMap[`doc_${i}`] = {
      token: `fcm_tok_${i}`,
      platform: 'android',
      locale: 'en',
    };
  }

  const db = createMockDb({
    families: {
      fam_1: { ownerId: 'owner_1', memberIds: ['owner_1', 'recip_1'] },
    },
    users: {
      recip_1: { preferredLocale: 'en' },
    },
    tokensByUser: { recip_1: tokenMap },
  });

  const batchSizes = [];
  const messaging = {
    async sendEachForMulticast(msg) {
      batchSizes.push(msg.tokens.length);
      return {
        successCount: msg.tokens.length,
        failureCount: 0,
        responses: msg.tokens.map(() => ({ success: true })),
      };
    },
  };

  const result = await dispatchActivityPushNotifications({
    db,
    messaging,
    familyId: 'fam_1',
    activityId: 'act_chunk',
    activity: {
      id: 'act_chunk',
      familyId: 'fam_1',
      authorId: 'owner_1',
      authorName: 'Alex',
      type: 'itemEdited',
      itemTitle: 'Cheese',
    },
    log: { info() {} },
  });

  assert.deepEqual(batchSizes, [MAX_MULTICAST_TOKENS, 25]);
  assert.equal(result.sent, MAX_MULTICAST_TOKENS + 25);
  assert.equal(result.failed, 0);
  assert.equal(result.pruned, 0);
});

test('formatActivityPushPayload includes listId deep link and differentiates purchased vs restored', () => {
  const purchasedRu = formatActivityPushPayload(
    {
      id: 'a1',
      familyId: 'fam1',
      type: 'itemStatusChanged',
      authorName: 'Иван',
      itemTitle: 'Молоко',
      listId: 'list_weekly',
      details: 'purchased',
    },
    'ru',
  );
  assert.equal(purchasedRu.title, 'Покупка отмечена');
  assert.ok(purchasedRu.body.includes('купил(а)'));
  assert.equal(purchasedRu.data.listId, 'list_weekly');
  assert.equal(purchasedRu.data.route, '/shopping-list/list_weekly');

  const restoredRu = formatActivityPushPayload(
    {
      id: 'a2',
      familyId: 'fam1',
      type: 'itemStatusChanged',
      authorName: 'Иван',
      itemTitle: 'Молоко',
      listId: 'list_weekly',
      details: 'restored',
    },
    'ru',
  );
  assert.equal(restoredRu.title, 'Товар возвращён в список');
  assert.ok(restoredRu.body.includes('вернул(а)'));

  const restoredEn = formatActivityPushPayload(
    {
      id: 'a3',
      familyId: 'fam1',
      type: 'itemStatusChanged',
      authorName: 'Sam',
      itemTitle: 'Milk',
      listId: '../bad',
      details: 'restored',
    },
    'en',
  );
  assert.equal(restoredEn.title, 'Item restored');
  assert.ok(restoredEn.body.includes('restored'));
  assert.equal(restoredEn.data.listId, '');
  assert.equal(restoredEn.data.route, '/shopping-list');
});

test('dispatchActivityPushNotifications survives sendEachForMulticast error in one locale chunk', async () => {
  const tokensByUser = {
    user_en: {
      tok_en: { token: 'token_en_ok', platform: 'ios', locale: 'en' },
    },
    user_ru: {
      tok_ru: { token: 'token_ru_ok', platform: 'android', locale: 'ru' },
      tok_ru_stale: { token: 'token_ru_stale', platform: 'ios', locale: 'ru' },
    },
  };
  const db = createMockDb({
    families: {
      fam_1: {
        ownerId: 'author_1',
        memberIds: ['author_1', 'user_en', 'user_ru'],
      },
    },
    users: {
      user_en: { preferredLocale: 'en' },
      user_ru: { preferredLocale: 'ru' },
    },
    tokensByUser,
  });

  const messaging = {
    async sendEachForMulticast(msg) {
      if (msg.tokens.includes('token_en_ok')) {
        throw new Error('FCM transient network outage');
      }
      return {
        successCount: 1,
        failureCount: 1,
        responses: [
          { success: true },
          {
            success: false,
            error: { code: 'messaging/registration-token-not-registered' },
          },
        ],
      };
    },
  };

  const errors = [];
  const result = await dispatchActivityPushNotifications({
    db,
    messaging,
    familyId: 'fam_1',
    activityId: 'act_resilient',
    activity: {
      id: 'act_resilient',
      familyId: 'fam_1',
      authorId: 'author_1',
      authorName: 'Alex',
      type: 'itemAdded',
      itemTitle: 'Bread',
      listId: 'l1',
    },
    log: {
      info() {},
      error(msg, meta) {
        errors.push({ msg, meta });
      },
    },
  });

  assert.equal(errors.length, 1);
  assert.equal(result.sent, 1);
  assert.equal(result.failed, 2);
  assert.equal(result.pruned, 1);
  assert.equal(tokensByUser.user_ru.tok_ru_stale, undefined);
});
