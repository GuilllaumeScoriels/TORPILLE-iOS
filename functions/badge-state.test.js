const {test} = require("node:test");
const assert = require("node:assert/strict");
const {countBadge, createBadgeState} = require("./badge-state");
const {pushPayload} = require("./push-policy");

test("le badge compte les communautés non ouvertes et les torpilles à relever", () => {
  assert.equal(countBadge({
    communityIds: ["c1", "c2", "c3"],
    unreadCommunities: {c1: 1, c2: 1, ancienne: 1},
    pendingMembers: [{pendingTorpilleId: "t1"}, {}, {pendingTorpilleId: ""}],
  }), 3);
  assert.equal(countBadge({communityIds: [], unreadCommunities: undefined, pendingMembers: []}), 0);
});

test("le calcul serveur lit l’état, les communautés et les adhésions", async () => {
  const docs = {
    "users/u1": {communityIds: ["c1", "c2"]},
    "users/u1/badge/state": {unreadCommunities: {c2: 1}},
    "communities/c1/members/u1": {pendingTorpilleId: "t9"},
    "communities/c2/members/u1": {},
  };
  const ref = (path) => ({
    collection: (name) => ({doc: (id) => ref(`${path}/${id}`.replace(/^\//, "").replace(`${path}/`, `${path}/${name}/`))}),
    get: async () => ({exists: path in docs, data: () => docs[path]}),
  });
  const db = {collection: (name) => ({doc: (id) => ref(`${name}/${id}`)})};
  const {badgeCountFor} = createBadgeState({db, admin: {}});
  assert.equal(await badgeCountFor("u1"), 2);
});

test("la notification porte le chiffre calculé, ou n’y touche pas s’il est inconnu", () => {
  const withBadge = pushPayload(["t"], {title: "a", body: "b"}, "com.torpille.ios", 4);
  assert.equal(withBadge.apns.payload.aps.badge, 4);
  const withoutBadge = pushPayload(["t"], {title: "a", body: "b"}, "com.torpille.ios");
  assert.equal("badge" in withoutBadge.apns.payload.aps, false);
});
