"use strict";

// Notification d'anniversaire (01/12/2026).
// Chaque matin, les utilisateurs qui ont renseigné leur date de naissance et
// dont c'est l'anniversaire reçoivent une notification avec un message choisi
// au hasard dans une liste. Un seul envoi par an (champ lastBirthdayGreetingYear).

const TIME_ZONE = "Europe/Paris";

const MESSAGES = {
  fr: [
    "Joyeux anniversaire {pseudo} ! 🎂 Toute l'équipe Torpille te souhaite une journée explosive.",
    "Bon anniversaire {pseudo} ! 🎉 Aujourd'hui, c'est toi la vraie torpille.",
    "{pseudo}, une année de plus et toujours au top ! Joyeux anniversaire 🥳",
    "Joyeux anniversaire {pseudo} ! 🎁 Que cette nouvelle année soit pleine de défis réussis.",
    "Happy birthday {pseudo} ! 🎈 Profite bien de ta journée, tu la mérites.",
    "Bon anniversaire {pseudo} ! 🚀 Que tes amis relèvent tous tes défis aujourd'hui.",
    "{pseudo}, Torpille te souhaite un très joyeux anniversaire ! 🎂✨",
    "Joyeux anniversaire {pseudo} ! 🏆 Une nouvelle année pour grimper au classement.",
  ],
  en: [
    "Happy birthday {pseudo}! 🎂 The whole Torpille team wishes you an explosive day.",
    "Happy birthday {pseudo}! 🎉 Today, you're the real torpille.",
    "{pseudo}, one more year and still on top! Happy birthday 🥳",
    "Happy birthday {pseudo}! 🎁 May this new year be full of dares you win.",
    "Happy birthday {pseudo}! 🎈 Enjoy your day, you deserve it.",
    "Happy birthday {pseudo}! 🚀 May your friends take on every dare you send today.",
    "{pseudo}, Torpille wishes you a very happy birthday! 🎂✨",
    "Happy birthday {pseudo}! 🏆 A new year to climb the leaderboard.",
  ],
  es: [
    "¡Feliz cumpleaños, {pseudo}! 🎂 Todo el equipo de Torpille te desea un día explosivo.",
    "¡Feliz cumpleaños, {pseudo}! 🎉 Hoy la verdadera torpille eres tú.",
    "{pseudo}, ¡un año más y sigues en lo más alto! Feliz cumpleaños 🥳",
    "¡Feliz cumpleaños, {pseudo}! 🎁 Que este nuevo año esté lleno de retos superados.",
    "¡Feliz cumpleaños, {pseudo}! 🏆 Un año nuevo para subir en la clasificación.",
  ],
  de: [
    "Alles Gute zum Geburtstag, {pseudo}! 🎂 Das ganze Torpille-Team wünscht dir einen explosiven Tag.",
    "Happy Birthday, {pseudo}! 🎉 Heute bist du die echte Torpille.",
    "{pseudo}, ein Jahr mehr und immer noch ganz oben! Alles Gute 🥳",
    "Alles Gute zum Geburtstag, {pseudo}! 🎁 Auf ein Jahr voller gewonnener Mutproben.",
    "Alles Gute zum Geburtstag, {pseudo}! 🏆 Ein neues Jahr, um im Ranking aufzusteigen.",
  ],
  it: [
    "Buon compleanno, {pseudo}! 🎂 Tutto il team di Torpille ti augura una giornata esplosiva.",
    "Buon compleanno, {pseudo}! 🎉 Oggi la vera torpille sei tu.",
    "{pseudo}, un anno in più e sempre al top! Buon compleanno 🥳",
    "Buon compleanno, {pseudo}! 🎁 Che questo nuovo anno sia pieno di sfide vinte.",
    "Buon compleanno, {pseudo}! 🏆 Un nuovo anno per scalare la classifica.",
  ],
  pt: [
    "Feliz aniversário, {pseudo}! 🎂 Toda a equipa Torpille deseja-te um dia explosivo.",
    "Feliz aniversário, {pseudo}! 🎉 Hoje, a verdadeira torpille és tu.",
    "{pseudo}, mais um ano e sempre no topo! Feliz aniversário 🥳",
    "Feliz aniversário, {pseudo}! 🎁 Que este novo ano seja cheio de desafios vencidos.",
    "Feliz aniversário, {pseudo}! 🏆 Um novo ano para subir no ranking.",
  ],
};

const TITLES = {
  fr: "Joyeux anniversaire ! 🎂", en: "Happy birthday! 🎂", es: "¡Feliz cumpleaños! 🎂",
  de: "Alles Gute zum Geburtstag! 🎂", it: "Buon compleanno! 🎂", pt: "Feliz aniversário! 🎂",
};

function languageFor(code) {
  const base = typeof code === "string" ? code.toLowerCase().split(/[-_]/)[0] : "";
  if (MESSAGES[base]) return base;
  return base ? "en" : "fr";
}

function dayParts(date, timeZone = TIME_ZONE) {
  const parts = new Intl.DateTimeFormat("en-US", {timeZone, year: "numeric", month: "numeric", day: "numeric"})
    .formatToParts(date);
  const get = type => Number(parts.find(p => p.type === type).value);
  return {year: get("year"), month: get("month"), day: get("day")};
}

function toDate(value) {
  if (!value) return null;
  if (value instanceof Date) return value;
  if (typeof value.toDate === "function") return value.toDate();
  if (typeof value === "number") return new Date(value);
  return null;
}

function isLeapYear(year) {
  return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
}

/** Vrai si c'est l'anniversaire aujourd'hui (le 29 février est fêté le 28 les autres années). */
function isBirthday(birthDate, now = new Date(), timeZone = TIME_ZONE) {
  const date = toDate(birthDate);
  if (!date || Number.isNaN(date.getTime())) return false;
  const birth = dayParts(date, timeZone);
  return birthdayMatches(birth, dayParts(now, timeZone));
}

function birthdayMatches(birth, today) {
  if (birth.month === 2 && birth.day === 29 && !isLeapYear(today.year)) {
    return today.month === 2 && today.day === 28;
  }
  return birth.month === today.month && birth.day === today.day;
}

function pickGreeting(languageCode, pseudo, random = Math.random) {
  const lang = languageFor(languageCode);
  const list = MESSAGES[lang];
  const message = list[Math.floor(random() * list.length) % list.length];
  const name = typeof pseudo === "string" && pseudo.trim() ? pseudo.trim() : "";
  const body = name ? message.replace("{pseudo}", name) : message.replace(/ ?,? ?\{pseudo\}/, "").replace(/^\s*[,!]\s*/, "");
  return {title: TITLES[lang], body};
}

function createBirthdayGreetings({db, sendPushToUser, now = () => new Date(), random = Math.random}) {
  async function sendTodayGreetings() {
    const today = now();
    const calendarDay = dayParts(today);
    const year = calendarDay.year;
    const snapshot = await db.collection("users")
      .select("birthDate", "birthdayMonthDay", "pseudo", "languageCode", "lastBirthdayGreetingYear")
      .get();
    let sent = 0;
    for (const doc of snapshot.docs) {
      const data = doc.data() || {};
      if (!data.birthDate) continue;
      const savedDay = typeof data.birthdayMonthDay === "string"
        && /^(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/.test(data.birthdayMonthDay)
        ? data.birthdayMonthDay.split("-").map(Number)
        : null;
      const birthday = savedDay
        ? birthdayMatches({month: savedDay[0], day: savedDay[1]}, calendarDay)
        : isBirthday(data.birthDate, today);
      if (!birthday) continue;
      if (data.lastBirthdayGreetingYear === year) continue;
      const {title, body} = pickGreeting(data.languageCode, data.pseudo, random);
      // Marqué avant l'envoi : en cas de nouvelle tentative, pas de doublon.
      await doc.ref.set({lastBirthdayGreetingYear: year}, {merge: true});
      try {
        await sendPushToUser(doc.id, {title, body, data: {destination: "notificationCenter", type: "birthday"}});
        sent++;
      } catch (error) {
        console.error("birthday push failed", {uid: doc.id, message: error instanceof Error ? error.message : String(error)});
      }
    }
    return {sent};
  }
  return {sendTodayGreetings};
}

module.exports = {createBirthdayGreetings, isBirthday, pickGreeting, languageFor, MESSAGES, TIME_ZONE};
