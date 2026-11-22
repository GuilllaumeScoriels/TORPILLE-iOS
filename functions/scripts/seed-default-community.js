// Crée la communauté par défaut « Nouveaux utilisateurs » (code 00000000) et y
// ajoute tous les utilisateurs actuels au profil complet. Sans danger à relancer.
// Usage : cd functions && node scripts/seed-default-community.js
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();
const {createDefaultCommunity} = require("../default-community");

createDefaultCommunity({db, admin}).enrollAllUsers()
    .then(counts => { console.log("Terminé :", counts); process.exit(0); })
    .catch(error => { console.error(error); process.exit(1); });
