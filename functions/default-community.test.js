const {test} = require("node:test");
const assert = require("node:assert/strict");
const {createDefaultCommunity, isCompleteProfile, DEFAULT_COMMUNITY_ID, DEFAULT_COMMUNITY_CODE} = require("./default-community");

function fakeDb(initial = {}) {
  const store = new Map(Object.entries(initial));
  const snap = (path) => ({id: path.split("/").pop(), exists: store.has(path), data: () => store.get(path)});
  const docRef = (path) => ({
    path, id: path.split("/").pop(),
    collection: name => collRef(`${path}/${name}`),
    get: async () => snap(path),
  });
  const collRef = (path) => ({
    doc: id => docRef(`${path}/${id}`),
    orderBy: () => ({limit: () => {
      let after = null;
      const q = {startAfter: d => { after = d.id; return q; }, get: async () => {
        const ids = [...store.keys()].filter(k => k.startsWith(`${path}/`) && k.split("/").length === 2).map(k => k.split("/")[1]).sort();
        const rest = after ? ids.filter(i => i > after) : ids;
        const docs = rest.slice(0, 300).map(i => snap(`${path}/${i}`));
        return {empty: docs.length === 0, docs};
      }};
      return q;
    }}),
  });
  const merge = (path, value, options) => {
    const current = options && options.merge ? {...(store.get(path) || {})} : {};
    for (const [k, v] of Object.entries(value)) {
      if (v && v.union) current[k] = [...new Set([...(current[k] || []), v.union])];
      else current[k] = v;
    }
    store.set(path, current);
  };
  const db = {
    store,
    collection: name => collRef(name),
    runTransaction: async fn => fn({get: ref => ref.get(), set: (ref, v, o) => merge(ref.path, v, o)}),
  };
  return db;
}
const admin = {firestore: {FieldValue: {serverTimestamp: () => "ts", arrayUnion: v => ({union: v})}, FieldPath: {documentId: () => "__id__"}}};
const complete = {pseudo: "Alice", profileIcon: "🎯", termsAcceptedAt: 1, moderationRulesAcceptedAt: 1};

test("profil complet requis", () => {
  assert.equal(isCompleteProfile(complete), true);
  assert.equal(isCompleteProfile({...complete, pseudo: "Al"}), false);
  assert.equal(isCompleteProfile({...complete, profileIcon: ""}), false);
});

test("un nouvel utilisateur est ajouté à la communauté par défaut, avec le code 00000000", async () => {
  const db = fakeDb({"users/u1": {...complete, communityIds: ["c1"]}});
  const dc = createDefaultCommunity({db, admin});
  const result = await dc.onUserWritten({params: {uid: "u1"}, data: {after: {exists: true, data: () => db.store.get("users/u1")}}});
  assert.equal(result, "joined");
  assert.equal(db.store.get(`communities/${DEFAULT_COMMUNITY_ID}`).isPublic, true);
  assert.equal(db.store.get(`communityInvitationCodes/${DEFAULT_COMMUNITY_CODE}`).communityId, DEFAULT_COMMUNITY_ID);
  assert.equal(db.store.get(`communityInvitations/${DEFAULT_COMMUNITY_ID}`).code, DEFAULT_COMMUNITY_CODE);
  assert.equal(db.store.get(`communities/${DEFAULT_COMMUNITY_ID}/members/u1`).xpInCommunity, 0);
  assert.deepEqual(db.store.get("users/u1").communityIds, ["c1", DEFAULT_COMMUNITY_ID]);
  // Une seconde écriture du profil ne refait rien.
  assert.equal(await dc.onUserWritten({params: {uid: "u1"}, data: {after: {exists: true, data: () => db.store.get("users/u1")}}}), null);
});

test("profil incomplet : pas encore ajouté", async () => {
  const db = fakeDb({"users/u2": {pseudo: "Bob"}});
  const dc = createDefaultCommunity({db, admin});
  assert.equal(await dc.onUserWritten({params: {uid: "u2"}, data: {after: {exists: true, data: () => db.store.get("users/u2")}}}), null);
  assert.equal(db.store.has(`communities/${DEFAULT_COMMUNITY_ID}/members/u2`), false);
});

test("un utilisateur qui a quitté n'est pas réinscrit ; les bannis ne sont pas ajoutés", async () => {
  const db = fakeDb({
    "users/a": complete, "users/b": complete, "users/c": {pseudo: "x"},
    "defaultCommunityEnrollments/a": {status: "joined"},
    [`communities/${DEFAULT_COMMUNITY_ID}/banned/b`]: {},
  });
  const counts = await createDefaultCommunity({db, admin}).enrollAllUsers();
  assert.deepEqual(counts, {"already-enrolled": 1, banned: 1, incomplete: 1});
  assert.equal(db.store.has(`communities/${DEFAULT_COMMUNITY_ID}/members/a`), false);
  assert.equal(db.store.has(`communities/${DEFAULT_COMMUNITY_ID}/members/b`), false);
});

test("tous les utilisateurs existants sont ajoutés", async () => {
  const db = fakeDb({"users/a": complete, "users/b": {...complete, pseudo: "Bobby"}});
  const counts = await createDefaultCommunity({db, admin}).enrollAllUsers();
  assert.deepEqual(counts, {joined: 2});
  assert.equal(db.store.get(`communities/${DEFAULT_COMMUNITY_ID}/members/b`).pseudo, "Bobby");
});
