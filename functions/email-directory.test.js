const {test} = require("node:test");
const assert = require("node:assert/strict");
const {COLLECTION, createEmailDirectory} = require("./email-directory");

const DELETE = "FIELD_DELETE";

function fakeFirebase(authUsers, existingDocs = {}, profiles = {}) {
  const docs = new Map(Object.entries(existingDocs));
  const users = new Map(Object.entries(profiles));
  const store = (name) => (name === COLLECTION ? docs : users);
  const applyUpdate = (map, id, update) => {
    if (!map.has(id)) { const error = new Error("not found"); error.code = 5; throw error; }
    const data = {...map.get(id)};
    for (const [key, value] of Object.entries(update)) {
      if (value === DELETE) delete data[key]; else data[key] = value;
    }
    map.set(id, data);
  };
  const ref = (name, id) => ({
    id,
    collection: name,
    set: async (data) => { store(name).set(id, data); },
    update: async (update) => applyUpdate(store(name), id, update),
    delete: async () => { store(name).delete(id); },
  });
  const db = {
    collection: (name) => {
      assert.ok(name === COLLECTION || name === "users", name);
      return {
        doc: (id) => ref(name, id),
        listDocuments: async () => [...store(name).keys()].map((id) => ref(name, id)),
        select: (...fields) => ({
          get: async () => ({docs: [...store(name).entries()].map(([id, data]) => ({
            ref: ref(name, id),
            data: () => Object.fromEntries(fields.filter((f) => f in data).map((f) => [f, data[f]])),
          }))}),
        }),
      };
    },
    bulkWriter: () => {
      const ops = [];
      return {
        set: (reference, data) => ops.push(() => store(reference.collection).set(reference.id, data)),
        update: (reference, update) => ops.push(() => applyUpdate(store(reference.collection), reference.id, update)),
        delete: (reference) => ops.push(() => store(reference.collection).delete(reference.id)),
        close: async () => ops.forEach((op) => op()),
      };
    },
  };
  const admin = {
    firestore: {
      Timestamp: {fromDate: (date) => ({iso: date.toISOString()})},
      FieldValue: {serverTimestamp: () => "SERVER_TIMESTAMP", delete: () => DELETE},
    },
    auth: () => ({
      listUsers: async (max, token) => {
        const start = token ? Number(token) : 0;
        const page = authUsers.slice(start, start + 2);
        const next = start + 2 < authUsers.length ? String(start + 2) : undefined;
        return {users: page, pageToken: next};
      },
    }),
  };
  return {db, admin, docs, users, ref};
}

test("un compte créé est ajouté à la collection email", async () => {
  const {db, admin, docs} = fakeFirebase([]);
  const directory = createEmailDirectory({db, admin});
  await directory.upsertUser({
    uid: "u1", email: " Alice@Example.com ", emailVerified: false,
    metadata: {creationTime: "Sat, 28 Nov 2026 15:00:00 GMT"},
  });
  const entry = docs.get("u1");
  assert.equal(entry.email, "Alice@Example.com");
  assert.equal(entry.emailNormalized, "alice@example.com");
  assert.equal(entry.emailVerified, false);
  assert.deepEqual(entry.createdAt, {iso: "2026-11-28T15:00:00.000Z"});
  assert.equal(entry.lastSignInAt, null);
});

test("un compte sans e-mail n’est pas listé, un compte supprimé est retiré", async () => {
  const {db, admin, docs} = fakeFirebase([], {u2: {email: "old@example.com"}});
  const directory = createEmailDirectory({db, admin});
  assert.equal(await directory.upsertUser({uid: "u3", phoneNumber: "+33600000000"}), false);
  assert.equal(docs.has("u3"), false);
  await directory.removeUser({uid: "u2"});
  assert.equal(docs.has("u2"), false);
});

test("la resynchronisation suit Firebase Auth et retire l’e-mail des profils", async () => {
  const authUsers = [
    {uid: "a", email: "a@example.com", emailVerified: true},
    {uid: "b", email: "b@example.com"},
    {uid: "c"},
    {uid: "d", email: "d@example.com", disabled: true},
  ];
  const {db, admin, docs, users} = fakeFirebase(
      authUsers,
      {gone: {email: "gone@example.com"}, b: {email: "ancien@example.com"}},
      {a: {pseudo: "alice", email: "a@example.com", emailNormalized: "a@example.com"}, b: {pseudo: "bob"}},
  );
  const result = await createEmailDirectory({db, admin}).syncAll();
  assert.deepEqual(result, {written: 3, removed: 1, strippedProfiles: 1});
  assert.deepEqual([...docs.keys()].sort(), ["a", "b", "d"]);
  assert.equal(docs.get("b").email, "b@example.com");
  assert.equal(docs.get("a").emailVerified, true);
  assert.equal(docs.get("d").disabled, true);
  assert.deepEqual(users.get("a"), {pseudo: "alice"});
  assert.deepEqual(users.get("b"), {pseudo: "bob"});
});

test("un profil écrit avec un e-mail (ancienne app) est nettoyé, sans boucle", async () => {
  const {db, admin, users, ref} = fakeFirebase([], {}, {u1: {pseudo: "x", email: "x@example.com"}});
  const directory = createEmailDirectory({db, admin});
  const snapshot = (id) => ({exists: users.has(id), data: () => users.get(id), ref: ref("users", id)});
  assert.equal(await directory.stripProfileEmail(snapshot("u1")), true);
  assert.deepEqual(users.get("u1"), {pseudo: "x"});
  assert.equal(await directory.stripProfileEmail(snapshot("u1")), false);
  assert.equal(await directory.stripProfileEmail({exists: false}), false);
  assert.equal(await directory.stripProfileEmail(undefined), false);
  const gone = {exists: true, data: () => ({email: "z@example.com"}), ref: ref("users", "gone")};
  assert.equal(await directory.stripProfileEmail(gone), false);
});
