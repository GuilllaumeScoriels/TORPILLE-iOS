"use strict";

// Communauté par défaut « Nouveaux utilisateurs » : publique, chaque utilisateur
// y est ajouté automatiquement dès que son profil est complet, et n'importe qui
// peut la (re)joindre avec le code 00000000. Son nom est traduit côté app selon
// la langue choisie par chaque utilisateur.
//
// L'inscription automatique n'a lieu qu'une fois par utilisateur (suivi dans
// defaultCommunityEnrollments/{uid}, collection réservée au serveur) : un
// utilisateur qui quitte la communauté n'y est pas remis de force.

const DEFAULT_COMMUNITY_ID = "nouveaux-utilisateurs";
const DEFAULT_COMMUNITY_CODE = "00000000";
const DEFAULT_COMMUNITY_NAME = "Nouveaux utilisateurs";
const SYSTEM_ADMIN_UID = "__system__";

function isCompleteProfile(user) {
  if (!user) return false;
  const pseudo = typeof user.pseudo === "string" ? user.pseudo.trim() : "";
  const hasAvatar = (typeof user.photoUrl === "string" && user.photoUrl.trim()) ||
    (typeof user.profileIcon === "string" && user.profileIcon.trim());
  return pseudo.length >= 3 && Boolean(hasAvatar) && Boolean(user.termsAcceptedAt) && Boolean(user.moderationRulesAcceptedAt);
}

function createDefaultCommunity({db, admin}) {
  const fv = () => admin.firestore.FieldValue;
  const communityRef = () => db.collection("communities").doc(DEFAULT_COMMUNITY_ID);
  let ensured = false;

  async function ensureCommunity() {
    if (ensured) return;
    const ref = communityRef();
    const codeRef = db.collection("communityInvitationCodes").doc(DEFAULT_COMMUNITY_CODE);
    const invitationRef = db.collection("communityInvitations").doc(DEFAULT_COMMUNITY_ID);
    await db.runTransaction(async tx => {
      const [community, code, invitation] = await Promise.all([tx.get(ref), tx.get(codeRef), tx.get(invitationRef)]);
      if (!community.exists) {
        tx.set(ref, {
          id: DEFAULT_COMMUNITY_ID,
          name: DEFAULT_COMMUNITY_NAME,
          isPublic: true,
          adminUid: SYSTEM_ADMIN_UID,
          responseTimeSeconds: 3600,
          eliminationMode: false,
          isDefaultCommunity: true,
          createdAt: fv().serverTimestamp(),
        });
      } else if (community.data().isPublic !== true || community.data().isDefaultCommunity !== true) {
        tx.set(ref, {isPublic: true, isDefaultCommunity: true}, {merge: true});
      }
      if (!code.exists || code.data().communityId !== DEFAULT_COMMUNITY_ID) {
        tx.set(codeRef, {communityId: DEFAULT_COMMUNITY_ID});
      }
      if (!invitation.exists || invitation.data().code !== DEFAULT_COMMUNITY_CODE) {
        tx.set(invitationRef, {code: DEFAULT_COMMUNITY_CODE});
      }
    });
    ensured = true;
  }

  // Ajoute l'utilisateur à la communauté par défaut (une seule fois).
  async function enroll(uid) {
    const userRef = db.collection("users").doc(uid);
    const memberRef = communityRef().collection("members").doc(uid);
    const bannedRef = communityRef().collection("banned").doc(uid);
    const enrollmentRef = db.collection("defaultCommunityEnrollments").doc(uid);
    return db.runTransaction(async tx => {
      const [user, member, banned, enrollment] = await Promise.all([
        tx.get(userRef), tx.get(memberRef), tx.get(bannedRef), tx.get(enrollmentRef),
      ]);
      if (enrollment.exists) return "already-enrolled";
      if (!user.exists) return "no-profile";
      const data = user.data() || {};
      if (!isCompleteProfile(data)) return "incomplete";
      if (banned.exists) {
        tx.set(enrollmentRef, {status: "banned", at: fv().serverTimestamp()});
        return "banned";
      }
      if (!member.exists) {
        tx.set(memberRef, {
          uid,
          pseudo: data.pseudo.trim(),
          photoUrl: data.photoUrl || null,
          profileIcon: data.profileIcon || null,
          xpInCommunity: 0,
        }, {merge: true});
      }
      tx.set(userRef, {communityIds: fv().arrayUnion(DEFAULT_COMMUNITY_ID)}, {merge: true});
      tx.set(enrollmentRef, {status: "joined", at: fv().serverTimestamp()});
      return member.exists ? "already-member" : "joined";
    });
  }

  async function onUserWritten(event) {
    const after = event.data && event.data.after;
    if (!after || !after.exists || !isCompleteProfile(after.data())) return null;
    const uid = event.params.uid;
    const enrollment = await db.collection("defaultCommunityEnrollments").doc(uid).get();
    if (enrollment.exists) return null;
    await ensureCommunity();
    return enroll(uid);
  }

  // Ajoute tous les utilisateurs existants (idempotent).
  async function enrollAllUsers() {
    await ensureCommunity();
    const counts = {};
    let last = null;
    for (;;) {
      let query = db.collection("users").orderBy(admin.firestore.FieldPath.documentId()).limit(300);
      if (last) query = query.startAfter(last);
      const page = await query.get();
      if (page.empty) break;
      for (const document of page.docs) {
        try {
          const result = await enroll(document.id);
          counts[result] = (counts[result] || 0) + 1;
        } catch (error) {
          counts.error = (counts.error || 0) + 1;
          console.error("defaultCommunity.enroll failed", document.id, error);
        }
      }
      last = page.docs[page.docs.length - 1];
    }
    console.log("defaultCommunity.enrollAllUsers complete", counts);
    return counts;
  }

  return {ensureCommunity, enroll, onUserWritten, enrollAllUsers};
}

function isDefaultCommunityData(community) {
  return Boolean(community && community.isDefaultCommunity === true);
}

module.exports = {
  createDefaultCommunity, isCompleteProfile, isDefaultCommunityData,
  DEFAULT_COMMUNITY_ID, DEFAULT_COMMUNITY_CODE, DEFAULT_COMMUNITY_NAME, SYSTEM_ADMIN_UID,
};
