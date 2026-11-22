// Suppression d’un contenu par son auteur (17 novembre 2026).
// Le message est remplacé par une mention « contenu supprimé » qui garde l’auteur
// et l’heure, afin que le fil de la discussion reste compréhensible. Le texte,
// les médias (Storage), les réactions et la copie enregistrée sont effacés.

const KEPT_FIELDS = ["senderUid", "senderPseudo", "createdAt", "savedAt", "savedByUid", "savedByPseudo", "reportCount"];

function cleanId(value) {
  const text = typeof value === "string" ? value.trim() : "";
  return text && !text.includes("/") && text.length <= 1500 ? text : "";
}

function isTorpilleMessage(message) {
  const torpilleId = typeof message.torpilleId === "string" ? message.torpilleId.trim() : "";
  const taggedPseudo = typeof message.taggedPseudo === "string" ? message.taggedPseudo.trim() : "";
  return Boolean(torpilleId || taggedPseudo);
}

function tombstoneFor(message, messageId, uid, deletedAt) {
  const tombstone = {
    id: messageId,
    type: "deleted",
    deletedAt,
    deletedByUid: uid,
    moderationStatus: "visible",
  };
  for (const key of KEPT_FIELDS) {
    if (message[key] !== undefined && message[key] !== null) tombstone[key] = message[key];
  }
  return tombstone;
}

function createMessageDeletion({db, admin, HttpsError, deleteStorageForMessage}) {
  async function deleteMyMessage(request) {
    const uid = request.auth && request.auth.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Reconnecte-toi pour continuer.");
    }
    const data = request.data || {};
    const communityId = cleanId(data.communityId);
    const messageId = cleanId(data.messageId);
    if (!communityId || !messageId) {
      throw new HttpsError("invalid-argument", "Ce contenu est introuvable.");
    }

    const communityRef = db.collection("communities").doc(communityId);
    const messageRef = communityRef.collection("messages").doc(messageId);
    const savedRef = communityRef.collection("savedMessages").doc(messageId);

    const previous = await db.runTransaction(async (tx) => {
      const snapshot = await tx.get(messageRef);
      if (!snapshot.exists) {
        throw new HttpsError("not-found", "Ce contenu est introuvable.");
      }
      const message = snapshot.data() || {};
      if (message.senderUid !== uid) {
        throw new HttpsError("permission-denied", "Tu peux supprimer uniquement tes propres contenus.");
      }
      if (message.type === "deleted") {
        return null;
      }
      if (message.type === "system") {
        throw new HttpsError("failed-precondition", "Ce contenu ne peut pas être supprimé.");
      }
      if (isTorpilleMessage(message)) {
        throw new HttpsError("failed-precondition", "Une torpille ne peut pas être supprimée.");
      }
      tx.set(messageRef, tombstoneFor(message, messageId, uid, admin.firestore.FieldValue.serverTimestamp()));
      tx.delete(savedRef);
      return message;
    });

    if (previous) {
      await deleteStorageForMessage(previous).catch((error) => {
        console.warn("deleteMyMessage storage deletion failed", {
          communityId,
          messageId,
          message: error instanceof Error ? error.message : String(error),
        });
      });
    }
    return {ok: true};
  }

  return {deleteMyMessage};
}

module.exports = {createMessageDeletion, tombstoneFor, isTorpilleMessage};
