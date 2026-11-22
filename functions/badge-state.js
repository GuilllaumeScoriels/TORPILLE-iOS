// Badge de l’icône de l’app (17 novembre 2026).
// Le chiffre affiché = communautés avec du nouveau non encore ouvertes depuis la
// notification + torpilles auxquelles l’utilisateur doit répondre. Les autres
// notifications (amis, demandes d’adhésion…) ne le font plus monter.
// État serveur : users/{uid}/badge/state { unreadCommunities: { <communityId>: Timestamp } }.
// L’app retire une communauté de cette liste dès qu’elle est ouverte.

function stringList(value) {
  return Array.isArray(value)
    ? [...new Set(value.filter((item) => typeof item === "string" && item.trim()).map((item) => item.trim()))]
    : [];
}

function hasPendingTorpille(member) {
  return Boolean(member && typeof member.pendingTorpilleId === "string" && member.pendingTorpilleId.trim());
}

function countBadge({communityIds, unreadCommunities, pendingMembers}) {
  const unread = unreadCommunities && typeof unreadCommunities === "object" ? unreadCommunities : {};
  const unreadCount = communityIds.filter((id) => Object.prototype.hasOwnProperty.call(unread, id)).length;
  const pendingCount = pendingMembers.filter(hasPendingTorpille).length;
  return unreadCount + pendingCount;
}

function createBadgeState({db, admin}) {
  const stateRef = (uid) => db.collection("users").doc(uid).collection("badge").doc("state");

  async function markCommunityUnread(uid, communityId) {
    if (!uid || !communityId) return;
    await stateRef(uid).set({
      unreadCommunities: {[communityId]: admin.firestore.FieldValue.serverTimestamp()},
    }, {merge: true});
  }

  async function badgeCountFor(uid) {
    const [userSnapshot, stateSnapshot] = await Promise.all([
      db.collection("users").doc(uid).get(),
      stateRef(uid).get(),
    ]);
    const user = (userSnapshot && userSnapshot.data && userSnapshot.data()) || {};
    const communityIds = stringList(user.communityIds);
    const state = (stateSnapshot && stateSnapshot.exists && stateSnapshot.data()) || {};
    const memberSnapshots = await Promise.all(communityIds.map((communityId) =>
      db.collection("communities").doc(communityId).collection("members").doc(uid).get()));
    const pendingMembers = memberSnapshots
      .filter((snapshot) => snapshot && snapshot.exists)
      .map((snapshot) => snapshot.data() || {});
    return countBadge({communityIds, unreadCommunities: state.unreadCommunities, pendingMembers});
  }

  return {markCommunityUnread, badgeCountFor};
}

module.exports = {createBadgeState, countBadge, hasPendingTorpille};
