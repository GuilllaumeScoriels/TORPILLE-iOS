// Annuaire des e-mails des comptes Torpille (collection Firestore « email »).
// Un document par compte Firebase Auth : email/{uid}. Écrit uniquement par le
// serveur (Admin SDK) ; les règles Firestore interdisent tout accès depuis l’app.
// Consultation : console Firebase > Firestore > email.

const COLLECTION = "email";
// Champs d’e-mail retirés des profils users/{uid}, lisibles par les autres membres.
const PROFILE_EMAIL_FIELDS = ["email", "emailNormalized"];
const NOT_FOUND = 5;

function timestampFrom(admin, value) {
  if (!value) return null;
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? null : admin.firestore.Timestamp.fromDate(date);
}

function createEmailDirectory({db, admin}) {
  const collection = () => db.collection(COLLECTION);

  function entryFor(user) {
    const email = user && typeof user.email === "string" ? user.email.trim() : "";
    if (!email) return null;
    const metadata = user.metadata || {};
    return {
      uid: user.uid,
      email,
      emailNormalized: email.toLowerCase(),
      emailVerified: user.emailVerified === true,
      disabled: user.disabled === true,
      createdAt: timestampFrom(admin, metadata.creationTime),
      lastSignInAt: timestampFrom(admin, metadata.lastSignInTime),
      syncedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
  }

  async function upsertUser(user) {
    const reference = collection().doc(user.uid);
    const entry = entryFor(user);
    if (!entry) {
      await reference.delete();
      return false;
    }
    await reference.set(entry);
    return true;
  }

  async function removeUser(user) {
    await collection().doc(user.uid).delete();
  }

  function profileEmailCleanup(data) {
    const present = PROFILE_EMAIL_FIELDS.filter((field) => data && field in data);
    if (present.length === 0) return null;
    const update = {};
    present.forEach((field) => { update[field] = admin.firestore.FieldValue.delete(); });
    return update;
  }

  // Les anciennes versions de l’app copient encore l’e-mail dans le profil :
  // on le retire dès l’écriture.
  async function stripProfileEmail(snapshot) {
    if (!snapshot || !snapshot.exists) return false;
    const update = profileEmailCleanup(snapshot.data());
    if (!update) return false;
    try {
      await snapshot.ref.update(update);
    } catch (error) {
      if (error && error.code === NOT_FOUND) return false; // profil supprimé entre-temps
      throw error;
    }
    return true;
  }

  // Resynchronisation complète depuis Firebase Auth : ajoute les comptes
  // manquants, met à jour les e-mails (vérification, changement) et retire les
  // documents des comptes supprimés.
  async function syncAll() {
    const writer = db.bulkWriter();
    const activeUids = new Set();
    let written = 0;
    let pageToken;
    do {
      const page = await admin.auth().listUsers(1000, pageToken);
      for (const user of page.users) {
        const entry = entryFor(user);
        if (!entry) continue;
        activeUids.add(user.uid);
        writer.set(collection().doc(user.uid), entry);
        written += 1;
      }
      pageToken = page.pageToken;
    } while (pageToken);

    let removed = 0;
    for (const reference of await collection().listDocuments()) {
      if (activeUids.has(reference.id)) continue;
      writer.delete(reference);
      removed += 1;
    }

    let strippedProfiles = 0;
    const profiles = await db.collection("users").select(...PROFILE_EMAIL_FIELDS).get();
    for (const profile of profiles.docs) {
      const update = profileEmailCleanup(profile.data());
      if (!update) continue;
      writer.update(profile.ref, update);
      strippedProfiles += 1;
    }
    await writer.close();
    return {written, removed, strippedProfiles};
  }

  return {entryFor, upsertUser, removeUser, stripProfileEmail, syncAll};
}

module.exports = {COLLECTION, createEmailDirectory};
