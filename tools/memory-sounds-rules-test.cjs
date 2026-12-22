// Sons des Memories (01/12/2026) : seul l'auteur d'une Memory peut autoriser ou
// retirer la réutilisation de son son, et aucun autre champ ne devient modifiable.
// Émulateur Firestore local (FIRESTORE_EMULATOR_HOST, 127.0.0.1:8080 par défaut).
const {createRequire} = require('node:module');
const sdk = process.env.RULE_TEST_PACKAGE ? createRequire(process.env.RULE_TEST_PACKAGE) : require;
const {initializeTestEnvironment, assertFails, assertSucceeds} = sdk('@firebase/rules-unit-testing');
const {doc, setDoc, updateDoc, getDocs, collection, query, where, Timestamp} = sdk('firebase/firestore');
const fs = require('node:fs');

const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080').split(':');

(async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-torpille-memory-sounds',
    firestore: {host, port: Number(port), rules: fs.readFileSync('firestore.rules', 'utf8')},
  });
  let checks = 0;
  const ok = async promise => { await assertSucceeds(promise); checks++; };
  const ko = async promise => { await assertFails(promise); checks++; };
  try {
    await env.withSecurityRulesDisabled(async context => {
      const db = context.firestore();
      for (const uid of ['author', 'other']) {
        await setDoc(doc(db, `users/${uid}`), {uid, pseudo: uid + 'x', profileIcon: '🎯', communityIds: ['c1'],
          termsAcceptedAt: Timestamp.now(), moderationRulesAcceptedAt: Timestamp.now()});
        await setDoc(doc(db, `communities/c1/members/${uid}`), {uid, pseudo: uid + 'x'});
      }
      await setDoc(doc(db, 'communities/c1'), {name: 'C1', adminUid: 'author', memberIds: ['author', 'other']});
      for (const id of ['t1', 't2']) {
        await setDoc(doc(db, `communities/c1/torpilles/${id}`), {fromUid: 'author'});
        await setDoc(doc(db, `communities/c1/savedMessages/m-${id}`), {torpilleId: id});
      }
      await setDoc(doc(db, 'reels/t1'), {id: 't1', torpilleId: 't1', sourceMessageId: 'm-t1', communityId: 'c1',
        communityName: 'C1', authorUid: 'author', authorPseudo: 'authorx', publishedAt: Timestamp.now(),
        moderationStatus: 'visible', reportCount: 0});
    });

    const author = env.authenticatedContext('author', {email_verified: true}).firestore();
    const other = env.authenticatedContext('other', {email_verified: true}).firestore();
    const now = Timestamp.now();
    const withdrawnAt = Timestamp.fromMillis(now.toMillis() + 1);

    // L'auteur donne puis retire son accord.
    await ok(updateDoc(doc(author, 'reels/t1'), {soundReusable: true, soundConsentAt: now}));
    await ok(updateDoc(doc(author, 'reels/t1'), {soundReusable: false, soundConsentAt: withdrawnAt}));
    // Un autre utilisateur ne peut pas décider à sa place.
    await ko(updateDoc(doc(other, 'reels/t1'), {soundReusable: true, soundConsentAt: now}));
    // L'auteur ne peut rien modifier d'autre en même temps.
    await ko(updateDoc(doc(author, 'reels/t1'), {soundReusable: true, soundConsentAt: now, moderationStatus: 'hidden'}));
    await ko(updateDoc(doc(author, 'reels/t1'), {reportCount: 1}));
    await ko(updateDoc(doc(author, 'reels/t1'), {soundReusable: 'yes', soundConsentAt: now}));
    await ko(updateDoc(doc(author, 'reels/t1'), {soundReusable: true}));
    // Publication d'une nouvelle Memory avec ou sans accord.
    const reel = {id: 't2', torpilleId: 't2', sourceMessageId: 'm-t2', communityId: 'c1', communityName: 'C1',
      authorUid: 'author', authorPseudo: 'authorx', publishedAt: now, moderationStatus: 'pending', reportCount: 0};
    await ko(setDoc(doc(author, 'reels/t2'), {...reel, soundReusable: 'oui'}));
    await ok(setDoc(doc(author, 'reels/t2'), {...reel, soundReusable: true, soundConsentAt: now}));
    // Tout compte vérifié peut lister les sons autorisés.
    await ok(getDocs(query(collection(other, 'reels'), where('soundReusable', '==', true))));
    // Signalement pour droits d'auteur.
    await ok(setDoc(doc(other, 'reports/r1'), {reporterUid: 'other', communityId: 'c1', contentId: 't1',
      contentType: 'reel', authorUid: 'author', authorPseudo: 'authorx', reason: 'copyright', details: '',
      status: 'open', createdAt: now, updatedAt: now}));
    // Gâteau d'anniversaire : chacun choisit pour lui-même, même après une notification serveur.
    await env.withSecurityRulesDisabled(async context => {
      await updateDoc(doc(context.firestore(), 'users/author'), {lastBirthdayGreetingYear: 2026, birthdayMonthDay: '12-01'});
    });
    await ok(updateDoc(doc(author, 'users/author'), {showsBirthday: false, updatedAt: now}));
    await ko(updateDoc(doc(other, 'users/author'), {showsBirthday: true}));
    await ko(updateDoc(doc(author, 'users/author'), {showsBirthday: 'non'}));
    console.log(`${checks} memory sound + birthday checks passed.`);
  } finally {
    await env.cleanup();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
