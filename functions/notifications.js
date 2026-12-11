'use strict';

const CHANNEL_ID = 'sambag_family_activity';
const MAX_MULTICAST_TOKENS = 500;
const STALE_TOKEN_ERROR_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

function normalizeLocale(raw) {
  if (typeof raw === 'string' && raw.trim().toLowerCase().startsWith('ru')) {
    return 'ru';
  }
  return 'en';
}

function isEventTypeEnabled(notificationPrefs, eventType) {
  if (!notificationPrefs || typeof notificationPrefs !== 'object') {
    return true;
  }
  return notificationPrefs[eventType] !== false;
}

function isStaleTokenErrorCode(code) {
  return typeof code === 'string' && STALE_TOKEN_ERROR_CODES.has(code);
}

function formatActivityPushPayload(activity, locale) {
  const lang = normalizeLocale(locale);
  const rawAuthor =
    typeof activity?.authorName === 'string' ? activity.authorName.trim() : '';
  const rawItem =
    typeof activity?.itemTitle === 'string' ? activity.itemTitle.trim() : '';

  const author = rawAuthor || (lang === 'ru' ? 'Участник' : 'Someone');
  const item = rawItem || (lang === 'ru' ? 'товар' : 'item');

  let title;
  let body;

  switch (activity?.type) {
    case 'itemAdded':
      if (lang === 'ru') {
        title = 'Новый товар в списке';
        body = `${author} добавил(а) «${item}»`;
      } else {
        title = 'New item added';
        body = `${author} added "${item}"`;
      }
      break;
    case 'itemDeleted':
      if (lang === 'ru') {
        title = 'Товар удалён';
        body = `${author} удалил(а) «${item}»`;
      } else {
        title = 'Item removed';
        body = `${author} removed "${item}"`;
      }
      break;
    case 'itemEdited':
      if (lang === 'ru') {
        title = 'Товар изменён';
        body = `${author} обновил(а) «${item}»`;
      } else {
        title = 'Item updated';
        body = `${author} updated "${item}"`;
      }
      break;
    case 'itemStatusChanged': {
      const rawDetails =
        typeof activity?.details === 'string'
          ? activity.details.trim().toLowerCase()
          : '';
      const isRestored = rawDetails === 'restored';
      if (isRestored) {
        if (lang === 'ru') {
          title = 'Товар возвращён в список';
          body = `${author} вернул(а) «${item}» в список`;
        } else {
          title = 'Item restored';
          body = `${author} restored "${item}" to the list`;
        }
      } else if (lang === 'ru') {
        title = 'Покупка отмечена';
        body = `${author} купил(а) «${item}»`;
      } else {
        title = 'Item purchased';
        body = `${author} bought "${item}"`;
      }
      break;
    }
    case 'userJoined':
      if (lang === 'ru') {
        title = 'Новый участник семьи';
        body = `${author} присоединился(ась) к семье`;
      } else {
        title = 'New family member';
        body = `${author} joined the family`;
      }
      break;
    default:
      if (lang === 'ru') {
        title = 'Обновление списка';
        body = `${author}: ${item}`;
      } else {
        title = 'Shopping list update';
        body = `${author}: ${item}`;
      }
      break;
  }

  const rawListId =
    typeof activity?.listId === 'string' ? activity.listId.trim() : '';
  const safeListId =
    rawListId &&
    !/[/?#\\]/.test(rawListId) &&
    rawListId !== '.' &&
    rawListId !== '..'
      ? rawListId
      : '';
  const route = safeListId
    ? `/shopping-list/${encodeURIComponent(safeListId)}`
    : '/shopping-list';

  return {
    title,
    body,
    data: {
      familyId: String(activity?.familyId || ''),
      activityId: String(activity?.id || ''),
      type: String(activity?.type || ''),
      itemId: String(activity?.itemId || ''),
      listId: safeListId,
      route,
    },
  };
}

async function dispatchActivityPushNotifications({
  db,
  messaging,
  familyId,
  activityId,
  activity,
  log = console,
}) {
  if (!familyId || !activity || !activity.type || !activity.authorId) {
    return { sent: 0, failed: 0, pruned: 0, skipped: 'invalid-activity' };
  }

  const familySnap = await db.collection('families').doc(familyId).get();
  if (!familySnap.exists) {
    return { sent: 0, failed: 0, pruned: 0, skipped: 'family-not-found' };
  }

  const familyData = familySnap.data() || {};
  const memberSet = new Set();
  if (Array.isArray(familyData.memberIds)) {
    for (const id of familyData.memberIds) {
      if (typeof id === 'string' && id.length > 0) {
        memberSet.add(id);
      }
    }
  }
  if (typeof familyData.ownerId === 'string' && familyData.ownerId.length > 0) {
    memberSet.add(familyData.ownerId);
  }
  memberSet.delete(activity.authorId);

  const recipientUids = Array.from(memberSet);
  if (recipientUids.length === 0) {
    return { sent: 0, failed: 0, pruned: 0, skipped: 'no-recipients' };
  }

  const buckets = { en: [], ru: [] };
  const seenTokens = new Set();

  await Promise.all(
    recipientUids.map(async (uid) => {
      const userRef = db.collection('users').doc(uid);
      const [userSnap, tokensSnap] = await Promise.all([
        userRef.get(),
        userRef.collection('fcm_tokens').get(),
      ]);

      const userData = userSnap.exists ? userSnap.data() || {} : {};
      if (!isEventTypeEnabled(userData.notificationPrefs, activity.type)) {
        return;
      }

      if (!tokensSnap || tokensSnap.empty) {
        return;
      }

      for (const tokenDoc of tokensSnap.docs) {
        const tokenData = tokenDoc.data() || {};
        const token =
          typeof tokenData.token === 'string' ? tokenData.token.trim() : '';
        if (!token || seenTokens.has(token)) {
          continue;
        }
        seenTokens.add(token);

        const locale = normalizeLocale(
          tokenData.locale || userData.preferredLocale || 'en',
        );
        buckets[locale].push({
          uid,
          docId: tokenDoc.id,
          token,
          ref: tokenDoc.ref,
        });
      }
    }),
  );

  let sent = 0;
  let failed = 0;
  const staleRefs = [];

  for (const locale of Object.keys(buckets)) {
    const entries = buckets[locale];
    if (entries.length === 0) continue;

    const payload = formatActivityPushPayload(
      { ...activity, id: activity.id || activityId, familyId },
      locale,
    );

    for (let offset = 0; offset < entries.length; offset += MAX_MULTICAST_TOKENS) {
      const chunk = entries.slice(offset, offset + MAX_MULTICAST_TOKENS);
      const message = {
        tokens: chunk.map((entry) => entry.token),
        notification: {
          title: payload.title,
          body: payload.body,
        },
        data: payload.data,
        android: {
          priority: 'high',
          notification: {
            channelId: CHANNEL_ID,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
            },
          },
        },
      };

      try {
        const response = await messaging.sendEachForMulticast(message);
        sent += response.successCount || 0;
        failed += response.failureCount || 0;

        if (Array.isArray(response.responses)) {
          for (let i = 0; i < response.responses.length; i += 1) {
            const itemResp = response.responses[i];
            if (!itemResp?.success && isStaleTokenErrorCode(itemResp?.error?.code)) {
              if (chunk[i]?.ref) {
                staleRefs.push(chunk[i].ref);
              }
            }
          }
        }
      } catch (err) {
        failed += chunk.length;
        if (log && typeof log.error === 'function') {
          log.error('sendEachForMulticast failed for chunk', {
            familyId,
            activityId,
            locale,
            error: err?.message || String(err),
          });
        }
      }
    }
  }

  let pruned = 0;
  if (staleRefs.length > 0) {
    const results = await Promise.allSettled(
      staleRefs.map((ref) => ref.delete()),
    );
    pruned = results.filter((r) => r.status === 'fulfilled').length;
  }

  if (log && typeof log.info === 'function') {
    log.info('Dispatched activity push notifications', {
      familyId,
      activityId,
      sent,
      failed,
      pruned,
    });
  }

  return { sent, failed, pruned };
}

module.exports = {
  CHANNEL_ID,
  MAX_MULTICAST_TOKENS,
  normalizeLocale,
  isEventTypeEnabled,
  isStaleTokenErrorCode,
  formatActivityPushPayload,
  dispatchActivityPushNotifications,
};
