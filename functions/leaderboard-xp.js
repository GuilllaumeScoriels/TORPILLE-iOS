"use strict";

// Recopie l'XP d'un membre (communities/{cid}/members/{uid}.xpInCommunity) dans
// son profil (users/{uid}.communityXP et xpTotal), lu par le classement global.
// Sans ce miroir, l'XP d'un joueur n'était mis à jour dans le classement que
// lorsque ce joueur rouvrait lui-même l'application.

function asInt64(value) {
  return typeof value === "number" && Number.isFinite(value) ? Math.trunc(value) : 0;
}

function nextUserXP(userData, communityId, memberData) {
  const communityXP = {...((userData && userData.communityXP) || {})};
  if (memberData) communityXP[communityId] = asInt64(memberData.xpInCommunity);
  else delete communityXP[communityId];
  const xpTotal = Object.values(communityXP).reduce((sum, value) => sum + asInt64(value), 0);
  return {communityXP, xpTotal};
}

function createLeaderboardXP({db, admin}) {
  async function mirrorMemberXP(event) {
    const {communityId} = event.params;
    const uid = event.params.memberId || event.params.uid;
    const before = event.data && event.data.before && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after && event.data.after.exists ? event.data.after.data() : null;
    if (before && after && asInt64(before.xpInCommunity) === asInt64(after.xpInCommunity)) return null;

    const userRef = db.collection("users").doc(uid);
    return db.runTransaction(async tx => {
      const snapshot = await tx.get(userRef);
      if (!snapshot.exists) return null; // compte supprimé : ne pas recréer de profil
      const data = snapshot.data() || {};
      const {communityXP, xpTotal} = nextUserXP(data, communityId, after);
      const current = data.communityXP || {};
      const unchanged = asInt64(data.xpTotal) === xpTotal
        && Object.keys(current).length === Object.keys(communityXP).length
        && Object.keys(communityXP).every(k => asInt64(current[k]) === communityXP[k]);
      if (unchanged) return null;
      const FieldValue = admin.firestore.FieldValue;
      const update = {communityXP, xpTotal, xptotal: xpTotal, updatedAt: FieldValue.serverTimestamp()};
      update.communityIds = after ? FieldValue.arrayUnion(communityId) : FieldValue.arrayRemove(communityId);
      tx.set(userRef, update, {merge: true});
      return update;
    });
  }
  return {mirrorMemberXP};
}

module.exports = {createLeaderboardXP, nextUserXP, asInt64};
