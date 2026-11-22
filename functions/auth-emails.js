// E-mails de vérification d'adresse et de réinitialisation du mot de passe,
// envoyés par Torpille avec un vrai bouton (22/11/2026). Les modèles de la
// console Firebase ne sont plus modifiables pour ce projet : on génère le lien
// avec le SDK Admin et on l'envoie via le SMTP déjà utilisé pour la modération.

const THROTTLE_MS = 60 * 1000;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const COPY = {
  fr: {
    verify: {subject: 'Confirme ton adresse e-mail – Torpille', title: 'Bienvenue sur Torpille !',
      body: 'Touche le bouton ci-dessous pour confirmer ton adresse e-mail, puis reviens dans l’app pour te connecter.',
      button: 'Confirmer mon adresse'},
    reset: {subject: 'Réinitialise ton mot de passe – Torpille', title: 'Nouveau mot de passe',
      body: 'Touche le bouton ci-dessous pour choisir un nouveau mot de passe pour ton compte Torpille.',
      button: 'Choisir un nouveau mot de passe'},
    ignore: 'Si tu n’es pas à l’origine de cette demande, ignore simplement cet e-mail.', team: 'L’équipe Torpille',
  },
  en: {
    verify: {subject: 'Confirm your email – Torpille', title: 'Welcome to Torpille!',
      body: 'Tap the button below to confirm your email address, then go back to the app to sign in.',
      button: 'Confirm my email'},
    reset: {subject: 'Reset your password – Torpille', title: 'New password',
      body: 'Tap the button below to choose a new password for your Torpille account.',
      button: 'Choose a new password'},
    ignore: 'If you didn’t ask for this, you can simply ignore this email.', team: 'The Torpille team',
  },
  es: {
    verify: {subject: 'Confirma tu correo – Torpille', title: '¡Bienvenido a Torpille!',
      body: 'Toca el botón de abajo para confirmar tu dirección de correo y vuelve a la app para iniciar sesión.',
      button: 'Confirmar mi correo'},
    reset: {subject: 'Restablece tu contraseña – Torpille', title: 'Nueva contraseña',
      body: 'Toca el botón de abajo para elegir una nueva contraseña para tu cuenta de Torpille.',
      button: 'Elegir una nueva contraseña'},
    ignore: 'Si no lo has solicitado, ignora este correo.', team: 'El equipo de Torpille',
  },
  de: {
    verify: {subject: 'Bestätige deine E-Mail-Adresse – Torpille', title: 'Willkommen bei Torpille!',
      body: 'Tippe auf die Schaltfläche unten, um deine E-Mail-Adresse zu bestätigen, und melde dich dann in der App an.',
      button: 'E-Mail-Adresse bestätigen'},
    reset: {subject: 'Setze dein Passwort zurück – Torpille', title: 'Neues Passwort',
      body: 'Tippe auf die Schaltfläche unten, um ein neues Passwort für dein Torpille-Konto festzulegen.',
      button: 'Neues Passwort wählen'},
    ignore: 'Wenn du das nicht angefordert hast, ignoriere diese E-Mail einfach.', team: 'Dein Torpille-Team',
  },
  it: {
    verify: {subject: 'Conferma il tuo indirizzo e-mail – Torpille', title: 'Benvenuto su Torpille!',
      body: 'Tocca il pulsante qui sotto per confermare il tuo indirizzo e-mail, poi torna nell’app per accedere.',
      button: 'Conferma il mio indirizzo'},
    reset: {subject: 'Reimposta la password – Torpille', title: 'Nuova password',
      body: 'Tocca il pulsante qui sotto per scegliere una nuova password per il tuo account Torpille.',
      button: 'Scegli una nuova password'},
    ignore: 'Se non hai fatto tu questa richiesta, ignora questa e-mail.', team: 'Il team di Torpille',
  },
  pt: {
    verify: {subject: 'Confirma o teu e-mail – Torpille', title: 'Bem-vindo ao Torpille!',
      body: 'Toca no botão abaixo para confirmar o teu endereço de e-mail e depois volta à app para iniciar sessão.',
      button: 'Confirmar o meu e-mail'},
    reset: {subject: 'Redefine a tua palavra-passe – Torpille', title: 'Nova palavra-passe',
      body: 'Toca no botão abaixo para escolher uma nova palavra-passe para a tua conta Torpille.',
      button: 'Escolher nova palavra-passe'},
    ignore: 'Se não foste tu a pedir, ignora este e-mail.', team: 'A equipa Torpille',
  },
};

function languageFor(code) {
  const lang = String(code || '').toLowerCase().slice(0, 2);
  if (COPY[lang]) return lang;
  // Langues sans traduction d'e-mail : anglais, sauf absence de code (français, langue par défaut).
  return lang ? 'en' : 'fr';
}

function escapeHtml(value) {
  return String(value).replace(/[&<>"']/g, c => ({'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', '\'': '&#39;'}[c]));
}

function buildEmail(kind, languageCode, link) {
  const copy = COPY[languageFor(languageCode)];
  const t = copy[kind];
  const href = escapeHtml(link);
  const html = `<!doctype html><html><body style="margin:0;padding:0;background:#f2f2f7;">
<div style="font-family:-apple-system,Helvetica,Arial,sans-serif;max-width:480px;margin:0 auto;padding:32px 24px;color:#1c1c1e;">
<div style="background:#ffffff;border-radius:20px;padding:28px 24px;">
<p style="font-size:22px;font-weight:700;margin:0 0 12px;">${escapeHtml(t.title)}</p>
<p style="font-size:16px;line-height:1.5;margin:0 0 28px;">${escapeHtml(t.body)}</p>
<table role="presentation" cellspacing="0" cellpadding="0" border="0" style="margin:0 auto 8px;"><tr>
<td align="center" style="border-radius:14px;background:#FF5A1F;">
<a href="${href}" style="display:inline-block;padding:16px 28px;font-size:17px;font-weight:700;color:#ffffff;text-decoration:none;border-radius:14px;">${escapeHtml(t.button)}</a>
</td></tr></table>
</div>
<p style="font-size:13px;line-height:1.5;color:#8e8e93;margin:20px 8px 0;">${escapeHtml(copy.ignore)}</p>
<p style="font-size:13px;color:#8e8e93;margin:8px 8px 0;">${escapeHtml(copy.team)}</p>
</div></body></html>`;
  // Version texte (clients sans HTML) : le lien reste nécessaire ici.
  const text = `${t.title}\n\n${t.body}\n\n${t.button} : ${link}\n\n${copy.ignore}\n\n${copy.team}`;
  return {subject: t.subject, html, text};
}

function createAuthEmailHandlers({db, auth, admin, HttpsError, sendMail, now = () => Date.now()}) {
  async function throttle(key) {
    const ref = db.collection('authEmailThrottle').doc(key);
    return db.runTransaction(async tx => {
      const snap = await tx.get(ref);
      const last = snap.exists ? Number(snap.data().lastSentAtMs || 0) : 0;
      if (snap.exists && now() - last < THROTTLE_MS) return false;
      tx.set(ref, {lastSentAtMs: now(), updatedAt: admin.firestore.FieldValue.serverTimestamp()});
      return true;
    });
  }

  return {
    sendMyVerificationEmail: async request => {
      if (!request.auth) throw new HttpsError('unauthenticated', 'Connexion requise.');
      const user = await auth.getUser(request.auth.uid);
      if (!user.email) throw new HttpsError('failed-precondition', 'Adresse e-mail manquante.');
      if (user.emailVerified) return {status: 'already-verified'};
      if (!(await throttle(`verify_${user.uid}`))) return {status: 'throttled'};
      const link = await auth.generateEmailVerificationLink(user.email);
      await sendMail({to: user.email, ...buildEmail('verify', request.data?.languageCode, link)});
      return {status: 'sent'};
    },
    sendPasswordResetEmail: async request => {
      const email = typeof request.data?.email === 'string' ? request.data.email.trim().toLowerCase() : '';
      if (!EMAIL_PATTERN.test(email) || email.length > 254) throw new HttpsError('invalid-argument', 'Adresse e-mail invalide.');
      const key = 'reset_' + Buffer.from(email).toString('base64url').slice(0, 300);
      // Même réponse que le compte existe ou non : on ne révèle pas les adresses inscrites.
      if (!(await throttle(key))) return {status: 'sent'};
      let link;
      try {
        link = await auth.generatePasswordResetLink(email);
      } catch (error) {
        if (error && (error.code === 'auth/user-not-found' || error.code === 'auth/email-not-found')) return {status: 'sent'};
        throw error;
      }
      await sendMail({to: email, ...buildEmail('reset', request.data?.languageCode, link)});
      return {status: 'sent'};
    },
  };
}

module.exports = {createAuthEmailHandlers, buildEmail, languageFor};
