const {test} = require('node:test');
const assert = require('node:assert/strict');
const {createAuthEmailHandlers, buildEmail, languageFor} = require('./auth-emails');

class HttpsError extends Error { constructor(code, message) { super(message); this.code = code; } }
const admin = {firestore: {FieldValue: {serverTimestamp: () => 'ts'}}};
function fakeDb() {
  const store = new Map();
  return {store, collection: name => ({doc: id => ({path: `${name}/${id}`})}),
    runTransaction: async fn => fn({get: async r => ({exists: store.has(r.path), data: () => store.get(r.path)}), set: (r, v) => store.set(r.path, v)})};
}
function setup({users = {}, clock = 0} = {}) {
  const sent = [];
  let t = clock;
  const auth = {
    getUser: async uid => users[uid],
    generateEmailVerificationLink: async email => `https://x/verify?e=${email}`,
    generatePasswordResetLink: async email => {
      if (!Object.values(users).some(u => u.email === email)) { const e = new Error('nf'); e.code = 'auth/user-not-found'; throw e; }
      return `https://x/reset?e=${email}`;
    },
  };
  const h = createAuthEmailHandlers({db: fakeDb(), auth, admin, HttpsError, sendMail: async m => sent.push(m), now: () => t});
  return {h, sent, tick: ms => { t += ms; }};
}

test('e-mail avec bouton, langue de l’app, lien dans le bouton', () => {
  const m = buildEmail('verify', 'de', 'https://x/a?b=1&c=2');
  assert.match(m.subject, /Bestätige/);
  assert.match(m.html, /<a href="https:\/\/x\/a\?b=1&amp;c=2"[^>]*>E-Mail-Adresse bestätigen<\/a>/);
  assert.equal(languageFor('pt-BR'), 'pt');
  assert.equal(languageFor('pl'), 'en');
  assert.equal(languageFor(''), 'fr');
});

test('vérification : envoyée une fois par minute, jamais si déjà vérifiée', async () => {
  const {h, sent, tick} = setup({users: {u1: {uid: 'u1', email: 'a@b.fr', emailVerified: false}, u2: {uid: 'u2', email: 'c@d.fr', emailVerified: true}}});
  assert.equal((await h.sendMyVerificationEmail({auth: {uid: 'u1'}, data: {languageCode: 'fr'}})).status, 'sent');
  assert.equal((await h.sendMyVerificationEmail({auth: {uid: 'u1'}, data: {}})).status, 'throttled');
  tick(61000);
  assert.equal((await h.sendMyVerificationEmail({auth: {uid: 'u1'}, data: {}})).status, 'sent');
  assert.equal((await h.sendMyVerificationEmail({auth: {uid: 'u2'}, data: {}})).status, 'already-verified');
  assert.equal(sent.length, 2);
  assert.match(sent[0].html, /Confirmer mon adresse/);
  await assert.rejects(h.sendMyVerificationEmail({auth: null, data: {}}), e => e.code === 'unauthenticated');
});

test('réinitialisation : ne révèle pas si le compte existe', async () => {
  const {h, sent} = setup({users: {u1: {uid: 'u1', email: 'a@b.fr'}}});
  assert.equal((await h.sendPasswordResetEmail({data: {email: ' A@B.fr ', languageCode: 'en'}})).status, 'sent');
  assert.equal((await h.sendPasswordResetEmail({data: {email: 'inconnu@b.fr'}})).status, 'sent');
  assert.equal(sent.length, 1);
  assert.match(sent[0].html, /Choose a new password/);
  await assert.rejects(h.sendPasswordResetEmail({data: {email: 'pas-un-email'}}), e => e.code === 'invalid-argument');
});
