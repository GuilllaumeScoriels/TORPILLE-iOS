const {test} = require('node:test');
const assert = require('node:assert/strict');
const {createPseudoHandlers, normalizePseudoKey} = require('./pseudo-change');

class HttpsError extends Error { constructor(code, message) { super(message); this.code = code; } }
const admin = {firestore: {FieldValue: {serverTimestamp: () => 'ts'}}};

function fakeDb(initial = {}) {
  const store = new Map(Object.entries(initial));
  const ref = path => ({path, get: async () => ({exists: store.has(path), data: () => store.get(path)})});
  return {
    store,
    collection: name => ({doc: id => ref(`${name}/${id}`)}),
    runTransaction: async fn => {
      const writes = [];
      const result = await fn({
        get: r => r.get(),
        set: (r, v, o) => writes.push(() => store.set(r.path, o && o.merge ? {...(store.get(r.path) || {}), ...v} : v)),
        delete: r => writes.push(() => store.delete(r.path)),
      });
      writes.forEach(w => w());
      return result;
    },
  };
}
const call = (db, uid, pseudo) => createPseudoHandlers({db, admin, HttpsError}).changeMyPseudo({auth: uid ? {uid} : null, data: {pseudo}});

test('clé normalisée comme sur iOS', () => {
  assert.equal(normalizePseudoKey(' Élodie_75 '), 'elodie_75');
});

test('change le pseudo, réserve le nouveau et libère l’ancien', async () => {
  const db = fakeDb({'users/u1': {pseudo: 'Alice', pseudoKey: 'alice'}, 'pseudos/alice': {uid: 'u1'}});
  const res = await call(db, 'u1', 'Zoé.B');
  assert.deepEqual(res, {pseudo: 'Zoé.B', pseudoKey: 'zoe.b'});
  assert.equal(db.store.get('users/u1').pseudo, 'Zoé.B');
  assert.equal(db.store.get('users/u1').pseudoKey, 'zoe.b');
  assert.equal(db.store.get('pseudos/zoe.b').uid, 'u1');
  assert.equal(db.store.has('pseudos/alice'), false);
});

test('fonctionne même sans ancienne réservation (anciens comptes)', async () => {
  const db = fakeDb({'users/u1': {pseudo: 'Alice', pseudoKey: 'alice'}});
  await call(db, 'u1', 'Bobby');
  assert.equal(db.store.get('users/u1').pseudo, 'Bobby');
  assert.equal(db.store.get('pseudos/bobby').uid, 'u1');
});

test('refuse un pseudo déjà pris, sans rien modifier', async () => {
  const db = fakeDb({'users/u1': {pseudo: 'Alice', pseudoKey: 'alice'}, 'pseudos/alice': {uid: 'u1'}, 'pseudos/bob': {uid: 'u2'}});
  await assert.rejects(call(db, 'u1', 'BOB'), e => e.code === 'already-exists');
  assert.equal(db.store.get('users/u1').pseudo, 'Alice');
  assert.equal(db.store.get('pseudos/alice').uid, 'u1');
});

test('ne supprime pas la réservation d’un autre utilisateur', async () => {
  const db = fakeDb({'users/u1': {pseudo: 'Alice', pseudoKey: 'alice'}, 'pseudos/alice': {uid: 'u9'}});
  await call(db, 'u1', 'Carla');
  assert.equal(db.store.get('pseudos/alice').uid, 'u9');
});

test('changer seulement la casse garde la réservation', async () => {
  const db = fakeDb({'users/u1': {pseudo: 'alice', pseudoKey: 'alice'}, 'pseudos/alice': {uid: 'u1'}});
  await call(db, 'u1', 'Alice');
  assert.equal(db.store.get('users/u1').pseudo, 'Alice');
  assert.equal(db.store.get('pseudos/alice').uid, 'u1');
});

test('valide le pseudo et la connexion', async () => {
  const db = fakeDb({'users/u1': {pseudo: 'Alice', pseudoKey: 'alice'}});
  await assert.rejects(call(db, 'u1', 'ab'), e => e.code === 'invalid-argument');
  await assert.rejects(call(db, 'u1', 'avec espace'), e => e.code === 'invalid-argument');
  await assert.rejects(call(db, 'u1', 'a/b/c'), e => e.code === 'invalid-argument');
  await assert.rejects(call(db, null, 'Valide'), e => e.code === 'unauthenticated');
});
