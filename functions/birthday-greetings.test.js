const {test} = require("node:test");
const assert = require("node:assert/strict");
const {createBirthdayGreetings, isBirthday, pickGreeting, languageFor, MESSAGES} = require("./birthday-greetings");

test("anniversaire du jour, à l'heure de Paris", () => {
  const now = new Date("2026-12-01T09:00:00Z");
  assert.equal(isBirthday(new Date("1999-12-01T10:00:00Z"), now), true);
  // 30 novembre 23h30 UTC = 1er décembre 00h30 à Paris.
  assert.equal(isBirthday(new Date("1999-11-30T23:30:00Z"), now), true);
  assert.equal(isBirthday(new Date("1999-12-02T10:00:00Z"), now), false);
  assert.equal(isBirthday(null, now), false);
  assert.equal(isBirthday({toDate: () => new Date("2001-12-01T12:00:00Z")}, now), true);
});

test("29 février fêté le 28 les années non bissextiles", () => {
  const born = new Date("2000-02-29T12:00:00Z");
  assert.equal(isBirthday(born, new Date("2027-02-28T09:00:00Z")), true);
  assert.equal(isBirthday(born, new Date("2028-02-28T09:00:00Z")), false);
  assert.equal(isBirthday(born, new Date("2028-02-29T09:00:00Z")), true);
});

test("message personnalisé, choisi dans la liste, dans la langue de l'utilisateur", () => {
  const fr = pickGreeting("fr", "Léa", () => 0);
  assert.equal(fr.body, MESSAGES.fr[0].replace("{pseudo}", "Léa"));
  assert.match(pickGreeting("de-AT", "Max", () => 0.99).body, /Max/);
  assert.equal(languageFor("pl"), "en");
  assert.equal(languageFor(undefined), "fr");
  for (const list of Object.values(MESSAGES)) for (const m of list) assert.ok(m.includes("{pseudo}"));
});

test("un seul envoi par an, uniquement aux personnes nées ce jour", async () => {
  const docs = {
    a: {birthDate: new Date("1995-12-01T12:00:00Z"), pseudo: "alpha", languageCode: "fr"},
    b: {birthDate: new Date("1995-12-01T00:00:00Z"), birthdayMonthDay: "11-30", pseudo: "beta"},
    c: {birthdayMonthDay: "12-01", pseudo: "sans date"},
    d: {birthDate: new Date("1990-12-01T12:00:00Z"), pseudo: "deja", lastBirthdayGreetingYear: 2026},
  };
  const db = {collection: () => ({select: () => ({get: async () => ({docs: Object.entries(docs).map(([id, data]) => ({
    id, data: () => data, ref: {set: async v => Object.assign(docs[id], v)},
  }))})})})};
  const pushes = [];
  const sendPushToUser = async (uid, payload) => { pushes.push([uid, payload]); };
  const job = createBirthdayGreetings({db, sendPushToUser, now: () => new Date("2026-12-01T09:00:00Z"), random: () => 0});
  assert.deepEqual(await job.sendTodayGreetings(), {sent: 1});
  assert.equal(pushes[0][0], "a");
  assert.match(pushes[0][1].body, /alpha/);
  assert.equal(docs.a.lastBirthdayGreetingYear, 2026);
  assert.deepEqual(await job.sendTodayGreetings(), {sent: 0});
});
