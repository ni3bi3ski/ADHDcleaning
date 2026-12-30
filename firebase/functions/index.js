const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const crypto = require("crypto");

initializeApp();
const db = getFirestore();
const OPTS = { region: "europe-west1" };
const MAX_MEMBERS = 20;
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

const makeCode = () =>
  Array.from(crypto.randomBytes(6), (b) => ALPHABET[b % ALPHABET.length]).join("");

function uidOf(req) {
  if (!req.auth) throw new HttpsError("unauthenticated", "Zaloguj się, żeby korzystać z ligi.");
  return req.auth.uid;
}
function cleanText(v, min, max, what) {
  const s = String(v || "").trim();
  if (s.length < min || s.length > max)
    throw new HttpsError("invalid-argument", `${what}: ${min}–${max} znaków.`);
  return s;
}
function weekIdOf(v) {
  const s = String(v || "");
  if (/^\d{4}-W\d{2}$/.test(s)) return s;
  throw new HttpsError("invalid-argument", "Niepoprawny weekId.");
}
const memberDoc = (nick, weekId, appearance) => ({
  nick, weekId, weeklyExp: 0, level: 1, streak: 0,
  appearance: appearance && typeof appearance === "object" ? appearance : {},
  joinedAt: FieldValue.serverTimestamp(),
  updatedAt: FieldValue.serverTimestamp(),
});

exports.createLeague = onCall(OPTS, async (req) => {
  const uid = uidOf(req);
  const name = cleanText(req.data?.name, 2, 30, "Nazwa ligi");
  const nick = cleanText(req.data?.nick, 2, 20, "Pseudonim");
  const weekId = weekIdOf(req.data?.weekId);
  const userRef = db.doc(`users/${uid}`);

  return db.runTransaction(async (tx) => {
    const user = await tx.get(userRef);
    if (user.exists && user.get("leagueId"))
      throw new HttpsError("failed-precondition", "Jesteś już w lidze.");

    let code = null;
    for (let i = 0; i < 10 && !code; i++) {
      const c = makeCode();
      if (!(await tx.get(db.doc(`inviteCodes/${c}`))).exists) code = c;
    }
    if (!code) throw new HttpsError("internal", "Nie udało się wygenerować kodu.");

    const leagueRef = db.collection("leagues").doc();
    tx.set(leagueRef, {
      name, ownerUid: uid, inviteCode: code, memberUids: [uid],
      maxMembers: MAX_MEMBERS, createdAt: FieldValue.serverTimestamp(),
    });
    tx.set(db.doc(`inviteCodes/${code}`), { leagueId: leagueRef.id });
    tx.set(leagueRef.collection("members").doc(uid),
      memberDoc(nick, weekId, req.data?.appearance));
    tx.set(userRef, { leagueId: leagueRef.id }, { merge: true });
    return { leagueId: leagueRef.id, code };
  });
});

exports.joinLeague = onCall(OPTS, async (req) => {
  const uid = uidOf(req);
  const code = String(req.data?.code || "").trim().toUpperCase();
  const nick = cleanText(req.data?.nick, 2, 20, "Pseudonim");
  const weekId = weekIdOf(req.data?.weekId);
  if (!/^[A-Z0-9]{6}$/.test(code)) throw new HttpsError("invalid-argument", "Niepoprawny kod.");
  const userRef = db.doc(`users/${uid}`);

  return db.runTransaction(async (tx) => {
    const user = await tx.get(userRef);
    if (user.exists && user.get("leagueId"))
      throw new HttpsError("failed-precondition", "Jesteś już w lidze.");
    const invite = await tx.get(db.doc(`inviteCodes/${code}`));
    if (!invite.exists) throw new HttpsError("not-found", "Nie ma ligi z takim kodem.");
    const leagueRef = db.doc(`leagues/${invite.get("leagueId")}`);
    const league = await tx.get(leagueRef);
    if (!league.exists) throw new HttpsError("not-found", "Liga już nie istnieje.");
    const members = league.get("memberUids") || [];
    if (members.length >= (league.get("maxMembers") || MAX_MEMBERS))
      throw new HttpsError("resource-exhausted", "Liga jest pełna.");

    tx.update(leagueRef, { memberUids: FieldValue.arrayUnion(uid) });
    tx.set(leagueRef.collection("members").doc(uid),
      memberDoc(nick, weekId, req.data?.appearance));
    tx.set(userRef, { leagueId: leagueRef.id }, { merge: true });
    return { leagueId: leagueRef.id, name: league.get("name") };
  });
});

exports.leaveLeague = onCall(OPTS, async (req) => {
  const uid = uidOf(req);
  const userRef = db.doc(`users/${uid}`);

  return db.runTransaction(async (tx) => {
    const user = await tx.get(userRef);
    const leagueId = user.exists ? user.get("leagueId") : null;
    if (!leagueId) return { left: false };
    const leagueRef = db.doc(`leagues/${leagueId}`);
    const league = await tx.get(leagueRef);

    if (league.exists) {
      const rest = (league.get("memberUids") || []).filter((m) => m !== uid);
      if (rest.length === 0) {
        tx.delete(db.doc(`inviteCodes/${league.get("inviteCode")}`));
        tx.delete(leagueRef);
      } else {
        const patch = { memberUids: rest };
        if (league.get("ownerUid") === uid) patch.ownerUid = rest[0];
        tx.update(leagueRef, patch);
      }
      tx.delete(leagueRef.collection("members").doc(uid));
    }
    tx.update(userRef, { leagueId: FieldValue.delete() });
    return { left: true };
  });
});
