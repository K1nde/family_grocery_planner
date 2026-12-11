'use strict';

const crypto = require('node:crypto');

const MAX_FAMILY_MEMBERS = 50;
const MAX_JOIN_ATTEMPTS_PER_HOUR = 15;
const MAX_ROTATE_ATTEMPTS_PER_HOUR = 10;
const INVITE_CODE_RE = /^[A-Z0-9]{6}$/;
const INVITE_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

function generateInviteCode(randomIntFn = crypto.randomInt) {
  let code = '';
  for (let i = 0; i < 6; i += 1) {
    code += INVITE_CODE_ALPHABET[randomIntFn(INVITE_CODE_ALPHABET.length)];
  }
  return code;
}

/**
 * Приводит инвайт-код к верхнему регистру без пробелов; возвращает null,
 * если формат не соответствует 6 символам [A-Z0-9].
 */
function normalizeInviteCode(raw) {
  if (typeof raw !== 'string') return null;
  const normalized = raw.trim().toUpperCase();
  if (!INVITE_CODE_RE.test(normalized)) {
    return null;
  }
  return normalized;
}

/**
 * Транзакционное вступление пользователя в семью по инвайт-коду.
 * Атомарно добавляет uid в целевую семью, выводит его из предыдущей семьи
 * (с передачей ownerId или удалением пустой семьи и её индекса) и обновляет
 * users/{uid}.familyId.
 * Возвращает { status: 'ok', familyId, previousFamilyId } |
 * { status: 'not-found' } | { status: 'already-member' } |
 * { status: 'family-full' }.
 */
async function joinFamilyTransaction({ db, uid, inviteCode, serverTimestamp }) {
  return db.runTransaction(async (tx) => {
    const inviteRef = db.collection('family_invites').doc(inviteCode);
    const inviteSnap = await tx.get(inviteRef);

    let familyRef = null;
    let familySnap = null;

    if (
      inviteSnap.exists &&
      typeof inviteSnap.data()?.familyId === 'string' &&
      inviteSnap.data().familyId.trim().length > 0
    ) {
      familyRef = db
        .collection('families')
        .doc(inviteSnap.data().familyId.trim());
      familySnap = await tx.get(familyRef);
    } else {
      const legacyQuery = db
        .collection('families')
        .where('inviteCode', '==', inviteCode)
        .limit(1);
      const legacySnap = await tx.get(legacyQuery);
      if (legacySnap.empty) {
        return { status: 'not-found' };
      }
      familySnap = legacySnap.docs[0];
      familyRef = familySnap.ref;
    }

    if (!familySnap || !familySnap.exists) {
      return { status: 'not-found' };
    }

    const familyData = familySnap.data() || {};
    const storedCode = String(familyData.inviteCode || '')
      .trim()
      .toUpperCase();
    if (storedCode !== inviteCode) {
      return { status: 'not-found' };
    }

    const memberIds = Array.isArray(familyData.memberIds)
      ? familyData.memberIds
      : [];
    if (memberIds.includes(uid) || familyData.ownerId === uid) {
      return { status: 'already-member' };
    }

    if (memberIds.length >= MAX_FAMILY_MEMBERS) {
      return { status: 'family-full' };
    }

    const userRef = db.collection('users').doc(uid);
    const userSnap = await tx.get(userRef);
    const rawPrevFamilyId = userSnap.exists ? userSnap.data()?.familyId : null;
    const trimmedPrevFamilyId =
      typeof rawPrevFamilyId === 'string' ? rawPrevFamilyId.trim() : '';
    const prevFamilyId =
      trimmedPrevFamilyId.length > 0 && trimmedPrevFamilyId !== familyRef.id
        ? trimmedPrevFamilyId
        : null;

    let prevFamilyRef = null;
    let shouldDeletePrevFamily = false;
    let prevInviteRefToDelete = null;
    let prevFamilyUpdates = null;

    if (prevFamilyId) {
      prevFamilyRef = db.collection('families').doc(prevFamilyId);
      const prevFamilySnap = await tx.get(prevFamilyRef);
      if (prevFamilySnap.exists) {
        const prevData = prevFamilySnap.data() || {};
        const prevMembers = Array.isArray(prevData.memberIds)
          ? prevData.memberIds
          : [];
        const remainingMembers = prevMembers.filter((id) => id !== uid);

        if (remainingMembers.length === 0) {
          shouldDeletePrevFamily = true;
          const prevInviteCode = String(prevData.inviteCode || '')
            .trim()
            .toUpperCase();
          if (prevInviteCode.length > 0) {
            const candidateInviteRef = db
              .collection('family_invites')
              .doc(prevInviteCode);
            const candidateInviteSnap = await tx.get(candidateInviteRef);
            if (
              candidateInviteSnap.exists &&
              candidateInviteSnap.data()?.familyId === prevFamilyId
            ) {
              prevInviteRefToDelete = candidateInviteRef;
            }
          }
        } else if (prevMembers.includes(uid) || prevData.ownerId === uid) {
          prevFamilyUpdates = { memberIds: remainingMembers };
          if (prevData.ownerId === uid) {
            prevFamilyUpdates.ownerId = remainingMembers[0];
          }
        }
      }
    }

    const now = serverTimestamp();

    tx.update(familyRef, {
      memberIds: [...memberIds, uid],
      updatedAt: now,
    });

    if (shouldDeletePrevFamily && prevFamilyRef) {
      tx.delete(prevFamilyRef);
      if (prevInviteRefToDelete) {
        tx.delete(prevInviteRefToDelete);
      }
    } else if (prevFamilyUpdates && prevFamilyRef) {
      tx.update(prevFamilyRef, {
        ...prevFamilyUpdates,
        updatedAt: now,
      });
    }

    tx.set(
      userRef,
      {
        familyId: familyRef.id,
        updatedAt: now,
      },
      { merge: true },
    );

    return {
      status: 'ok',
      familyId: familyRef.id,
      previousFamilyId: prevFamilyId,
    };
  });
}

/**
 * Транзакционная ротация инвайт-кода семьи владельцем.
 * Атомарно выпускает новый уникальный код, обновляет families/{familyId}.inviteCode,
 * создаёт family_invites/{newCode} и удаляет старый family_invites/{oldCode}.
 */
async function rotateFamilyInviteTransaction({
  db,
  uid,
  familyId,
  serverTimestamp,
  generateCode = generateInviteCode,
}) {
  return db.runTransaction(async (tx) => {
    const familyRef = db.collection('families').doc(familyId);
    const familySnap = await tx.get(familyRef);
    if (!familySnap.exists) {
      return { status: 'not-found' };
    }

    const familyData = familySnap.data() || {};
    if (familyData.ownerId !== uid) {
      return { status: 'permission-denied' };
    }

    const oldCode = String(familyData.inviteCode || '')
      .trim()
      .toUpperCase();
    let oldInviteRef = null;
    let oldInviteSnap = null;
    if (oldCode.length > 0) {
      oldInviteRef = db.collection('family_invites').doc(oldCode);
      oldInviteSnap = await tx.get(oldInviteRef);
    }

    let newCode = null;
    let newInviteRef = null;
    for (let attempt = 0; attempt < 10; attempt += 1) {
      const candidate = normalizeInviteCode(generateCode());
      if (!candidate || candidate === oldCode) continue;
      const candidateRef = db.collection('family_invites').doc(candidate);
      const candidateSnap = await tx.get(candidateRef);
      if (!candidateSnap.exists) {
        newCode = candidate;
        newInviteRef = candidateRef;
        break;
      }
    }

    if (!newCode || !newInviteRef) {
      return { status: 'conflict' };
    }

    const now = serverTimestamp();
    tx.update(familyRef, {
      inviteCode: newCode,
      updatedAt: now,
    });
    tx.set(newInviteRef, {
      familyId,
      ownerId: uid,
      createdAt: now,
    });

    if (
      oldInviteSnap &&
      oldInviteSnap.exists &&
      oldInviteSnap.data()?.familyId === familyId &&
      oldInviteRef
    ) {
      tx.delete(oldInviteRef);
    }

    return {
      status: 'ok',
      familyId,
      inviteCode: newCode,
      previousInviteCode: oldCode || null,
    };
  });
}

module.exports = {
  MAX_FAMILY_MEMBERS,
  MAX_JOIN_ATTEMPTS_PER_HOUR,
  MAX_ROTATE_ATTEMPTS_PER_HOUR,
  INVITE_CODE_RE,
  INVITE_CODE_ALPHABET,
  normalizeInviteCode,
  generateInviteCode,
  joinFamilyTransaction,
  rotateFamilyInviteTransaction,
};
