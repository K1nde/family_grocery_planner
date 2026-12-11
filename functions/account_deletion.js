'use strict';

const RECENT_AUTH_MAX_AGE_SECONDS = 300;
const FAMILY_SUBCOLLECTIONS = [
  'lists',
  'items',
  'transactions',
  'activities',
  'barcode_cache',
];

/**
 * Проверяет, что последняя аутентификация пользователя произошла не более
 * 5 минут назад (требование для необратимого удаления аккаунта).
 */
function isAuthRecentEnough(
  authTimeSeconds,
  nowSeconds = Math.floor(Date.now() / 1000),
) {
  if (
    typeof authTimeSeconds !== 'number' ||
    !Number.isFinite(authTimeSeconds) ||
    authTimeSeconds <= 0
  ) {
    return false;
  }
  const age = nowSeconds - authTimeSeconds;
  return age <= RECENT_AUTH_MAX_AGE_SECONDS && age >= -60;
}

async function deleteCollectionDocs(colRef) {
  if (!colRef || typeof colRef.get !== 'function') return;
  const snap = await colRef.get();
  if (!snap || snap.empty || !Array.isArray(snap.docs)) return;
  for (const docSnap of snap.docs) {
    if (docSnap?.ref && typeof docSnap.ref.delete === 'function') {
      await docSnap.ref.delete();
    }
  }
}

/**
 * Очищает все подколлекции и файлы Firebase Storage удалённой семьи.
 */
async function cleanupDeletedFamilyResources({
  db,
  bucket = null,
  familyId,
  log = console,
}) {
  if (typeof familyId !== 'string' || familyId.trim().length === 0) {
    return;
  }
  const cleanFamilyId = familyId.trim();
  const deletedFamilyRef = db.collection('families').doc(cleanFamilyId);
  try {
    if (typeof db.recursiveDelete === 'function') {
      await db.recursiveDelete(deletedFamilyRef);
    } else {
      for (const subCol of FAMILY_SUBCOLLECTIONS) {
        await deleteCollectionDocs(deletedFamilyRef.collection(subCol));
      }
    }
  } catch (err) {
    log?.warn?.('Family subcollection cleanup partially failed', {
      familyId: cleanFamilyId,
      error: err?.message || String(err),
    });
  }

  if (bucket && typeof bucket.deleteFiles === 'function') {
    try {
      await bucket.deleteFiles({ prefix: `families/${cleanFamilyId}/` });
    } catch (err) {
      log?.warn?.('Family Storage cleanup failed', {
        familyId: cleanFamilyId,
        error: err?.message || String(err),
      });
    }
  }
}

/**
 * Полностью удаляет учётную запись пользователя:
 * 1) выводит из семьи (с передачей ownerId или удалением пустой семьи и её индекса);
 * 2) удаляет подколлекции пустой семьи и её файлы в Firebase Storage;
 * 3) удаляет FCM-токены, users/{uid} и пользовательские файлы в Storage;
 * 4) удаляет пользователя Firebase Auth (идемпотентно при auth/user-not-found).
 */
async function deleteUserAccountData({
  db,
  auth,
  bucket = null,
  uid,
  serverTimestamp,
  log = console,
}) {
  if (typeof uid !== 'string' || uid.trim().length === 0) {
    throw new Error('uid must be a non-empty string');
  }
  const cleanUid = uid.trim();
  const userRef = db.collection('users').doc(cleanUid);
  const userSnap = await userRef.get();
  const rawFamilyId = userSnap.exists ? userSnap.data()?.familyId : null;
  const familyId =
    typeof rawFamilyId === 'string' && rawFamilyId.trim().length > 0
      ? rawFamilyId.trim()
      : null;

  let deletedFamilyId = null;

  if (familyId) {
    const familyRef = db.collection('families').doc(familyId);
    await db.runTransaction(async (tx) => {
      const familySnap = await tx.get(familyRef);
      if (!familySnap.exists) return;

      const familyData = familySnap.data() || {};
      const memberIds = Array.isArray(familyData.memberIds)
        ? familyData.memberIds
        : [];
      const remainingMembers = memberIds.filter((id) => id !== cleanUid);

      if (remainingMembers.length === 0) {
        const inviteCode = String(familyData.inviteCode || '')
          .trim()
          .toUpperCase();
        let inviteRefToDelete = null;
        if (inviteCode.length > 0) {
          const candidateRef = db.collection('family_invites').doc(inviteCode);
          const candidateSnap = await tx.get(candidateRef);
          if (
            candidateSnap.exists &&
            candidateSnap.data()?.familyId === familyId
          ) {
            inviteRefToDelete = candidateRef;
          }
        }
        tx.delete(familyRef);
        if (inviteRefToDelete) {
          tx.delete(inviteRefToDelete);
        }
        deletedFamilyId = familyId;
        return;
      }

      if (memberIds.includes(cleanUid) || familyData.ownerId === cleanUid) {
        const updates = {
          memberIds: remainingMembers,
          updatedAt: serverTimestamp(),
        };
        if (familyData.ownerId === cleanUid) {
          updates.ownerId = remainingMembers[0];
        }
        tx.update(familyRef, updates);
      }
    });
  }

  if (deletedFamilyId) {
    await cleanupDeletedFamilyResources({
      db,
      bucket,
      familyId: deletedFamilyId,
      log,
    });
  }

  try {
    await deleteCollectionDocs(userRef.collection('fcm_tokens'));
  } catch (err) {
    log?.warn?.('User fcm_tokens cleanup failed', {
      uid: cleanUid,
      error: err?.message || String(err),
    });
  }

  await userRef.delete();

  if (bucket && typeof bucket.deleteFiles === 'function') {
    try {
      await bucket.deleteFiles({ prefix: `users/${cleanUid}/` });
    } catch (err) {
      log?.warn?.('User Storage cleanup failed', {
        uid: cleanUid,
        error: err?.message || String(err),
      });
    }
  }

  try {
    await auth.deleteUser(cleanUid);
  } catch (err) {
    if (err?.code !== 'auth/user-not-found') {
      throw err;
    }
  }

  return {
    deleted: true,
    deletedFamilyId,
  };
}

module.exports = {
  RECENT_AUTH_MAX_AGE_SECONDS,
  FAMILY_SUBCOLLECTIONS,
  isAuthRecentEnough,
  cleanupDeletedFamilyResources,
  deleteUserAccountData,
};
