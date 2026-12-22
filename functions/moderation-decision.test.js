const {test} = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");

// Exposé des motifs (DSA) : l'auteur et l'auteur du signalement sont informés de la décision.
function server(report) {
  const mails = [];
  const written = [];
  function ref(path) {
    return {
      path,
      collection: name => ref(`${path}/${name}`), doc: id => ref(`${path}/${id}`),
      async set(value) { written.push({path, value}); },
      async delete() {},
      async get() {
        if (path === "reports/r1") return {exists: true, data: () => report};
        return {exists: false, data: () => ({})};
      },
    };
  }
  const db = {collection: name => ref(name), batch: () => ({set() {}, delete() {}, async commit() {}})};
  const emails = {author: "auteur@example.com", reporter: "signaleur@example.com"};
  const wrap = (_, handler) => handler;
  const modules = {
    "node:crypto": require("node:crypto"),
    "./community-schedule": require("./community-schedule"),
    "./community-settings": require("./community-settings"),
    "./pseudo-change": require("./pseudo-change"),
    "./auth-emails": require("./auth-emails"),
    "./contact-discovery": require("./contact-discovery"),
    "./community-lifecycle": require("./community-lifecycle"),
    "./leaderboard-xp": require("./leaderboard-xp"),
    "./default-community": require("./default-community"),
    "./message-deletion": require("./message-deletion"),
    "./global-leaderboard": require("./global-leaderboard"),
    "./birthday-greetings": require("./birthday-greetings"),
    "./badge-state": require("./badge-state"),
    "./push-policy": require("./push-policy"),
    "./community-invitations": require("./community-invitations"),
    "./email-directory": require("./email-directory"),
    "firebase-admin": {
      initializeApp() {},
      auth: () => ({
        async getUser(uid) { return {uid, email: emails[uid]}; },
        async updateUser() {}, async revokeRefreshTokens() {},
      }),
      firestore: Object.assign(() => db, {FieldValue: {serverTimestamp: () => "now", arrayRemove: v => v}, Timestamp: {fromDate: v => v, fromMillis: v => v}}),
      storage: () => ({}),
      messaging: () => ({async sendEachForMulticast(p) { return {successCount: 0, failureCount: 0, responses: []}; }}),
    },
    "firebase-functions/v2/https": {onCall: wrap, HttpsError: class extends Error {}},
    "firebase-functions/v2/firestore": {onDocumentCreated: wrap, onDocumentWritten: wrap, onDocumentWrittenWithAuthContext: wrap},
    "firebase-functions/v2/scheduler": {onSchedule: wrap},
    "firebase-functions/params": {defineSecret: () => ({value: () => "secret"})},
    "firebase-functions/v1": {region: () => ({auth: {user: () => ({onDelete() {}, onCreate() {}})}})},
    nodemailer: {createTransport: () => ({async sendMail(mail) { mails.push(mail); }})},
  };
  const context = {exports: {}, require: name => {
    if (!(name in modules)) throw new Error(`Unexpected module: ${name}`);
    return modules[name];
  }, process: {env: {MODERATOR_UIDS: "mod"}}, console: {log() {}, warn() {}, error() {}}};
  vm.runInNewContext(fs.readFileSync(require.resolve("./index.js"), "utf8"), context);
  return {handlers: context.exports, mails, written};
}

const baseReport = {reporterUid: "reporter", authorUid: "author", reason: "dangerousChallenge", contentType: "reel", contentId: "v1"};

test("upheld report: the author gets the reason and how to appeal, the reporter gets the outcome", async () => {
  const {handlers, mails} = server({...baseReport});
  const result = await handlers.resolveModerationReport({auth: {uid: "mod"}, data: {reportId: "r1", decision: "uphold"}});
  assert.equal(result.status, "enforced");
  const toAuthor = mails.find(m => m.to === "auteur@example.com");
  assert.ok(toAuthor, "author email sent");
  assert.match(toAuthor.text, /Motif : Défi dangereux/);
  assert.match(toAuthor.text, /contester cette décision/);
  assert.match(toAuthor.text, /r1/);
  assert.equal(toAuthor.from, "Torpille <torpille.app@gmail.com>");
  const toReporter = mails.find(m => m.to === "signaleur@example.com");
  assert.match(toReporter.text, /retiré/);
});

test("dismissed report: only the reporter is informed, the author is not emailed", async () => {
  const {handlers, mails} = server({...baseReport});
  const result = await handlers.resolveModerationReport({auth: {uid: "mod"}, data: {reportId: "r1", decision: "dismiss"}});
  assert.equal(result.status, "dismissed");
  assert.equal(mails.filter(m => m.to === "auteur@example.com").length, 0);
  assert.match(mails.find(m => m.to === "signaleur@example.com").text, /reste en ligne/);
});
