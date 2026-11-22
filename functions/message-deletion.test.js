const {test} = require("node:test");
const assert = require("node:assert/strict");
const {createMessageDeletion} = require("./message-deletion");

class HttpsError extends Error { constructor(code, message) { super(message); this.code = code; } }

function setup(message) {
  const records = new Map();
  const path = "communities/c1/messages/m1";
  if (message) records.set(path, message);
  records.set("communities/c1/savedMessages/m1", {...(message || {})});
  const deletedStorage = [];
  const ref = (p) => ({path: p, collection: (n) => ({doc: (id) => ref(`${p}/${n}/${id}`)})});
  const db = {
    collection: (n) => ({doc: (id) => ref(`${n}/${id}`)}),
    runTransaction: async (block) => block({
      get: async (r) => ({exists: records.has(r.path), data: () => records.get(r.path)}),
      set: (r, value) => records.set(r.path, value),
      delete: (r) => records.delete(r.path),
    }),
  };
  const admin = {firestore: {FieldValue: {serverTimestamp: () => "NOW"}}};
  const {deleteMyMessage} = createMessageDeletion({db, admin, HttpsError,
    deleteStorageForMessage: async (m) => { deletedStorage.push(m); }});
  const call = (uid = "author") => deleteMyMessage({auth: uid ? {uid} : null, data: {communityId: "c1", messageId: "m1"}});
  return {records, deletedStorage, call, path};
}

const video = {type: "video", senderUid: "author", senderPseudo: "alice", createdAt: "T0", videoBucket: "b",
  videoPath: "communities/c1/videos/v.mp4", videoUrl: "https://x", text: null, reactions: {u2: "🔥"}, replyToMessageId: "m0"};

test("l’auteur remplace son contenu par une mention et le média est effacé", async () => {
  const s = setup(video);
  assert.deepEqual(await s.call(), {ok: true});
  assert.deepEqual(s.records.get(s.path), {id: "m1", type: "deleted", deletedAt: "NOW", deletedByUid: "author",
    moderationStatus: "visible", senderUid: "author", senderPseudo: "alice", createdAt: "T0"});
  assert.equal(s.records.has("communities/c1/savedMessages/m1"), false);
  assert.equal(s.deletedStorage.length, 1);
  assert.equal(s.deletedStorage[0].videoPath, "communities/c1/videos/v.mp4");
});

test("un contenu enregistré garde son enregistrement pour rester dans le fil", async () => {
  const s = setup({...video, type: "text", text: "salut", savedAt: "T1", savedByUid: "u2", savedByPseudo: "bob"});
  await s.call();
  const tombstone = s.records.get(s.path);
  assert.equal(tombstone.savedAt, "T1");
  assert.equal(tombstone.text, undefined);
});

test("un autre membre ne peut pas supprimer le contenu", async () => {
  const s = setup(video);
  await assert.rejects(s.call("intrus"), {code: "permission-denied"});
  assert.equal(s.records.get(s.path).type, "video");
  assert.equal(s.deletedStorage.length, 0);
});

test("les torpilles et les messages système ne sont pas supprimables", async () => {
  await assert.rejects(setup({...video, torpilleId: "t1"}).call(), {code: "failed-precondition"});
  await assert.rejects(setup({...video, taggedPseudo: "bob"}).call(), {code: "failed-precondition"});
  await assert.rejects(setup({...video, type: "system"}).call(), {code: "failed-precondition"});
});

test("une deuxième suppression ne fait rien, et il faut être connecté", async () => {
  const s = setup({...video, type: "deleted"});
  assert.deepEqual(await s.call(), {ok: true});
  assert.equal(s.deletedStorage.length, 0);
  await assert.rejects(setup(video).call(null), {code: "unauthenticated"});
  await assert.rejects(setup(null).call(), {code: "not-found"});
});
