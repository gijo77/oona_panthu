// Push + in-app notifications for followed players and tournaments.
//
// Triggered when a match changes status in the named Firestore database
// `us-central1`. Followers come from the `follows` collection
// (doc id `{followerUid}_{targetId}`), device tokens from
// `users/{uid}/tokens/{token}`.
//
// Deploying Cloud Functions requires the Firebase Blaze (pay-as-you-go) plan:
//   cd functions && npm install && cd .. && firebase deploy --only functions

const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();
const db = getFirestore('us-central1');

const LIVE = new Set(['innings1', 'innings2']);

/** Splits an array into chunks (Firestore `in` queries allow 30 values). */
function chunk(arr, size) {
  const out = [];
  for (let i = 0; i < arr.length; i += size) out.push(arr.slice(i, i + size));
  return out;
}

/** UIDs following any of the given target ids (players or tournaments). */
async function followersOf(targetIds) {
  const uids = new Set();
  for (const ids of chunk([...new Set(targetIds)], 30)) {
    const snap = await db.collection('follows').where('targetId', 'in', ids).get();
    snap.forEach((d) => uids.add(d.get('followerUid')));
  }
  return [...uids];
}

/** Writes the in-app notification and sends a push to each user's devices. */
async function notify(uids, { kind, title, body, route }) {
  for (const uid of uids) {
    await db.collection('users').doc(uid).collection('notifications').add({
      kind, title, body, route, read: false,
      createdAt: FieldValue.serverTimestamp(),
    });
    const tokensSnap = await db.collection('users').doc(uid).collection('tokens').get();
    const tokens = tokensSnap.docs.map((d) => d.id);
    if (tokens.length === 0) continue;
    const res = await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title, body },
      data: { route: route || '', kind },
    });
    // Drop tokens FCM says are dead.
    const dead = [];
    res.responses.forEach((r, i) => {
      const code = r.error && r.error.code;
      if (code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token') dead.push(tokens[i]);
    });
    await Promise.all(dead.map((t) =>
      db.collection('users').doc(uid).collection('tokens').doc(t).delete()));
  }
}

exports.onMatchStatusChange = onDocumentUpdated(
  { document: 'matches/{matchId}', database: 'us-central1' },
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (!before || !after || before.status === after.status) return;

    const a = after.teamA.name;
    const b = after.teamB.name;
    const matchId = event.params.matchId;

    let title;
    let body;
    if (LIVE.has(after.status) && !LIVE.has(before.status) && before.status !== 'paused') {
      title = 'Match is live';
      body = `${a} vs ${b} has started.`;
    } else if (after.status === 'completed') {
      const winner = after.winnerTeamId === 'teamA' ? a
        : after.winnerTeamId === 'teamB' ? b : null;
      title = 'Match finished';
      body = winner
        ? `${winner} won ${a} ${after.teamAScore} - ${after.teamBScore} ${b}.`
        : `${a} ${after.teamAScore} - ${after.teamBScore} ${b} (draw).`;
    } else if (after.status === 'cancelled') {
      title = 'Match cancelled';
      body = `${a} vs ${b}${after.cancelReason ? `: ${after.cancelReason}` : '.'}`;
    } else {
      return;
    }

    const playerIds = [...(after.teamA.players || []), ...(after.teamB.players || [])]
      .map((p) => p.id).filter(Boolean);
    const targets = [...playerIds];
    if (after.tournamentId) targets.push(after.tournamentId);
    if (targets.length === 0) return;

    const uids = await followersOf(targets);
    if (uids.length === 0) return;
    await notify(uids, {
      kind: after.tournamentId ? 'tournament' : 'match',
      title, body,
      route: `/match/${matchId}/view`,
    });
  },
);
