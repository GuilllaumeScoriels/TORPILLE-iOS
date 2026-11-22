// Changement de pseudo côté serveur (22/11/2026).
// Le client ne pouvait pas libérer une ancienne réservation absente ou
// enregistrée sous une autre clé : la transaction était refusée par les règles
// (« Cette action n'est pas autorisée avec ce compte »). Ici, tout se fait en une
// transaction : vérification de disponibilité, réservation du nouveau pseudo,
// libération de l'ancien et mise à jour du profil.

const PSEUDO_PATTERN = /^[\p{L}\p{N}_.]+$/u;

function normalizePseudoKey(pseudo) {
  // Équivalent de String.normalizedPseudoKey côté iOS (sans accents, minuscules).
  return String(pseudo).normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().trim();
}

function cleanPseudo(value) {
  const clean = typeof value === 'string' ? value.trim() : '';
  const length = [...clean].length;
  if (length < 3 || length > 20 || !PSEUDO_PATTERN.test(clean)) return null;
  return clean;
}

function createPseudoHandlers({db, admin, HttpsError}) {
  return {
    changeMyPseudo: async request => {
      if (!request.auth) throw new HttpsError('unauthenticated', 'Connexion requise.');
      const uid = request.auth.uid;
      const pseudo = cleanPseudo(request.data?.pseudo);
      if (!pseudo) throw new HttpsError('invalid-argument', 'Pseudo invalide.');
      const newKey = normalizePseudoKey(pseudo);
      if (!newKey || newKey.includes('/')) throw new HttpsError('invalid-argument', 'Pseudo invalide.');

      const userRef = db.collection('users').doc(uid);
      const newRef = db.collection('pseudos').doc(newKey);
      return db.runTransaction(async tx => {
        const userSnap = await tx.get(userRef);
        if (!userSnap.exists) throw new HttpsError('failed-precondition', 'Profil introuvable.');
        const currentKey = typeof userSnap.data().pseudoKey === 'string' ? userSnap.data().pseudoKey : '';
        const newSnap = await tx.get(newRef);
        const owner = newSnap.exists ? newSnap.data()?.uid : null;
        if (newSnap.exists && owner !== uid) throw new HttpsError('already-exists', 'Ce pseudo est déjà utilisé.');

        let oldRef = null;
        let oldSnap = null;
        if (currentKey && currentKey !== newKey && !currentKey.includes('/')) {
          oldRef = db.collection('pseudos').doc(currentKey);
          oldSnap = await tx.get(oldRef);
        }

        const now = admin.firestore.FieldValue.serverTimestamp();
        if (!newSnap.exists) tx.set(newRef, {uid, createdAt: now});
        tx.set(userRef, {pseudo, pseudoKey: newKey, updatedAt: now}, {merge: true});
        // On ne libère l'ancienne réservation que si elle appartient bien à l'utilisateur.
        if (oldRef && oldSnap && oldSnap.exists && oldSnap.data()?.uid === uid) tx.delete(oldRef);
        return {pseudo, pseudoKey: newKey};
      });
    },
  };
}

module.exports = {createPseudoHandlers, normalizePseudoKey, cleanPseudo};
