const {getApps, initializeApp} = require('firebase-admin/app');
const {getFirestore, FieldValue} = require('firebase-admin/firestore');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentUpdated} = require('firebase-functions/v2/firestore');
const {languages, reviewCollections, countAnswers, scoredRoomRound, hash} = require('./isim-sehir-words');

function firestore() {
  return getFirestore(getApps()[0] ?? initializeApp());
}

async function record(language, counts, receiptId, playerQuota) {
  if (!counts.length) return;
  const db = firestore();
  const receipts = db.collection(reviewCollections.receipts);
  const receipt = receipts.doc(receiptId);
  return db.runTransaction(async (transaction) => {
    if ((await transaction.get(receipt)).exists) return;
    if (playerQuota) {
      const quota = receipts.doc(playerQuota);
      const previous = (await transaction.get(quota)).data();
      const day = new Date().toISOString().slice(0, 10);
      const count = previous?.day === day ? previous.count : 0;
      if (count >= 120) return;
      transaction.set(quota, {day, count: count + 1});
    }

    transaction.set(receipt, {recordedAt: FieldValue.serverTimestamp()});
    const words = db.collection(reviewCollections.usage).doc(language).collection('words');
    for (const {id, count, ...word} of counts) {
      transaction.set(words.doc(id), {
        ...word,
        count: FieldValue.increment(count),
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
    }
  });
}

exports.recordIsimSehirSoloWords = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in to record played words.');
  const {language, letter, matchId, round, answers} = request.data ?? {};
  if (!languages.has(language) || typeof letter !== 'string' || !/^\p{L}$/u.test(letter) ||
      typeof matchId !== 'string' || !/^[a-zA-Z0-9]{20}$/.test(matchId) ||
      !Number.isInteger(round) || round < 1 || round > 5 ||
      !answers || typeof answers !== 'object' || Array.isArray(answers) || Object.keys(answers).length > 6) {
    throw new HttpsError('invalid-argument', 'Invalid word round.');
  }
  await record(language, countAnswers(language, letter, [answers]),
    `solo-${hash(`${uid}:${matchId}:${round}`)}`, `quota-${hash(uid)}`);
  return {ok: true};
});

exports.recordIsimSehirRoomWords = onDocumentUpdated({document: 'odalar/{roomId}', retry: true}, async (event) => {
  const after = event.data?.after.data();
  const round = scoredRoomRound(event.data?.before.data(), after);
  if (round) {
    await record(round.language, round.counts,
      `room-${hash(`${event.params.roomId}:${after.macId ?? event.id}:${after.mevcutTur}`)}`);
  }
});
