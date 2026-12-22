// Local Firestore + Storage only; tests the same callable used by the iOS repository.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {createRequire} = require('node:module');
const sdk = createRequire(process.env.RULE_TEST_PACKAGE || path.resolve('build/parity-test-deps/package.json'));
const {initializeTestEnvironment, assertFails} = sdk('@firebase/rules-unit-testing');
const {doc, getDoc, getDocs, collection, query, orderBy, limit} = sdk('firebase/firestore');
const {ref, uploadBytes, getBytes, getDownloadURL} = sdk('firebase/storage');
for (const key of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_STORAGE_EMULATOR_HOST']) {
  assert.match(process.env[key] || '', /^(127\.0\.0\.1|localhost):\d+$/, `${key} must be local`);
}
const projectId = 'demo-torpille-response';
process.env.GCLOUD_PROJECT = projectId;
process.env.FIREBASE_CONFIG = JSON.stringify({projectId, storageBucket: `${projectId}.appspot.com`});
const handlers = require('../functions/index');
const admin = require('../functions/node_modules/firebase-admin');
const db = admin.firestore();
const bucket = admin.storage().bucket();
const {Timestamp} = admin.firestore;
(async () => {
  const [firestoreHost, firestorePort] = process.env.FIRESTORE_EMULATOR_HOST.split(':');
  const [storageHost, storagePort] = process.env.FIREBASE_STORAGE_EMULATOR_HOST.split(':');
  const env = await initializeTestEnvironment({projectId,
    firestore: {host: firestoreHost, port: Number(firestorePort), rules: fs.readFileSync('firestore.rules', 'utf8')},
    storage: {host: storageHost, port: Number(storagePort), rules: fs.readFileSync('storage.rules', 'utf8')},
  });
  try {
  const community = db.collection('communities').doc('response-test');
  await community.set({id: community.id, name: 'Response test', adminUid: 'recipient', isPublic: false, responseTimeSeconds: 3600, eliminationMode: false});
  for (const uid of ['recipient', 'next-member', 'observer', 'outsider']) {
    await db.doc(`users/${uid}`).set({uid, firstName: 'Test', lastName: 'Member', pseudo: uid,
      profileIcon: '🐟', termsAcceptedAt: Timestamp.now(), moderationRulesAcceptedAt: Timestamp.now()});
    if (uid !== 'outsider') await community.collection('members').doc(uid).set({uid, pseudo: uid, xpInCommunity: 0});
  }
  const original = community.collection('torpilles').doc('received-torpille');
  await original.set({toUid: 'recipient', responded: false, responseRequired: true,
    deadlineAt: Timestamp.fromMillis(Date.now() + 3600000)});
  await community.collection('members').doc('recipient').update({pendingTorpilleId: original.id, pendingFromPseudo: 'sender'});
  const videoPath = 'communities/response-test/videos/recorded-response.mp4';
  const data = {communityId: community.id, senderPseudo: 'recipient', taggedUid: 'next-member',
    taggedPseudo: 'next-member', videoBucket: bucket.name, videoPath, respondingTo: original.id};
  const request = {auth: {uid: 'recipient'}, data};
  // A failed upload cannot consume the received torpille or create a phantom message.
  await assert.rejects(() => handlers.createVideoTorpille.run(request), e => e.code === 'failed-precondition');
  assert.equal((await original.get()).data().responded, false);
  assert.equal((await community.collection('messages').get()).size, 0);
  // Upload a real H.264 MP4 as the authenticated sender, through the actual Storage rules.
  const recording = fs.readFileSync(path.join(__dirname, 'fixtures/response.mp4'));
  assert.equal(recording.subarray(4, 8).toString(), 'ftyp', 'A real MP4 fixture is required');
  const sender = env.authenticatedContext('recipient', {email_verified: true});
  await uploadBytes(ref(sender.storage(`gs://${bucket.name}`), videoPath), recording, {contentType: 'video/mp4'});
  const result = await handlers.createVideoTorpille.run(request);
  const message = await community.collection('messages').doc(result.messageId).get();
  assert.equal(message.exists, true, 'Response must appear in the conversation');
  assert.equal(message.data().type, 'video');
  assert.equal(message.data().senderUid, 'recipient');
  assert.equal(message.data().taggedUid, 'next-member');
  assert.equal(message.data().videoPath, videoPath);
  assert.equal(message.data().moderationStatus, 'visible');
  assert.equal(message.data().torpilleId, result.torpilleId);
  assert.deepEqual((await bucket.file(message.data().videoPath).download())[0], recording);
  assert.equal((await original.get()).data().responded, true);
  assert.equal((await community.collection('members').doc('recipient').get()).data().pendingTorpilleId, undefined);
  assert.equal((await community.collection('members').doc('next-member').get()).data().pendingTorpilleId, result.torpilleId);
  // Retrying an already confirmed reply must not duplicate the conversation entry.
  await assert.rejects(() => handlers.createVideoTorpille.run(request), e => e.code === 'failed-precondition');
  assert.equal((await community.collection('messages').get()).size, 1);
  console.log('PASS: real MP4 uploaded by sender, server transaction confirmed, original answered, duplicate rejected.');

  // These reads use independent authenticated clients, NOT the Admin SDK.
  for (const uid of ['next-member', 'observer']) {
    const reader = env.authenticatedContext(uid, {email_verified: true});
    const readerDB = reader.firestore();
    const received = await getDoc(doc(readerDB, `communities/${community.id}/messages/${result.messageId}`));
    assert.equal(received.exists(), true);
    assert.equal(received.data().moderationStatus, 'visible');
    const discussion = await getDocs(query(collection(readerDB, `communities/${community.id}/messages`), orderBy('createdAt'), limit(100)));
    assert.ok(discussion.docs.some(entry => entry.id === result.messageId), `${uid} must see the response in the discussion`);
    const torpille = await getDoc(doc(readerDB, `communities/${community.id}/torpilles/${result.torpilleId}`));
    assert.equal(torpille.exists(), true);
    const video = ref(reader.storage(`gs://${bucket.name}`), received.data().videoPath);
    const downloaded = Buffer.from(await getBytes(video));
    assert.deepEqual(downloaded, recording, `${uid} must retrieve every uploaded byte`);
    // iOS resolves a download URL for AVPlayer. Check that URL and byte-range playback requests too.
    const playbackURL = await getDownloadURL(video);
    const playback = await fetch(playbackURL);
    assert.equal(playback.status, 200);
    assert.match(playback.headers.get('content-type'), /video\/mp4/);
    assert.deepEqual(Buffer.from(await playback.arrayBuffer()), recording);
    const range = await fetch(playbackURL, {headers: {Range: 'bytes=0-127'}});
    assert.equal(range.status, 206);
    assert.deepEqual(Buffer.from(await range.arrayBuffer()), recording.subarray(0, 128));
    if (process.env.RESPONSE_DOWNLOADED_FILE) fs.writeFileSync(process.env.RESPONSE_DOWNLOADED_FILE, downloaded);
    console.log(`PASS: ${uid} reads the discussion and torpille, downloads the complete MP4, and streams its playback URL.`);
  }
  const unverified = env.authenticatedContext('next-member', {email_verified: false});
  await assertFails(getDoc(doc(unverified.firestore(), `communities/${community.id}/messages/${result.messageId}`)));
  await assertFails(getBytes(ref(unverified.storage(`gs://${bucket.name}`), videoPath)));
  const outsider = env.authenticatedContext('outsider', {email_verified: true});
  await assertFails(getDoc(doc(outsider.firestore(), `communities/${community.id}/messages/${result.messageId}`)));
  console.log('PASS: an unverified account cannot read the message/video; a non-member cannot read the community discussion.');
  } finally {
    await env.cleanup();
    await admin.app().delete();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
