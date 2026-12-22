"use strict";

// Classement global côté serveur (01/12/2026).
// L'app ne télécharge plus tous les profils pour trier le classement : le
// serveur renvoie seulement le top 10 et le rang de l'utilisateur qui demande.
// Même ordre que l'app iOS (GlobalLeaderboardViewModel.rankedPlayers) :
// XP décroissant, puis pseudo, puis identifiant.

const TOP_SIZE = 10;
const MAX_FILTERS = 30;

function asInt(value) {
  return typeof value === "number" && Number.isFinite(value) ? Math.trunc(value) : 0;
}

function cleanIds(values) {
  if (!Array.isArray(values)) return [];
  return [...new Set(values.filter(v => typeof v === "string").map(v => v.trim()).filter(Boolean))];
}

// Équivalent de UserProfile.effectiveTotalXP côté iOS.
function effectiveTotalXP(user) {
  const communityXP = user.communityXP && typeof user.communityXP === "object" ? user.communityXP : {};
  const keys = Object.keys(communityXP);
  if (keys.length === 0) return asInt(user.xpTotal !== undefined ? user.xpTotal : user.xptotal);
  const memberships = cleanIds(user.communityIds);
  const counted = memberships.length > 0 ? memberships : keys;
  return counted.reduce((sum, id) => sum + asInt(communityXP[id]), 0);
}

function displayedXP(user, communityIds) {
  if (communityIds.length === 0) return effectiveTotalXP(user);
  const communityXP = user.communityXP && typeof user.communityXP === "object" ? user.communityXP : {};
  return communityIds.reduce((sum, id) => sum + asInt(communityXP[id]), 0);
}

/**
 * users : [{uid, pseudo, photoUrl, profileIcon, isLeaderboardPublic, communityIds, communityXP, xpTotal}]
 * Renvoie {top, me, totalPlayers}. Les joueurs masqués (isLeaderboardPublic = false)
 * n'apparaissent pas, sauf l'appelant lui-même pour calculer son rang.
 */
function rankPlayers(users, {callerUid, communityIds = [], top = TOP_SIZE}) {
  const filters = cleanIds(communityIds);
  const ranked = users
    .filter(u => typeof u.pseudo === "string" && u.pseudo.trim().length > 0)
    .filter(u => u.isLeaderboardPublic !== false || u.uid === callerUid)
    .filter(u => filters.length === 0 || cleanIds(u.communityIds).some(id => filters.includes(id))
      || filters.some(id => u.communityXP && u.communityXP[id] !== undefined))
    .map(u => ({user: u, xp: displayedXP(u, filters)}))
    .sort((a, b) => {
      if (a.xp !== b.xp) return b.xp - a.xp;
      const byName = a.user.pseudo.trim().localeCompare(b.user.pseudo.trim(), undefined, {sensitivity: "base"});
      if (byName !== 0) return byName;
      return a.user.uid < b.user.uid ? -1 : a.user.uid > b.user.uid ? 1 : 0;
    });

  const entry = (item, index) => ({
    rank: index + 1,
    uid: item.user.uid,
    pseudo: item.user.pseudo.trim(),
    photoUrl: typeof item.user.photoUrl === "string" ? item.user.photoUrl : null,
    profileIcon: typeof item.user.profileIcon === "string" ? item.user.profileIcon : null,
    xp: item.xp,
  });
  const myIndex = ranked.findIndex(item => item.user.uid === callerUid);
  return {
    top: ranked.slice(0, top).map(entry),
    me: myIndex >= 0 ? entry(ranked[myIndex], myIndex) : null,
    totalPlayers: ranked.length,
  };
}

function createGlobalLeaderboard({db, HttpsError}) {
  return {
    getGlobalLeaderboard: async request => {
      if (!request.auth) throw new HttpsError("unauthenticated", "Connexion requise.");
      if (request.auth.token && request.auth.token.email_verified === false) {
        throw new HttpsError("permission-denied", "Adresse e-mail non vérifiée.");
      }
      const callerUid = request.auth.uid;
      let communityIds = cleanIds(request.data && request.data.communityIds).slice(0, MAX_FILTERS);
      if (communityIds.length > 0) {
        // On ne filtre que par des communautés dont l'appelant est membre.
        const me = await db.collection("users").doc(callerUid).get();
        const mine = new Set(cleanIds(me.exists ? (me.data() || {}).communityIds : []));
        communityIds = communityIds.filter(id => mine.has(id));
      }
      const snapshot = await db.collection("users")
        .select("pseudo", "photoUrl", "profileIcon", "isLeaderboardPublic", "communityIds", "communityXP", "xpTotal", "xptotal")
        .get();
      const users = snapshot.docs.map(doc => ({uid: doc.id, ...(doc.data() || {})}));
      return rankPlayers(users, {callerUid, communityIds});
    },
  };
}

module.exports = {createGlobalLeaderboard, rankPlayers, effectiveTotalXP, TOP_SIZE};
