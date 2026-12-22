const {createRequire} = require("node:module");
const sdk = process.env.RULE_TEST_PACKAGE ? createRequire(process.env.RULE_TEST_PACKAGE) : require;
const {initializeTestEnvironment, assertFails, assertSucceeds} = sdk("@firebase/rules-unit-testing");
const {collection, deleteDoc, doc, getDocs, limit, query, serverTimestamp, setDoc, Timestamp, where} = sdk("firebase/firestore");
const fs = require("node:fs");

async function run() {
  const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST || "127.0.0.1:8080").split(":");
  const environment = await initializeTestEnvironment({
    projectId: "demo-torpille-beer",
    firestore: {host, port: Number(port), rules: fs.readFileSync("firestore.rules", "utf8")},
  });
  const venueId = "a".repeat(64);
  try {
    await environment.withSecurityRulesDisabled(async context => {
      for (const uid of ["alice", "bob"]) {
        await setDoc(doc(context.firestore(), "users", uid), {
          uid, pseudo: uid, profileIcon: "🎯",
          termsAcceptedAt: Timestamp.now(), moderationRulesAcceptedAt: Timestamp.now(),
        });
      }
    });
    const alice = environment.authenticatedContext("alice", {email_verified: true}).firestore();
    const bob = environment.authenticatedContext("bob", {email_verified: true}).firestore();
    const guest = environment.unauthenticatedContext().firestore();
    const payload = {venueId, authorUid: "alice", rating: 4, comment: "Bonne adresse", noBeer: false, updatedAt: serverTimestamp()};
    const own = doc(alice, "beerPlaceReviews", venueId + "_alice");
    const shared = query(collection(bob, "beerPlaceReviews"), where("venueId", "==", venueId), limit(50));
    await assertSucceeds(setDoc(own, payload));
    const review = await assertSucceeds(getDocs(shared));
    if (review.size !== 1) throw Error("The shared review is missing");
    await assertFails(getDocs(query(collection(guest, "beerPlaceReviews"), limit(50))));
    await assertFails(getDocs(collection(bob, "beerPlaceReviews")));
    await assertFails(setDoc(doc(bob, "beerPlaceReviews", own.id), {...payload, authorUid: "bob"}));
    await assertFails(deleteDoc(doc(bob, "beerPlaceReviews", own.id)));
    await assertFails(setDoc(own, {...payload, rating: 6}));
    await assertFails(setDoc(own, {...payload, comment: "a".repeat(501)}));
    await assertSucceeds(setDoc(own, {...payload, noBeer: true}));
    await assertSucceeds(deleteDoc(own));
    console.log("10 beer place review checks passed.");
  } finally {
    await environment.cleanup();
  }
}

run().catch(error => { console.error(error); process.exitCode = 1; });
