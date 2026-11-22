const {test} = require("node:test");
const assert = require("node:assert/strict");
const {createLeaderboardXP, nextUserXP} = require("./leaderboard-xp");

const FieldValue = {
  serverTimestamp: () => "ts",
  arrayUnion: v => ({union: v}),
  arrayRemove: v => ({remove: v}),
};

function fakeDb(users) {
  const writes = [];
  const db = {
    collection: () => ({doc: id => ({id})}),
    async runTransaction(fn) {
      return fn({
        async get(ref) {
          const data = users[ref.id];
          return {exists: data !== undefined, data: () => data};
        },
        set(ref, value) { writes.push({id: ref.id, value}); },
      });
    },
  };
  return {db, writes};
}

function event(before, after, communityId = "c1", memberId = "u1") {
  const snap = data => ({exists: data !== null, data: () => data});
  return {params: {communityId, memberId}, data: {before: snap(before), after: snap(after)}};
}

test("nextUserXP additionne les communautés", () => {
  const r = nextUserXP({communityXP: {c2: 15}}, "c1", {xpInCommunity: 40});
  assert.deepEqual(r, {communityXP: {c2: 15, c1: 40}, xpTotal: 55});
});

test("un gain d'XP serveur met à jour le profil du classement", async () => {
  const {db, writes} = fakeDb({u1: {communityXP: {c1: 20, c2: 10}, xpTotal: 30}});
  const {mirrorMemberXP} = createLeaderboardXP({db, admin: {firestore: {FieldValue}}});
  await mirrorMemberXP(event({xpInCommunity: 20}, {xpInCommunity: 40}));
  assert.equal(writes.length, 1);
  assert.deepEqual(writes[0].value.communityXP, {c1: 40, c2: 10});
  assert.equal(writes[0].value.xpTotal, 50);
  assert.equal(writes[0].value.xptotal, 50);
});

test("une pénalité réduit l'XP affiché", async () => {
  const {db, writes} = fakeDb({u1: {communityXP: {c1: 20}, xpTotal: 20}});
  const {mirrorMemberXP} = createLeaderboardXP({db, admin: {firestore: {FieldValue}}});
  await mirrorMemberXP(event({xpInCommunity: 20}, {xpInCommunity: 10}));
  assert.equal(writes[0].value.xpTotal, 10);
});

test("quitter une communauté retire son XP", async () => {
  const {db, writes} = fakeDb({u1: {communityXP: {c1: 20, c2: 5}, xpTotal: 25}});
  const {mirrorMemberXP} = createLeaderboardXP({db, admin: {firestore: {FieldValue}}});
  await mirrorMemberXP(event({xpInCommunity: 20}, null));
  assert.deepEqual(writes[0].value.communityXP, {c2: 5});
  assert.equal(writes[0].value.xpTotal, 5);
  assert.deepEqual(writes[0].value.communityIds, {remove: "c1"});
});

test("aucune écriture si l'XP ne change pas", async () => {
  const {db, writes} = fakeDb({u1: {communityXP: {c1: 20}, xpTotal: 20}});
  const {mirrorMemberXP} = createLeaderboardXP({db, admin: {firestore: {FieldValue}}});
  await mirrorMemberXP(event({xpInCommunity: 20, pseudo: "a"}, {xpInCommunity: 20, pseudo: "b"}));
  await mirrorMemberXP(event(null, {xpInCommunity: 20}));
  assert.equal(writes.length, 0);
});

test("un compte supprimé n'est pas recréé", async () => {
  const {db, writes} = fakeDb({});
  const {mirrorMemberXP} = createLeaderboardXP({db, admin: {firestore: {FieldValue}}});
  await mirrorMemberXP(event({xpInCommunity: 0}, {xpInCommunity: 20}));
  assert.equal(writes.length, 0);
});
