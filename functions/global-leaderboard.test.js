const {test} = require("node:test");
const assert = require("node:assert/strict");
const {createGlobalLeaderboard, rankPlayers, effectiveTotalXP} = require("./global-leaderboard");

class HttpsError extends Error { constructor(code, message) { super(message); this.code = code; } }

const players = Array.from({length: 15}, (_, i) => ({
  uid: `u${i}`, pseudo: `joueur${i}`, communityIds: ["c1"], communityXP: {c1: i * 10},
}));

test("top 10 seulement, plus le rang de l'appelant", () => {
  const result = rankPlayers(players, {callerUid: "u2"});
  assert.equal(result.top.length, 10);
  assert.equal(result.top[0].uid, "u14");
  assert.equal(result.top[0].rank, 1);
  assert.deepEqual(result.me && {rank: result.me.rank, xp: result.me.xp}, {rank: 13, xp: 20});
  assert.equal(result.totalPlayers, 15);
  assert.ok(!result.top.some(p => p.uid === "u2"));
});

test("les joueurs masqués n'apparaissent pas, sauf moi", () => {
  const list = [
    {uid: "a", pseudo: "alpha", xpTotal: 100, isLeaderboardPublic: false},
    {uid: "b", pseudo: "beta", xpTotal: 50},
    {uid: "me", pseudo: "moi", xpTotal: 10, isLeaderboardPublic: false},
  ];
  const result = rankPlayers(list, {callerUid: "me"});
  assert.deepEqual(result.top.map(p => p.uid), ["b", "me"]);
  assert.equal(result.me.rank, 2);
});

test("sans pseudo : exclu ; égalité départagée par pseudo", () => {
  const list = [{uid: "x", pseudo: " ", xpTotal: 999}, {uid: "z", pseudo: "Zoé", xpTotal: 5}, {uid: "y", pseudo: "anna", xpTotal: 5}];
  assert.deepEqual(rankPlayers(list, {callerUid: "nobody"}).top.map(p => p.uid), ["y", "z"]);
  assert.equal(rankPlayers(list, {callerUid: "nobody"}).me, null);
});

test("filtre par communauté", () => {
  const list = [
    {uid: "a", pseudo: "alpha", communityIds: ["c1", "c2"], communityXP: {c1: 5, c2: 100}},
    {uid: "b", pseudo: "beta", communityIds: ["c1"], communityXP: {c1: 50}},
  ];
  const result = rankPlayers(list, {callerUid: "b", communityIds: ["c1"]});
  assert.deepEqual(result.top.map(p => [p.uid, p.xp]), [["b", 50], ["a", 5]]);
});

test("XP total comme sur iOS", () => {
  assert.equal(effectiveTotalXP({xpTotal: 7}), 7);
  assert.equal(effectiveTotalXP({communityIds: ["c1"], communityXP: {c1: 3, old: 50}}), 3);
  assert.equal(effectiveTotalXP({communityXP: {c1: 3, c2: 4}}), 7);
});

test("appel : connexion requise et filtres limités à mes communautés", async () => {
  const docs = {
    me: {pseudo: "moi", communityIds: ["c1"], communityXP: {c1: 1, c2: 0}},
    other: {pseudo: "autre", communityIds: ["c2"], communityXP: {c2: 90}},
  };
  const db = {collection: () => ({
    doc: id => ({get: async () => ({exists: !!docs[id], data: () => docs[id]})}),
    select: () => ({get: async () => ({docs: Object.entries(docs).map(([id, data]) => ({id, data: () => data}))})}),
  })};
  const handler = createGlobalLeaderboard({db, HttpsError}).getGlobalLeaderboard;
  await assert.rejects(handler({auth: null, data: {}}), e => e.code === "unauthenticated");
  // c2 n'est pas une de mes communautés : le filtre est ignoré, classement total.
  const result = await handler({auth: {uid: "me", token: {email_verified: true}}, data: {communityIds: ["c2"]}});
  assert.equal(result.top[0].uid, "other");
  assert.equal(result.me.rank, 2);
});
