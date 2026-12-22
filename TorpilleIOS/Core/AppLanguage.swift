import Foundation
import SwiftUI
import FirebaseFirestore

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case french
    case english
    case spanish
    case german
    case italian
    case portuguese

    var id: String { rawValue }

    var localeIdentifier: String {
        switch self {
        case .system:
            return "fr"
        case .french:
            return "fr"
        case .english:
            return "en"
        case .spanish:
            return "es"
        case .german:
            return "de"
        case .italian:
            return "it"
        case .portuguese:
            return "pt"
        }
    }

    var nativeLabel: String {
        switch self {
        case .system: return "System"
        case .french: return "Français"
        case .english: return "English"
        case .spanish: return "Español"
        case .german: return "Deutsch"
        case .italian: return "Italiano"
        case .portuguese: return "Português"
        }
    }
}

// MARK: - Langues supplémentaires (22/11/2026)
//
// Langues des pays où Torpille est distribuée. Les textes traduits viennent de
// ExtraTranslations ; tout texte non traduit s’affiche en anglais (les écrans
// qui choisissent leur texte avec un switch sur AppLanguage reçoivent .english).
// L’EULA et la politique de confidentialité restent en anglais pour ces langues.
enum ExtraLanguage: String, CaseIterable, Identifiable {
    case sq, be, bs, bg, hr, cs, da, nl, et, fi, el, hu, icelandic = "is", ga, lv, lt, lb, mk, mt, cnr, nb, pl, ro, rm, ru, sr, sk, sl, sv, tr, uk

    var id: String { rawValue }
    var code: String { rawValue }

    var englishName: String {
        switch self {
        case .sq: return "Albanian"
        case .be: return "Belarusian"
        case .bs: return "Bosnian"
        case .bg: return "Bulgarian"
        case .hr: return "Croatian"
        case .cs: return "Czech"
        case .da: return "Danish"
        case .nl: return "Dutch"
        case .et: return "Estonian"
        case .fi: return "Finnish"
        case .el: return "Greek"
        case .hu: return "Hungarian"
        case .icelandic: return "Icelandic"
        case .ga: return "Irish"
        case .lv: return "Latvian"
        case .lt: return "Lithuanian"
        case .lb: return "Luxembourgish"
        case .mk: return "Macedonian"
        case .mt: return "Maltese"
        case .cnr: return "Montenegrin"
        case .nb: return "Norwegian"
        case .pl: return "Polish"
        case .ro: return "Romanian"
        case .rm: return "Romansh"
        case .ru: return "Russian"
        case .sr: return "Serbian"
        case .sk: return "Slovak"
        case .sl: return "Slovenian"
        case .sv: return "Swedish"
        case .tr: return "Turkish"
        case .uk: return "Ukrainian"
        }
    }

    var nativeName: String {
        switch self {
        case .sq: return "Shqip"
        case .be: return "Беларуская"
        case .bs: return "Bosanski"
        case .bg: return "Български"
        case .hr: return "Hrvatski"
        case .cs: return "Čeština"
        case .da: return "Dansk"
        case .nl: return "Nederlands"
        case .et: return "Eesti"
        case .fi: return "Suomi"
        case .el: return "Ελληνικά"
        case .hu: return "Magyar"
        case .icelandic: return "Íslenska"
        case .ga: return "Gaeilge"
        case .lv: return "Latviešu"
        case .lt: return "Lietuvių"
        case .lb: return "Lëtzebuergesch"
        case .mk: return "Македонски"
        case .mt: return "Malti"
        case .cnr: return "Crnogorski"
        case .nb: return "Norsk"
        case .pl: return "Polski"
        case .ro: return "Română"
        case .rm: return "Rumantsch"
        case .ru: return "Русский"
        case .sr: return "Српски"
        case .sk: return "Slovenčina"
        case .sl: return "Slovenščina"
        case .sv: return "Svenska"
        case .tr: return "Türkçe"
        case .uk: return "Українська"
        }
    }
}

/// Choix proposé dans le menu des langues : les 6 langues historiques ou une langue supplémentaire.
enum LanguageChoice: Hashable, Identifiable {
    case base(AppLanguage)
    case extra(ExtraLanguage)

    var id: String {
        switch self {
        case .base(let language): return "base." + language.rawValue
        case .extra(let language): return "extra." + language.rawValue
        }
    }

    var englishName: String {
        switch self {
        case .base(let language):
            switch language {
            case .system: return "System"
            case .french: return "French"
            case .english: return "English"
            case .spanish: return "Spanish"
            case .german: return "German"
            case .italian: return "Italian"
            case .portuguese: return "Portuguese"
            }
        case .extra(let language): return language.englishName
        }
    }

    var nativeName: String {
        switch self {
        case .base(let language): return language.nativeLabel
        case .extra(let language): return language.nativeName
        }
    }

    /// Libellé du menu : nom anglais, puis nom dans la langue elle-même.
    var menuLabel: String {
        englishName == nativeName ? englishName : "\(englishName) – \(nativeName)"
    }

    /// « System » en premier, puis toutes les langues par ordre alphabétique de leur nom anglais.
    static var menuOrder: [LanguageChoice] {
        let languages = AppLanguage.allCases.filter { $0 != .system }.map(LanguageChoice.base)
            + ExtraLanguage.allCases.map(LanguageChoice.extra)
        return [.base(.system)] + languages.sorted { $0.englishName.localizedCaseInsensitiveCompare($1.englishName) == .orderedAscending }
    }
}

enum AppTextKey {
    case home
    case communities
    case profile
    case leaderboard
    case map
    case reels
    case profileTitle
    case saveProfile
    case saving
    case resetPassword
    case viewGlobalLeaderboard
    case signOut
    case deleteAccount
    case deleteAccountProgress
    case language
    case reelsTitle
    case reelsSubtitle
    case noReelsTitle
    case noReelsDescription
    case savedReelsCommunity
    case publishToReels
    case publishedBadge
    case appLanguage
    case authWelcomeTitle
    case authWelcomeSubtitle
    case authSectionTitle
    case authSectionSubtitle
    case authEmailPlaceholder
    case authPasswordPlaceholder
    case authConfirmPasswordPlaceholder
    case authPasswordsMismatch
    case authSignIn
    case authSignInSubtitle
    case authSignUp
    case authSignUpSubtitle
    case authForgotPassword
    case authForgotPasswordSubtitle
    case authLoading
    case profileSetupTitle
    case profileSetupSubtitle
    case profileEmail
    case profilePseudoPlaceholder
    case profileContinue
    case profileContinueSubtitle
    case authVerificationNoticeTitle
    case authVerificationNoticeSubtitle
}

@MainActor
final class AppLanguageService: ObservableObject {
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: storageKey)
            syncSystemLanguageOverride()
        }
    }

    private let storageKey = "torpille.appLanguage"
    private static let extraStorageKey = "torpille.appExtraLanguage"

    /// Langue supplémentaire choisie (nil pour les 6 langues historiques).
    @Published var extraLanguage: ExtraLanguage? {
        didSet {
            UserDefaults.standard.set(extraLanguage?.rawValue, forKey: Self.extraStorageKey)
            syncSystemLanguageOverride()
        }
    }

    /// Langue retenue pour « System » : celle de l’iPhone (ou celle choisie pour Torpille
    /// dans Réglages iOS), parmi les langues proposées par l’app ; anglais sinon.
    /// iOS redémarre l’app quand la langue de l’appareil change, une valeur fixe suffit.
    private let systemChoice: LanguageChoice = AppLanguageService.resolveSystemChoice()

    private static let appleLanguagesKey = "AppleLanguages"
    private static let appleLanguagesOverrideKey = "torpille.appleLanguagesOverride"

    init() {
        let stored = UserDefaults.standard.string(forKey: storageKey)
        language = AppLanguage(rawValue: stored ?? "") ?? .system
        extraLanguage = ExtraLanguage(rawValue: UserDefaults.standard.string(forKey: Self.extraStorageKey) ?? "")
        if extraLanguage != nil { language = .english }
        syncSystemLanguageOverride()
    }

    /// Langue supplémentaire réellement utilisée (choisie, ou déduite de l’appareil en mode « System »).
    var resolvedExtraLanguage: ExtraLanguage? {
        if let extraLanguage { return extraLanguage }
        if language == .system, case .extra(let extra) = systemChoice { return extra }
        return nil
    }

    /// Aligne les textes affichés par iOS lui-même (mot de passe fort suggéré, menus
    /// système…) sur la langue choisie dans Torpille. iOS lit ce réglage au lancement :
    /// après un changement manuel de langue, il s’applique à la prochaine ouverture.
    private func syncSystemLanguageOverride() {
        let defaults = UserDefaults.standard
        if language == .system && extraLanguage == nil {
            if defaults.string(forKey: Self.appleLanguagesOverrideKey) != nil {
                defaults.removeObject(forKey: Self.appleLanguagesKey)
                defaults.removeObject(forKey: Self.appleLanguagesOverrideKey)
            }
            return
        }
        let code = languageCode
        defaults.set([code], forKey: Self.appleLanguagesKey)
        defaults.set(code, forKey: Self.appleLanguagesOverrideKey)
    }

    /// Langues préférées de l’utilisateur, sans le réglage écrit par Torpille elle-même.
    nonisolated private static func systemPreferredLanguages() -> [String] {
        let defaults = UserDefaults.standard
        let writtenByTorpille: [String] = defaults.string(forKey: appleLanguagesOverrideKey).map { [$0] } ?? []
        if let bundleID = Bundle.main.bundleIdentifier,
           let appLanguages = defaults.persistentDomain(forName: bundleID)?[appleLanguagesKey] as? [String],
           !appLanguages.isEmpty,
           appLanguages != writtenByTorpille {
            // Langue choisie pour Torpille dans Réglages iOS > Torpille > Langue.
            return appLanguages
        }
        if let deviceLanguages = CFPreferencesCopyValue(
            appleLanguagesKey as CFString,
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost
        ) as? [String], !deviceLanguages.isEmpty {
            return deviceLanguages
        }
        return Locale.preferredLanguages
    }

    nonisolated private static func resolveSystemChoice() -> LanguageChoice {
        for preferred in systemPreferredLanguages() {
            if let choice = supportedChoice(forLanguageCode: preferred) {
                return choice
            }
        }
        return .base(.english)
    }

    /// « pt-BR » → portugais, « nb-NO » / « no » → norvégien, « sr-Latn-RS » → serbe…
    nonisolated private static func supportedChoice(forLanguageCode code: String) -> LanguageChoice? {
        var base = code.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
        if base == "no" || base == "nn" { base = "nb" }
        if let app = AppLanguage.allCases.first(where: { $0 != .system && $0.localeIdentifier == base }) {
            return .base(app)
        }
        if let extra = ExtraLanguage(rawValue: base) {
            return .extra(extra)
        }
        return nil
    }

    /// Choix affiché dans les menus de langue.
    var choice: LanguageChoice {
        get { extraLanguage.map(LanguageChoice.extra) ?? .base(language) }
        set {
            switch newValue {
            case .base(let base):
                extraLanguage = nil
                language = base
            case .extra(let extra):
                extraLanguage = extra
                language = .english
            }
        }
    }

    /// Code de langue réel (fr, en, pl, uk…), pour Firebase, les liens et la traduction.
    var languageCode: String {
        resolvedExtraLanguage?.code ?? effectiveLanguage.localeIdentifier
    }

    var effectiveLanguage: AppLanguage {
        switch language {
        case .system:
            if case .base(let base) = systemChoice { return base }
            return .english
        default:
            return language
        }
    }

    var locale: Locale {
        Locale(identifier: languageCode)
    }

    var firebaseAuthLanguageCode: String {
        languageCode
    }

    func text(_ key: AppTextKey) -> String {
        if let extraLanguage = resolvedExtraLanguage, let translated = ExtraTranslations.text(key, in: extraLanguage) {
            return translated
        }
        switch effectiveLanguage {
        case .system, .french:
            return french(key)
        case .english:
            return english(key)
        case .spanish:
            return spanish(key)
        case .german:
            return german(key)
        case .italian:
            return italian(key)
        case .portuguese:
            return portuguese(key)
        }
    }

    func phrase(_ frenchText: String) -> String {
        if let extraLanguage = resolvedExtraLanguage, let translated = ExtraTranslations.phrase(frenchText, in: extraLanguage) {
            return translated
        }
        guard effectiveLanguage != .french && effectiveLanguage != .system else {
            return frenchText
        }

        if let added = Self.addedPhrases[frenchText]?[effectiveLanguage] {
            return added
        }
        if let ad = Self.adPhrases[frenchText]?[effectiveLanguage] {
            return ad
        }
        if let editor = Self.editorPhrases[frenchText]?[effectiveLanguage] {
            return editor
        }
        if let camera = Self.cameraPhrases[frenchText]?[effectiveLanguage] {
            return camera
        }
        if let deletion = Self.messageDeletionPhrases[frenchText]?[effectiveLanguage] {
            return deletion
        }
        let catalog = Self.phraseCatalogCache[effectiveLanguage] ?? [:]
        return catalog[frenchText] ?? frenchText
    }

    /// Localizes status and error strings produced outside SwiftUI. These
    /// messages often contain a pseudo and therefore cannot use an exact
    /// phrase-catalog key.
    func localizedRuntimeMessage(_ message: String) -> String {
        guard effectiveLanguage != .french && effectiveLanguage != .system else { return message }

        let exact: [String: [AppLanguage: String]] = [
            "Mot de passe incorrect. Vérifie-le ou réinitialise-le.": [.english: "Incorrect password. Check it or reset it.", .spanish: "Contraseña incorrecta. Revísala o restablécela.", .german: "Falsches Passwort. Überprüfe es oder setze es zurück.", .italian: "Password errata. Controllala o reimpostala.", .portuguese: "Senha incorreta. Confira ou redefina a senha."],
            "Adresse e-mail ou mot de passe incorrect. Vérifie l’adresse saisie ou réinitialise ton mot de passe.": [.english: "Incorrect email address or password. Check the address or reset your password.", .spanish: "Correo electrónico o contraseña incorrectos. Revisa la dirección o restablece tu contraseña.", .german: "E-Mail-Adresse oder Passwort falsch. Überprüfe die Adresse oder setze dein Passwort zurück.", .italian: "Indirizzo e-mail o password errati. Controlla l’indirizzo o reimposta la password.", .portuguese: "Endereço de e-mail ou senha incorretos. Confira o endereço ou redefina sua senha."],
            "Photo enregistrée dans Photos.": [.english: "Photo saved to Photos.", .spanish: "Foto guardada en Fotos.", .german: "Foto in Fotos gesichert.", .italian: "Foto salvata in Foto.", .portuguese: "Foto salva em Fotos."],
            "Vidéo enregistrée dans Photos.": [.english: "Video saved to Photos.", .spanish: "Vídeo guardado en Fotos.", .german: "Video in Fotos gesichert.", .italian: "Video salvato in Foto.", .portuguese: "Vídeo salvo em Fotos."],
            "Autorise Torpille à ajouter des photos dans Réglages > Torpille > Photos.": [.english: "Allow Torpille to add photos in Settings > Torpille > Photos.", .spanish: "Permite que Torpille añada fotos en Ajustes > Torpille > Fotos.", .german: "Erlaube Torpille unter Einstellungen > Torpille > Fotos, Fotos hinzuzufügen.", .italian: "Consenti a Torpille di aggiungere foto in Impostazioni > Torpille > Foto.", .portuguese: "Permita que o Torpille adicione fotos em Ajustes > Torpille > Fotos."],
            "Profil mis à jour.": [.english: "Profile updated.", .spanish: "Perfil actualizado.", .german: "Profil aktualisiert.", .italian: "Profilo aggiornato.", .portuguese: "Perfil atualizado."],
            "Préférences publiques enregistrées.": [.english: "Public preferences saved.", .spanish: "Preferencias públicas guardadas.", .german: "Öffentliche Einstellungen gespeichert.", .italian: "Preferenze pubbliche salvate.", .portuguese: "Preferências públicas salvas."],
            "Communauté retirée de l’accueil.": [.english: "Community removed from Home.", .spanish: "Comunidad eliminada del inicio.", .german: "Community von der Startseite entfernt.", .italian: "Community rimossa dalla schermata Home.", .portuguese: "Comunidade removida do início."],
            "Communauté épinglée dans l’accueil.": [.english: "Community pinned to Home.", .spanish: "Comunidad fijada en el inicio.", .german: "Community auf der Startseite angeheftet.", .italian: "Community fissata nella schermata Home.", .portuguese: "Comunidade fixada no início."],
            "Tu peux épingler jusqu’à 3 communautés.": [.english: "You can pin up to 3 communities.", .spanish: "Puedes fijar hasta 3 comunidades.", .german: "Du kannst bis zu 3 Communitys anheften.", .italian: "Puoi fissare fino a 3 community.", .portuguese: "Você pode fixar até 3 comunidades."],
            "Ta demande a été envoyée à l'administrateur. Tu recevras une notification après sa décision.": [.english: "Your request was sent to the administrator. You will receive a notification after their decision.", .spanish: "Tu solicitud se envió al administrador. Recibirás una notificación después de su decisión.", .german: "Deine Anfrage wurde an den Administrator gesendet. Nach der Entscheidung erhältst du eine Benachrichtigung.", .italian: "La tua richiesta è stata inviata all'amministratore. Riceverai una notifica dopo la decisione.", .portuguese: "Sua solicitação foi enviada ao administrador. Você receberá uma notificação após a decisão."],
            "Parametres enregistres.": [.english: "Settings saved.", .spanish: "Ajustes guardados.", .german: "Einstellungen gespeichert.", .italian: "Impostazioni salvate.", .portuguese: "Configurações salvas."],
            "Signalement envoyé. Une confirmation te sera transmise.": [.english: "Report sent. You will receive a confirmation.", .spanish: "Reporte enviado. Recibirás una confirmación.", .german: "Meldung gesendet. Du erhältst eine Bestätigung.", .italian: "Segnalazione inviata. Riceverai una conferma.", .portuguese: "Denúncia enviada. Você receberá uma confirmação."],
            "Signalement envoyé. Notre équipe vérifie la situation.": [.english: "Report sent. Our team is reviewing the situation.", .spanish: "Reporte enviado. Nuestro equipo está revisando la situación.", .german: "Meldung gesendet. Unser Team prüft die Situation.", .italian: "Segnalazione inviata. Il nostro team sta verificando la situazione.", .portuguese: "Denúncia enviada. Nossa equipe está analisando a situação."],
            "Signalement envoyé. Notre équipe vérifie ce contenu.": [.english: "Report sent. Our team is reviewing this content.", .spanish: "Reporte enviado. Nuestro equipo está revisando este contenido.", .german: "Meldung gesendet. Unser Team prüft diesen Inhalt.", .italian: "Segnalazione inviata. Il nostro team sta verificando questo contenuto.", .portuguese: "Denúncia enviada. Nossa equipe está analisando este conteúdo."],
            "Ce contenu est deja enregistre.": [.english: "This content is already saved.", .spanish: "Este contenido ya está guardado.", .german: "Dieser Inhalt ist bereits gespeichert.", .italian: "Questo contenuto è già salvato.", .portuguese: "Este conteúdo já está salvo."],
            "Impossible d'enregistrer ce contenu.": [.english: "This content could not be saved.", .spanish: "No se pudo guardar este contenido.", .german: "Dieser Inhalt konnte nicht gespeichert werden.", .italian: "Impossibile salvare questo contenuto.", .portuguese: "Não foi possível salvar este conteúdo."],
            "Contenu enregistre dans la discussion.": [.english: "Content saved in the conversation.", .spanish: "Contenido guardado en la conversación.", .german: "Inhalt in der Unterhaltung gespeichert.", .italian: "Contenuto salvato nella conversazione.", .portuguese: "Conteúdo salvo na conversa."],
            "La torpille a ete publiee dans Memories.": [.english: "The torpille was published to Memories.", .spanish: "La torpille se publicó en Memories.", .german: "Die Torpille wurde in Memories veröffentlicht.", .italian: "La torpille è stata pubblicata in Memories.", .portuguese: "A torpille foi publicada em Memories."],
            "La torpille a ete retiree des Memories.": [.english: "The torpille was removed from Memories.", .spanish: "La torpille se eliminó de Memories.", .german: "Die Torpille wurde aus Memories entfernt.", .italian: "La torpille è stata rimossa da Memories.", .portuguese: "A torpille foi removida de Memories."],
            "Renseigne ton mot de passe.": [.english: "Enter your password.", .spanish: "Introduce tu contraseña.", .german: "Gib dein Passwort ein.", .italian: "Inserisci la password.", .portuguese: "Digite sua senha."],
            "Choisis un mot de passe d'au moins 6 caractères.": [.english: "Choose a password of at least 6 characters.", .spanish: "Elige una contraseña de al menos 6 caracteres.", .german: "Wähle ein Passwort mit mindestens 6 Zeichen.", .italian: "Scegli una password di almeno 6 caratteri.", .portuguese: "Escolha uma senha com pelo menos 6 caracteres."],
            "Adresse email invalide. Vérifie le format, par exemple nom@example.com.": [.english: "Invalid email address. Check the format, for example name@example.com.", .spanish: "Dirección de correo no válida. Comprueba el formato, por ejemplo nombre@example.com.", .german: "Ungültige E-Mail-Adresse. Prüfe das Format, zum Beispiel name@example.com.", .italian: "Indirizzo email non valido. Controlla il formato, ad esempio nome@example.com.", .portuguese: "Endereço de email inválido. Verifique o formato, por exemplo nome@example.com."],
            "Choisis un membre de la communauté avant d'envoyer la torpille.": [.english: "Choose a community member before sending the torpille.", .spanish: "Elige un miembro de la comunidad antes de enviar la torpille.", .german: "Wähle vor dem Senden der Torpille ein Community-Mitglied aus.", .italian: "Scegli un membro della community prima di inviare la torpille.", .portuguese: "Escolha um membro da comunidade antes de enviar a torpille."],
            "Complète obligatoirement ton prénom, ton nom et ton pseudo, puis accepte les règles EULA et la politique de confidentialité avant de continuer.": [.english: "Enter your first name, last name and username, then accept the EULA rules and privacy policy before continuing.", .spanish: "Introduce tu nombre, apellido y apodo, y acepta las reglas EULA y la política de privacidad antes de continuar.", .german: "Gib deinen Vor- und Nachnamen sowie deinen Benutzernamen ein und akzeptiere anschließend die EULA-Regeln und die Datenschutzerklärung, bevor du fortfährst.", .italian: "Inserisci nome, cognome e nome utente, quindi accetta le regole EULA e l’informativa sulla privacy prima di continuare.", .portuguese: "Informe seu nome, sobrenome e nome de usuário e aceite as regras EULA e a política de privacidade antes de continuar."],
            "Complète obligatoirement ton prénom, ton nom et ton pseudo, puis accepte les règles EULA et la politique de confidentialité avant de créer une communauté.": [.english: "Enter your first name, last name and username, then accept the EULA rules and privacy policy before creating a community.", .spanish: "Introduce tu nombre, apellido y apodo, y acepta las reglas EULA y la política de privacidad antes de crear una comunidad.", .german: "Gib deinen Vor- und Nachnamen sowie deinen Benutzernamen ein und akzeptiere die EULA-Regeln und die Datenschutzerklärung, bevor du eine Community erstellst.", .italian: "Inserisci nome, cognome e nome utente, quindi accetta le regole EULA e l’informativa sulla privacy prima di creare una community.", .portuguese: "Informe seu nome, sobrenome e nome de usuário e aceite as regras EULA e a política de privacidade antes de criar uma comunidade."],
            "Le profil a été enregistré mais reste incomplet.": [.english: "The profile was saved but is still incomplete. Complete all required fields and accept the EULA.", .spanish: "El perfil se guardó, pero sigue incompleto. Completa todos los campos obligatorios y acepta el EULA.", .german: "Das Profil wurde gespeichert, ist aber noch unvollständig. Fülle alle Pflichtfelder aus und akzeptiere die EULA.", .italian: "Il profilo è stato salvato ma è ancora incompleto. Compila tutti i campi obbligatori e accetta l’EULA.", .portuguese: "O perfil foi salvo, mas ainda está incompleto. Preencha todos os campos obrigatórios e aceite o EULA."],
            "Ton profil n’est pas encore configuré. Complète les informations obligatoires et accepte l’EULA pour continuer.": [.english: "Your profile is not configured yet. Complete the required information and accept the EULA to continue.", .spanish: "Tu perfil aún no está configurado. Completa la información obligatoria y acepta el EULA para continuar.", .german: "Dein Profil ist noch nicht eingerichtet. Vervollständige die Pflichtangaben und akzeptiere die EULA, um fortzufahren.", .italian: "Il tuo profilo non è ancora configurato. Completa le informazioni obbligatorie e accetta l’EULA per continuare.", .portuguese: "Seu perfil ainda não está configurado. Preencha as informações obrigatórias e aceite o EULA para continuar."],
            "L'enregistrement du profil est refusé par Firestore. Déploie les règles Firestore à jour puis réessaie.": [.english: "Firestore rejected the profile save. Deploy the latest Firestore rules and try again.", .spanish: "Firestore rechazó el guardado del perfil. Implementa las reglas de Firestore actualizadas y vuelve a intentarlo.", .german: "Firestore hat das Speichern des Profils abgelehnt. Stelle die aktuellen Firestore-Regeln bereit und versuche es erneut.", .italian: "Firestore ha rifiutato il salvataggio del profilo. Distribuisci le regole Firestore aggiornate e riprova.", .portuguese: "O Firestore recusou o salvamento do perfil. Implante as regras atualizadas do Firestore e tente novamente."],
            "Ce pseudo est déjà utilisé par un autre utilisateur. Choisis un autre pseudo pour continuer.": [.english: "This username is already used by another user. Choose another username to continue.", .spanish: "Este nombre de usuario ya lo utiliza otro usuario. Elige otro para continuar.", .german: "Dieser Benutzername wird bereits von einer anderen Person verwendet. Wähle einen anderen, um fortzufahren.", .italian: "Questo nome utente è già utilizzato da un altro utente. Scegline un altro per continuare.", .portuguese: "Este nome de usuário já está sendo usado por outra pessoa. Escolha outro para continuar."]
        ]
        if let translated = exact[message]?[effectiveLanguage] { return translated }
        let catalogTranslation = phrase(message)
        if catalogTranslation != message { return catalogTranslation }

        let patterns: [(String, String, [AppLanguage: (String, String)])] = [
            ("Demande d'ami envoyée à @", ".", [.english: ("Friend request sent to @", "."), .spanish: ("Solicitud de amistad enviada a @", "."), .german: ("Freundschaftsanfrage an @", " gesendet."), .italian: ("Richiesta di amicizia inviata a @", "."), .portuguese: ("Solicitação de amizade enviada para @", ".")]),
            ("@", " a été retiré de tes amis.", [.english: ("@", " was removed from your friends."), .spanish: ("@", " fue eliminado de tus amigos."), .german: ("@", " wurde aus deinen Freunden entfernt."), .italian: ("@", " è stato rimosso dai tuoi amici."), .portuguese: ("@", " foi removido dos seus amigos.")]),
            ("@", " a été débloqué.", [.english: ("@", " was unblocked."), .spanish: ("@", " fue desbloqueado."), .german: ("@", " wurde entsperrt."), .italian: ("@", " è stato sbloccato."), .portuguese: ("@", " foi desbloqueado.")]),
            ("@", " a rejoint la communauté.", [.english: ("@", " joined the community."), .spanish: ("@", " se unió a la comunidad."), .german: ("@", " ist der Community beigetreten."), .italian: ("@", " è entrato nella community."), .portuguese: ("@", " entrou na comunidade.")]),
            ("La demande de @", " a été refusée.", [.english: ("@", "'s request was declined."), .spanish: ("La solicitud de @", " fue rechazada."), .german: ("Die Anfrage von @", " wurde abgelehnt."), .italian: ("La richiesta di @", " è stata rifiutata."), .portuguese: ("A solicitação de @", " foi recusada.")]),
            ("@", " a ete retire de la communaute.", [.english: ("@", " was removed from the community."), .spanish: ("@", " fue eliminado de la comunidad."), .german: ("@", " wurde aus der Community entfernt."), .italian: ("@", " è stato rimosso dalla community."), .portuguese: ("@", " foi removido da comunidade.")]),
            ("@", " a ete banni.", [.english: ("@", " was banned."), .spanish: ("@", " fue expulsado."), .german: ("@", " wurde gesperrt."), .italian: ("@", " è stato espulso."), .portuguese: ("@", " foi banido.")]),
            ("Les contenus de @", " sont masqués dans cette communauté.", [.english: ("Content from @", " is hidden in this community."), .spanish: ("El contenido de @", " está oculto en esta comunidad."), .german: ("Inhalte von @", " sind in dieser Community ausgeblendet."), .italian: ("I contenuti di @", " sono nascosti in questa community."), .portuguese: ("O conteúdo de @", " está oculto nesta comunidade.")]),
            ("Les contenus de @", " sont réaffichés dans cette communauté.", [.english: ("Content from @", " is visible again in this community."), .spanish: ("El contenido de @", " vuelve a mostrarse en esta comunidad."), .german: ("Inhalte von @", " werden in dieser Community wieder angezeigt."), .italian: ("I contenuti di @", " sono nuovamente visibili in questa community."), .portuguese: ("O conteúdo de @", " está visível novamente nesta comunidade.")]),
            ("@", " a été bloqué.", [.english: ("@", " was blocked."), .spanish: ("@", " fue bloqueado."), .german: ("@", " wurde blockiert."), .italian: ("@", " è stato bloccato."), .portuguese: ("@", " foi bloqueado.")]),
            ("@", " a été bloqué. Ses contenus sont désormais masqués.", [.english: ("@", " was blocked. Their content is now hidden."), .spanish: ("@", " fue bloqueado. Su contenido ahora está oculto."), .german: ("@", " wurde blockiert. Die Inhalte sind jetzt ausgeblendet."), .italian: ("@", " è stato bloccato. I suoi contenuti ora sono nascosti."), .portuguese: ("@", " foi bloqueado. O conteúdo agora está oculto.")])
        ]
        for (prefix, suffix, translations) in patterns where message.hasPrefix(prefix) && message.hasSuffix(suffix) {
            let start = message.index(message.startIndex, offsetBy: prefix.count)
            let end = message.index(message.endIndex, offsetBy: -suffix.count)
            guard start <= end, let translated = translations[effectiveLanguage] else { continue }
            return translated.0 + String(message[start..<end]) + translated.1
        }

        switch effectiveLanguage {
        case .english: return "The operation could not be completed. Please try again."
        case .spanish: return "No se pudo completar la operación. Inténtalo de nuevo."
        case .german: return "Der Vorgang konnte nicht abgeschlossen werden. Bitte versuche es erneut."
        case .italian: return "Impossibile completare l'operazione. Riprova."
        case .portuguese: return "Não foi possível concluir a operação. Tente novamente."
        case .system, .french: return message
        }
    }

    func requiredProfileAlertTitle() -> String {
        switch effectiveLanguage {
        case .system, .french: return "Profil obligatoire"
        case .english: return "Profile required"
        case .spanish: return "Perfil obligatorio"
        case .german: return "Profil erforderlich"
        case .italian: return "Profilo obbligatorio"
        case .portuguese: return "Perfil obrigatório"
        }
    }

    func localizedFriendRequestConfirmation(pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french: return "@\(pseudo) recevra une demande d'ami qu'il devra accepter."
        case .english: return "@\(pseudo) will receive a friend request that they must accept."
        case .spanish: return "@\(pseudo) recibirá una solicitud de amistad que deberá aceptar."
        case .german: return "@\(pseudo) erhält eine Freundschaftsanfrage, die angenommen werden muss."
        case .italian: return "@\(pseudo) riceverà una richiesta di amicizia che dovrà accettare."
        case .portuguese: return "@\(pseudo) receberá uma solicitação de amizade que deverá aceitar."
        }
    }

    func localizedFriendRemovalConfirmation(pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french: return "L'amitié avec @\(pseudo) sera supprimée pour vous deux. Cette personne en sera informée."
        case .english: return "Your friendship with @\(pseudo) will be removed for both of you. This person will be notified."
        case .spanish: return "La amistad con @\(pseudo) se eliminará para ambos. Esta persona será informada."
        case .german: return "Die Freundschaft mit @\(pseudo) wird für euch beide entfernt. Diese Person wird benachrichtigt."
        case .italian: return "L'amicizia con @\(pseudo) verrà rimossa per entrambi. Questa persona sarà informata."
        case .portuguese: return "A amizade com @\(pseudo) será removida para ambos. Essa pessoa será informada."
        }
    }

    func xpTotalLabel(_ xpTotal: Int64) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "XP total : \(xpTotal)"
        case .english:
            return "Total XP: \(xpTotal)"
        case .spanish:
            return "XP total: \(xpTotal)"
        case .german:
            return "XP gesamt: \(xpTotal)"
        case .italian:
            return "XP totali: \(xpTotal)"
        case .portuguese:
            return "XP total: \(xpTotal)"
        }
    }

    /// « Vu par Alice, Bob et 3 autres » : au plus `maxNames` noms, puis le reste en nombre.
    func seenByLabel(names: [String], totalCount: Int, everyone: Bool, maxNames: Int) -> String {
        let shown = Array(names.prefix(max(maxNames, 1)))
        let others = max(totalCount - shown.count, 0)
        let (prefix, everyoneText, and, otherWord, othersWord): (String, String, String, String, String) = {
            switch effectiveLanguage {
            case .system, .french: return ("Vu par", "Vu par tout le monde", "et", "autre", "autres")
            case .english: return ("Seen by", "Seen by everyone", "and", "other", "others")
            case .spanish: return ("Visto por", "Visto por todos", "y", "más", "más")
            case .german: return ("Gesehen von", "Von allen gesehen", "und", "weiteren Person", "weiteren")
            case .italian: return ("Visto da", "Visto da tutti", "e", "altro", "altri")
            case .portuguese: return ("Visto por", "Visto por todos", "e", "outro", "outros")
            }
        }()
        if everyone { return everyoneText }
        guard !shown.isEmpty else { return prefix }
        if others == 0 {
            if shown.count == 1 { return "\(prefix) \(shown[0])" }
            return "\(prefix) \(shown.dropLast().joined(separator: ", ")) \(and) \(shown.last!)"
        }
        let rest = "\(others) \(others == 1 ? otherWord : othersWord)"
        return "\(prefix) \(shown.joined(separator: ", ")) \(and) \(rest)"
    }

    /// « il y a 12 min », « il y a 3 h »… pour la dernière position sur la carte.
    func locationAgoLabel(_ date: Date, now: Date = Date()) -> String {
        if now.timeIntervalSince(date) < 60 { return phrase("à l’instant") }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: now)
    }

    func friendCountLabel(_ count: Int) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "\(count) ami\(count > 1 ? "s" : "")"
        case .english:
            return count == 1 ? "1 friend" : "\(count) friends"
        case .spanish:
            return count == 1 ? "1 amigo" : "\(count) amigos"
        case .german:
            return count == 1 ? "1 Freund" : "\(count) Freunde"
        case .italian:
            return count == 1 ? "1 amico" : "\(count) amici"
        case .portuguese:
            return count == 1 ? "1 amigo" : "\(count) amigos"
        }
    }

    func friendCountWord(_ count: Int) -> String {
        friendCountLabel(count).replacingOccurrences(of: "\(count) ", with: "")
    }

    func visibleTorpilleursLabel(_ count: Int) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "\(count) torpilleur(s) affiché(s)"
        case .english:
            return count == 1 ? "1 torpilleur shown" : "\(count) torpilleurs shown"
        case .spanish:
            return count == 1 ? "1 torpilleur visible" : "\(count) torpilleurs visibles"
        case .german:
            return count == 1 ? "1 Torpilleur angezeigt" : "\(count) Torpilleurs angezeigt"
        case .italian:
            return count == 1 ? "1 torpilleur mostrato" : "\(count) torpilleurs mostrati"
        case .portuguese:
            return count == 1 ? "1 torpilleur exibido" : "\(count) torpilleurs exibidos"
        }
    }

    func mapMemberSubtitle(lastTorpilledAt: Timestamp?, locationUpdatedAt: Timestamp?) -> String {
        let torpilleDate = lastTorpilledAt?.formattedDateTime ?? "—"
        let locationDate = locationUpdatedAt?.formattedDateTime ?? "—"
        switch effectiveLanguage {
        case .system, .french: return "Dernière torpille : \(torpilleDate) • Position mise à jour : \(locationDate)"
        case .english: return "Latest torpille: \(torpilleDate) • Location updated: \(locationDate)"
        case .spanish: return "Última torpille: \(torpilleDate) • Ubicación actualizada: \(locationDate)"
        case .german: return "Letzte Torpille: \(torpilleDate) • Standort aktualisiert: \(locationDate)"
        case .italian: return "Ultima torpille: \(torpilleDate) • Posizione aggiornata: \(locationDate)"
        case .portuguese: return "Última torpille: \(torpilleDate) • Localização atualizada: \(locationDate)"
        }
    }

    var myCurrentLocationLabel: String {
        switch effectiveLanguage {
        case .system, .french: return "Ma position actuelle"
        case .english: return "My current location"
        case .spanish: return "Mi ubicación actual"
        case .german: return "Mein aktueller Standort"
        case .italian: return "La mia posizione attuale"
        case .portuguese: return "Minha localização atual"
        }
    }

    func sendInCommunityLabel(_ communityName: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Envoyer dans \(communityName)"
        case .english:
            return "Send in \(communityName)"
        case .spanish:
            return "Enviar en \(communityName)"
        case .german:
            return "In \(communityName) senden"
        case .italian:
            return "Invia in \(communityName)"
        case .portuguese:
            return "Enviar em \(communityName)"
        }
    }

    func noSharedCommunityLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Aucune communauté partagée avec @\(pseudo)."
        case .english:
            return "No shared community with @\(pseudo)."
        case .spanish:
            return "No hay comunidad compartida con @\(pseudo)."
        case .german:
            return "Keine gemeinsame Community mit @\(pseudo)."
        case .italian:
            return "Nessuna community condivisa con @\(pseudo)."
        case .portuguese:
            return "Nenhuma comunidade compartilhada com @\(pseudo)."
        }
    }

    func torpilleUserLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Torpiller @\(pseudo)"
        case .english:
            return "Torpille @\(pseudo)"
        case .spanish:
            return "Torpillear a @\(pseudo)"
        case .german:
            return "@\(pseudo) torpillieren"
        case .italian:
            return "Torpilla @\(pseudo)"
        case .portuguese:
            return "Torpillar @\(pseudo)"
        }
    }

    func chooseWhereToTorpilleLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Choisir où torpiller @\(pseudo)"
        case .english:
            return "Choose where to torpille @\(pseudo)"
        case .spanish:
            return "Elegir dónde torpillear a @\(pseudo)"
        case .german:
            return "Auswählen, wo @\(pseudo) torpilliert wird"
        case .italian:
            return "Scegli dove torpillare @\(pseudo)"
        case .portuguese:
            return "Escolher onde torpillar @\(pseudo)"
        }
    }

    func hoursLabel(_ value: Int) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return value == 1 ? "1 heure" : "\(value) heures"
        case .english:
            return value == 1 ? "1 hour" : "\(value) hours"
        case .spanish:
            return value == 1 ? "1 hora" : "\(value) horas"
        case .german:
            return value == 1 ? "1 Stunde" : "\(value) Stunden"
        case .italian:
            return value == 1 ? "1 ora" : "\(value) ore"
        case .portuguese:
            return value == 1 ? "1 hora" : "\(value) horas"
        }
    }

    func minutesLabel(_ value: Int) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return value == 1 ? "1 minute" : "\(value) minutes"
        case .english:
            return value == 1 ? "1 minute" : "\(value) minutes"
        case .spanish:
            return value == 1 ? "1 minuto" : "\(value) minutos"
        case .german:
            return value == 1 ? "1 Minute" : "\(value) Minuten"
        case .italian:
            return value == 1 ? "1 minuto" : "\(value) minuti"
        case .portuguese:
            return value == 1 ? "1 minuto" : "\(value) minutos"
        }
    }

    func currentDelayLabel(_ duration: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Délai actuel : \(duration)"
        case .english:
            return "Current delay: \(duration)"
        case .spanish:
            return "Plazo actual: \(duration)"
        case .german:
            return "Aktuelle Frist: \(duration)"
        case .italian:
            return "Tempo attuale: \(duration)"
        case .portuguese:
            return "Prazo atual: \(duration)"
        }
    }

    func invitationLinkLabel(_ url: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Invitation : \(url)"
        case .english:
            return "Invitation: \(url)"
        case .spanish:
            return "Invitación: \(url)"
        case .german:
            return "Einladung: \(url)"
        case .italian:
            return "Invito: \(url)"
        case .portuguese:
            return "Convite: \(url)"
        }
    }

    var copyInvitationLinkLabel: String {
        switch effectiveLanguage {
        case .system, .french: return "Copier le lien"
        case .english: return "Copy link"
        case .spanish: return "Copiar enlace"
        case .german: return "Link kopieren"
        case .italian: return "Copia link"
        case .portuguese: return "Copiar link"
        }
    }

    func communityJoinRequestBody(communityName: String) -> String {
        switch effectiveLanguage {
        case .system, .french: return "souhaite rejoindre \(communityName)."
        case .english: return "wants to join \(communityName)."
        case .spanish: return "quiere unirse a \(communityName)."
        case .german: return "möchte \(communityName) beitreten."
        case .italian: return "vuole unirsi a \(communityName)."
        case .portuguese: return "quer entrar em \(communityName)."
        }
    }

    var mediaSendConfirmationTitle: String {
        switch effectiveLanguage {
        case .system, .french: return "Envoyer ce média ?"
        case .english: return "Send this media?"
        case .spanish: return "¿Enviar este contenido?"
        case .german: return "Dieses Medium senden?"
        case .italian: return "Inviare questo contenuto?"
        case .portuguese: return "Enviar esta mídia?"
        }
    }

    var mediaSendConfirmationMessage: String {
        switch effectiveLanguage {
        case .system, .french: return "Le média ne sera envoyé qu’après ta confirmation."
        case .english: return "The media will only be sent after you confirm."
        case .spanish: return "El contenido solo se enviará después de tu confirmación."
        case .german: return "Das Medium wird erst nach deiner Bestätigung gesendet."
        case .italian: return "Il contenuto verrà inviato solo dopo la tua conferma."
        case .portuguese: return "A mídia só será enviada após sua confirmação."
        }
    }

    func communityJoinDecisionTitle(accepted: Bool) -> String {
        switch effectiveLanguage {
        case .system, .french: return accepted ? "Demande acceptée" : "Demande refusée"
        case .english: return accepted ? "Request accepted" : "Request declined"
        case .spanish: return accepted ? "Solicitud aceptada" : "Solicitud rechazada"
        case .german: return accepted ? "Anfrage angenommen" : "Anfrage abgelehnt"
        case .italian: return accepted ? "Richiesta accettata" : "Richiesta rifiutata"
        case .portuguese: return accepted ? "Solicitação aceita" : "Solicitação recusada"
        }
    }

    func communityJoinDecisionBody(communityName: String, accepted: Bool) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return accepted ? "Tu peux maintenant accéder à \(communityName)." : "Ta demande pour rejoindre \(communityName) a été refusée."
        case .english:
            return accepted ? "You can now access \(communityName)." : "Your request to join \(communityName) was declined."
        case .spanish:
            return accepted ? "Ahora puedes acceder a \(communityName)." : "Tu solicitud para unirte a \(communityName) fue rechazada."
        case .german:
            return accepted ? "Du kannst jetzt auf \(communityName) zugreifen." : "Deine Anfrage für \(communityName) wurde abgelehnt."
        case .italian:
            return accepted ? "Ora puoi accedere a \(communityName)." : "La tua richiesta di entrare in \(communityName) è stata rifiutata."
        case .portuguese:
            return accepted ? "Agora você pode acessar \(communityName)." : "Sua solicitação para entrar em \(communityName) foi recusada."
        }
    }

    func xpInCommunityLabel(_ xp: Int64) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "XP : \(xp)"
        case .english:
            return "XP: \(xp)"
        case .spanish:
            return "XP: \(xp)"
        case .german:
            return "XP: \(xp)"
        case .italian:
            return "XP: \(xp)"
        case .portuguese:
            return "XP: \(xp)"
        }
    }

    func actionsForMemberLabel(_ displayName: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Actions pour \(displayName)"
        case .english:
            return "Actions for \(displayName)"
        case .spanish:
            return "Acciones para \(displayName)"
        case .german:
            return "Aktionen für \(displayName)"
        case .italian:
            return "Azioni per \(displayName)"
        case .portuguese:
            return "Ações para \(displayName)"
        }
    }

    func savedAtLabel(_ dateText: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Enregistre le \(dateText)"
        case .english:
            return "Saved on \(dateText)"
        case .spanish:
            return "Guardado el \(dateText)"
        case .german:
            return "Gespeichert am \(dateText)"
        case .italian:
            return "Salvato il \(dateText)"
        case .portuguese:
            return "Salvo em \(dateText)"
        }
    }

    func videoForUserLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Video pour @\(pseudo)"
        case .english:
            return "Video for @\(pseudo)"
        case .spanish:
            return "Vídeo para @\(pseudo)"
        case .german:
            return "Video für @\(pseudo)"
        case .italian:
            return "Video per @\(pseudo)"
        case .portuguese:
            return "Vídeo para @\(pseudo)"
        }
    }

    func selectedCommunityLabel(_ communityName: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "\(communityName) sélectionnée"
        case .english:
            return "\(communityName) selected"
        case .spanish:
            return "\(communityName) seleccionada"
        case .german:
            return "\(communityName) ausgewählt"
        case .italian:
            return "\(communityName) selezionata"
        case .portuguese:
            return "\(communityName) selecionada"
        }
    }

    func voiceFromLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Vocal de \(pseudo)"
        case .english:
            return "Voice message from \(pseudo)"
        case .spanish:
            return "Voz de \(pseudo)"
        case .german:
            return "Sprachnachricht von \(pseudo)"
        case .italian:
            return "Vocale di \(pseudo)"
        case .portuguese:
            return "Áudio de \(pseudo)"
        }
    }

    func iconAccessibilityLabel(_ icon: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Icône \(icon)"
        case .english:
            return "Icon \(icon)"
        case .spanish:
            return "Icono \(icon)"
        case .german:
            return "Symbol \(icon)"
        case .italian:
            return "Icona \(icon)"
        case .portuguese:
            return "Ícone \(icon)"
        }
    }

    func toWatchLabel(_ count: Int) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "\(count) à regarder"
        case .english:
            return count == 1 ? "1 to watch" : "\(count) to watch"
        case .spanish:
            return count == 1 ? "1 por ver" : "\(count) por ver"
        case .german:
            return count == 1 ? "1 zum Ansehen" : "\(count) zum Ansehen"
        case .italian:
            return count == 1 ? "1 da guardare" : "\(count) da guardare"
        case .portuguese:
            return count == 1 ? "1 para assistir" : "\(count) para assistir"
        }
    }

    func replyToTorpilleLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Réponds à la torpille de @\(pseudo)!"
        case .english:
            return "Reply to @\(pseudo)'s torpille!"
        case .spanish:
            return "¡Responde a la torpille de @\(pseudo)!"
        case .german:
            return "Antworte auf die Torpille von @\(pseudo)!"
        case .italian:
            return "Rispondi alla torpille di @\(pseudo)!"
        case .portuguese:
            return "Responda à torpille de @\(pseudo)!"
        }
    }

    func readyVideoLabel(_ filename: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Vidéo prête : \(filename)"
        case .english:
            return "Video ready: \(filename)"
        case .spanish:
            return "Vídeo listo: \(filename)"
        case .german:
            return "Video bereit: \(filename)"
        case .italian:
            return "Video pronto: \(filename)"
        case .portuguese:
            return "Vídeo pronto: \(filename)"
        }
    }

    func confirmTorpilleRecipientLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Envoyer cette torpille à @\(pseudo) ?"
        case .english:
            return "Send this torpille to @\(pseudo)?"
        case .spanish:
            return "¿Enviar esta torpille a @\(pseudo)?"
        case .german:
            return "Diese Torpille an @\(pseudo) senden?"
        case .italian:
            return "Inviare questa torpille a @\(pseudo)?"
        case .portuguese:
            return "Enviar esta torpille para @\(pseudo)?"
        }
    }

    func acceptAndSendToLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Accepter et envoyer à @\(pseudo)"
        case .english:
            return "Accept and send to @\(pseudo)"
        case .spanish:
            return "Aceptar y enviar a @\(pseudo)"
        case .german:
            return "Akzeptieren und an @\(pseudo) senden"
        case .italian:
            return "Accetta e invia a @\(pseudo)"
        case .portuguese:
            return "Aceitar e enviar para @\(pseudo)"
        }
    }

    func torpilleArrowLabel(_ pseudo: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Torpille → @\(pseudo)"
        case .english:
            return "Torpille → @\(pseudo)"
        case .spanish:
            return "Torpille → @\(pseudo)"
        case .german:
            return "Torpille → @\(pseudo)"
        case .italian:
            return "Torpille → @\(pseudo)"
        case .portuguese:
            return "Torpille → @\(pseudo)"
        }
    }

    func localizedResetPasswordInfo(for email: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Si un compte correspond à \(email), un email de réinitialisation lui sera envoyé. Vérifie aussi les courriers indésirables."
        case .english:
            return "If an account matches \(email), a password reset email will be sent. Check your spam folder too."
        case .spanish:
            return "Si existe una cuenta para \(email), recibirás un correo para restablecer la contraseña. Revisa también el correo no deseado."
        case .german:
            return "Falls ein Konto für \(email) existiert, wird eine E-Mail zum Zurücksetzen gesendet. Prüfe auch den Spamordner."
        case .italian:
            return "Se esiste un account per \(email), riceverai un'email per reimpostare la password. Controlla anche lo spam."
        case .portuguese:
            return "Se existir uma conta para \(email), será enviado um email para redefinir a senha. Verifica também o spam."
        }
    }

    func localizedResetPasswordPrompt() -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Renseigne ton email pour recevoir le lien de réinitialisation."
        case .english:
            return "Enter your email to receive the reset link."
        case .spanish:
            return "Introduce tu correo para recibir el enlace de restablecimiento."
        case .german:
            return "Gib deine E-Mail ein, um den Zurücksetzungslink zu erhalten."
        case .italian:
            return "Inserisci la tua email per ricevere il link di reimpostazione."
        case .portuguese:
            return "Informe seu email para receber o link de redefinição."
        }
    }

    func localizedVerificationEmailSent(to email: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Un email de vérification a été envoyé à \(email). Confirme ton adresse avant de te connecter. Pense aussi à vérifier tes spams."
        case .english:
            return "A verification email has been sent to \(email). Confirm your address before signing in. Also check your spam folder."
        case .spanish:
            return "Se ha enviado un correo de verificación a \(email). Confirma tu dirección antes de iniciar sesión. Revisa también tu carpeta de spam."
        case .german:
            return "Eine Bestätigungs-E-Mail wurde an \(email) gesendet. Bestätige deine Adresse, bevor du dich anmeldest. Prüfe auch deinen Spam-Ordner."
        case .italian:
            return "Un'email di verifica è stata inviata a \(email). Conferma il tuo indirizzo prima di accedere. Controlla anche la cartella spam."
        case .portuguese:
            return "Um email de verificação foi enviado para \(email). Confirme seu endereço antes de entrar. Verifique também sua pasta de spam."
        }
    }

    func localizedEmailNotVerified(for email: String) -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Ton email \(email) n'est pas encore vérifié. Un nouveau lien de confirmation vient d'être envoyé."
        case .english:
            return "Your email \(email) is not verified yet. A new confirmation link has just been sent."
        case .spanish:
            return "Tu correo \(email) aún no está verificado. Se acaba de enviar un nuevo enlace de confirmación."
        case .german:
            return "Deine E-Mail \(email) ist noch nicht bestätigt. Ein neuer Bestätigungslink wurde gerade gesendet."
        case .italian:
            return "La tua email \(email) non è ancora verificata. È stato appena inviato un nuovo link di conferma."
        case .portuguese:
            return "Seu email \(email) ainda não foi verificado. Um novo link de confirmação foi enviado agora."
        }
    }

    func localizedVerificationEmailPrompt() -> String {
        switch effectiveLanguage {
        case .system, .french:
            return "Vérifie ton email avant d'accéder à l'application."
        case .english:
            return "Verify your email before accessing the app."
        case .spanish:
            return "Verifica tu correo antes de acceder a la aplicación."
        case .german:
            return "Bestätige deine E-Mail, bevor du auf die App zugreifst."
        case .italian:
            return "Verifica la tua email prima di accedere all'app."
        case .portuguese:
            return "Verifique seu email antes de acessar o app."
        }
    }

    func localizedNotificationBody(for message: NotificationMessageDescriptor) -> String {
        let sender = message.sender.isEmpty ? localizedSomeone() : message.sender

        switch effectiveLanguage {
        case .system, .french:
            switch message.type {
            case .text:
                let snippet = message.snippet?.isEmpty == false ? message.snippet! : "Nouveau message"
                return "\(sender) : \(snippet)"
            case .audio:
                return "\(sender) a envoyé un vocal."
            case .image:
                return "\(sender) a envoyé une image."
            case .video:
                if let tagged = message.taggedPseudo, !tagged.isEmpty {
                    return "\(sender) a envoyé une vidéo pour \(tagged)."
                }
                return "\(sender) a envoyé une vidéo."
            case .other:
                return "\(sender) a envoyé un nouveau contenu."
            }
        case .english:
            switch message.type {
            case .text:
                let snippet = message.snippet?.isEmpty == false ? message.snippet! : "New message"
                return "\(sender): \(snippet)"
            case .audio:
                return "\(sender) sent a voice message."
            case .image:
                return "\(sender) sent an image."
            case .video:
                if let tagged = message.taggedPseudo, !tagged.isEmpty {
                    return "\(sender) sent a video for \(tagged)."
                }
                return "\(sender) sent a video."
            case .other:
                return "\(sender) sent new content."
            }
        case .spanish:
            switch message.type {
            case .text:
                let snippet = message.snippet?.isEmpty == false ? message.snippet! : "Nuevo mensaje"
                return "\(sender): \(snippet)"
            case .audio:
                return "\(sender) envió un mensaje de voz."
            case .image:
                return "\(sender) envió una imagen."
            case .video:
                if let tagged = message.taggedPseudo, !tagged.isEmpty {
                    return "\(sender) envió un video para \(tagged)."
                }
                return "\(sender) envió un video."
            case .other:
                return "\(sender) envió nuevo contenido."
            }
        case .german:
            switch message.type {
            case .text:
                let snippet = message.snippet?.isEmpty == false ? message.snippet! : "Neue Nachricht"
                return "\(sender): \(snippet)"
            case .audio:
                return "\(sender) hat eine Sprachnachricht gesendet."
            case .image:
                return "\(sender) hat ein Bild gesendet."
            case .video:
                if let tagged = message.taggedPseudo, !tagged.isEmpty {
                    return "\(sender) hat ein Video für \(tagged) gesendet."
                }
                return "\(sender) hat ein Video gesendet."
            case .other:
                return "\(sender) hat neue Inhalte gesendet."
            }
        case .italian:
            switch message.type {
            case .text:
                let snippet = message.snippet?.isEmpty == false ? message.snippet! : "Nuovo messaggio"
                return "\(sender): \(snippet)"
            case .audio:
                return "\(sender) ha inviato un messaggio vocale."
            case .image:
                return "\(sender) ha inviato un'immagine."
            case .video:
                if let tagged = message.taggedPseudo, !tagged.isEmpty {
                    return "\(sender) ha inviato un video per \(tagged)."
                }
                return "\(sender) ha inviato un video."
            case .other:
                return "\(sender) ha inviato un nuovo contenuto."
            }
        case .portuguese:
            switch message.type {
            case .text:
                let snippet = message.snippet?.isEmpty == false ? message.snippet! : "Nova mensagem"
                return "\(sender): \(snippet)"
            case .audio:
                return "\(sender) enviou uma mensagem de voz."
            case .image:
                return "\(sender) enviou uma imagem."
            case .video:
                if let tagged = message.taggedPseudo, !tagged.isEmpty {
                    return "\(sender) enviou um vídeo para \(tagged)."
                }
                return "\(sender) enviou um vídeo."
            case .other:
                return "\(sender) enviou novo conteúdo."
            }
        }
    }

    func localizedTorpilleNotificationBody(from sender: String) -> String {
        let resolvedSender = sender.isEmpty ? localizedSomeone() : sender
        switch effectiveLanguage {
        case .system, .french:
            return "Torpille pour toi de \(resolvedSender)."
        case .english:
            return "Torpille for you from \(resolvedSender)."
        case .spanish:
            return "Torpille para ti de \(resolvedSender)."
        case .german:
            return "Torpille für dich von \(resolvedSender)."
        case .italian:
            return "Torpille per te da \(resolvedSender)."
        case .portuguese:
            return "Torpille para você de \(resolvedSender)."
        }
    }

    func torpilleActionNotificationBody(from sender: String, to target: String) -> String {
        let resolvedSender = sender.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? localizedSomeone() : sender
        let resolvedTarget = target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? localizedSomeone() : target
        return "\(resolvedSender) a torpillé \(resolvedTarget)"
    }

    private func localizedSomeone() -> String {
        switch effectiveLanguage {
        case .system, .french: return "Quelqu’un"
        case .english: return "Someone"
        case .spanish: return "Alguien"
        case .german: return "Jemand"
        case .italian: return "Qualcuno"
        case .portuguese: return "Alguém"
        }
    }

    /// Construit une seule fois : avant, le dictionnaire complet était recréé à chaque appel de `phrase`.
    private static let phraseCatalogCache: [AppLanguage: [String: String]] = makePhraseCatalog()

    /// Libellés de la publicité AdMob (17 novembre 2026). Dictionnaire séparé (pas de clé en double).
    private static let adPhrases: [String: [AppLanguage: String]] = [
        "Publicité": [.english: "Advertisement", .spanish: "Publicidad", .german: "Anzeige", .italian: "Pubblicità", .portuguese: "Publicidade"],
        "Choix publicitaires": [.english: "Ad choices", .spanish: "Opciones de anuncios", .german: "Werbeeinstellungen", .italian: "Scelte pubblicitarie", .portuguese: "Opções de anúncios"],
    ]

    /// Libellés de la caméra (17 novembre 2026). Dictionnaire séparé pour éviter
    /// toute clé en double avec addedPhrases (ce qui ferait planter l’app au lancement).
    /// Éditeur après la capture : découpe et sons (22/11/2026).
    private static let editorPhrases: [String: [AppLanguage: String]] = [
        "Modifier": [.english: "Edit", .spanish: "Editar", .german: "Bearbeiten", .italian: "Modifica", .portuguese: "Editar"],
        "Photo de profil facultative": [.english: "Profile photo optional", .spanish: "Foto de perfil opcional", .german: "Profilfoto optional", .italian: "Foto del profilo facoltativa", .portuguese: "Foto de perfil opcional"],
        "Couper": [.english: "Trim", .spanish: "Recortar", .german: "Kürzen", .italian: "Taglia", .portuguese: "Cortar"],
        "Sons": [.english: "Sounds", .spanish: "Sonidos", .german: "Sounds", .italian: "Suoni", .portuguese: "Sons"],
        "Aucun son": [.english: "No sound", .spanish: "Sin sonido", .german: "Kein Sound", .italian: "Nessun suono", .portuguese: "Sem som"],
        "Enregistrer mon son": [.english: "Record my sound", .spanish: "Grabar mi sonido", .german: "Eigenen Sound aufnehmen", .italian: "Registra il mio suono", .portuguese: "Gravar o meu som"],
        "Arrêter": [.english: "Stop", .spanish: "Detener", .german: "Stopp", .italian: "Ferma", .portuguese: "Parar"],
        "Mon son": [.english: "My sound", .spanish: "Mi sonido", .german: "Mein Sound", .italian: "Il mio suono", .portuguese: "O meu som"],
        "Son d’origine": [.english: "Original sound", .spanish: "Sonido original", .german: "Originalton", .italian: "Audio originale", .portuguese: "Som original"],
        "Volume du son": [.english: "Sound volume", .spanish: "Volumen del sonido", .german: "Sound-Lautstärke", .italian: "Volume del suono", .portuguese: "Volume do som"],
        "Valider": [.english: "Done", .spanish: "Listo", .german: "Fertig", .italian: "Fatto", .portuguese: "Concluir"],
        "Supprimer": [.english: "Delete", .spanish: "Eliminar", .german: "Löschen", .italian: "Elimina", .portuguese: "Eliminar"],
        "Préparation…": [.english: "Preparing…", .spanish: "Preparando…", .german: "Wird vorbereitet…", .italian: "Preparazione…", .portuguese: "A preparar…"],
        "Impossible de préparer le média. Réessaie.": [.english: "Couldn’t prepare the media. Try again.", .spanish: "No se pudo preparar el contenido. Inténtalo de nuevo.", .german: "Das Medium konnte nicht vorbereitet werden. Versuche es erneut.", .italian: "Impossibile preparare il contenuto. Riprova.", .portuguese: "Não foi possível preparar o conteúdo. Tenta novamente."],
        "Autorise le microphone dans les Réglages pour enregistrer un son.": [.english: "Allow microphone access in Settings to record a sound.", .spanish: "Permite el acceso al micrófono en Ajustes para grabar un sonido.", .german: "Erlaube in den Einstellungen den Mikrofonzugriff, um einen Sound aufzunehmen.", .italian: "Consenti l’accesso al microfono nelle Impostazioni per registrare un suono.", .portuguese: "Permite o acesso ao microfone nos Ajustes para gravar um som."],
        "Suspense": [.english: "Suspense", .spanish: "Suspense", .german: "Spannung", .italian: "Suspense", .portuguese: "Suspense"],
        "Rétro": [.english: "Retro", .spanish: "Retro", .german: "Retro", .italian: "Retrò", .portuguese: "Retro"],
        "Chill": [.english: "Chill", .spanish: "Chill", .german: "Chill", .italian: "Chill", .portuguese: "Chill"],
        "Victoire": [.english: "Victory", .spanish: "Victoria", .german: "Sieg", .italian: "Vittoria", .portuguese: "Vitória"],
        "Tic-tac": [.english: "Tick-tock", .spanish: "Tic-tac", .german: "Tick-tack", .italian: "Tic-tac", .portuguese: "Tique-taque"],
        "Boum": [.english: "Boom", .spanish: "Bum", .german: "Bumm", .italian: "Bum", .portuguese: "Bum"],
        "Début": [.english: "Start", .spanish: "Inicio", .german: "Anfang", .italian: "Inizio", .portuguese: "Início"],
        "Fin": [.english: "End", .spanish: "Fin", .german: "Ende", .italian: "Fine", .portuguese: "Fim"],
        // Sons des Memories (01/12/2026)
        "Sons des Memories": [.english: "Memories sounds", .spanish: "Sonidos de Memories", .german: "Sounds aus Memories", .italian: "Suoni delle Memories", .portuguese: "Sons das Memories"],
        "Son de": [.english: "Sound by", .spanish: "Sonido de", .german: "Sound von", .italian: "Suono di", .portuguese: "Som de"],
        "Impossible de charger ce son. Réessaie.": [.english: "Couldn’t load this sound. Try again.", .spanish: "No se pudo cargar este sonido. Inténtalo de nuevo.", .german: "Dieser Sound konnte nicht geladen werden. Versuche es erneut.", .italian: "Impossibile caricare questo suono. Riprova.", .portuguese: "Não foi possível carregar este som. Tenta novamente."],
        "Son réutilisable": [.english: "Reusable sound", .spanish: "Sonido reutilizable", .german: "Sound wiederverwendbar", .italian: "Suono riutilizzabile", .portuguese: "Som reutilizável"],
        "Les autres membres peuvent utiliser le son de cette Memory sur leurs torpilles.": [.english: "Other members can use this Memory’s sound on their torpilles.", .spanish: "Los demás miembros pueden usar el sonido de esta Memory en sus torpilles.", .german: "Andere Mitglieder können den Sound dieser Memory für ihre Torpilles verwenden.", .italian: "Gli altri membri possono usare il suono di questa Memory nelle loro torpilles.", .portuguese: "Os outros membros podem usar o som desta Memory nas suas torpilles."],
        "Autoriser la réutilisation du son": [.english: "Allow sound reuse", .spanish: "Permitir reutilizar el sonido", .german: "Wiederverwendung des Sounds erlauben", .italian: "Consenti il riutilizzo del suono", .portuguese: "Permitir reutilizar o som"],
        "Ne plus partager le son": [.english: "Stop sharing the sound", .spanish: "Dejar de compartir el sonido", .german: "Sound nicht mehr teilen", .italian: "Smetti di condividere il suono", .portuguese: "Deixar de partilhar o som"],
        "Partager le son de tes Memories ?": [.english: "Share the sound of your Memories?", .spanish: "¿Compartir el sonido de tus Memories?", .german: "Den Sound deiner Memories teilen?", .italian: "Condividere il suono delle tue Memories?", .portuguese: "Partilhar o som das tuas Memories?"],
        "Oui, pour toutes mes Memories": [.english: "Yes, for all my Memories", .spanish: "Sí, para todas mis Memories", .german: "Ja, für alle meine Memories", .italian: "Sì, per tutte le mie Memories", .portuguese: "Sim, para todas as minhas Memories"],
        "Choisir une par une": [.english: "Choose one by one", .spanish: "Elegir una por una", .german: "Einzeln auswählen", .italian: "Scegli una per una", .portuguese: "Escolher uma a uma"],
        "Non, ne pas partager": [.english: "No, don’t share", .spanish: "No, no compartir", .german: "Nein, nicht teilen", .italian: "No, non condividere", .portuguese: "Não, não partilhar"],
        "Nouveau : les autres membres peuvent ajouter le son d’une Memory à leurs torpilles, seulement si son auteur l’autorise. Tu peux changer d’avis à tout moment pour chaque Memory. Ne partage que des sons qui t’appartiennent (pas de musique du commerce).": [.english: "New: other members can add a Memory’s sound to their torpilles, but only if its author allows it. You can change your mind at any time for each Memory. Only share sounds that belong to you (no commercial music).", .spanish: "Novedad: los demás miembros pueden añadir el sonido de una Memory a sus torpilles, solo si su autor lo permite. Puedes cambiar de opinión en cualquier momento para cada Memory. Comparte solo sonidos que te pertenezcan (nada de música comercial).", .german: "Neu: Andere Mitglieder können den Sound einer Memory zu ihren Torpilles hinzufügen, aber nur, wenn der Autor es erlaubt. Du kannst deine Wahl für jede Memory jederzeit ändern. Teile nur Sounds, die dir gehören (keine kommerzielle Musik).", .italian: "Novità: gli altri membri possono aggiungere il suono di una Memory alle loro torpilles, solo se l’autore lo consente. Puoi cambiare idea in qualsiasi momento per ogni Memory. Condividi solo suoni che ti appartengono (niente musica commerciale).", .portuguese: "Novidade: os outros membros podem adicionar o som de uma Memory às suas torpilles, apenas se o autor o permitir. Podes mudar de ideias a qualquer momento para cada Memory. Partilha apenas sons que te pertencem (sem música comercial)."],
        "Le son de tes Memories peut être réutilisé par les autres membres.": [.english: "Other members can now reuse the sound of your Memories.", .spanish: "Los demás miembros pueden reutilizar el sonido de tus Memories.", .german: "Andere Mitglieder können den Sound deiner Memories jetzt wiederverwenden.", .italian: "Gli altri membri possono riutilizzare il suono delle tue Memories.", .portuguese: "Os outros membros podem reutilizar o som das tuas Memories."],
        "Le son de tes Memories ne sera pas réutilisé.": [.english: "The sound of your Memories won’t be reused.", .spanish: "El sonido de tus Memories no se reutilizará.", .german: "Der Sound deiner Memories wird nicht wiederverwendet.", .italian: "Il suono delle tue Memories non sarà riutilizzato.", .portuguese: "O som das tuas Memories não será reutilizado."],
        "Choisis pour chaque Memory avec le bouton « Son réutilisable ».": [.english: "Choose for each Memory with the “Reusable sound” switch.", .spanish: "Elige para cada Memory con el interruptor «Sonido reutilizable».", .german: "Wähle für jede Memory mit dem Schalter „Sound wiederverwendbar“.", .italian: "Scegli per ogni Memory con l’interruttore «Suono riutilizzabile».", .portuguese: "Escolhe para cada Memory com o botão «Som reutilizável»."],
        "Le son de cette Memory peut être réutilisé.": [.english: "This Memory’s sound can now be reused.", .spanish: "El sonido de esta Memory se puede reutilizar.", .german: "Der Sound dieser Memory kann jetzt wiederverwendet werden.", .italian: "Il suono di questa Memory può essere riutilizzato.", .portuguese: "O som desta Memory pode ser reutilizado."],
        "Le son de cette Memory n'est plus réutilisable.": [.english: "This Memory’s sound can no longer be reused.", .spanish: "El sonido de esta Memory ya no se puede reutilizar.", .german: "Der Sound dieser Memory ist nicht mehr wiederverwendbar.", .italian: "Il suono di questa Memory non è più riutilizzabile.", .portuguese: "O som desta Memory já não é reutilizável."],
        "Seul l'auteur peut modifier cette Memory.": [.english: "Only the author can change this Memory.", .spanish: "Solo el autor puede modificar esta Memory.", .german: "Nur der Autor kann diese Memory ändern.", .italian: "Solo l’autore può modificare questa Memory.", .portuguese: "Só o autor pode alterar esta Memory."],
        "Droits d'auteur": [.english: "Copyright", .spanish: "Derechos de autor", .german: "Urheberrecht", .italian: "Diritto d’autore", .portuguese: "Direitos de autor"],
        // Position automatique et mode fantôme réciproque (01/12/2026)
        "Pas maintenant": [.english: "Not now", .spanish: "Ahora no", .german: "Nicht jetzt", .italian: "Non ora", .portuguese: "Agora não"],
        "En mode fantôme, tu ne vois plus la position des autres.": [.english: "In ghost mode, you can’t see other people’s locations.", .spanish: "En modo fantasma, no ves la ubicación de los demás.", .german: "Im Geistermodus siehst du die Standorte der anderen nicht.", .italian: "In modalità fantasma non vedi la posizione degli altri.", .portuguese: "No modo fantasma, não vês a localização dos outros."],
        "Quand le partage est activé, ta position se met à jour toute seule quand Torpille est ouverte, et tu vois celle des membres de tes communautés. En mode fantôme, ta position est cachée et tu ne vois plus celle des autres. Tu peux changer d’avis à tout moment depuis la carte.": [.english: "When sharing is on, your location updates automatically while Torpille is open, and you can see the members of your communities. In ghost mode, your location is hidden and you can’t see anyone else’s. You can change your mind at any time from the map.", .spanish: "Con el uso compartido activado, tu ubicación se actualiza sola mientras Torpille está abierta y ves la de los miembros de tus comunidades. En modo fantasma, tu ubicación se oculta y no ves la de los demás. Puedes cambiar de opinión en cualquier momento desde el mapa.", .german: "Wenn das Teilen aktiv ist, wird dein Standort automatisch aktualisiert, solange Torpille geöffnet ist, und du siehst die Mitglieder deiner Communities. Im Geistermodus ist dein Standort verborgen und du siehst die Standorte der anderen nicht. Du kannst das jederzeit auf der Karte ändern.", .italian: "Con la condivisione attiva, la tua posizione si aggiorna da sola mentre Torpille è aperta e vedi quella dei membri delle tue community. In modalità fantasma la tua posizione è nascosta e non vedi quella degli altri. Puoi cambiare idea in qualsiasi momento dalla mappa.", .portuguese: "Com a partilha ativada, a tua localização atualiza-se sozinha enquanto o Torpille está aberto e vês a dos membros das tuas comunidades. No modo fantasma, a tua localização fica oculta e não vês a dos outros. Podes mudar de ideias a qualquer momento no mapa."],
        // Photo de profil : recadrer ou changer (01/12/2026)
        "Recadrer": [.english: "Crop", .spanish: "Recortar", .german: "Zuschneiden", .italian: "Ritaglia", .portuguese: "Recortar"],
        "Ajouter une photo": [.english: "Add a photo", .spanish: "Añadir una foto", .german: "Foto hinzufügen", .italian: "Aggiungi una foto", .portuguese: "Adicionar uma foto"],
        "Changer la photo": [.english: "Change photo", .spanish: "Cambiar la foto", .german: "Foto ändern", .italian: "Cambia foto", .portuguese: "Mudar a foto"],
        "Déplace et zoome pour recadrer": [.english: "Move and zoom to crop", .spanish: "Mueve y amplía para recortar", .german: "Verschieben und zoomen zum Zuschneiden", .italian: "Sposta e ingrandisci per ritagliare", .portuguese: "Move e amplia para recortar"],
        "Afficher 🎂 à côté de mon pseudo le jour de mon anniversaire": [.english: "Show 🎂 next to my username on my birthday", .spanish: "Mostrar 🎂 junto a mi nombre de usuario el día de mi cumpleaños", .german: "An meinem Geburtstag 🎂 neben meinem Nutzernamen anzeigen", .italian: "Mostra 🎂 accanto al mio nome utente il giorno del mio compleanno", .portuguese: "Mostrar 🎂 ao lado do meu nome de utilizador no dia do meu aniversário"],
        // Chercher une bière (01/12/2026)
        "Chercher une bière": [.english: "Find a beer", .spanish: "Buscar una cerveza", .german: "Bier finden", .italian: "Cerca una birra", .portuguese: "Procurar uma cerveja"],
        "Le plus proche": [.english: "Closest", .spanish: "El más cercano", .german: "Am nächsten", .italian: "Il più vicino", .portuguese: "O mais próximo"],
        "Y aller": [.english: "Go", .spanish: "Ir", .german: "Hingehen", .italian: "Vai", .portuguese: "Ir"],
        "Supermarché": [.english: "Supermarket", .spanish: "Supermercado", .german: "Supermarkt", .italian: "Supermercato", .portuguese: "Supermercado"],
        "Brasserie": [.english: "Brewery", .spanish: "Cervecería", .german: "Brauerei", .italian: "Birrificio", .portuguese: "Cervejaria"],
        "Bar": [.english: "Bar", .spanish: "Bar", .german: "Bar", .italian: "Bar", .portuguese: "Bar"],
        "Aucun bar ni supermarché trouvé près de toi.": [.english: "No bar or supermarket found near you.", .spanish: "No se ha encontrado ningún bar ni supermercado cerca de ti.", .german: "Keine Bar und kein Supermarkt in deiner Nähe gefunden.", .italian: "Nessun bar o supermercato trovato vicino a te.", .portuguese: "Nenhum bar ou supermercado encontrado perto de ti."],
        "Torpille ne connaît pas les horaires d’ouverture : vérifie-les sur la fiche du lieu dans Plans. La vente d’alcool peut aussi être limitée selon l’heure et l’endroit.": [.english: "Torpille doesn’t know opening hours: check them on the place’s page in Maps. Alcohol sales may also be restricted depending on the time and place.", .spanish: "Torpille no conoce los horarios de apertura: compruébalos en la ficha del lugar en Mapas. La venta de alcohol también puede estar limitada según la hora y el lugar.", .german: "Torpille kennt die Öffnungszeiten nicht: Prüfe sie auf der Seite des Orts in Karten. Der Alkoholverkauf kann je nach Uhrzeit und Ort eingeschränkt sein.", .italian: "Torpille non conosce gli orari di apertura: controllali nella scheda del luogo in Mappe. La vendita di alcolici può essere limitata in base all’ora e al luogo.", .portuguese: "O Torpille não conhece os horários de funcionamento: confirma-os na ficha do local em Mapas. A venda de álcool também pode ser limitada conforme a hora e o local."],
        "L’abus d’alcool est dangereux pour la santé, à consommer avec modération.": [.english: "Excessive drinking is dangerous to your health. Drink responsibly.", .spanish: "El abuso del alcohol es peligroso para la salud. Consúmelo con moderación.", .german: "Übermäßiger Alkoholkonsum gefährdet die Gesundheit. Bitte in Maßen genießen.", .italian: "L’abuso di alcol è pericoloso per la salute. Bevi responsabilmente.", .portuguese: "O abuso de álcool é perigoso para a saúde. Consome com moderação."],
        // Classement global : top 10 et mon rang (01/12/2026)
        "Top 10 des torpilleurs": [.english: "Top 10 torpilleurs", .spanish: "Top 10 de torpilleurs", .german: "Top 10 der Torpilleurs", .italian: "Top 10 dei torpilleur", .portuguese: "Top 10 dos torpilleurs"],
        "Ton classement": [.english: "Your ranking", .spanish: "Tu clasificación", .german: "Deine Platzierung", .italian: "La tua posizione", .portuguese: "A tua classificação"],
        "Rang": [.english: "Rank", .spanish: "Puesto", .german: "Platz", .italian: "Posizione", .portuguese: "Posição"],
        "toi": [.english: "you", .spanish: "tú", .german: "du", .italian: "tu", .portuguese: "tu"],
        "Seuls le top 10 et ton propre rang sont visibles.": [.english: "Only the top 10 and your own rank are visible.", .spanish: "Solo se ven el top 10 y tu propio puesto.", .german: "Nur die Top 10 und deine eigene Platzierung sind sichtbar.", .italian: "Sono visibili solo la top 10 e la tua posizione.", .portuguese: "Só o top 10 e a tua posição são visíveis."],
    ]

    private static let cameraPhrases: [String: [AppLanguage: String]] = [
        "Ouvrir les Réglages": [.english: "Open Settings", .spanish: "Abrir Ajustes", .german: "Einstellungen öffnen", .italian: "Apri Impostazioni", .portuguese: "Abrir Ajustes"],
        "Caméra indisponible": [.english: "Camera unavailable", .spanish: "Cámara no disponible", .german: "Kamera nicht verfügbar", .italian: "Fotocamera non disponibile", .portuguese: "Câmera indisponível"],
        "Autorise la caméra et le microphone dans les Réglages pour filmer une torpille.": [.english: "Allow camera and microphone access in Settings to film a torpille.", .spanish: "Permite el acceso a la cámara y al micrófono en Ajustes para grabar una torpille.", .german: "Erlaube in den Einstellungen den Zugriff auf Kamera und Mikrofon, um eine Torpille zu filmen.", .italian: "Consenti l’accesso a fotocamera e microfono nelle Impostazioni per filmare una torpille.", .portuguese: "Permita o acesso à câmera e ao microfone nos Ajustes para filmar uma torpille."],
        "Autorise la caméra dans les Réglages pour prendre une photo.": [.english: "Allow camera access in Settings to take a photo.", .spanish: "Permite el acceso a la cámara en Ajustes para hacer una foto.", .german: "Erlaube in den Einstellungen den Kamerazugriff, um ein Foto aufzunehmen.", .italian: "Consenti l’accesso alla fotocamera nelle Impostazioni per scattare una foto.", .portuguese: "Permita o acesso à câmera nos Ajustes para tirar uma foto."],
        "Impossible de démarrer la caméra. Réessaie dans quelques instants.": [.english: "Couldn’t start the camera. Try again in a moment.", .spanish: "No se pudo iniciar la cámara. Inténtalo de nuevo en unos instantes.", .german: "Die Kamera konnte nicht gestartet werden. Versuche es gleich noch einmal.", .italian: "Impossibile avviare la fotocamera. Riprova tra qualche istante.", .portuguese: "Não foi possível iniciar a câmera. Tente novamente em instantes."],
        "Impossible de préparer l’enregistrement vidéo. Réessaie dans quelques instants.": [.english: "Couldn’t prepare video recording. Try again in a moment.", .spanish: "No se pudo preparar la grabación de vídeo. Inténtalo de nuevo en unos instantes.", .german: "Die Videoaufnahme konnte nicht vorbereitet werden. Versuche es gleich noch einmal.", .italian: "Impossibile preparare la registrazione video. Riprova tra qualche istante.", .portuguese: "Não foi possível preparar a gravação de vídeo. Tente novamente em instantes."],
        "Impossible de prendre la photo. Réessaie.": [.english: "Couldn’t take the photo. Try again.", .spanish: "No se pudo hacer la foto. Inténtalo de nuevo.", .german: "Das Foto konnte nicht aufgenommen werden. Versuche es erneut.", .italian: "Impossibile scattare la foto. Riprova.", .portuguese: "Não foi possível tirar a foto. Tente novamente."],
        "Démarrer l’enregistrement": [.english: "Start recording", .spanish: "Iniciar grabación", .german: "Aufnahme starten", .italian: "Avvia registrazione", .portuguese: "Iniciar gravação"],
        "Arrêter l’enregistrement": [.english: "Stop recording", .spanish: "Detener grabación", .german: "Aufnahme beenden", .italian: "Interrompi registrazione", .portuguese: "Parar gravação"],
        "Finalisation de la vidéo": [.english: "Finishing video", .spanish: "Finalizando el vídeo", .german: "Video wird fertiggestellt", .italian: "Finalizzazione del video", .portuguese: "Finalizando o vídeo"],
        "Prendre la photo": [.english: "Take photo", .spanish: "Hacer foto", .german: "Foto aufnehmen", .italian: "Scatta foto", .portuguese: "Tirar foto"],
        "Reprendre": [.english: "Retake", .spanish: "Repetir", .german: "Wiederholen", .italian: "Riscatta", .portuguese: "Refazer"],
        "Utiliser la photo": [.english: "Use photo", .spanish: "Usar foto", .german: "Foto verwenden", .italian: "Usa foto", .portuguese: "Usar foto"],
        "Photo": [.english: "Photo", .spanish: "Foto", .german: "Foto", .italian: "Foto", .portuguese: "Foto"],
        "Vidéo": [.english: "Video", .spanish: "Vídeo", .german: "Video", .italian: "Video", .portuguese: "Vídeo"],
        "Changer de caméra": [.english: "Switch camera", .spanish: "Cambiar de cámara", .german: "Kamera wechseln", .italian: "Cambia fotocamera", .portuguese: "Trocar de câmera"],
        "Flash désactivé": [.english: "Flash off", .spanish: "Flash desactivado", .german: "Blitz aus", .italian: "Flash disattivato", .portuguese: "Flash desativado"],
        "Flash automatique": [.english: "Auto flash", .spanish: "Flash automático", .german: "Automatischer Blitz", .italian: "Flash automatico", .portuguese: "Flash automático"],
        "Flash activé": [.english: "Flash on", .spanish: "Flash activado", .german: "Blitz an", .italian: "Flash attivato", .portuguese: "Flash ativado"],
        "Lumière d’écran activée": [.english: "Screen light on", .spanish: "Luz de pantalla activada", .german: "Bildschirmlicht an", .italian: "Luce dello schermo attivata", .portuguese: "Luz da tela ativada"],
        "Luminosité": [.english: "Brightness", .spanish: "Brillo", .german: "Helligkeit", .italian: "Luminosità", .portuguese: "Brilho"],
        "Verrouillage AE/AF": [.english: "AE/AF lock", .spanish: "Bloqueo AE/AF", .german: "AE/AF-Sperre", .italian: "Blocco AE/AF", .portuguese: "Bloqueio AE/AF"],
        "Zoom": [.english: "Zoom", .spanish: "Zoom", .german: "Zoom", .italian: "Zoom", .portuguese: "Zoom"],
    ]

    /// Suppression d’un contenu par son auteur (17 novembre 2026).
    private static let messageDeletionPhrases: [String: [AppLanguage: String]] = [
        "Supprimer": [.english: "Delete", .spanish: "Eliminar", .german: "Löschen", .italian: "Elimina", .portuguese: "Excluir"],
        "Supprimer ce contenu ?": [.english: "Delete this content?", .spanish: "¿Eliminar este contenido?", .german: "Diesen Inhalt löschen?", .italian: "Eliminare questo contenuto?", .portuguese: "Excluir este conteúdo?"],
        "Il sera supprimé pour tous les membres. Une mention indiquant que tu as supprimé un contenu restera visible dans la discussion.": [.english: "It will be deleted for all members. A note saying you deleted content will stay visible in the conversation.", .spanish: "Se eliminará para todos los miembros. En la conversación seguirá visible una mención de que eliminaste un contenido.", .german: "Er wird für alle Mitglieder gelöscht. Ein Hinweis, dass du einen Inhalt gelöscht hast, bleibt in der Unterhaltung sichtbar.", .italian: "Verrà eliminato per tutti i membri. Nella conversazione resterà visibile una nota che indica che hai eliminato un contenuto.", .portuguese: "Ele será excluído para todos os membros. Uma menção de que você excluiu um conteúdo continuará visível na conversa."],
        "Tu as supprimé un contenu.": [.english: "You deleted content.", .spanish: "Eliminaste un contenido.", .german: "Du hast einen Inhalt gelöscht.", .italian: "Hai eliminato un contenuto.", .portuguese: "Você excluiu um conteúdo."],
        "a supprimé un contenu.": [.english: "deleted content.", .spanish: "eliminó un contenido.", .german: "hat einen Inhalt gelöscht.", .italian: "ha eliminato un contenuto.", .portuguese: "excluiu um conteúdo."],
        "Vérifie ton adresse e-mail": [.english: "Verify your email address", .spanish: "Verifica tu correo electrónico", .german: "Bestätige deine E-Mail-Adresse", .italian: "Verifica il tuo indirizzo email", .portuguese: "Verifica o teu endereço de e-mail"],
        "Ouvre le lien envoyé par e-mail, puis reviens ici.": [.english: "Open the link in your email, then return here.", .spanish: "Abre el enlace del correo y vuelve aquí.", .german: "Öffne den Link in der E-Mail und kehre dann hierher zurück.", .italian: "Apri il link nell’email, poi torna qui.", .portuguese: "Abre o link no e-mail e volta aqui."],
        "J’ai vérifié mon e-mail": [.english: "I verified my email", .spanish: "He verificado mi correo", .german: "Ich habe meine E-Mail bestätigt", .italian: "Ho verificato la mia email", .portuguese: "Já verifiquei o meu e-mail"],
        "L’adresse n’est pas encore vérifiée.": [.english: "Your email is still unverified.", .spanish: "Tu correo aún no está verificado.", .german: "Deine E-Mail ist noch nicht bestätigt.", .italian: "La tua email non è ancora verificata.", .portuguese: "O teu e-mail ainda não foi verificado."],
        "Renvoyer le lien": [.english: "Resend the link", .spanish: "Reenviar el enlace", .german: "Link erneut senden", .italian: "Invia di nuovo il link", .portuguese: "Reenviar o link"],
        "E-mail de vérification envoyé.": [.english: "Verification email sent.", .spanish: "Correo de verificación enviado.", .german: "Bestätigungs-E-Mail gesendet.", .italian: "Email di verifica inviata.", .portuguese: "E-mail de verificação enviado."],
        "Changer de compte": [.english: "Switch accounts", .spanish: "Cambiar de cuenta", .german: "Konto wechseln", .italian: "Cambia account", .portuguese: "Mudar de conta"],
        "Positionner l’identifiant": [.english: "Position the username", .spanish: "Colocar el nombre de usuario", .german: "Benutzernamen positionieren", .italian: "Posiziona il nome utente", .portuguese: "Posicionar o nome de utilizador"],
        "Glisse le pseudo sur l’aperçu.": [.english: "Drag the username on the preview.", .spanish: "Arrastra el nombre de usuario en la vista previa.", .german: "Verschiebe den Benutzernamen in der Vorschau.", .italian: "Trascina il nome utente sull’anteprima.", .portuguese: "Arrasta o nome de utilizador na pré-visualização."],
        "Traduire": [.english: "Translate", .spanish: "Traducir", .german: "Übersetzen", .italian: "Traduci", .portuguese: "Traduzir"],
        "Voir la traduction": [.english: "See translation", .spanish: "Ver traducción", .german: "Übersetzung anzeigen", .italian: "Mostra traduzione", .portuguese: "Ver tradução"],
        "Voir l’original": [.english: "See original", .spanish: "Ver original", .german: "Original anzeigen", .italian: "Mostra originale", .portuguese: "Ver original"],
        "Traduction…": [.english: "Translating…", .spanish: "Traduciendo…", .german: "Wird übersetzt …", .italian: "Traduzione…", .portuguese: "Traduzindo…"],
        "Traduction indisponible": [.english: "Translation unavailable", .spanish: "Traducción no disponible", .german: "Übersetzung nicht verfügbar", .italian: "Traduzione non disponibile", .portuguese: "Tradução indisponível"],
        "Enregistrer dans Photos": [.english: "Save to Photos", .spanish: "Guardar en Fotos", .german: "In Fotos sichern", .italian: "Salva in Foto", .portuguese: "Salvar em Fotos"],
        "Contenu supprimé": [.english: "Deleted content", .spanish: "Contenido eliminado", .german: "Gelöschter Inhalt", .italian: "Contenuto eliminato", .portuguese: "Conteúdo excluído"],
    ]

    /// Phrases ajoutées le 10 novembre 2026 (bandeau d'invitation, notifications).
    private static let addedPhrases: [String: [AppLanguage: String]] = [
        "Je confirme avoir 18 ans ou plus": [.english: "I confirm I am 18 or older", .spanish: "Confirmo que tengo 18 años o más", .german: "Ich bestätige, dass ich mindestens 18 Jahre alt bin", .italian: "Confermo di avere almeno 18 anni", .portuguese: "Confirmo que tenho 18 anos ou mais"],
        "Confirme que tu as 18 ans ou plus pour créer un compte.": [.english: "Confirm that you are 18 or older to create an account.", .spanish: "Confirma que tienes 18 años o más para crear una cuenta.", .german: "Bestätige, dass du mindestens 18 Jahre alt bist, um ein Konto zu erstellen.", .italian: "Conferma di avere almeno 18 anni per creare un account.", .portuguese: "Confirme que você tem 18 anos ou mais para criar uma conta."],
        "Mentions légales": [.english: "Legal notice", .spanish: "Aviso legal", .german: "Impressum", .italian: "Note legali", .portuguese: "Aviso legal"],
        "Défi dangereux": [.english: "Dangerous dare", .spanish: "Reto peligroso", .german: "Gefährliche Mutprobe", .italian: "Sfida pericolosa", .portuguese: "Desafio perigoso"],
        "Partager ma position automatiquement": [.english: "Share my location automatically", .spanish: "Compartir mi ubicación automáticamente", .german: "Meinen Standort automatisch teilen", .italian: "Condividi automaticamente la mia posizione", .portuguese: "Compartilhar minha localização automaticamente"],
        "Partager ta position automatiquement ?": [.english: "Share your location automatically?", .spanish: "¿Compartir tu ubicación automáticamente?", .german: "Standort automatisch teilen?", .italian: "Condividere automaticamente la tua posizione?", .portuguese: "Compartilhar sua localização automaticamente?"],
        "Tant que le partage est activé, Torpille met à jour ta position quand l’app est ouverte (au plus toutes les 5 minutes). Les membres de tes communautés voient ta dernière position et l’heure de sa mise à jour, même après la fermeture de l’app. Tu peux arrêter le partage à tout moment : ta position est alors retirée.": [.english: "While sharing is on, Torpille updates your location when the app is open (at most every 5 minutes). Members of your communities see your latest location and when it was updated, even after you close the app. You can stop sharing at any time: your location is then removed.", .spanish: "Mientras el uso compartido esté activado, Torpille actualiza tu ubicación cuando la app está abierta (como máximo cada 5 minutos). Los miembros de tus comunidades ven tu última ubicación y la hora de su actualización, incluso después de cerrar la app. Puedes dejar de compartir en cualquier momento: tu ubicación se elimina.", .german: "Solange das Teilen aktiviert ist, aktualisiert Torpille deinen Standort, wenn die App geöffnet ist (höchstens alle 5 Minuten). Mitglieder deiner Communities sehen deinen letzten Standort und den Zeitpunkt der Aktualisierung, auch nachdem du die App geschlossen hast. Du kannst das Teilen jederzeit beenden: Dein Standort wird dann entfernt.", .italian: "Finché la condivisione è attiva, Torpille aggiorna la tua posizione quando l’app è aperta (al massimo ogni 5 minuti). I membri delle tue community vedono la tua ultima posizione e l’ora dell’aggiornamento, anche dopo la chiusura dell’app. Puoi interrompere la condivisione in qualsiasi momento: la tua posizione viene rimossa.", .portuguese: "Enquanto o compartilhamento estiver ativado, o Torpille atualiza sua localização quando o app está aberto (no máximo a cada 5 minutos). Os membros das suas comunidades veem sua última localização e o horário da atualização, mesmo depois de fechar o app. Você pode parar de compartilhar a qualquer momento: sua localização é removida."],
        "Activer le partage": [.english: "Turn on sharing", .spanish: "Activar el uso compartido", .german: "Teilen aktivieren", .italian: "Attiva la condivisione", .portuguese: "Ativar o compartilhamento"],
        "Ta position se met à jour toute seule quand Torpille est ouverte. Désactive le partage pour passer en mode fantôme : ta position est retirée de la carte.": [.english: "Your location updates by itself while Torpille is open. Turn sharing off to go into ghost mode: your location is removed from the map.", .spanish: "Tu ubicación se actualiza sola cuando Torpille está abierta. Desactiva el uso compartido para pasar al modo fantasma: tu ubicación se elimina del mapa.", .german: "Dein Standort aktualisiert sich von selbst, wenn Torpille geöffnet ist. Deaktiviere das Teilen für den Geistermodus: Dein Standort wird von der Karte entfernt.", .italian: "La tua posizione si aggiorna da sola quando Torpille è aperta. Disattiva la condivisione per passare alla modalità fantasma: la tua posizione viene rimossa dalla mappa.", .portuguese: "Sua localização se atualiza sozinha quando o Torpille está aberto. Desative o compartilhamento para entrar no modo fantasma: sua localização é removida do mapa."],
        "Mode fantôme : ta position n’est pas partagée.": [.english: "Ghost mode: your location is not shared.", .spanish: "Modo fantasma: tu ubicación no se comparte.", .german: "Geistermodus: Dein Standort wird nicht geteilt.", .italian: "Modalità fantasma: la tua posizione non è condivisa.", .portuguese: "Modo fantasma: sua localização não é compartilhada."],
        "La carte montre la dernière position connue des membres de tes communautés, avec l’heure de sa mise à jour.": [.english: "The map shows the latest known location of your community members, with the time it was updated.", .spanish: "El mapa muestra la última ubicación conocida de los miembros de tus comunidades, con la hora de su actualización.", .german: "Die Karte zeigt den letzten bekannten Standort der Mitglieder deiner Communities mit dem Zeitpunkt der Aktualisierung.", .italian: "La mappa mostra l’ultima posizione nota dei membri delle tue community, con l’ora dell’aggiornamento.", .portuguese: "O mapa mostra a última localização conhecida dos membros das suas comunidades, com o horário da atualização."],
        "Actualiser maintenant": [.english: "Update now", .spanish: "Actualizar ahora", .german: "Jetzt aktualisieren", .italian: "Aggiorna ora", .portuguese: "Atualizar agora"],
        "Ta position est visible par tes communautés.": [.english: "Your location is visible to your communities.", .spanish: "Tu ubicación es visible para tus comunidades.", .german: "Dein Standort ist für deine Communitys sichtbar.", .italian: "La tua posizione è visibile alle tue community.", .portuguese: "Sua localização está visível para suas comunidades."],
        "Ta position est cachée aux autres utilisateurs.": [.english: "Your location is hidden from other users.", .spanish: "Tu ubicación está oculta para los demás usuarios.", .german: "Dein Standort ist für andere Nutzer verborgen.", .italian: "La tua posizione è nascosta agli altri utenti.", .portuguese: "Sua localização está oculta para os outros usuários."],
        "Ta position se met à jour toute seule quand Torpille est ouverte. Active le mode fantôme pour la retirer de la carte.": [.english: "Your location updates automatically while Torpille is open. Turn on ghost mode to remove it from the map.", .spanish: "Tu ubicación se actualiza sola cuando Torpille está abierta. Activa el modo fantasma para quitarla del mapa.", .german: "Dein Standort wird automatisch aktualisiert, solange Torpille geöffnet ist. Aktiviere den Geistermodus, um ihn von der Karte zu entfernen.", .italian: "La tua posizione si aggiorna da sola quando Torpille è aperta. Attiva la modalità fantasma per rimuoverla dalla mappa.", .portuguese: "Sua localização é atualizada sozinha quando o Torpille está aberto. Ative o modo fantasma para removê-la do mapa."],
        "Afficher les options": [.english: "Show options", .spanish: "Mostrar opciones", .german: "Optionen anzeigen", .italian: "Mostra opzioni", .portuguese: "Mostrar opções"],
        "Masquer les options": [.english: "Hide options", .spanish: "Ocultar opciones", .german: "Optionen ausblenden", .italian: "Nascondi opzioni", .portuguese: "Ocultar opções"],
        "Voir la photo de profil en grand": [.english: "View profile photo full size", .spanish: "Ver la foto de perfil en grande", .german: "Profilfoto groß anzeigen", .italian: "Vedi la foto del profilo in grande", .portuguese: "Ver a foto de perfil em tamanho grande"],
        "Voir plus": [.english: "See more", .spanish: "Ver más", .german: "Mehr anzeigen", .italian: "Vedi altro", .portuguese: "Ver mais"],
        "Passer": [.english: "Skip", .spanish: "Omitir", .german: "Überspringen", .italian: "Salta", .portuguese: "Pular"],
        "Suivant": [.english: "Next", .spanish: "Siguiente", .german: "Weiter", .italian: "Avanti", .portuguese: "Próximo"],
        "C’est parti !": [.english: "Let’s go!", .spanish: "¡Vamos!", .german: "Los geht’s!", .italian: "Si parte!", .portuguese: "Vamos lá!"],
        "Bienvenue sur Torpille !": [.english: "Welcome to Torpille!", .spanish: "¡Bienvenido a Torpille!", .german: "Willkommen bei Torpille!", .italian: "Benvenuto su Torpille!", .portuguese: "Bem-vindo ao Torpille!"],
        "Lance des défis vidéo à tes amis et relève les leurs. Voici l’essentiel en quelques étapes.": [.english: "Send video challenges to your friends and take on theirs. Here are the essentials in a few steps.", .spanish: "Lanza retos en vídeo a tus amigos y acepta los suyos. Aquí tienes lo esencial en unos pasos.", .german: "Schick deinen Freunden Video-Challenges und nimm ihre an. Hier das Wichtigste in wenigen Schritten.", .italian: "Lancia sfide video ai tuoi amici e accetta le loro. Ecco l’essenziale in pochi passaggi.", .portuguese: "Lance desafios em vídeo aos seus amigos e aceite os deles. Veja o essencial em poucos passos."],
        "Rejoins des communautés": [.english: "Join communities", .spanish: "Únete a comunidades", .german: "Tritt Communitys bei", .italian: "Unisciti alle community", .portuguese: "Entre em comunidades"],
        "Crée une communauté, invite tes amis avec son code, ou rejoins-en une. Tu fais déjà partie de la communauté « Nouveaux utilisateurs ».": [.english: "Create a community, invite your friends with its code, or join one. You’re already in the “New users” community.", .spanish: "Crea una comunidad, invita a tus amigos con su código o únete a una. Ya formas parte de la comunidad «Nuevos usuarios».", .german: "Erstelle eine Community, lade deine Freunde mit ihrem Code ein oder tritt einer bei. Du bist bereits in der Community „Neue Nutzer“.", .italian: "Crea una community, invita i tuoi amici con il suo codice o unisciti a una. Fai già parte della community «Nuovi utenti».", .portuguese: "Crie uma comunidade, convide seus amigos com o código dela ou entre em uma. Você já faz parte da comunidade “Novos usuários”."],
        "Envoie des torpilles": [.english: "Send torpilles", .spanish: "Envía torpilles", .german: "Schick Torpilles", .italian: "Invia torpille", .portuguese: "Envie torpilles"],
        "Une torpille est un défi vidéo envoyé à un membre : il doit répondre en vidéo avant la fin du délai de la communauté.": [.english: "A torpille is a video challenge sent to a member: they must reply with a video before the community’s deadline.", .spanish: "Una torpille es un reto en vídeo enviado a un miembro: debe responder en vídeo antes de que termine el plazo de la comunidad.", .german: "Eine Torpille ist eine Video-Challenge an ein Mitglied: Es muss vor Ablauf der Frist der Community per Video antworten.", .italian: "Una torpille è una sfida video inviata a un membro: deve rispondere con un video prima della scadenza della community.", .portuguese: "Uma torpille é um desafio em vídeo enviado a um membro: ele deve responder em vídeo antes do fim do prazo da comunidade."],
        "Gagne de l’XP": [.english: "Earn XP", .spanish: "Gana XP", .german: "Sammle XP", .italian: "Guadagna XP", .portuguese: "Ganhe XP"],
        "Relève les torpilles à temps pour gagner de l’XP et grimper au classement.": [.english: "Take on torpilles in time to earn XP and climb the leaderboard.", .spanish: "Responde a las torpilles a tiempo para ganar XP y subir en la clasificación.", .german: "Beantworte Torpilles rechtzeitig, um XP zu sammeln und in der Rangliste aufzusteigen.", .italian: "Rispondi alle torpille in tempo per guadagnare XP e salire in classifica.", .portuguese: "Responda às torpilles a tempo para ganhar XP e subir no ranking."],
        "Retrouve tes amis sur la carte": [.english: "Find your friends on the map", .spanish: "Encuentra a tus amigos en el mapa", .german: "Finde deine Freunde auf der Karte", .italian: "Trova i tuoi amici sulla mappa", .portuguese: "Encontre seus amigos no mapa"],
        "Partage ta position avec tes communautés, ou active le mode fantôme pour la cacher.": [.english: "Share your location with your communities, or turn on ghost mode to hide it.", .spanish: "Comparte tu ubicación con tus comunidades o activa el modo fantasma para ocultarla.", .german: "Teile deinen Standort mit deinen Communitys oder aktiviere den Geistermodus, um ihn zu verbergen.", .italian: "Condividi la tua posizione con le tue community o attiva la modalità fantasma per nasconderla.", .portuguese: "Compartilhe sua localização com suas comunidades ou ative o modo fantasma para ocultá-la."],
        "Rejoindre avec un code": [.english: "Join with a code", .spanish: "Unirse con un código", .german: "Mit einem Code beitreten", .italian: "Unisciti con un codice", .portuguese: "Entrar com um código"],
        "à l’instant": [.english: "just now", .spanish: "ahora mismo", .german: "gerade eben", .italian: "adesso", .portuguese: "agora mesmo"],
        "Tu as été invité à rejoindre une communauté.": [.english: "You’ve been invited to join a community.", .spanish: "Te han invitado a unirte a una comunidad.", .german: "Du wurdest eingeladen, einer Community beizutreten.", .italian: "Sei stato invitato a unirti a una community.", .portuguese: "Você foi convidado para entrar em uma comunidade."],
        "Connecte-toi ou crée ton compte : tu la rejoindras automatiquement.": [.english: "Sign in or create your account: you’ll join it automatically.", .spanish: "Inicia sesión o crea tu cuenta: te unirás automáticamente.", .german: "Melde dich an oder erstelle dein Konto: Du trittst automatisch bei.", .italian: "Accedi o crea il tuo account: ti unirai automaticamente.", .portuguese: "Entre ou crie sua conta: você entrará automaticamente."],
        "Répondre": [.english: "Reply", .spanish: "Responder", .german: "Antworten", .italian: "Rispondi", .portuguese: "Responder"],
        "Lire les règles EULA": [.english: "Read the EULA rules", .spanish: "Leer las reglas EULA", .german: "EULA-Regeln lesen", .italian: "Leggi le regole EULA", .portuguese: "Ler as regras EULA"],
        "J’accepte les règles EULA et la politique de confidentialité": [.english: "I accept the EULA rules and the privacy policy", .spanish: "Acepto las reglas EULA y la política de privacidad", .german: "Ich akzeptiere die EULA-Regeln und die Datenschutzerklärung", .italian: "Accetto le regole EULA e l’informativa sulla privacy", .portuguese: "Aceito as regras EULA e a política de privacidade"],
        "Accepte en une fois les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte.": [.english: "Accept the EULA rules and the privacy policy in one step to sign in or create an account.", .spanish: "Acepta en un solo paso las reglas EULA y la política de privacidad para iniciar sesión o crear una cuenta.", .german: "Akzeptiere die EULA-Regeln und die Datenschutzerklärung in einem Schritt, um dich anzumelden oder ein Konto zu erstellen.", .italian: "Accetta in un solo passaggio le regole EULA e l’informativa sulla privacy per accedere o creare un account.", .portuguese: "Aceite de uma só vez as regras EULA e a política de privacidade para entrar ou criar uma conta."],
    ]

    nonisolated private static func makePhraseCatalog() -> [AppLanguage: [String: String]] {
        [
            .english: [
                "Sexe": "Sex",
                "Homme": "Male",
                "Femme": "Female",
                "Non binaire": "Non-binary",
                "Non renseigné": "Not specified",
                "Ton adresse email est déjà vérifiée. Tu peux te connecter.": "Your email address is already verified. You can sign in.",
                "Trop de tentatives. Patiente quelques instants avant de renvoyer un email.": "Too many attempts. Wait a while before resending an email.",
                "Continuer": "Continue",
                "Avant de rejoindre Torpille": "Before joining Torpille",
                "Lis et accepte les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte.": "Read and accept the EULA rules and privacy policy to sign in or create an account.",
                "J’accepte les règles EULA": "I accept the EULA rules",
                "Lire la politique de confidentialité": "Read the privacy policy",
                "J’accepte la politique de confidentialité": "I accept the privacy policy",
                "Les deux acceptations sont obligatoires pour continuer.": "Both agreements are required to continue.",
                "Revoir mes acceptations": "Review my agreements",
                "Mot de passe oublié ?": "Forgot password?",
                "Entre ton email et ton mot de passe.": "Enter your email and password.",
                "Choisis ton email et un mot de passe d’au moins 6 caractères. Tu recevras un email pour confirmer ton adresse.": "Choose your email and a password of at least 6 characters. You will receive an email to confirm your address.",
                "Entre l’email de ton compte. Tu recevras un lien pour choisir un nouveau mot de passe.": "Enter your account email. You will receive a link to choose a new password.",
                "Créer mon compte": "Create my account",
                "Envoyer le lien": "Send the link",
                "Envoi impossible": "Couldn’t send",
                "Retirer ma réaction": "Remove my reaction",
                "Répondre": "Reply",
                "Annuler la réponse": "Cancel reply",
                "Message d’origine indisponible": "Original message unavailable",
                "Ce contenu n’est plus disponible dans la discussion.": "This content is no longer available in the discussion.",
                "Impossible de retrouver le contenu de cette notification.": "Unable to find the content of this notification.",
                "Afficher le mot de passe": "Show password",
                "Masquer le mot de passe": "Hide password",
                "Au moins 6 caractères.": "At least 6 characters.",
                "Création du compte impossible": "Couldn’t create the account",
                "Lu et accepté": "Read and accepted",
                "Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.": "Read and accept the EULA rules and privacy policy before continuing.",
                "Conditions obligatoires avant connexion ou inscription": "Required terms before signing in or registering",
                "Tu dois ouvrir puis accepter les deux documents sur cet appareil avant de continuer.": "You must open and accept both documents on this device before continuing.",
                "Accepté sur cet appareil": "Accepted on this device",
                "Ouvrir et accepter": "Open and accept",
                "Lis et accepte l’EULA et les règles de l’app avant de te connecter.": "Read and accept the EULA and app rules before signing in.",
                "Lis et accepte l’EULA et les règles de l’app avant de créer un compte.": "Read and accept the EULA and app rules before creating an account.",
                "Chargement…": "Loading...",
                "Retour": "Back",
                "Fermer": "Close",
                "Annuler": "Cancel",
                "Supprimer": "Delete",
                "Envoyer": "Send",
                "Créer": "Create",
                "Création…": "Creating...",
                "Galerie": "Gallery",
                "Accueil": "Home",
                "Communautés": "Communities",
                "Profil": "Profile",
                "Activité": "Activity",
                "Réglages": "Settings",
                "Préférences": "Preferences",
                "Préférences par communauté": "Preferences by community",
                "Choisir quand chaque communauté peut te notifier.": "Choose when each community can notify you.",
                "Activité et demandes": "Activity and requests",
                "Aucune notification": "No notifications",
                "Les nouvelles notifications reçues apparaîtront ici.": "New notifications will appear here.",
                "Tout lu": "Mark all read",
                "Les notifications sont automatiquement supprimées après deux semaines.": "Notifications are automatically deleted after two weeks.",
                "Refuser": "Decline",
                "Accepter": "Accept",
                "veut devenir ami avec toi.": "wants to become friends with you.",
                "Notifications": "Notifications",
                "Aucune communauté": "No community",
                "Rejoins ou crée une communauté pour configurer tes notifications.": "Join or create a community to configure your notifications.",
                "Choisis si chaque communauté doit te notifier pour tous les contenus ou seulement quand tu es identifié·e.": "Choose whether each community notifies you for all content or only when you are tagged.",
                "Créer une communauté": "Create a community",
                "Classement global": "Global leaderboard",
                "Dernière communauté": "Latest community",
                "Communautés épinglées": "Pinned communities",
                "Actions rapides": "Quick actions",
                "Aucune communauté pour le moment.": "No community yet.",
                "Crée ta première communauté pour commencer à jouer.": "Create your first community to start playing.",
                "Publique": "Public",
                "Privée": "Private",
                "Public": "Public",
                "Épinglée": "Pinned",
                "Communauté publique": "Public community",
                "Communauté privée": "Private community",
                "Tes communautés": "Your communities",
                "Créer une nouvelle communauté": "Create a new community",
                "Informations publiques": "Public information",
                "Ton pseudo et ta photo de profil sont visibles par les membres qui partagent une communauté avec toi.": "Your username and profile photo are visible to members who share a community with you.",
                "Pseudo": "Username",
                "Photo de profil": "Profile photo",
                "Nombre d'amis": "Number of friends",
                "Toujours public": "Always public",
                "Optionnel": "Optional",
                "Afficher ma langue": "Show my language",
                "Afficher mon classement global": "Show my global ranking",
                "Enregistrer la visibilité": "Save visibility",
                "Amis": "Friends",
                "rechercher par pseudo": "search by username",
                "Utilisateurs bloqués": "Blocked users",
                "Les utilisateurs bloqués disparaissent des communautés partagées, des fils et de la carte.": "Blocked users disappear from shared communities, feeds and the map.",
                "Aucun utilisateur bloqué.": "No blocked users.",
                "Débloquer": "Unblock",
                "Supprimer ce compte ?": "Delete this account?",
                "Cette action est définitive. Ton profil, tes préférences et tes communautés administrées seront supprimés.": "This action is final. Your profile, preferences and administered communities will be deleted.",
                "Aucun ami pour le moment.": "No friends yet.",
                "Mes amis": "My friends",
                "Le nombre d'amis est toujours visible publiquement.": "The number of friends is always publicly visible.",
                "Rechercher un pseudo": "Search a username",
                "Demande d'ami": "Friend request",
                "a accepté ta demande d'ami.": "accepted your friend request.",
                "a refusé ta demande d'ami.": "declined your friend request.",
                "Ajouter": "Add",
                "Rechercher un utilisateur": "Search for a user",
                "Profil public": "Public profile",
                "Envoyer une demande d'ami": "Send friend request",
                "Langue": "Language",
                "Filtres": "Filters",
                "Joueurs": "Players",
                "Aucun joueur": "No players",
                "Le classement sera visible dès qu'il y aura des profils à comparer.": "The leaderboard will appear once there are profiles to compare.",
                "Rejoins une ou plusieurs communautés pour filtrer le classement.": "Join one or more communities to filter the leaderboard.",
                "Classement total activé": "Total leaderboard enabled",
                "Revenir au classement total": "Return to total leaderboard",
                "Nouvelle communauté": "New community",
                "Crée un espace accueillant, règle son tempo et invite tes joueurs.": "Create a welcoming space, set its pace and invite your players.",
                "Nom": "Name",
                "Temps de réponse": "Response time",
                "Heures": "Hours",
                "Minutes": "Minutes",
                "Valide les paramètres et ouvre la communauté.": "Confirm the settings and open the community.",
                "Infos communauté": "Community info",
                "Zone dangereuse": "Danger zone",
                "Supprimer la communauté": "Delete community",
                "Politique de confidentialité": "Privacy policy",
                "Support et contact": "Support and contact",
                "Informations légales et assistance": "Legal information and support",
                "Consulte les informations sur tes données ou contacte directement Torpille.": "Review information about your data or contact Torpille directly.",
                "Suppression en cours…": "Deleting…",
                "Supprimer cette communauté ?": "Delete this community?",
                "Supprimer définitivement": "Delete permanently",
                "La communauté et tous ses contenus, enregistrés ou non, seront supprimés définitivement. Cette action est irréversible.": "The community and all its content, saved or unsaved, will be permanently deleted. This action cannot be undone.",
                "Participants": "Participants",
                "Paramètres": "Settings",
                "Admin": "Admin",
                "Signaler": "Report",
                "Signaler ce contenu": "Report this content",
                "Informations obligatoires": "Required information",
                "Informations facultatives": "Optional information",
                "Prénom": "First name",
                "Nom de famille": "Last name",
                "Ajouter ma date de naissance": "Add my date of birth",
                "Date de naissance": "Date of birth",
                "Ville de domiciliation": "City of residence",
                "Courte présentation": "Short bio",
                "Profil à compléter": "Profile incomplete",
                "Obligatoire pour créer ou rejoindre une communauté :": "Required to create or join a community:",
                "Bloquer cet utilisateur": "Block this user",
                "Bloquer cet utilisateur ?": "Block this user?",
                "Cet utilisateur sera masqué dans l'application. Pour le débloquer, va dans ton profil.": "This user will be hidden in the app. To unblock them, go to your profile.",
                "Masquer ce membre ici": "Hide this member here",
                "Retirer de la communauté": "Remove from community",
                "Bannir": "Ban",
                "Contenus enregistres": "Saved content",
                "Publier en Memories": "Publish to Memories",
                "Retirer des Memories": "Remove from Memories",
                "Aucun contenu enregistre": "No saved content",
                "Torpilles non vues": "Unseen torpilles",
                "Messages non vus": "Unread messages",
                "Écrire un message…": "Write a message...",
                "Qui veux-tu torpiller ?": "Who do you want to torpille?",
                "Choisir la cible": "Choose target",
                "Aucune torpille non vue": "No unseen torpille",
                "Raison": "Reason",
                "Contenu concerné": "Related content",
                "Ajoute un contexte si nécessaire": "Add context if needed",
                "Connectés il y a moins de 30 min": "Connected less than 30 min ago",
                "Mode fantôme": "Ghost mode",
                "Masque ta position et les autres utilisateurs sur la carte.": "Hide your location and other users on the map.",
                "Le mode fantôme est actif : ta position n'est pas partagée et aucun autre utilisateur n'apparaît sur ta carte.": "Ghost mode is active: your location is not shared and no other users appear on your map.",
                "Interprétation": "Interpretation",
                "Message vocal": "Voice message",
                "Lire": "Play",
                "Photo": "Photo",
                "Ouvrir": "Open",
                "Emoji personnalisé": "Custom emoji",
                "Retirer la photo sélectionnée": "Remove selected photo",
                "Formats recommandés : JPG ou PNG.": "Recommended formats: JPG or PNG.",
                "Bienvenue": "Welcome",
                "capitaine": "captain",
                "Réponse en": "Response in",
                "Privé": "Private",
                "Retirer de l’accueil": "Remove from home",
                "Épingler dans l’accueil": "Pin to home",
                "Ouvrir le profil": "Open profile",
                "Enregistrement en cours": "Saving",
                "Se déconnecter ?": "Sign out?",
                "Tu devras te reconnecter pour accéder à ton compte.": "You will need to sign in again to access your account.",
                "Supprimer mon compte": "Delete my account",
                "Suppression du compte en cours": "Deleting account",
                "Visibilité optionnelle": "Optional visibility",
                "Ces informations permettent aux membres de communautés partagées de t'identifier et de demander à devenir ami.": "This information lets members from shared communities identify you and ask to become friends.",
                "Tu peux masquer ta langue et ton classement global à tout moment.": "You can hide your language and global ranking at any time.",
                "Ouvre ton profil, va dans Amis, puis recherche le pseudo de la personne à ajouter.": "Open your profile, go to Friends, then search for the username to add.",
                "Ouvre le profil public de cet ami.": "Open this friend's public profile.",
                "Le pseudo, la photo de profil et le nombre d'amis sont publics. La langue et le classement ne s'affichent ici que si l'utilisateur les a rendus visibles.": "The username, profile photo and friend count are public. Language and ranking only appear here if the user made them visible.",
                "Carte des torpilleurs": "Torpilleurs map",
                "Connexion impossible": "Unable to sign in",
                "La connexion prend trop de temps. Vérifie ta connexion Internet puis réessaie.": "Sign-in is taking too long. Check your Internet connection and try again.",
                "Partager ma position maintenant": "Share my location now",
                "Partager ma position ?": "Share my location?",
                "Retirer ma position": "Remove my location",
                "Ta position est partagée uniquement après un pointage manuel, pendant 30 minutes. Aucun partage automatique.": "Your location is shared only after a manual check-in, for 30 minutes. No automatic sharing.",
                "Les membres de tes communautés pourront voir cette position sur la carte pendant 30 minutes. Ce pointage est unique : aucun renouvellement automatique. Tu peux refuser ou retirer ta position à tout moment.": "Members of your communities will see this location on the map for 30 minutes. This is a single check-in, with no automatic renewal. You can decline or remove your location at any time.",
                "La carte montre les pointages manuels des membres de tes communautés pendant 30 minutes. Pour actualiser ta position, confirme un nouveau pointage.": "The map shows community members' manual check-ins for 30 minutes. To update your location, confirm a new check-in.",
                "Toutes": "All",
                "Tu n'appartiens encore à aucune communauté.": "You do not belong to any community yet.",
                "Aucun torpilleur géolocalisé": "No geolocated torpilleur",
                "Ouvre la carte avec la localisation autorisée pour publier ta position. Les autres membres apparaîtront dès qu'ils auront aussi partagé une position.": "Open the map with location permission to publish your position. Other members will appear once they have also shared a position.",
                "La carte montre tous les torpilleurs avec qui tu partages au moins une communauté.": "The map shows every torpilleur with whom you share at least one community.",
                "La carte montre uniquement les torpilleurs de la communauté sélectionnée.": "The map only shows torpilleurs from the selected community.",
                "L'heure affichée à côté de l'icône est celle de la dernière torpille de l'utilisateur concerné.": "The time shown next to the icon is the user's latest torpille time.",
                "Choisir une communauté": "Choose a community",
                "Envoi de la torpille…": "Sending torpille...",
                "Invitation communauté": "Community invitation",
                "Patiente un instant pendant que Torpille vérifie ton invitation.": "Wait a moment while Torpille checks your invitation.",
                "Retour à la discussion": "Back to chat",
                "La page d’invitation permet de rejoindre cette communauté.": "The invitation page lets people join this community.",
                "Enregistrer": "Save",
                "Aucun participant pour le moment.": "No participants yet.",
                "OK": "OK",
                "Torpillé en attente": "Pending torpille",
                "Bloquer": "Block",
                "Ajouter comme ami": "Add as friend",
                "Signaler cet utilisateur": "Report this user",
                "Masquer ses contenus ici": "Hide this user's content here",
                "Réafficher ses contenus ici": "Show this user's content again",
                "Maintiens un contenu appuye dans la discussion pour l'enregistrer ici.": "Long-press content in the chat to save it here.",
                "Chargement du media…": "Loading media...",
                "Message texte": "Text message",
                "Image": "Image",
                "Video": "Video",
                "Contenu": "Content",
                "Photo enregistree": "Saved photo",
                "Torpille enregistree": "Saved torpille",
                "Video enregistree": "Saved video",
                "Message vocal enregistre": "Saved voice message",
                "Contenu enregistre": "Saved content",
                "Retirer": "Remove",
                "Publier": "Publish",
                "Pause": "Pause",
                "Ecouter": "Listen",
                "Tout": "All",
                "Seulement moi": "Only me",
                "Arrêter": "Stop",
                "Durée inconnue": "Unknown duration",
                "Vidéo": "Video",
                "Choisir une photo": "Choose a photo",
                "Remplacer la photo": "Replace photo",
                "Tu peux choisir dans la liste ou saisir n'importe quel emoji avec le clavier emoji iOS.": "Choose from the list or enter any emoji with the iOS emoji keyboard.",
                "Aucune nouvelle torpille": "No new torpille",
                "Torpille": "Torpille",
                "Torpilles": "Torpilles",
                "Torpille en attente": "Pending torpille",
                "Filmer la réponse": "Record the reply",
                "Relancer vers": "Send on to",
                "Deja enregistre": "Already saved",
                "Enregistrer dans la discussion": "Save in chat",
                "Date inconnue": "Unknown date",
                "Choisis un membre de cette communauté. Son pseudo et sa photo sont visibles avant l'envoi.": "Choose a member of this community. Their username and profile photo are visible before sending.",
                "Rechercher un membre": "Search a member",
                "Aucun membre ne correspond à cette recherche.": "No member matches this search.",
                "Membre de la communauté. Tu peux accepter, refuser ou passer avant l'envoi.": "Community member. You can accept, decline, or skip before sending.",
                "Passer / choisir un autre membre": "Skip / choose another member",
                "Refuser et annuler": "Decline and cancel",
                "Tu vas connecter cette vidéo à ce membre de la communauté. Aucun envoi anonyme n'est possible.": "You are about to connect this video to this community member. Anonymous sending is not possible.",
                "Les signalements sont examinés rapidement. Les contenus abusifs peuvent être mis en quarantaine, supprimés et entraîner une suspension.": "Reports are reviewed quickly. Abusive content may be quarantined, removed, and lead to suspension.",
                "Les contenus sont automatiquement supprimés après 14 jours, sauf s'ils sont enregistrés dans les contenus enregistrés de la communauté.": "Content is automatically deleted after 14 days unless it has been saved in the community's saved content.",
                "J'accepte l'EULA et les règles de Torpille": "I accept Torpille's EULA and rules",
                "En utilisant Torpille, j'accepte les conditions d'utilisation et reconnais la tolérance zéro pour les contenus sexuels explicites, le harcèlement, les menaces, la haine, le spam et les utilisateurs abusifs. Les contenus signalés peuvent être filtrés, masqués, mis en quarantaine ou supprimés, et les comptes fautifs suspendus ou exclus sous 24 h après examen.": "By using Torpille, I accept the terms of use and acknowledge zero tolerance for explicit sexual content, harassment, threats, hate, spam, and abusive users. Reported content may be filtered, hidden, quarantined, or removed, and offending accounts suspended or excluded within 24 hours after review.",
                "Consulter l'EULA et les règles de modération": "Read the EULA and moderation rules",
                "Tolérance zéro": "Zero tolerance",
                "Torpille n'autorise aucun contenu répréhensible ni comportement abusif. Sont notamment interdits : les contenus sexuels explicites, l'exploitation de mineurs, le harcèlement, les menaces, les discours haineux, la violence, l'usurpation d'identité, le spam et toute utilisation illégale.": "Torpille does not allow objectionable content or abusive behavior. Prohibited material includes explicit sexual content, child exploitation, harassment, threats, hate speech, violence, impersonation, spam, and any illegal use.",
                "Tu dois respecter les autres utilisateurs. Tu peux signaler un contenu ou un compte et bloquer immédiatement un utilisateur. Les signalements sont examinés rapidement ; les contenus concernés peuvent être filtrés, masqués, mis en quarantaine ou supprimés.": "You must respect other users. You can report content or an account and immediately block a user. Reports are reviewed promptly; affected content may be filtered, hidden, quarantined, or removed.",
                "Tout utilisateur qui enfreint ces règles peut voir son contenu supprimé et son compte suspendu ou définitivement exclu. Torpille applique cette politique sans exception aux contenus répréhensibles et aux utilisateurs abusifs.": "Any user who breaks these rules may have their content removed and their account suspended or permanently banned. Torpille enforces this policy without exception for objectionable content and abusive users.",
                "En activant l'acceptation sur l'écran précédent puis en continuant, tu confirmes avoir lu et accepté cet EULA et ces règles de modération.": "By enabling acceptance on the previous screen and continuing, you confirm that you have read and accepted this EULA and these moderation rules.",
                "Retour à la connexion": "Back to sign in",
                "Configuration Firebase requise": "Firebase configuration required",
                "Ajoute le fichier GoogleService-Info.plist iOS dans le groupe Resources du projet Xcode, puis relance l'application.": "Add the iOS GoogleService-Info.plist file to the Xcode project's Resources group, then relaunch the app.",
                "Le projet source peut s'ouvrir immédiatement dans Xcode, mais les fonctions Firebase ne démarreront qu'après l'ajout de ce fichier.": "The source project can open in Xcode immediately, but Firebase features will only start after this file is added.",
                "Utilisateur": "User"
            ],
            .spanish: [
                "Sexe": "Sexo",
                "Homme": "Hombre",
                "Femme": "Mujer",
                "Non binaire": "No binario",
                "Non renseigné": "Sin especificar",
                "Ton adresse email est déjà vérifiée. Tu peux te connecter.": "Tu dirección de correo ya está verificada. Puedes iniciar sesión.",
                "Trop de tentatives. Patiente quelques instants avant de renvoyer un email.": "Demasiados intentos. Espera un momento antes de reenviar un correo.",
                "Continuer": "Continuar",
                "Avant de rejoindre Torpille": "Antes de unirte a Torpille",
                "Lis et accepte les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte.": "Lee y acepta las reglas EULA y la política de privacidad para iniciar sesión o crear una cuenta.",
                "J’accepte les règles EULA": "Acepto las reglas EULA",
                "Lire la politique de confidentialité": "Leer la política de privacidad",
                "J’accepte la politique de confidentialité": "Acepto la política de privacidad",
                "Les deux acceptations sont obligatoires pour continuer.": "Debes aceptar ambos documentos para continuar.",
                "Revoir mes acceptations": "Revisar mis aceptaciones",
                "Mot de passe oublié ?": "¿Olvidaste tu contraseña?",
                "Entre ton email et ton mot de passe.": "Introduce tu email y tu contraseña.",
                "Choisis ton email et un mot de passe d’au moins 6 caractères. Tu recevras un email pour confirmer ton adresse.": "Elige tu email y una contraseña de al menos 6 caracteres. Recibirás un email para confirmar tu dirección.",
                "Entre l’email de ton compte. Tu recevras un lien pour choisir un nouveau mot de passe.": "Introduce el email de tu cuenta. Recibirás un enlace para elegir una nueva contraseña.",
                "Créer mon compte": "Crear mi cuenta",
                "Envoyer le lien": "Enviar el enlace",
                "Envoi impossible": "No se pudo enviar",
                "Connexion impossible": "No se pudo iniciar sesión",
                "Retirer ma réaction": "Quitar mi reacción",
                "Répondre": "Responder",
                "Annuler la réponse": "Cancelar respuesta",
                "Message d’origine indisponible": "Mensaje original no disponible",
                "Ce contenu n’est plus disponible dans la discussion.": "Este contenido ya no está disponible en la conversación.",
                "Impossible de retrouver le contenu de cette notification.": "No se pudo encontrar el contenido de esta notificación.",
                "Afficher le mot de passe": "Mostrar contraseña",
                "Masquer le mot de passe": "Ocultar contraseña",
                "Au moins 6 caractères.": "Al menos 6 caracteres.",
                "Création du compte impossible": "No se pudo crear la cuenta",
                "Lu et accepté": "Leído y aceptado",
                "Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.": "Lee y acepta las reglas EULA y la política de privacidad antes de continuar.",
                "Conditions obligatoires avant connexion ou inscription": "Condiciones obligatorias antes de iniciar sesión o registrarte",
                "Tu dois ouvrir puis accepter les deux documents sur cet appareil avant de continuer.": "Debes abrir y aceptar ambos documentos en este dispositivo antes de continuar.",
                "Accepté sur cet appareil": "Aceptado en este dispositivo",
                "Ouvrir et accepter": "Abrir y aceptar",
                "Lis et accepte l’EULA et les règles de l’app avant de te connecter.": "Lee y acepta el EULA y las reglas de la app antes de iniciar sesión.",
                "Lis et accepte l’EULA et les règles de l’app avant de créer un compte.": "Lee y acepta el EULA y las reglas de la app antes de crear una cuenta.",
                "Chargement…": "Cargando...",
                "Retour": "Volver",
                "Fermer": "Cerrar",
                "Annuler": "Cancelar",
                "Supprimer": "Eliminar",
                "Envoyer": "Enviar",
                "Créer": "Crear",
                "Création…": "Creando...",
                "Accueil": "Inicio",
                "Communautés": "Comunidades",
                "Profil": "Perfil",
                "Activité": "Actividad",
                "Réglages": "Ajustes",
                "Préférences": "Preferencias",
                "Notifications": "Notificaciones",
                "Les notifications sont automatiquement supprimées après deux semaines.": "Las notificaciones se eliminan automáticamente después de dos semanas.",
                "Aucune communauté": "Ninguna comunidad",
                "Rejoins ou crée une communauté pour configurer tes notifications.": "Únete o crea una comunidad para configurar tus notificaciones.",
                "Choisis si chaque communauté doit te notifier pour tous les contenus ou seulement quand tu es identifié·e.": "Elige si cada comunidad debe notificarte todo el contenido o solo cuando te etiqueten.",
                "Créer une communauté": "Crear una comunidad",
                "Classement global": "Clasificación global",
                "Dernière communauté": "Última comunidad",
                "Communautés épinglées": "Comunidades fijadas",
                "Actions rapides": "Acciones rápidas",
                "Aucune communauté pour le moment.": "Aún no hay comunidades.",
                "Crée ta première communauté pour commencer à jouer.": "Crea tu primera comunidad para empezar a jugar.",
                "Publique": "Pública",
                "Privée": "Privada",
                "Public": "Pública",
                "Privé": "Privada",
                "Épinglée": "Fijada",
                "Communauté publique": "Comunidad pública",
                "Communauté privée": "Comunidad privada",
                "Tes communautés": "Tus comunidades",
                "Informations publiques": "Información pública",
                "Pseudo": "Apodo",
                "Photo de profil": "Foto de perfil",
                "Nombre d'amis": "Número de amigos",
                "Toujours public": "Siempre público",
                "Optionnel": "Opcional",
                "Afficher ma langue": "Mostrar mi idioma",
                "Afficher mon classement global": "Mostrar mi clasificación global",
                "Enregistrer la visibilité": "Guardar visibilidad",
                "Amis": "Amigos",
                "rechercher par pseudo": "buscar por apodo",
                "Utilisateurs bloqués": "Usuarios bloqueados",
                "Les utilisateurs bloqués disparaissent des communautés partagées, des fils et de la carte.": "Los usuarios bloqueados desaparecen de las comunidades compartidas, los hilos y el mapa.",
                "Aucun utilisateur bloqué.": "No hay usuarios bloqueados.",
                "Débloquer": "Desbloquear",
                "Se déconnecter ?": "¿Cerrar sesión?",
                "Tu devras te reconnecter pour accéder à ton compte.": "Tendrás que volver a iniciar sesión para acceder a tu cuenta.",
                "Supprimer ce compte ?": "¿Eliminar esta cuenta?",
                "Cette action est définitive. Ton profil, tes préférences et tes communautés administrées seront supprimés.": "Esta acción es definitiva. Se eliminarán tu perfil, tus preferencias y las comunidades que administras.",
                "Aucun ami pour le moment.": "Aún no hay amigos.",
                "Mes amis": "Mis amigos",
                "Le nombre d'amis est toujours visible publiquement.": "El número de amigos siempre es público.",
                "Rechercher un pseudo": "Buscar un apodo",
                "Ajouter": "Añadir",
                "Rechercher un utilisateur": "Buscar un usuario",
                "Profil public": "Perfil público",
                "Envoyer une demande d'ami": "Enviar solicitud de amistad",
                "Langue": "Idioma",
                "Filtres": "Filtros",
                "Joueurs": "Jugadores",
                "Aucun joueur": "Ningún jugador",
                "Le classement sera visible dès qu'il y aura des profils à comparer.": "La clasificación aparecerá cuando haya perfiles para comparar.",
                "Rejoins une ou plusieurs communautés pour filtrer le classement.": "Únete a una o varias comunidades para filtrar la clasificación.",
                "Classement total activé": "Clasificación total activada",
                "Revenir au classement total": "Volver a la clasificación total",
                "Nouvelle communauté": "Nueva comunidad",
                "Crée un espace accueillant, règle son tempo et invite tes joueurs.": "Crea un espacio acogedor, ajusta su ritmo e invita a tus jugadores.",
                "Nom": "Nombre",
                "Temps de réponse": "Tiempo de respuesta",
                "Heures": "Horas",
                "Minutes": "Minutos",
                "Valide les paramètres et ouvre la communauté.": "Valida los ajustes y abre la comunidad.",
                "Infos communauté": "Info de comunidad",
                "Zone dangereuse": "Zona peligrosa",
                "Supprimer la communauté": "Eliminar la comunidad",
                "Politique de confidentialité": "Política de privacidad",
                "Support et contact": "Soporte y contacto",
                "Informations légales et assistance": "Información legal y asistencia",
                "Consulte les informations sur tes données ou contacte directement Torpille.": "Consulta la información sobre tus datos o contacta directamente con Torpille.",
                "Suppression en cours…": "Eliminando…",
                "Supprimer cette communauté ?": "¿Eliminar esta comunidad?",
                "Supprimer définitivement": "Eliminar permanentemente",
                "La communauté et tous ses contenus, enregistrés ou non, seront supprimés définitivement. Cette action est irréversible.": "La comunidad y todo su contenido, guardado o no, se eliminarán permanentemente. Esta acción no se puede deshacer.",
                "Participants": "Participantes",
                "Paramètres": "Ajustes",
                "Admin": "Admin",
                "Signaler": "Reportar",
                "Signaler ce contenu": "Reportar este contenido",
                "Informations obligatoires": "Información obligatoria",
                "Informations facultatives": "Información opcional",
                "Prénom": "Nombre",
                "Nom de famille": "Apellido",
                "Ajouter ma date de naissance": "Añadir mi fecha de nacimiento",
                "Date de naissance": "Fecha de nacimiento",
                "Ville de domiciliation": "Ciudad de residencia",
                "Courte présentation": "Breve presentación",
                "Profil à compléter": "Perfil incompleto",
                "Obligatoire pour créer ou rejoindre une communauté :": "Obligatorio para crear o unirse a una comunidad:",
                "Bloquer": "Bloquear",
                "Bloquer cet utilisateur": "Bloquear este usuario",
                "Masquer ce membre ici": "Ocultar este miembro aquí",
                "Retirer de la communauté": "Eliminar de la comunidad",
                "Bannir": "Expulsar",
                "Contenus enregistres": "Contenidos guardados",
                "Publier en Memories": "Publicar en Memories",
                "Retirer des Memories": "Quitar de Memories",
                "Aucun contenu enregistre": "No hay contenido guardado",
                "Torpilles non vues": "Torpilles no vistas",
                "Messages non vus": "Mensajes no leídos",
                "Écrire un message…": "Escribir un mensaje...",
                "Qui veux-tu torpiller ?": "¿A quién quieres torpillear?",
                "Choisir la cible": "Elegir objetivo",
                "Aucune torpille non vue": "Ninguna torpille no vista",
                "Raison": "Motivo",
                "Contenu concerné": "Contenido afectado",
                "Ajoute un contexte si nécessaire": "Añade contexto si hace falta",
                "Connectés il y a moins de 30 min": "Conectados hace menos de 30 min",
                "Mode fantôme": "Modo fantasma",
                "Masque ta position et les autres utilisateurs sur la carte.": "Oculta tu ubicación y a los demás usuarios del mapa.",
                "Le mode fantôme est actif : ta position n'est pas partagée et aucun autre utilisateur n'apparaît sur ta carte.": "El modo fantasma está activo: tu ubicación no se comparte y ningún otro usuario aparece en tu mapa.",
                "Interprétation": "Interpretación",
                "Message vocal": "Mensaje de voz",
                "Carte des torpilleurs": "Mapa de torpilleurs",
                "Toutes": "Todas",
                "Aucun torpilleur géolocalisé": "Ningún torpilleur geolocalizado",
                "Retour à la discussion": "Volver al chat",
                "Aucun participant pour le moment.": "Aún no hay participantes.",
                "OK": "OK",
                "Torpillé en attente": "Torpille pendiente",
                "Maintiens un contenu appuye dans la discussion pour l'enregistrer ici.": "Mantén pulsado un contenido en el chat para guardarlo aquí.",
                "Message texte": "Mensaje de texto",
                "Image": "Imagen",
                "Video": "Vídeo",
                "Contenu": "Contenido",
                "Retirer": "Quitar",
                "Publier": "Publicar",
                "Pause": "Pausa",
                "Ecouter": "Escuchar",
                "Tout": "Todo",
                "Seulement moi": "Solo yo",
                "Lire": "Reproducir",
                "Arrêter": "Detener",
                "Durée inconnue": "Duración desconocida",
                "Vidéo": "Vídeo",
                "Photo": "Foto",
                "Ouvrir": "Abrir",
                "Emoji personnalisé": "Emoji personalizado",
                "Choisir une photo": "Elegir una foto",
                "Remplacer la photo": "Reemplazar la foto",
                "Tu peux choisir dans la liste ou saisir n'importe quel emoji avec le clavier emoji iOS.": "Puedes elegir en la lista o escribir cualquier emoji con el teclado emoji de iOS.",
                "Aucune nouvelle torpille": "Ninguna torpille nueva",
                "Torpille": "Torpille",
                "Torpilles": "Torpilles",
                "Torpille en attente": "Torpille pendiente",
                "Filmer la réponse": "Grabar la respuesta",
                "Relancer vers": "Reenviar a",
                "Deja enregistre": "Ya guardado",
                "Enregistrer dans la discussion": "Guardar en el chat",
                "Date inconnue": "Fecha desconocida",
                "Choisis un membre de cette communauté. Son pseudo et sa photo sont visibles avant l'envoi.": "Elige un miembro de esta comunidad. Su apodo y foto de perfil son visibles antes del envío.",
                "Rechercher un membre": "Buscar un miembro",
                "Aucun membre ne correspond à cette recherche.": "Ningún miembro coincide con esta búsqueda.",
                "Membre de la communauté. Tu peux accepter, refuser ou passer avant l'envoi.": "Miembro de la comunidad. Puedes aceptar, rechazar o pasar antes de enviar.",
                "Passer / choisir un autre membre": "Pasar / elegir otro miembro",
                "Refuser et annuler": "Rechazar y cancelar",
                "Tu vas connecter cette vidéo à ce membre de la communauté. Aucun envoi anonyme n'est possible.": "Vas a conectar este vídeo con este miembro de la comunidad. No es posible enviarlo de forma anónima.",
                "Les signalements sont examinés rapidement. Les contenus abusifs peuvent être mis en quarantaine, supprimés et entraîner une suspension.": "Los reportes se revisan rápidamente. El contenido abusivo puede ponerse en cuarentena, eliminarse y provocar una suspensión.",
                "Les contenus sont automatiquement supprimés après 14 jours, sauf s'ils sont enregistrés dans les contenus enregistrés de la communauté.": "Los contenidos se eliminan automáticamente después de 14 días salvo que estén guardados en los contenidos guardados de la comunidad.",
                "J'accepte l'EULA et les règles de Torpille": "Acepto las reglas EULA y la política de privacidad",
                "En utilisant Torpille, j'accepte les conditions d'utilisation et reconnais la tolérance zéro pour les contenus sexuels explicites, le harcèlement, les menaces, la haine, le spam et les utilisateurs abusifs. Les contenus signalés peuvent être filtrés, masqués, mis en quarantaine ou supprimés, et les comptes fautifs suspendus ou exclus sous 24 h après examen.": "Al usar Torpille, acepto las condiciones de uso y reconozco la tolerancia cero con contenido sexual explícito, acoso, amenazas, odio, spam y usuarios abusivos. El contenido reportado puede filtrarse, ocultarse, ponerse en cuarentena o eliminarse, y las cuentas infractoras pueden suspenderse o excluirse en 24 h tras la revisión.",
                "Consulter l'EULA et les règles de modération": "Consultar el EULA y las reglas de moderación",
                "Tolérance zéro": "Tolerancia cero",
                "Torpille n'autorise aucun contenu répréhensible ni comportement abusif. Sont notamment interdits : les contenus sexuels explicites, l'exploitation de mineurs, le harcèlement, les menaces, les discours haineux, la violence, l'usurpation d'identité, le spam et toute utilisation illégale.": "Torpille no permite contenido objetable ni conductas abusivas. Se prohíben, entre otros, el contenido sexual explícito, la explotación infantil, el acoso, las amenazas, el odio, la violencia, la suplantación, el spam y cualquier uso ilegal.",
                "Tu dois respecter les autres utilisateurs. Tu peux signaler un contenu ou un compte et bloquer immédiatement un utilisateur. Les signalements sont examinés rapidement ; les contenus concernés peuvent être filtrés, masqués, mis en quarantaine ou supprimés.": "Debes respetar a los demás usuarios. Puedes denunciar contenido o una cuenta y bloquear inmediatamente a un usuario. Las denuncias se revisan rápidamente; el contenido puede filtrarse, ocultarse, ponerse en cuarentena o eliminarse.",
                "Tout utilisateur qui enfreint ces règles peut voir son contenu supprimé et son compte suspendu ou définitivement exclu. Torpille applique cette politique sans exception aux contenus répréhensibles et aux utilisateurs abusifs.": "Cualquier usuario que infrinja estas reglas puede ver su contenido eliminado y su cuenta suspendida o expulsada permanentemente. Torpille aplica esta política sin excepciones al contenido objetable y a los usuarios abusivos.",
                "En activant l'acceptation sur l'écran précédent puis en continuant, tu confirmes avoir lu et accepté cet EULA et ces règles de modération.": "Al activar la aceptación en la pantalla anterior y continuar, confirmas que has leído y aceptado este EULA y estas reglas de moderación.",
                "Retour à la connexion": "Volver al inicio de sesión",
                "Configuration Firebase requise": "Configuración de Firebase requerida",
                "Ajoute le fichier GoogleService-Info.plist iOS dans le groupe Resources du projet Xcode, puis relance l'application.": "Añade el archivo iOS GoogleService-Info.plist al grupo Resources del proyecto Xcode y reinicia la app.",
                "Le projet source peut s'ouvrir immédiatement dans Xcode, mais les fonctions Firebase ne démarreront qu'après l'ajout de ce fichier.": "El proyecto fuente puede abrirse inmediatamente en Xcode, pero las funciones de Firebase no arrancarán hasta añadir este archivo.",
                "Utilisateur": "Usuario"
            ],
            .german: [
                "Sexe": "Geschlecht",
                "Homme": "Mann",
                "Femme": "Frau",
                "Non binaire": "Nichtbinär",
                "Non renseigné": "Keine Angabe",
                "Ton adresse email est déjà vérifiée. Tu peux te connecter.": "Deine E-Mail-Adresse ist bereits bestätigt. Du kannst dich anmelden.",
                "Trop de tentatives. Patiente quelques instants avant de renvoyer un email.": "Zu viele Versuche. Warte etwas, bevor du erneut eine E-Mail anforderst.",
                "Continuer": "Weiter",
                "Avant de rejoindre Torpille": "Bevor du Torpille beitrittst",
                "Lis et accepte les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte.": "Lies und akzeptiere die EULA-Regeln und die Datenschutzerklärung, um dich anzumelden oder ein Konto zu erstellen.",
                "J’accepte les règles EULA": "Ich akzeptiere die EULA-Regeln",
                "Lire la politique de confidentialité": "Datenschutzerklärung lesen",
                "J’accepte la politique de confidentialité": "Ich akzeptiere die Datenschutzerklärung",
                "Les deux acceptations sont obligatoires pour continuer.": "Beide Zustimmungen sind erforderlich, um fortzufahren.",
                "Revoir mes acceptations": "Meine Zustimmungen prüfen",
                "Mot de passe oublié ?": "Passwort vergessen?",
                "Entre ton email et ton mot de passe.": "Gib deine E-Mail-Adresse und dein Passwort ein.",
                "Choisis ton email et un mot de passe d’au moins 6 caractères. Tu recevras un email pour confirmer ton adresse.": "Wähle deine E-Mail-Adresse und ein Passwort mit mindestens 6 Zeichen. Du erhältst eine E-Mail, um deine Adresse zu bestätigen.",
                "Entre l’email de ton compte. Tu recevras un lien pour choisir un nouveau mot de passe.": "Gib die E-Mail-Adresse deines Kontos ein. Du erhältst einen Link, um ein neues Passwort festzulegen.",
                "Créer mon compte": "Mein Konto erstellen",
                "Envoyer le lien": "Link senden",
                "Envoi impossible": "Senden nicht möglich",
                "Connexion impossible": "Anmeldung nicht möglich",
                "Retirer ma réaction": "Meine Reaktion entfernen",
                "Répondre": "Antworten",
                "Annuler la réponse": "Antwort abbrechen",
                "Message d’origine indisponible": "Ursprüngliche Nachricht nicht verfügbar",
                "Ce contenu n’est plus disponible dans la discussion.": "Dieser Inhalt ist in der Diskussion nicht mehr verfügbar.",
                "Impossible de retrouver le contenu de cette notification.": "Der Inhalt dieser Benachrichtigung konnte nicht gefunden werden.",
                "Afficher le mot de passe": "Passwort anzeigen",
                "Masquer le mot de passe": "Passwort verbergen",
                "Au moins 6 caractères.": "Mindestens 6 Zeichen.",
                "Retour": "Zurück",
                "Création du compte impossible": "Konto konnte nicht erstellt werden",
                "Lu et accepté": "Gelesen und akzeptiert",
                "Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.": "Lies und akzeptiere die EULA-Regeln und die Datenschutzerklärung, bevor du fortfährst.",
                "Politique de confidentialité": "Datenschutzerklärung",
                "Support et contact": "Support und Kontakt",
                "Informations légales et assistance": "Rechtliche Informationen und Hilfe",
                "Consulte les informations sur tes données ou contacte directement Torpille.": "Informiere dich über deine Daten oder kontaktiere Torpille direkt.",
                "Zone dangereuse": "Gefahrenbereich",
                "Supprimer la communauté": "Community löschen",
                "Suppression en cours…": "Wird gelöscht…",
                "Supprimer cette communauté ?": "Diese Community löschen?",
                "Supprimer définitivement": "Endgültig löschen",
                "La communauté et tous ses contenus, enregistrés ou non, seront supprimés définitivement. Cette action est irréversible.": "Die Community und alle gespeicherten oder nicht gespeicherten Inhalte werden endgültig gelöscht. Dies kann nicht rückgängig gemacht werden.",
                "Conditions obligatoires avant connexion ou inscription": "Pflichtbedingungen vor Anmeldung oder Registrierung",
                "Tu dois ouvrir puis accepter les deux documents sur cet appareil avant de continuer.": "Du musst beide Dokumente auf diesem Gerät öffnen und akzeptieren, bevor du fortfährst.",
                "Accepté sur cet appareil": "Auf diesem Gerät akzeptiert",
                "Ouvrir et accepter": "Öffnen und akzeptieren",
                "Lis et accepte l’EULA et les règles de l’app avant de te connecter.": "Lies und akzeptiere die EULA und App-Regeln vor der Anmeldung.",
                "Lis et accepte l’EULA et les règles de l’app avant de créer un compte.": "Lies und akzeptiere die EULA und App-Regeln, bevor du ein Konto erstellst.",
                "Annuler": "Abbrechen",
                "Aucune communauté": "Keine Community",
                "Carte des torpilleurs": "Torpilleurs-Karte",
                "Toutes": "Alle",
                "Tu n'appartiens encore à aucune communauté.": "Du gehörst noch keiner Community an.",
                "Connectés il y a moins de 30 min": "Vor weniger als 30 Minuten aktiv",
                "Mode fantôme": "Geistermodus",
                "Masque ta position et les autres utilisateurs sur la carte.": "Blendet deinen Standort und andere Nutzer auf der Karte aus.",
                "Interprétation": "Erläuterung",
                "Le mode fantôme est actif : ta position n'est pas partagée et aucun autre utilisateur n'apparaît sur ta carte.": "Der Geistermodus ist aktiv: Dein Standort wird nicht geteilt und andere Nutzer erscheinen nicht auf deiner Karte.",
                "La carte montre tous les torpilleurs avec qui tu partages au moins une communauté.": "Die Karte zeigt alle Torpilleurs, mit denen du mindestens eine Community teilst.",
                "La carte montre uniquement les torpilleurs de la communauté sélectionnée.": "Die Karte zeigt nur die Torpilleurs der ausgewählten Community.",
                "L'heure affichée à côté de l'icône est celle de la dernière torpille de l'utilisateur concerné.": "Die Uhrzeit neben dem Symbol zeigt die letzte Torpille des jeweiligen Nutzers.",
                "Choisir une communauté": "Community auswählen",
                "Envoi de la torpille…": "Torpille wird gesendet…"
            ],
            .italian: [
                "Sexe": "Sesso",
                "Homme": "Uomo",
                "Femme": "Donna",
                "Non binaire": "Non binario",
                "Non renseigné": "Non specificato",
                "Ton adresse email est déjà vérifiée. Tu peux te connecter.": "Il tuo indirizzo email è già verificato. Puoi accedere.",
                "Trop de tentatives. Patiente quelques instants avant de renvoyer un email.": "Troppi tentativi. Attendi un po’ prima di inviare di nuovo un’email.",
                "Continuer": "Continua",
                "Avant de rejoindre Torpille": "Prima di entrare in Torpille",
                "Lis et accepte les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte.": "Leggi e accetta le regole EULA e l’informativa sulla privacy per accedere o creare un account.",
                "J’accepte les règles EULA": "Accetto le regole EULA",
                "Lire la politique de confidentialité": "Leggi l’informativa sulla privacy",
                "J’accepte la politique de confidentialité": "Accetto l’informativa sulla privacy",
                "Les deux acceptations sont obligatoires pour continuer.": "Entrambe le accettazioni sono obbligatorie per continuare.",
                "Revoir mes acceptations": "Rivedi le mie accettazioni",
                "Mot de passe oublié ?": "Password dimenticata?",
                "Entre ton email et ton mot de passe.": "Inserisci la tua email e la tua password.",
                "Choisis ton email et un mot de passe d’au moins 6 caractères. Tu recevras un email pour confirmer ton adresse.": "Scegli la tua email e una password di almeno 6 caratteri. Riceverai un’email per confermare il tuo indirizzo.",
                "Entre l’email de ton compte. Tu recevras un lien pour choisir un nouveau mot de passe.": "Inserisci l’email del tuo account. Riceverai un link per scegliere una nuova password.",
                "Créer mon compte": "Crea il mio account",
                "Envoyer le lien": "Invia il link",
                "Envoi impossible": "Invio non riuscito",
                "Connexion impossible": "Accesso non riuscito",
                "Retirer ma réaction": "Rimuovi la mia reazione",
                "Répondre": "Rispondi",
                "Annuler la réponse": "Annulla risposta",
                "Message d’origine indisponible": "Messaggio originale non disponibile",
                "Ce contenu n’est plus disponible dans la discussion.": "Questo contenuto non è più disponibile nella conversazione.",
                "Impossible de retrouver le contenu de cette notification.": "Impossibile trovare il contenuto di questa notifica.",
                "Afficher le mot de passe": "Mostra password",
                "Masquer le mot de passe": "Nascondi password",
                "Au moins 6 caractères.": "Almeno 6 caratteri.",
                "Retour": "Indietro",
                "Création du compte impossible": "Impossibile creare l’account",
                "Lu et accepté": "Letto e accettato",
                "Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.": "Leggi e accetta le regole EULA e l’informativa sulla privacy prima di continuare.",
                "Politique de confidentialité": "Informativa sulla privacy",
                "Support et contact": "Assistenza e contatti",
                "Informations légales et assistance": "Informazioni legali e assistenza",
                "Consulte les informations sur tes données ou contacte directement Torpille.": "Consulta le informazioni sui tuoi dati o contatta direttamente Torpille.",
                "Zone dangereuse": "Zona pericolosa",
                "Supprimer la communauté": "Elimina la comunità",
                "Suppression en cours…": "Eliminazione…",
                "Supprimer cette communauté ?": "Eliminare questa comunità?",
                "Supprimer définitivement": "Elimina definitivamente",
                "La communauté et tous ses contenus, enregistrés ou non, seront supprimés définitivement. Cette action est irréversible.": "La comunità e tutti i contenuti, salvati o meno, verranno eliminati definitivamente. Questa azione non può essere annullata.",
                "Conditions obligatoires avant connexion ou inscription": "Condizioni obbligatorie prima dell’accesso o della registrazione",
                "Tu dois ouvrir puis accepter les deux documents sur cet appareil avant de continuer.": "Devi aprire e accettare entrambi i documenti su questo dispositivo prima di continuare.",
                "Accepté sur cet appareil": "Accettato su questo dispositivo",
                "Ouvrir et accepter": "Apri e accetta",
                "Lis et accepte l’EULA et les règles de l’app avant de te connecter.": "Leggi e accetta l’EULA e le regole dell’app prima di accedere.",
                "Lis et accepte l’EULA et les règles de l’app avant de créer un compte.": "Leggi e accetta l’EULA e le regole dell’app prima di creare un account.",
                "Annuler": "Annulla",
                "Aucune communauté": "Nessuna community",
                "Carte des torpilleurs": "Mappa dei torpilleurs",
                "Toutes": "Tutte",
                "Tu n'appartiens encore à aucune communauté.": "Non appartieni ancora a nessuna community.",
                "Connectés il y a moins de 30 min": "Attivi meno di 30 minuti fa",
                "Mode fantôme": "Modalità fantasma",
                "Masque ta position et les autres utilisateurs sur la carte.": "Nasconde la tua posizione e gli altri utenti sulla mappa.",
                "Interprétation": "Spiegazione",
                "Le mode fantôme est actif : ta position n'est pas partagée et aucun autre utilisateur n'apparaît sur ta carte.": "La modalità fantasma è attiva: la tua posizione non viene condivisa e nessun altro utente appare sulla mappa.",
                "La carte montre tous les torpilleurs avec qui tu partages au moins une communauté.": "La mappa mostra tutti i torpilleurs con cui condividi almeno una community.",
                "La carte montre uniquement les torpilleurs de la communauté sélectionnée.": "La mappa mostra solo i torpilleurs della community selezionata.",
                "L'heure affichée à côté de l'icône est celle de la dernière torpille de l'utilisateur concerné.": "L'ora accanto all'icona indica l'ultima torpille dell'utente.",
                "Choisir une communauté": "Scegli una community",
                "Envoi de la torpille…": "Invio della torpille…"
            ],
            .portuguese: [
                "Sexe": "Sexo",
                "Homme": "Homem",
                "Femme": "Mulher",
                "Non binaire": "Não binário",
                "Non renseigné": "Não informado",
                "Ton adresse email est déjà vérifiée. Tu peux te connecter.": "Seu endereço de email já foi verificado. Você pode entrar.",
                "Trop de tentatives. Patiente quelques instants avant de renvoyer un email.": "Muitas tentativas. Aguarde um pouco antes de reenviar um email.",
                "Continuer": "Continuar",
                "Avant de rejoindre Torpille": "Antes de entrar no Torpille",
                "Lis et accepte les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte.": "Leia e aceite as regras EULA e a política de privacidade para entrar ou criar uma conta.",
                "J’accepte les règles EULA": "Aceito as regras EULA",
                "Lire la politique de confidentialité": "Ler a política de privacidade",
                "J’accepte la politique de confidentialité": "Aceito a política de privacidade",
                "Les deux acceptations sont obligatoires pour continuer.": "É necessário aceitar os dois documentos para continuar.",
                "Revoir mes acceptations": "Rever minhas aceitações",
                "Mot de passe oublié ?": "Esqueceu a senha?",
                "Entre ton email et ton mot de passe.": "Digite seu email e sua senha.",
                "Choisis ton email et un mot de passe d’au moins 6 caractères. Tu recevras un email pour confirmer ton adresse.": "Escolha seu email e uma senha com pelo menos 6 caracteres. Você receberá um email para confirmar seu endereço.",
                "Entre l’email de ton compte. Tu recevras un lien pour choisir un nouveau mot de passe.": "Digite o email da sua conta. Você receberá um link para escolher uma nova senha.",
                "Créer mon compte": "Criar minha conta",
                "Envoyer le lien": "Enviar o link",
                "Envoi impossible": "Não foi possível enviar",
                "Connexion impossible": "Não foi possível entrar",
                "Retirer ma réaction": "Remover minha reação",
                "Répondre": "Responder",
                "Annuler la réponse": "Cancelar resposta",
                "Message d’origine indisponible": "Mensagem original indisponível",
                "Ce contenu n’est plus disponible dans la discussion.": "Este conteúdo não está mais disponível na conversa.",
                "Impossible de retrouver le contenu de cette notification.": "Não foi possível encontrar o conteúdo desta notificação.",
                "Afficher le mot de passe": "Mostrar senha",
                "Masquer le mot de passe": "Ocultar senha",
                "Au moins 6 caractères.": "Pelo menos 6 caracteres.",
                "Retour": "Voltar",
                "Création du compte impossible": "Não foi possível criar a conta",
                "Lu et accepté": "Lido e aceito",
                "Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.": "Leia e aceite as regras EULA e a política de privacidade antes de continuar.",
                "Politique de confidentialité": "Política de privacidade",
                "Support et contact": "Suporte e contato",
                "Informations légales et assistance": "Informações legais e suporte",
                "Consulte les informations sur tes données ou contacte directement Torpille.": "Consulte as informações sobre seus dados ou entre em contato diretamente com o Torpille.",
                "Zone dangereuse": "Zona de perigo",
                "Supprimer la communauté": "Excluir a comunidade",
                "Suppression en cours…": "Excluindo…",
                "Supprimer cette communauté ?": "Excluir esta comunidade?",
                "Supprimer définitivement": "Excluir permanentemente",
                "La communauté et tous ses contenus, enregistrés ou non, seront supprimés définitivement. Cette action est irréversible.": "A comunidade e todo o conteúdo, salvo ou não, serão excluídos permanentemente. Esta ação não pode ser desfeita.",
                "Conditions obligatoires avant connexion ou inscription": "Termos obrigatórios antes de entrar ou se cadastrar",
                "Tu dois ouvrir puis accepter les deux documents sur cet appareil avant de continuer.": "Você deve abrir e aceitar ambos os documentos neste dispositivo antes de continuar.",
                "Accepté sur cet appareil": "Aceito neste dispositivo",
                "Ouvrir et accepter": "Abrir e aceitar",
                "Lis et accepte l’EULA et les règles de l’app avant de te connecter.": "Leia e aceite o EULA e as regras do app antes de entrar.",
                "Lis et accepte l’EULA et les règles de l’app avant de créer un compte.": "Leia e aceite o EULA e as regras do app antes de criar uma conta.",
                "Annuler": "Cancelar",
                "Aucune communauté": "Nenhuma comunidade",
                "Carte des torpilleurs": "Mapa dos torpilleurs",
                "Toutes": "Todas",
                "Tu n'appartiens encore à aucune communauté.": "Você ainda não pertence a nenhuma comunidade.",
                "Connectés il y a moins de 30 min": "Ativos há menos de 30 minutos",
                "Mode fantôme": "Modo fantasma",
                "Masque ta position et les autres utilisateurs sur la carte.": "Oculta sua localização e os outros usuários no mapa.",
                "Interprétation": "Explicação",
                "Le mode fantôme est actif : ta position n'est pas partagée et aucun autre utilisateur n'apparaît sur ta carte.": "O modo fantasma está ativo: sua localização não é compartilhada e nenhum outro usuário aparece no mapa.",
                "La carte montre tous les torpilleurs avec qui tu partages au moins une communauté.": "O mapa mostra todos os torpilleurs com quem você compartilha pelo menos uma comunidade.",
                "La carte montre uniquement les torpilleurs de la communauté sélectionnée.": "O mapa mostra apenas os torpilleurs da comunidade selecionada.",
                "L'heure affichée à côté de l'icône est celle de la dernière torpille de l'utilisateur concerné.": "O horário ao lado do ícone indica a última torpille do usuário.",
                "Choisir une communauté": "Escolher uma comunidade",
                "Envoi de la torpille…": "Enviando a torpille…"
            ]
        ]
    }

    private func french(_ key: AppTextKey) -> String {
        switch key {
        case .home: return "Accueil"
        case .communities: return "Communautés"
        case .profile: return "Profil"
        case .leaderboard: return "Classement"
        case .map: return "Carte"
        case .reels: return "Memories"
        case .profileTitle: return "Ton profil"
        case .saveProfile: return "Enregistrer les modifications"
        case .saving: return "Enregistrement…"
        case .resetPassword: return "Réinitialiser le mot de passe"
        case .viewGlobalLeaderboard: return "Voir le classement global"
        case .signOut: return "Déconnexion"
        case .deleteAccount: return "Supprimer mon compte"
        case .deleteAccountProgress: return "Suppression du compte…"
        case .language: return "Langue"
        case .reelsTitle: return "Memories"
        case .reelsSubtitle: return "Les torpilles que leurs auteurs ont choisi de partager avec toute l'app."
        case .noReelsTitle: return "Aucune memory publiée"
        case .noReelsDescription: return "Publie une torpille quand tu veux la montrer au monde."
        case .savedReelsCommunity: return "Communauté"
        case .publishToReels: return "Publier aussi dans Memories"
        case .publishedBadge: return "Publié"
        case .appLanguage: return "Langue de l'application"
        case .authWelcomeTitle: return "Bienvenue dans tes communautés privées"
        case .authWelcomeSubtitle: return "Torpille relie des membres identifiés dans des communautés choisies, avec modération, blocage et signalement."
        case .authSectionTitle: return "Connexion"
        case .authSectionSubtitle: return "Entre tes identifiants pour rejoindre tes communautés."
        case .authEmailPlaceholder: return "Email"
        case .authPasswordPlaceholder: return "Mot de passe"
        case .authConfirmPasswordPlaceholder: return "Confirmer le mot de passe"
        case .authPasswordsMismatch: return "Les deux mots de passe ne correspondent pas."
        case .authSignIn: return "Se connecter"
        case .authSignInSubtitle: return "Récupère ton compte et retrouve tes parties en quelques secondes."
        case .authSignUp: return "Créer un compte"
        case .authSignUpSubtitle: return "Clique ici si tu n'as pas encore de compte."
        case .authForgotPassword: return "Mot de passe oublié"
        case .authForgotPasswordSubtitle: return "Reçois un email pour reprendre l'accès à ton compte."
        case .authLoading: return "Chargement…"
        case .profileSetupTitle: return "Crée ton profil"
        case .profileSetupSubtitle: return "Ajoute un pseudo et un avatar visibles pour échanger sans anonymat avec les membres de tes communautés."
        case .profileEmail: return "Email"
        case .profilePseudoPlaceholder: return "Pseudo"
        case .profileContinue: return "Continuer"
        case .profileContinueSubtitle: return "Valide ton profil pour entrer dans l'application."
        case .authVerificationNoticeTitle: return "Email à confirmer"
        case .authVerificationNoticeSubtitle: return "Après inscription, tu devras confirmer ton adresse email avant d'accéder à l'app."
        }
    }

    private func english(_ key: AppTextKey) -> String {
        switch key {
        case .home: return "Home"
        case .communities: return "Communities"
        case .profile: return "Profile"
        case .leaderboard: return "Leaderboard"
        case .map: return "Map"
        case .reels: return "Memories"
        case .profileTitle: return "Your profile"
        case .saveProfile: return "Save changes"
        case .saving: return "Saving…"
        case .resetPassword: return "Reset password"
        case .viewGlobalLeaderboard: return "View global leaderboard"
        case .signOut: return "Sign out"
        case .deleteAccount: return "Delete my account"
        case .deleteAccountProgress: return "Deleting account…"
        case .language: return "Language"
        case .reelsTitle: return "Memories"
        case .reelsSubtitle: return "Torpilles their creators chose to share with the whole app."
        case .noReelsTitle: return "No published reels"
        case .noReelsDescription: return "Publish a torpille whenever you want to show it to the world."
        case .savedReelsCommunity: return "Community"
        case .publishToReels: return "Also publish to Memories"
        case .publishedBadge: return "Published"
        case .appLanguage: return "App language"
        case .authWelcomeTitle: return "Welcome to your private communities"
        case .authWelcomeSubtitle: return "Torpille connects identified members inside chosen communities, with moderation, blocking, and reporting."
        case .authSectionTitle: return "Sign in"
        case .authSectionSubtitle: return "Enter your credentials to join your communities."
        case .authEmailPlaceholder: return "Email"
        case .authPasswordPlaceholder: return "Password"
        case .authConfirmPasswordPlaceholder: return "Confirm password"
        case .authPasswordsMismatch: return "The two passwords do not match."
        case .authSignIn: return "Sign in"
        case .authSignInSubtitle: return "Get your account back and return to your games in seconds."
        case .authSignUp: return "Create an account"
        case .authSignUpSubtitle: return "Tap here if you don't have an account yet."
        case .authForgotPassword: return "Forgot password"
        case .authForgotPasswordSubtitle: return "Receive an email to recover access to your account."
        case .authLoading: return "Loading…"
        case .profileSetupTitle: return "Create your profile"
        case .profileSetupSubtitle: return "Add a visible username and avatar so community members are not anonymous."
        case .profileEmail: return "Email"
        case .profilePseudoPlaceholder: return "Username"
        case .profileContinue: return "Continue"
        case .profileContinueSubtitle: return "Confirm your profile to enter the app."
        case .authVerificationNoticeTitle: return "Email confirmation required"
        case .authVerificationNoticeSubtitle: return "After signing up, you must confirm your email address before accessing the app."
        }
    }

    private func spanish(_ key: AppTextKey) -> String {
        switch key {
        case .home: return "Inicio"
        case .communities: return "Comunidades"
        case .profile: return "Perfil"
        case .leaderboard: return "Clasificación"
        case .map: return "Mapa"
        case .reels: return "Memories"
        case .profileTitle: return "Tu perfil"
        case .saveProfile: return "Guardar cambios"
        case .saving: return "Guardando…"
        case .resetPassword: return "Restablecer contraseña"
        case .viewGlobalLeaderboard: return "Ver clasificación global"
        case .signOut: return "Cerrar sesión"
        case .deleteAccount: return "Eliminar mi cuenta"
        case .deleteAccountProgress: return "Eliminando cuenta…"
        case .language: return "Idioma"
        case .reelsTitle: return "Memories"
        case .reelsSubtitle: return "Las mejores torpilles listas para volverse virales."
        case .noReelsTitle: return "No hay reels publicados"
        case .noReelsDescription: return "Publica una torpille cuando quieras mostrarla al mundo."
        case .savedReelsCommunity: return "Comunidad"
        case .publishToReels: return "Publicar también en Memories"
        case .publishedBadge: return "Publicado"
        case .appLanguage: return "Idioma de la app"
        case .authWelcomeTitle: return "Bienvenido a tus comunidades privadas"
        case .authWelcomeSubtitle: return "Torpille conecta miembros identificados dentro de comunidades elegidas, con moderación, bloqueo y reportes."
        case .authSectionTitle: return "Conexión"
        case .authSectionSubtitle: return "Introduce tus credenciales para unirte a tus comunidades."
        case .authEmailPlaceholder: return "Correo electrónico"
        case .authPasswordPlaceholder: return "Contraseña"
        case .authConfirmPasswordPlaceholder: return "Confirmar contraseña"
        case .authPasswordsMismatch: return "Las dos contraseñas no coinciden."
        case .authSignIn: return "Iniciar sesión"
        case .authSignInSubtitle: return "Recupera tu cuenta y vuelve a tus partidas en segundos."
        case .authSignUp: return "Crear una cuenta"
        case .authSignUpSubtitle: return "Pulsa aquí si todavía no tienes una cuenta."
        case .authForgotPassword: return "Olvidé mi contraseña"
        case .authForgotPasswordSubtitle: return "Recibe un correo para recuperar el acceso a tu cuenta."
        case .authLoading: return "Cargando…"
        case .profileSetupTitle: return "Crea tu perfil"
        case .profileSetupSubtitle: return "Añade un apodo y un avatar visibles para evitar perfiles anónimos en tus comunidades."
        case .profileEmail: return "Correo electrónico"
        case .profilePseudoPlaceholder: return "Apodo"
        case .profileContinue: return "Continuar"
        case .profileContinueSubtitle: return "Valida tu perfil para entrar en la app."
        case .authVerificationNoticeTitle: return "Email por confirmar"
        case .authVerificationNoticeSubtitle: return "Después del registro, deberás confirmar tu correo antes de acceder a la app."
        }
    }

    private func german(_ key: AppTextKey) -> String {
        switch key {
        case .home: return "Start"
        case .communities: return "Communitys"
        case .profile: return "Profil"
        case .leaderboard: return "Rangliste"
        case .map: return "Karte"
        case .reels: return "Memories"
        case .profileTitle: return "Dein Profil"
        case .saveProfile: return "Änderungen speichern"
        case .saving: return "Speichern…"
        case .resetPassword: return "Passwort zurücksetzen"
        case .viewGlobalLeaderboard: return "Globale Rangliste"
        case .signOut: return "Abmelden"
        case .deleteAccount: return "Mein Konto löschen"
        case .deleteAccountProgress: return "Konto wird gelöscht…"
        case .language: return "Sprache"
        case .reelsTitle: return "Memories"
        case .reelsSubtitle: return "Die Torpilles mit viralem Potenzial."
        case .noReelsTitle: return "Keine veröffentlichten Reels"
        case .noReelsDescription: return "Veröffentliche eine Torpille, wenn du sie der Welt zeigen willst."
        case .savedReelsCommunity: return "Community"
        case .publishToReels: return "Auch in Memories veröffentlichen"
        case .publishedBadge: return "Veröffentlicht"
        case .appLanguage: return "App-Sprache"
        case .authWelcomeTitle: return "Willkommen in deinen privaten Communities"
        case .authWelcomeSubtitle: return "Torpille verbindet identifizierte Mitglieder in ausgewählten Communities, mit Moderation, Blockieren und Melden."
        case .authSectionTitle: return "Anmeldung"
        case .authSectionSubtitle: return "Gib deine Zugangsdaten ein, um deinen Communitys beizutreten."
        case .authEmailPlaceholder: return "E-Mail"
        case .authPasswordPlaceholder: return "Passwort"
        case .authConfirmPasswordPlaceholder: return "Passwort bestätigen"
        case .authPasswordsMismatch: return "Die beiden Passwörter stimmen nicht überein."
        case .authSignIn: return "Anmelden"
        case .authSignInSubtitle: return "Hol dir dein Konto zurück und kehre in Sekunden zu deinen Runden zurück."
        case .authSignUp: return "Konto erstellen"
        case .authSignUpSubtitle: return "Tippe hier, wenn du noch kein Konto hast."
        case .authForgotPassword: return "Passwort vergessen"
        case .authForgotPasswordSubtitle: return "Erhalte eine E-Mail, um wieder Zugriff auf dein Konto zu bekommen."
        case .authLoading: return "Lädt…"
        case .profileSetupTitle: return "Erstelle dein Profil"
        case .profileSetupSubtitle: return "Füge einen sichtbaren Nutzernamen und Avatar hinzu, damit Community-Mitglieder nicht anonym bleiben."
        case .profileEmail: return "E-Mail"
        case .profilePseudoPlaceholder: return "Benutzername"
        case .profileContinue: return "Weiter"
        case .profileContinueSubtitle: return "Bestätige dein Profil, um die App zu betreten."
        case .authVerificationNoticeTitle: return "E-Mail-Bestätigung erforderlich"
        case .authVerificationNoticeSubtitle: return "Nach der Registrierung musst du deine E-Mail-Adresse bestätigen, bevor du die App nutzen kannst."
        }
    }

    private func italian(_ key: AppTextKey) -> String {
        switch key {
        case .home: return "Home"
        case .communities: return "Community"
        case .profile: return "Profilo"
        case .leaderboard: return "Classifica"
        case .map: return "Mappa"
        case .reels: return "Memories"
        case .profileTitle: return "Il tuo profilo"
        case .saveProfile: return "Salva modifiche"
        case .saving: return "Salvataggio…"
        case .resetPassword: return "Reimposta password"
        case .viewGlobalLeaderboard: return "Vedi classifica globale"
        case .signOut: return "Disconnetti"
        case .deleteAccount: return "Elimina il mio account"
        case .deleteAccountProgress: return "Eliminazione account…"
        case .language: return "Lingua"
        case .reelsTitle: return "Memories"
        case .reelsSubtitle: return "Le torpilles più pronte a diventare virali."
        case .noReelsTitle: return "Nessun reel pubblicato"
        case .noReelsDescription: return "Pubblica una torpille quando vuoi mostrarla al mondo."
        case .savedReelsCommunity: return "Community"
        case .publishToReels: return "Pubblica anche in Memories"
        case .publishedBadge: return "Pubblicato"
        case .appLanguage: return "Lingua dell'app"
        case .authWelcomeTitle: return "Benvenuto nelle tue comunità private"
        case .authWelcomeSubtitle: return "Torpille collega membri identificati in comunità scelte, con moderazione, blocco e segnalazioni."
        case .authSectionTitle: return "Accesso"
        case .authSectionSubtitle: return "Inserisci le tue credenziali per entrare nelle tue community."
        case .authEmailPlaceholder: return "Email"
        case .authPasswordPlaceholder: return "Password"
        case .authConfirmPasswordPlaceholder: return "Conferma password"
        case .authPasswordsMismatch: return "Le due password non corrispondono."
        case .authSignIn: return "Accedi"
        case .authSignInSubtitle: return "Recupera il tuo account e torna alle tue partite in pochi secondi."
        case .authSignUp: return "Crea un account"
        case .authSignUpSubtitle: return "Tocca qui se non hai ancora un account."
        case .authForgotPassword: return "Password dimenticata"
        case .authForgotPasswordSubtitle: return "Ricevi un'email per recuperare l'accesso al tuo account."
        case .authLoading: return "Caricamento…"
        case .profileSetupTitle: return "Crea il tuo profilo"
        case .profileSetupSubtitle: return "Aggiungi un nome utente e un avatar visibili per evitare profili anonimi nelle comunità."
        case .profileEmail: return "Email"
        case .profilePseudoPlaceholder: return "Nome utente"
        case .profileContinue: return "Continua"
        case .profileContinueSubtitle: return "Conferma il tuo profilo per entrare nell'app."
        case .authVerificationNoticeTitle: return "Email da confermare"
        case .authVerificationNoticeSubtitle: return "Dopo la registrazione dovrai confermare il tuo indirizzo email prima di accedere all'app."
        }
    }

    private func portuguese(_ key: AppTextKey) -> String {
        switch key {
        case .home: return "Início"
        case .communities: return "Comunidades"
        case .profile: return "Perfil"
        case .leaderboard: return "Ranking"
        case .map: return "Mapa"
        case .reels: return "Memories"
        case .profileTitle: return "Seu perfil"
        case .saveProfile: return "Salvar alterações"
        case .saving: return "Salvando…"
        case .resetPassword: return "Redefinir senha"
        case .viewGlobalLeaderboard: return "Ver ranking global"
        case .signOut: return "Sair"
        case .deleteAccount: return "Excluir minha conta"
        case .deleteAccountProgress: return "Excluindo conta…"
        case .language: return "Idioma"
        case .reelsTitle: return "Memories"
        case .reelsSubtitle: return "As torpilles com maior potencial viral."
        case .noReelsTitle: return "Nenhum reel publicado"
        case .noReelsDescription: return "Publique uma torpille quando quiser mostrá-la ao mundo."
        case .savedReelsCommunity: return "Comunidade"
        case .publishToReels: return "Publicar também em Memories"
        case .publishedBadge: return "Publicado"
        case .appLanguage: return "Idioma do app"
        case .authWelcomeTitle: return "Bem-vindo às suas comunidades privadas"
        case .authWelcomeSubtitle: return "Torpille conecta membros identificados em comunidades escolhidas, com moderação, bloqueio e denúncias."
        case .authSectionTitle: return "Entrar"
        case .authSectionSubtitle: return "Digite suas credenciais para entrar nas suas comunidades."
        case .authEmailPlaceholder: return "Email"
        case .authPasswordPlaceholder: return "Senha"
        case .authConfirmPasswordPlaceholder: return "Confirmar senha"
        case .authPasswordsMismatch: return "As duas senhas não coincidem."
        case .authSignIn: return "Entrar"
        case .authSignInSubtitle: return "Recupere sua conta e volte para suas partidas em segundos."
        case .authSignUp: return "Criar conta"
        case .authSignUpSubtitle: return "Toque aqui se você ainda não tem uma conta."
        case .authForgotPassword: return "Esqueci minha senha"
        case .authForgotPasswordSubtitle: return "Receba um email para recuperar o acesso à sua conta."
        case .authLoading: return "Carregando…"
        case .profileSetupTitle: return "Crie seu perfil"
        case .profileSetupSubtitle: return "Adicione um nome e avatar visíveis para evitar perfis anônimos nas comunidades."
        case .profileEmail: return "Email"
        case .profilePseudoPlaceholder: return "Apelido"
        case .profileContinue: return "Continuar"
        case .profileContinueSubtitle: return "Confirme seu perfil para entrar no app."
        case .authVerificationNoticeTitle: return "Email a confirmar"
        case .authVerificationNoticeSubtitle: return "Após o cadastro, você precisará confirmar seu endereço de email antes de entrar no app."
        }
    }
}

enum NotificationMessageKind {
    case text
    case audio
    case image
    case video
    case other
}

struct NotificationMessageDescriptor {
    let sender: String
    let type: NotificationMessageKind
    let snippet: String?
    let taggedPseudo: String?
}

// MARK: - Textes des langues supplémentaires (22/11/2026)
// Tableaux alignés sur `keysJSON` (clé française ou « key.<AppTextKey> »).
// null = pas encore traduit : le texte anglais est utilisé.
enum ExtraTranslations {
    private static let tables: [ExtraLanguage: [String: String]] = {
        guard let keys = try? JSONDecoder().decode([String].self, from: Data(keysJSON.utf8)) else { return [:] }
        var result: [ExtraLanguage: [String: String]] = [:]
        for (code, json) in translationsJSON {
            guard let language = ExtraLanguage(rawValue: code),
                  let values = try? JSONDecoder().decode([String?].self, from: Data(json.utf8)),
                  values.count == keys.count else { continue }
            var table: [String: String] = [:]
            for (key, value) in zip(keys, values) {
                if let value { table[key] = value }
            }
            result[language] = table
        }
        return result
    }()

    static func phrase(_ frenchText: String, in language: ExtraLanguage) -> String? {
        tables[language]?[frenchText]
    }

    static func text(_ key: AppTextKey, in language: ExtraLanguage) -> String? {
        tables[language]?["key.\(key)"]
    }

    static var loadedLanguageCount: Int { tables.count }

    static let keysJSON = #"""
["key.home", "key.communities", "key.profile", "key.leaderboard", "key.map", "key.reels", "key.profileTitle", "key.saveProfile", "key.saving", "key.resetPassword", "key.viewGlobalLeaderboard", "key.signOut", "key.deleteAccount", "key.deleteAccountProgress", "key.language", "key.reelsTitle", "key.reelsSubtitle", "key.noReelsTitle", "key.noReelsDescription", "key.savedReelsCommunity", "key.publishToReels", "key.publishedBadge", "key.appLanguage", "key.authWelcomeTitle", "key.authWelcomeSubtitle", "key.authSectionTitle", "key.authSectionSubtitle", "key.authEmailPlaceholder", "key.authPasswordPlaceholder", "key.authConfirmPasswordPlaceholder", "key.authPasswordsMismatch", "key.authSignIn", "key.authSignInSubtitle", "key.authSignUp", "key.authSignUpSubtitle", "key.authForgotPassword", "key.authForgotPasswordSubtitle", "key.authLoading", "key.profileSetupTitle", "key.profileSetupSubtitle", "key.profileEmail", "key.profilePseudoPlaceholder", "key.profileContinue", "key.profileContinueSubtitle", "key.authVerificationNoticeTitle", "key.authVerificationNoticeSubtitle", "Sexe", "Homme", "Femme", "Non binaire", "Non renseigné", "Ton adresse email est déjà vérifiée. Tu peux te connecter.", "Trop de tentatives. Patiente quelques instants avant de renvoyer un email.", "Continuer", "Avant de rejoindre Torpille", "J’accepte les règles EULA", "Lire la politique de confidentialité", "J’accepte la politique de confidentialité", "Les deux acceptations sont obligatoires pour continuer.", "Revoir mes acceptations", "Mot de passe oublié ?", "Entre ton email et ton mot de passe.", "Créer mon compte", "Envoyer le lien", "Envoi impossible", "Retirer ma réaction", "Répondre", "Annuler la réponse", "Message d’origine indisponible", "Ce contenu n’est plus disponible dans la discussion.", "Impossible de retrouver le contenu de cette notification.", "Afficher le mot de passe", "Masquer le mot de passe", "Au moins 6 caractères.", "Création du compte impossible", "Lu et accepté", "Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.", "Conditions obligatoires avant connexion ou inscription", "Accepté sur cet appareil", "Ouvrir et accepter", "Lis et accepte l’EULA et les règles de l’app avant de te connecter.", "Lis et accepte l’EULA et les règles de l’app avant de créer un compte.", "Chargement…", "Retour", "Fermer", "Annuler", "Supprimer", "Envoyer", "Créer", "Création…", "Galerie", "Accueil", "Communautés", "Profil", "Activité", "Réglages", "Préférences", "Préférences par communauté", "Choisir quand chaque communauté peut te notifier.", "Activité et demandes", "Aucune notification", "Les nouvelles notifications reçues apparaîtront ici.", "Tout lu", "Les notifications sont automatiquement supprimées après deux semaines.", "Notifications", "Aucune communauté", "Rejoins ou crée une communauté pour configurer tes notifications.", "Créer une communauté", "Classement global", "Dernière communauté", "Communautés épinglées", "Actions rapides", "Aucune communauté pour le moment.", "Crée ta première communauté pour commencer à jouer.", "Publique", "Privée", "Public", "Épinglée", "Communauté publique", "Communauté privée", "Tes communautés", "Créer une nouvelle communauté", "Informations publiques", "Pseudo", "Photo de profil", "Nombre d'amis", "Toujours public", "Optionnel", "Afficher ma langue", "Afficher mon classement global", "Enregistrer la visibilité", "Amis", "rechercher par pseudo", "Utilisateurs bloqués", "Les utilisateurs bloqués disparaissent des communautés partagées, des fils et de la carte.", "Aucun utilisateur bloqué.", "Débloquer", "Supprimer ce compte ?", "Aucun ami pour le moment.", "Mes amis", "Le nombre d'amis est toujours visible publiquement.", "Rechercher un pseudo", "Demande d'ami", "a accepté ta demande d'ami.", "a refusé ta demande d'ami.", "Ajouter", "Rechercher un utilisateur", "Profil public", "Envoyer une demande d'ami", "Langue", "Nouvelle communauté", "Crée un espace accueillant, règle son tempo et invite tes joueurs.", "Nom", "Temps de réponse", "Heures", "Minutes", "Valide les paramètres et ouvre la communauté.", "Politique de confidentialité", "Support et contact", "Informations légales et assistance", "Consulte les informations sur tes données ou contacte directement Torpille.", "Suppression en cours…", "Supprimer cette communauté ?", "Supprimer définitivement", "Participants", "Paramètres", "Admin", "Signaler", "Signaler ce contenu", "Informations obligatoires", "Informations facultatives", "Prénom", "Nom de famille", "Ajouter ma date de naissance", "Date de naissance", "Ville de domiciliation", "Courte présentation", "Profil à compléter", "Obligatoire pour créer ou rejoindre une communauté :", "Bloquer cet utilisateur", "Bloquer cet utilisateur ?", "Masquer ce membre ici", "Retirer de la communauté", "Torpilles non vues", "Messages non vus", "Écrire un message…", "Qui veux-tu torpiller ?", "Choisir la cible", "Aucune torpille non vue", "Raison", "Contenu concerné", "Ajoute un contexte si nécessaire", "Connectés il y a moins de 30 min", "Mode fantôme", "Bienvenue", "Se déconnecter ?", "Tu devras te reconnecter pour accéder à ton compte.", "Supprimer mon compte", "Suppression du compte en cours", "Carte des torpilleurs", "Connexion impossible", "Partager ma position maintenant", "Partager ma position ?", "Retirer ma position", "Toutes", "Choisir une communauté", "Envoi de la torpille…", "Enregistrer", "Aucun participant pour le moment.", "OK", "Bloquer", "Ajouter comme ami", "Signaler cet utilisateur", "Chargement du media…", "Message texte", "Image", "Video", "Contenu", "Retirer", "Publier", "Pause", "Ecouter", "Tout", "Seulement moi", "Arrêter", "Choisir une photo", "Remplacer la photo", "Aucune nouvelle torpille", "Torpille", "Torpilles", "Torpille en attente", "Filmer la réponse", "Relancer vers", "Deja enregistre", "Enregistrer dans la discussion", "Date inconnue", "Rechercher un membre", "Aucun membre ne correspond à cette recherche.", "Membre de la communauté. Tu peux accepter, refuser ou passer avant l'envoi.", "Passer / choisir un autre membre", "Refuser et annuler", "J'accepte l'EULA et les règles de Torpille", "Consulter l'EULA et les règles de modération", "Tolérance zéro", "Retour à la connexion", "Ouvrir les Réglages", "Caméra indisponible", "Autorise la caméra et le microphone dans les Réglages pour filmer une torpille.", "Autorise la caméra dans les Réglages pour prendre une photo.", "Impossible de démarrer la caméra. Réessaie dans quelques instants.", "Impossible de préparer l’enregistrement vidéo. Réessaie dans quelques instants.", "Impossible de prendre la photo. Réessaie.", "Démarrer l’enregistrement", "Arrêter l’enregistrement", "Finalisation de la vidéo", "Prendre la photo", "Reprendre", "Utiliser la photo", "Photo", "Vidéo", "Changer de caméra", "Flash désactivé", "Flash automatique", "Flash activé", "Lumière d’écran activée", "Luminosité", "Verrouillage AE/AF", "Zoom", "Modifier", "Photo de profil facultative", "Couper", "Sons", "Aucun son", "Enregistrer mon son", "Mon son", "Son d’origine", "Volume du son", "Valider", "Préparation…", "Impossible de préparer le média. Réessaie.", "Autorise le microphone dans les Réglages pour enregistrer un son.", "Suspense", "Rétro", "Chill", "Victoire", "Tic-tac", "Boum", "Début", "Fin"]
"""#

    static let translationsJSON: [String: String] = [
        "sq": #"""
["Kreu", "Komunitetet", "Profili", "Renditja", "Harta", "Kujtimet", "Profili yt", "Ruaj ndryshimet", "Po ruhet…", "Rivendos fjalëkalimin", "Shiko renditjen globale", "Dil", "Fshi llogarinë time", "Po fshihet llogaria…", "Gjuha", "Kujtimet", "Torpille që krijuesit e tyre zgjodhën t’i ndajnë me gjithë aplikacionin.", "Nuk ka reels të publikuara", "Publiko një torpille kur të duash ta tregosh botës.", "Komuniteti", "Publiko edhe te Kujtimet", "Publikuar", "Gjuha e aplikacionit", "Mirë se erdhe në komunitetet e tua private", "Torpille lidh anëtarë të identifikuar brenda komuniteteve të zgjedhura, me moderim, bllokim dhe raportim.", "Hyr", "Fut kredencialet për të hyrë në komunitetet e tua.", "Email", "Fjalëkalimi", "Konfirmo fjalëkalimin", "Dy fjalëkalimet nuk përputhen.", "Hyr", "Rikthe llogarinë dhe vazhdo lojërat brenda pak sekondash.", "Krijo një llogari", "Prek këtu nëse nuk ke ende llogari.", "Harrova fjalëkalimin", "Merr një email për të rifituar hyrjen në llogari.", "Po ngarkohet…", "Krijo profilin tënd", "Zgjidh një emër përdoruesi të dukshëm që anëtarët e komunitetit të mos jenë anonimë.", "Email", "Emri i përdoruesit", "Vazhdo", "Konfirmo profilin për të hyrë në aplikacion.", "Kërkohet konfirmimi i email-it", "Pas regjistrimit duhet të konfirmosh adresën e email-it para se të përdorësh aplikacionin.", "Gjinia", "Mashkull", "Femër", "Jobinar", "Pa specifikuar", "Adresa jote e email-it është konfirmuar tashmë. Mund të hysh.", "Shumë përpjekje. Prit pak para se të dërgosh sërish email.", "Vazhdo", "Para se t’i bashkohesh Torpille", "Pranoj rregullat EULA", "Lexo politikën e privatësisë", "Pranoj politikën e privatësisë", "Të dyja pranimet kërkohen për të vazhduar.", "Rishiko pranimet e mia", "Harrove fjalëkalimin?", "Fut email-in dhe fjalëkalimin.", "Krijo llogarinë time", "Dërgo lidhjen", "Dërgimi dështoi", "Hiq reagimin tim", "Përgjigju", "Anulo përgjigjen", "Mesazhi origjinal nuk është i disponueshëm", "Kjo përmbajtje nuk është më e disponueshme në bisedë.", "Përmbajtja e këtij njoftimi nuk u gjet.", "Shfaq fjalëkalimin", "Fshih fjalëkalimin", "Të paktën 6 karaktere.", "Llogaria nuk u krijua dot", "Lexuar dhe pranuar", "Lexo dhe prano rregullat EULA dhe politikën e privatësisë para se të vazhdosh.", "Kushte të detyrueshme para hyrjes ose regjistrimit", "Pranuar në këtë pajisje", "Hap dhe prano", "Lexo dhe prano EULA-n dhe rregullat e aplikacionit para se të hysh.", "Lexo dhe prano EULA-n dhe rregullat e aplikacionit para se të krijosh llogari.", "Po ngarkohet...", "Prapa", "Mbyll", "Anulo", "Fshi", "Dërgo", "Krijo", "Po krijohet...", "Galeria", "Kreu", "Komunitetet", "Profili", "Aktiviteti", "Cilësimet", "Preferencat", "Preferencat sipas komunitetit", "Zgjidh kur mund të të dërgojë njoftime secili komunitet.", "Aktiviteti dhe kërkesat", "Nuk ka njoftime", "Njoftimet e reja do të shfaqen këtu.", "Shëno të gjitha si të lexuara", "Njoftimet fshihen automatikisht pas dy javësh.", "Njoftimet", "Asnjë komunitet", "Bashkohu ose krijo një komunitet për të vendosur njoftimet.", "Krijo një komunitet", "Renditja globale", "Komuniteti i fundit", "Komunitetet e fiksuara", "Veprime të shpejta", "Ende asnjë komunitet.", "Krijo komunitetin tënd të parë për të filluar lojën.", "Publik", "Privat", "Publik", "I fiksuar", "Komunitet publik", "Komunitet privat", "Komunitetet e tua", "Krijo një komunitet të ri", "Informacion publik", "Emri i përdoruesit", "Fotoja e profilit", "Numri i miqve", "Gjithmonë publik", "Opsionale", "Shfaq gjuhën time", "Shfaq renditjen time globale", "Ruaj dukshmërinë", "Miqtë", "kërko sipas emrit të përdoruesit", "Përdoruesit e bllokuar", "Përdoruesit e bllokuar zhduken nga komunitetet e përbashkëta, rrjedhat dhe harta.", "Nuk ka përdorues të bllokuar.", "Zhblloko", "Ta fshij këtë llogari?", "Ende pa miq.", "Miqtë e mi", "Numri i miqve është gjithmonë publik.", "Kërko një emër përdoruesi", "Kërkesë miqësie", "pranoi kërkesën tënde për miqësi.", "refuzoi kërkesën tënde për miqësi.", "Shto", "Kërko një përdorues", "Profil publik", "Dërgo kërkesë miqësie", "Gjuha", "Komunitet i ri", "Krijo një hapësirë mikpritëse, vendos ritmin dhe fto lojtarët e tu.", "Emri", "Koha e përgjigjes", "Orë", "Minuta", "Konfirmo cilësimet dhe hap komunitetin.", "Politika e privatësisë", "Mbështetje dhe kontakt", "Informacion ligjor dhe mbështetje", "Shiko informacion për të dhënat e tua ose kontakto drejtpërdrejt Torpille.", "Po fshihet…", "Ta fshij këtë komunitet?", "Fshi përgjithmonë", "Pjesëmarrësit", "Cilësimet", "Administratori", "Raporto", "Raporto këtë përmbajtje", "Informacion i detyrueshëm", "Informacion opsional", "Emri", "Mbiemri", "Shto datëlindjen time", "Datëlindja", "Qyteti i banimit", "Prezantim i shkurtër", "Profil i paplotë", "E nevojshme për të krijuar ose për t’u bashkuar me një komunitet:", "Blloko këtë përdorues", "Ta bllokoj këtë përdorues?", "Fshih këtë anëtar këtu", "Hiq nga komuniteti", "Torpille të pashikuara", "Mesazhe të palexuara", "Shkruaj një mesazh...", "Kë do të torpillosh?", "Zgjidh objektivin", "Asnjë torpille e pashikuar", "Arsyeja", "Përmbajtja përkatëse", "Shto kontekst nëse duhet", "I lidhur më pak se 30 min më parë", "Modaliteti fantazmë", "Mirë se erdhe", "Të dalësh?", "Do të duhet të hysh sërish për të përdorur llogarinë.", "Fshi llogarinë time", "Po fshihet llogaria", "Harta e torpilleur-ëve", "Hyrja dështoi", "Ndaj vendndodhjen time tani", "Ta ndaj vendndodhjen time?", "Hiq vendndodhjen time", "Të gjitha", "Zgjidh një komunitet", "Po dërgohet torpille...", "Ruaj", "Ende pa pjesëmarrës.", "OK", "Blloko", "Shto si mik", "Raporto këtë përdorues", "Po ngarkohen mediat...", "Mesazh me tekst", "Imazh", "Video", "Përmbajtje", "Hiq", "Publiko", "Pauzë", "Dëgjo", "Të gjithë", "Vetëm unë", "Ndalo", "Zgjidh një foto", "Zëvendëso foton", "Asnjë torpille e re", "Torpille", "Torpille", "Torpille në pritje", "Regjistro përgjigjen", "Përcill te", "Ruajtur tashmë", "Ruaj në bisedë", "Datë e panjohur", "Kërko një anëtar", "Asnjë anëtar nuk përputhet me kërkimin.", "Anëtar i komunitetit. Para dërgimit mund të pranosh, refuzosh ose kalosh.", "Kalo / zgjidh një anëtar tjetër", "Refuzo dhe anulo", "Pranoj EULA-n dhe rregullat e Torpille", "Lexo EULA-n dhe rregullat e moderimit", "Tolerancë zero", "Kthehu te hyrja", "Hap Cilësimet", "Kamera nuk është e disponueshme", "Lejo kamerën dhe mikrofonin te Cilësimet për të filmuar një torpille.", "Lejo kamerën te Cilësimet për të bërë një foto.", "Kamera nuk u nis dot. Provo sërish pas pak.", "Regjistrimi i videos nuk u përgatit dot. Provo sërish pas pak.", "Fotoja nuk u bë dot. Provo sërish.", "Nis regjistrimin", "Ndalo regjistrimin", "Po përfundon videoja", "Bëj foto", "Rifillo", "Përdor foton", "Foto", "Video", "Ndërro kamerën", "Blici i fikur", "Blic automatik", "Blici i ndezur", "Drita e ekranit e ndezur", "Ndriçimi", "Kyçja AE/AF", "Zmadhimi", "Ndrysho", "Fotoja e profilit opsionale", "Shkurto", "Tingujt", "Pa tingull", "Regjistro tingullin tim", "Tingulli im", "Tingulli origjinal", "Volumi i tingullit", "U krye", "Po përgatitet…", "Media nuk u përgatit dot. Provo sërish.", "Lejo mikrofonin te Cilësimet për të regjistruar një tingull.", "Suspans", "Retro", "Chill", "Fitore", "Tik-tak", "Bum", "Fillimi", "Fundi"]
"""#,
        "be": #"""
["Галоўная", "Супольнасці", "Профіль", "Рэйтынг", "Карта", "Успаміны", "Твой профіль", "Захаваць змены", "Захаванне…", "Скінуць пароль", "Адкрыць агульны рэйтынг", "Выйсці", "Выдаліць мой акаўнт", "Выдаленне акаўнта…", "Мова", "Успаміны", "Torpille, якімі іх аўтары вырашылі падзяліцца з усёй праграмай.", "Няма апублікаваных ролікаў", "Апублікуй torpille, калі захочаш паказаць яе свету.", "Супольнасць", "Таксама апублікаваць ва Успамінах", "Апублікавана", "Мова праграмы", "Вітаем у тваіх прыватных супольнасцях", "Torpille аб'ядноўвае правераных удзельнікаў у выбраных супольнасцях з мадэрацыяй, блакаваннем і скаргамі.", "Увайсці", "Увядзі свае даныя, каб трапіць у супольнасці.", "Эл. пошта", "Пароль", "Пацвердзі пароль", "Паролі не супадаюць.", "Увайсці", "Вярні доступ да акаўнта і працягвай гуляць за некалькі секунд.", "Стварыць акаўнт", "Націсні тут, калі ў цябе яшчэ няма акаўнта.", "Забыліся на пароль", "Атрымай ліст, каб аднавіць доступ да акаўнта.", "Загрузка…", "Ствары свой профіль", "Выберы бачнае імя карыстальніка, каб удзельнікі супольнасці не былі ананімнымі.", "Эл. пошта", "Імя карыстальніка", "Працягнуць", "Пацвердзі профіль, каб увайсці ў праграму.", "Патрабуецца пацвярджэнне эл. пошты", "Пасля рэгістрацыі трэба пацвердзіць адрас эл. пошты, перш чым карыстацца праграмай.", "Пол", "Мужчынскі", "Жаночы", "Небінарны", "Не пазначана", "Твой адрас эл. пошты ўжо пацверджаны. Можаш увайсці.", "Занадта шмат спроб. Пачакай крыху, перш чым зноў адпраўляць ліст.", "Працягнуць", "Перш чым далучыцца да Torpille", "Я прымаю правілы EULA", "Прачытаць палітыку прыватнасці", "Я прымаю палітыку прыватнасці", "Для працягу патрэбныя абедзве згоды.", "Праглядзець мае згоды", "Забыліся на пароль?", "Увядзі эл. пошту і пароль.", "Стварыць мой акаўнт", "Адправіць спасылку", "Не ўдалося адправіць", "Прыбраць маю рэакцыю", "Адказаць", "Скасаваць адказ", "Зыходнае паведамленне недаступнае", "Гэты змест больш недаступны ў абмеркаванні.", "Не ўдалося знайсці змест гэтага апавяшчэння.", "Паказаць пароль", "Схаваць пароль", "Не менш за 6 сімвалаў.", "Не ўдалося стварыць акаўнт", "Прачытана і прынята", "Прачытай і прымі правілы EULA і палітыку прыватнасці, перш чым працягнуць.", "Абавязковыя ўмовы перад уваходам або рэгістрацыяй", "Прынята на гэтай прыладзе", "Адкрыць і прыняць", "Прачытай і прымі EULA і правілы праграмы перад уваходам.", "Прачытай і прымі EULA і правілы праграмы перад стварэннем акаўнта.", "Загрузка...", "Назад", "Закрыць", "Скасаваць", "Выдаліць", "Адправіць", "Стварыць", "Стварэнне...", "Галерэя", "Галоўная", "Супольнасці", "Профіль", "Актыўнасць", "Налады", "Перавагі", "Перавагі па супольнасцях", "Выберы, калі кожная супольнасць можа дасылаць табе апавяшчэнні.", "Актыўнасць і запыты", "Няма апавяшчэнняў", "Новыя апавяшчэнні з'явяцца тут.", "Пазначыць усё як прачытанае", "Апавяшчэнні аўтаматычна выдаляюцца праз два тыдні.", "Апавяшчэнні", "Няма супольнасці", "Далучыся да супольнасці або ствары яе, каб наладзіць апавяшчэнні.", "Стварыць супольнасць", "Агульны рэйтынг", "Апошняя супольнасць", "Замацаваныя супольнасці", "Хуткія дзеянні", "Пакуль няма супольнасцей.", "Ствары сваю першую супольнасць, каб пачаць гуляць.", "Адкрытая", "Прыватная", "Адкрытая", "Замацавана", "Адкрытая супольнасць", "Прыватная супольнасць", "Твае супольнасці", "Стварыць новую супольнасць", "Публічная інфармацыя", "Імя карыстальніка", "Фота профілю", "Колькасць сяброў", "Заўсёды публічна", "Неабавязкова", "Паказваць маю мову", "Паказваць маё месца ў агульным рэйтынгу", "Захаваць бачнасць", "Сябры", "пошук па імені карыстальніка", "Заблакаваныя карыстальнікі", "Заблакаваныя карыстальнікі знікаюць з агульных супольнасцей, стужак і карты.", "Няма заблакаваных карыстальнікаў.", "Разблакаваць", "Выдаліць гэты акаўнт?", "Пакуль няма сяброў.", "Мае сябры", "Колькасць сяброў заўсёды бачная ўсім.", "Знайсці імя карыстальніка", "Запыт у сябры", "прыняў(-ла) твой запыт у сябры.", "адхіліў(-ла) твой запыт у сябры.", "Дадаць", "Знайсці карыстальніка", "Публічны профіль", "Адправіць запыт у сябры", "Мова", "Новая супольнасць", "Ствары ўтульнае месца, задай тэмп і запрасі гульцоў.", "Назва", "Час на адказ", "Гадзіны", "Хвіліны", "Пацвердзі налады і адкрый супольнасць.", "Палітыка прыватнасці", "Падтрымка і кантакты", "Прававая інфармацыя і падтрымка", "Паглядзі інфармацыю пра свае даныя або звяжыся непасрэдна з Torpille.", "Выдаленне…", "Выдаліць гэтую супольнасць?", "Выдаліць назаўсёды", "Удзельнікі", "Налады", "Адміністратар", "Паскардзіцца", "Паскардзіцца на гэты змест", "Абавязковая інфармацыя", "Дадатковая інфармацыя", "Імя", "Прозвішча", "Дадаць дату нараджэння", "Дата нараджэння", "Горад пражывання", "Коратка пра сябе", "Профіль не запоўнены", "Патрэбна для стварэння супольнасці або ўступлення ў яе:", "Заблакаваць гэтага карыстальніка", "Заблакаваць гэтага карыстальніка?", "Схаваць гэтага ўдзельніка тут", "Выдаліць з супольнасці", "Непрагледжаныя torpille", "Непрачытаныя паведамленні", "Напішы паведамленне...", "Каго ты хочаш тарпедаваць?", "Выбраць мэту", "Няма непрагледжаных torpille", "Прычына", "Звязаны змест", "Дадай кантэкст пры неабходнасці", "У сетцы менш за 30 хв таму", "Рэжым прывіда", "Вітаем", "Выйсці?", "Каб увайсці ў акаўнт, трэба будзе зноў аўтарызавацца.", "Выдаліць мой акаўнт", "Выдаленне акаўнта", "Карта тарпільераў", "Не ўдалося ўвайсці", "Падзяліцца месцазнаходжаннем зараз", "Падзяліцца маім месцазнаходжаннем?", "Прыбраць маё месцазнаходжанне", "Усе", "Выберы супольнасць", "Адпраўка torpille...", "Захаваць", "Пакуль няма ўдзельнікаў.", "ОК", "Заблакаваць", "Дадаць у сябры", "Паскардзіцца на карыстальніка", "Загрузка медыя...", "Тэкставае паведамленне", "Выява", "Відэа", "Змест", "Прыбраць", "Апублікаваць", "Паўза", "Слухаць", "Усе", "Толькі я", "Стоп", "Выбраць фота", "Замяніць фота", "Няма новых torpille", "Torpille", "Torpille", "Чаканая torpille", "Запісаць адказ", "Пераслаць", "Ужо захавана", "Захаваць у чаце", "Невядомая дата", "Знайсці ўдзельніка", "Ніводзін удзельнік не адпавядае пошуку.", "Удзельнік супольнасці. Перад адпраўкай можна прыняць, адхіліць або прапусціць.", "Прапусціць / выбраць іншага ўдзельніка", "Адхіліць і скасаваць", "Я прымаю EULA і правілы Torpille", "Прачытаць EULA і правілы мадэрацыі", "Нулявая цярпімасць", "Вярнуцца да ўваходу", "Адкрыць Налады", "Камера недаступная", "Дазволь доступ да камеры і мікрафона ў Наладах, каб зняць torpille.", "Дазволь доступ да камеры ў Наладах, каб зрабіць фота.", "Не ўдалося запусціць камеру. Паспрабуй яшчэ раз крыху пазней.", "Не ўдалося падрыхтаваць запіс відэа. Паспрабуй яшчэ раз крыху пазней.", "Не ўдалося зрабіць фота. Паспрабуй яшчэ раз.", "Пачаць запіс", "Спыніць запіс", "Завяршэнне відэа", "Зрабіць фота", "Перазняць", "Выкарыстаць фота", "Фота", "Відэа", "Змяніць камеру", "Успышка выкл.", "Аўтаўспышка", "Успышка ўкл.", "Падсветка экрана ўкл.", "Яркасць", "Блакіроўка AE/AF", "Зум", "Рэдагаваць", "Фота профілю неабавязковае", "Абрэзаць", "Гукі", "Без гуку", "Запісаць свой гук", "Мой гук", "Арыгінальны гук", "Гучнасць гуку", "Гатова", "Падрыхтоўка…", "Не ўдалося падрыхтаваць медыя. Паспрабуй яшчэ раз.", "Дазволь доступ да мікрафона ў Наладах, каб запісаць гук.", "Напружанне", "Рэтра", "Чыл", "Перамога", "Цік-так", "Бум", "Пачатак", "Канец"]
"""#,
        "bs": #"""
["Početna", "Zajednice", "Profil", "Rang-lista", "Karta", "Uspomene", "Tvoj profil", "Sačuvaj promjene", "Čuvanje…", "Poništi lozinku", "Prikaži globalnu rang-listu", "Odjava", "Izbriši moj račun", "Brisanje računa…", "Jezik", "Uspomene", "Torpille koje su njihovi autori odlučili podijeliti s cijelom aplikacijom.", "Nema objavljenih reelsa", "Objavi torpille kad god je želiš pokazati svijetu.", "Zajednica", "Objavi i u Uspomenama", "Objavljeno", "Jezik aplikacije", "Dobro došao u svoje privatne zajednice", "Torpille povezuje identificirane članove u odabranim zajednicama, uz moderiranje, blokiranje i prijavljivanje.", "Prijava", "Unesi svoje podatke za ulazak u zajednice.", "E-pošta", "Lozinka", "Potvrdi lozinku", "Lozinke se ne podudaraju.", "Prijava", "Vrati svoj račun i nastavi igrati za nekoliko sekundi.", "Napravi račun", "Dodirni ovdje ako još nemaš račun.", "Zaboravljena lozinka", "Primi e-poštu za vraćanje pristupa računu.", "Učitavanje…", "Napravi svoj profil", "Odaberi vidljivo korisničko ime kako članovi zajednice ne bi bili anonimni.", "E-pošta", "Korisničko ime", "Nastavi", "Potvrdi profil za ulazak u aplikaciju.", "Potrebna je potvrda e-pošte", "Nakon registracije moraš potvrditi adresu e-pošte prije pristupa aplikaciji.", "Spol", "Muško", "Žensko", "Nebinarno", "Nije navedeno", "Tvoja adresa e-pošte već je potvrđena. Možeš se prijaviti.", "Previše pokušaja. Pričekaj malo prije ponovog slanja e-pošte.", "Nastavi", "Prije pridruživanja Torpilleu", "Prihvaćam pravila EULA", "Pročitaj pravila privatnosti", "Prihvaćam pravila privatnosti", "Za nastavak su potrebna oba pristanka.", "Pregledaj moje pristanke", "Zaboravljena lozinka?", "Unesi e-poštu i lozinku.", "Napravi moj račun", "Pošalji link", "Slanje nije uspjelo", "Ukloni moju reakciju", "Odgovori", "Otkaži odgovor", "Izvorna poruka nije dostupna", "Ovaj sadržaj više nije dostupan u razgovoru.", "Sadržaj ove obavještenja nije pronađen.", "Prikaži lozinku", "Sakrij lozinku", "Najmanje 6 znakova.", "Račun nije moguće napraviti", "Pročitano i prihvaćeno", "Prije nastavka pročitaj i prihvati pravila EULA i pravila privatnosti.", "Obavezni uvjeti prije prijave ili registracije", "Prihvaćeno na ovom uređaju", "Otvori i prihvati", "Prije prijave pročitaj i prihvati EULA i pravila aplikacije.", "Prije izrade računa pročitaj i prihvati EULA i pravila aplikacije.", "Učitavanje...", "Natrag", "Zatvori", "Otkaži", "Izbriši", "Pošalji", "Napravi", "Kreiranje...", "Galerija", "Početna", "Zajednice", "Profil", "Aktivnost", "Postavke", "Preferencije", "Preferencije po zajednici", "Odaberi kada ti svaka zajednica smije slati obavještenja.", "Aktivnost i zahtjevi", "Nema obavještenja", "Nove obavještenja pojavit će se ovdje.", "Označi sve kao pročitano", "Obavještenja se automatski brišu nakon dva sedmice.", "Obavještenja", "Nema zajednice", "Pridruži se ili napravi zajednicu za postavljanje obavještenja.", "Napravi zajednicu", "Globalna rang-lista", "Posljednja zajednica", "Prikvačene zajednice", "Brze radnje", "Još nema zajednice.", "Napravi svoju prvu zajednicu i počni igrati.", "Javna", "Privatna", "Javna", "Prikvačeno", "Javna zajednica", "Privatna zajednica", "Tvoje zajednice", "Napravi novu zajednicu", "Javni podaci", "Korisničko ime", "Profilna fotografija", "Broj prijatelja", "Uvijek javno", "Neobavezno", "Prikaži moj jezik", "Prikaži moj globalni plasman", "Sačuvaj vidljivost", "Prijatelji", "traži po korisničkom imenu", "Blokirani korisnici", "Blokirani korisnici nestaju iz zajedničkih zajednica, objava i s karte.", "Nema blokiranih korisnika.", "Deblokiraj", "Izbrisati ovaj račun?", "Još nema prijatelja.", "Moji prijatelji", "Broj prijatelja uvijek je javno vidljiv.", "Traži korisničko ime", "Zahtjev za prijateljstvo", "prihvatio/la je tvoj zahtjev za prijateljstvo.", "odbio/la je tvoj zahtjev za prijateljstvo.", "Dodaj", "Traži korisnika", "Javni profil", "Pošalji zahtjev za prijateljstvo", "Jezik", "Nova zajednica", "Stvori ugodno mjesto, odredi tempo i pozovi svoje igrače.", "Naziv", "Vrijeme za odgovor", "Sati", "Minute", "Potvrdi postavke i otvori zajednicu.", "Pravila privatnosti", "Podrška i kontakt", "Pravne informacije i podrška", "Pogledaj informacije o svojim podacima ili se izravno obrati Torpilleu.", "Brisanje…", "Izbrisati ovu zajednicu?", "Trajno izbriši", "Sudionici", "Postavke", "Administrator", "Prijavi", "Prijavi ovaj sadržaj", "Obavezni podaci", "Neobavezni podaci", "Ime", "Prezime", "Dodaj moj datum rođenja", "Datum rođenja", "Mjesto stanovanja", "Kratko predstavljanje", "Nepotpun profil", "Potrebno za kreiranje zajednice ili pridruživanje:", "Blokiraj ovog korisnika", "Blokirati ovog korisnika?", "Sakrij ovog člana ovdje", "Ukloni iz zajednice", "Neviđene torpille", "Nepročitane poruke", "Napiši poruku...", "Koga želiš torpilirati?", "Odaberi metu", "Nema neviđenih torpille", "Razlog", "Povezani sadržaj", "Po potrebi dodaj kontekst", "Povezan prije manje od 30 min", "Način duha", "Dobro došao", "Odjaviti se?", "Za pristup računu morat ćeš se ponovo prijaviti.", "Izbriši moj račun", "Brisanje računa", "Karta torpilleura", "Prijava nije uspjela", "Podijeli moju lokaciju sada", "Podijeliti moju lokaciju?", "Ukloni moju lokaciju", "Sve", "Odaberi zajednicu", "Slanje torpille...", "Sačuvaj", "Još nema sudionika.", "U redu", "Blokiraj", "Dodaj za prijatelja", "Prijavi ovog korisnika", "Učitavanje medija...", "Tekstna poruka", "Slika", "Video", "Sadržaj", "Ukloni", "Objavi", "Pauza", "Poslušaj", "Svi", "Samo ja", "Zaustavi", "Odaberi fotografiju", "Zamijeni fotografiju", "Nema nove torpille", "Torpille", "Torpille", "Torpille na čekanju", "Snimi odgovor", "Proslijedi", "Već sačuvano", "Sačuvaj u razgovor", "Nepoznat datum", "Traži člana", "Nijedan član ne odgovara pretrazi.", "Član zajednice. Prije slanja možeš prihvatiti, odbiti ili preskočiti.", "Preskoči / odaberi drugog člana", "Odbij i otkaži", "Prihvaćam EULA i pravila Torpillea", "Pročitaj EULA i pravila moderiranja", "Nulta tolerancija", "Natrag na prijavu", "Otvori Postavke", "Kamera nije dostupna", "Dopusti kameru i mikrofon u Postavkama za snimanje torpille.", "Dopusti kameru u Postavkama za fotografisanje.", "Kameru nije moguće pokrenuti. Pokušaj ponovo za trenutak.", "Snimanje videa nije moguće pripremiti. Pokušaj ponovo za trenutak.", "Fotografiju nije moguće snimiti. Pokušaj ponovo.", "Pokreni snimanje", "Zaustavi snimanje", "Dovršavanje videa", "Snimi fotografiju", "Ponovi", "Koristi fotografiju", "Fotografija", "Video", "Promijeni kameru", "Blic isključena", "Automatska blic", "Blic uključena", "Svjetlo ekrana uključeno", "Osvjetljenje", "Zaključavanje AE/AF", "Zum", "Uredi", "Profilna fotografija neobavezna", "Izreži", "Zvukovi", "Bez zvuka", "Snimi svoj zvuk", "Moj zvuk", "Izvorni zvuk", "Jačina zvuka", "Gotovo", "Priprema…", "Medij nije moguće pripremiti. Pokušaj ponovo.", "Dopusti mikrofon u Postavkama za snimanje zvuka.", "Napetost", "Retro", "Chill", "Pobjeda", "Tik-tak", "Bum", "Početak", "Kraj"]
"""#,
        "bg": #"""
["Начало", "Общности", "Профил", "Класиране", "Карта", "Спомени", "Твоят профил", "Запази промените", "Запазване…", "Нулиране на паролата", "Виж общото класиране", "Изход", "Изтрий акаунта ми", "Изтриване на акаунта…", "Език", "Спомени", "Torpille, които авторите им решиха да споделят с цялото приложение.", "Няма публикувани клипове", "Публикувай torpille, когато искаш да я покажеш на света.", "Общност", "Публикувай и в Спомени", "Публикувано", "Език на приложението", "Добре дошъл в частните си общности", "Torpille свързва потвърдени членове в избрани общности с модерация, блокиране и сигнали.", "Вход", "Въведи данните си, за да влезеш в общностите си.", "Имейл", "Парола", "Потвърди паролата", "Двете пароли не съвпадат.", "Вход", "Върни си акаунта и продължи да играеш за секунди.", "Създай акаунт", "Докосни тук, ако още нямаш акаунт.", "Забравена парола", "Получи имейл, за да възстановиш достъпа до акаунта си.", "Зареждане…", "Създай профила си", "Избери видимо потребителско име, за да не са анонимни членовете на общността.", "Имейл", "Потребителско име", "Продължи", "Потвърди профила си, за да влезеш в приложението.", "Нужно е потвърждение на имейла", "След регистрация трябва да потвърдиш имейл адреса си, преди да използваш приложението.", "Пол", "Мъж", "Жена", "Небинарен", "Не е посочено", "Имейл адресът ти вече е потвърден. Можеш да влезеш.", "Твърде много опити. Изчакай малко, преди да изпратиш нов имейл.", "Продължи", "Преди да се присъединиш към Torpille", "Приемам правилата на EULA", "Прочети политиката за поверителност", "Приемам политиката за поверителност", "И двете съгласия са нужни, за да продължиш.", "Прегледай съгласията ми", "Забравена парола?", "Въведи имейл и парола.", "Създай моя акаунт", "Изпрати връзката", "Неуспешно изпращане", "Премахни реакцията ми", "Отговори", "Отмени отговора", "Оригиналното съобщение не е налично", "Това съдържание вече не е налично в разговора.", "Съдържанието на това известие не е намерено.", "Покажи паролата", "Скрий паролата", "Поне 6 знака.", "Акаунтът не можа да бъде създаден", "Прочетено и прието", "Прочети и приеми правилата на EULA и политиката за поверителност, преди да продължиш.", "Задължителни условия преди вход или регистрация", "Прието на това устройство", "Отвори и приеми", "Прочети и приеми EULA и правилата на приложението преди вход.", "Прочети и приеми EULA и правилата на приложението, преди да създадеш акаунт.", "Зареждане...", "Назад", "Затвори", "Отказ", "Изтрий", "Изпрати", "Създай", "Създаване...", "Галерия", "Начало", "Общности", "Профил", "Активност", "Настройки", "Предпочитания", "Предпочитания по общност", "Избери кога всяка общност може да ти изпраща известия.", "Активност и заявки", "Няма известия", "Новите известия ще се появяват тук.", "Отбележи всички като прочетени", "Известията се изтриват автоматично след две седмици.", "Известия", "Няма общност", "Присъедини се или създай общност, за да настроиш известията си.", "Създай общност", "Общо класиране", "Последна общност", "Закачени общности", "Бързи действия", "Все още няма общност.", "Създай първата си общност, за да започнеш да играеш.", "Публична", "Частна", "Публична", "Закачена", "Публична общност", "Частна общност", "Твоите общности", "Създай нова общност", "Публична информация", "Потребителско име", "Профилна снимка", "Брой приятели", "Винаги публично", "По желание", "Показвай езика ми", "Показвай мястото ми в общото класиране", "Запази видимостта", "Приятели", "търсене по потребителско име", "Блокирани потребители", "Блокираните потребители изчезват от общите общности, емисии и картата.", "Няма блокирани потребители.", "Отблокирай", "Да се изтрие ли този акаунт?", "Все още няма приятели.", "Моите приятели", "Броят на приятелите винаги е публичен.", "Търси потребителско име", "Покана за приятелство", "прие поканата ти за приятелство.", "отказа поканата ти за приятелство.", "Добави", "Търси потребител", "Публичен профил", "Изпрати покана за приятелство", "Език", "Нова общност", "Създай приветливо място, задай темпото и покани играчите си.", "Име", "Време за отговор", "Часове", "Минути", "Потвърди настройките и отвори общността.", "Политика за поверителност", "Поддръжка и контакт", "Правна информация и поддръжка", "Виж информация за данните си или се свържи директно с Torpille.", "Изтриване…", "Да се изтрие ли тази общност?", "Изтрий завинаги", "Участници", "Настройки", "Администратор", "Сигнализирай", "Сигнализирай за това съдържание", "Задължителна информация", "Допълнителна информация", "Име", "Фамилия", "Добави датата ми на раждане", "Дата на раждане", "Град на живеене", "Кратко представяне", "Непълен профил", "Нужно за създаване или присъединяване към общност:", "Блокирай този потребител", "Да се блокира ли този потребител?", "Скрий този член тук", "Премахни от общността", "Непрегледани torpille", "Непрочетени съобщения", "Напиши съобщение...", "Кого искаш да торпилираш?", "Избери цел", "Няма непрегледани torpille", "Причина", "Свързано съдържание", "Добави контекст при нужда", "Свързан преди по-малко от 30 мин", "Режим призрак", "Добре дошъл", "Изход?", "Ще трябва да влезеш отново, за да достъпиш акаунта си.", "Изтрий акаунта ми", "Изтриване на акаунта", "Карта на торпильорите", "Неуспешен вход", "Сподели местоположението ми сега", "Да споделя ли местоположението си?", "Премахни местоположението ми", "Всички", "Избери общност", "Изпращане на torpille...", "Запази", "Все още няма участници.", "OK", "Блокирай", "Добави като приятел", "Сигнализирай за този потребител", "Зареждане на медия...", "Текстово съобщение", "Изображение", "Видео", "Съдържание", "Премахни", "Публикувай", "Пауза", "Слушай", "Всички", "Само аз", "Спри", "Избери снимка", "Смени снимката", "Няма нова torpille", "Torpille", "Torpille", "Чакаща torpille", "Запиши отговора", "Препрати на", "Вече е запазено", "Запази в разговора", "Неизвестна дата", "Търси член", "Няма член, отговарящ на търсенето.", "Член на общността. Преди изпращане можеш да приемеш, откажеш или пропуснеш.", "Пропусни / избери друг член", "Откажи и отмени", "Приемам EULA и правилата на Torpille", "Прочети EULA и правилата за модерация", "Нулева толерантност", "Обратно към входа", "Отвори Настройки", "Камерата не е налична", "Разреши камерата и микрофона в Настройки, за да заснемеш torpille.", "Разреши камерата в Настройки, за да направиш снимка.", "Камерата не може да стартира. Опитай отново след малко.", "Видеозаписът не може да бъде подготвен. Опитай отново след малко.", "Снимката не можа да бъде направена. Опитай отново.", "Започни запис", "Спри записа", "Завършване на видеото", "Направи снимка", "Повтори", "Използвай снимката", "Снимка", "Видео", "Смени камерата", "Светкавица изкл.", "Автоматична светкавица", "Светкавица вкл.", "Светлина от екрана вкл.", "Яркост", "Заключване AE/AF", "Мащаб", "Редактирай", "Профилна снимка по желание", "Изрежи", "Звуци", "Без звук", "Запиши свой звук", "Моят звук", "Оригинален звук", "Сила на звука", "Готово", "Подготовка…", "Медията не можа да бъде подготвена. Опитай отново.", "Разреши микрофона в Настройки, за да запишеш звук.", "Напрежение", "Ретро", "Чил", "Победа", "Тик-так", "Бум", "Начало", "Край"]
"""#,
        "hr": #"""
["Početna", "Zajednice", "Profil", "Ljestvica", "Karta", "Uspomene", "Tvoj profil", "Spremi promjene", "Spremanje…", "Poništi lozinku", "Prikaži globalnu ljestvicu", "Odjava", "Izbriši moj račun", "Brisanje računa…", "Jezik", "Uspomene", "Torpille koje su njihovi autori odlučili podijeliti s cijelom aplikacijom.", "Nema objavljenih reelsa", "Objavi torpille kad god je želiš pokazati svijetu.", "Zajednica", "Objavi i u Uspomenama", "Objavljeno", "Jezik aplikacije", "Dobro došao u svoje privatne zajednice", "Torpille povezuje identificirane članove u odabranim zajednicama, uz moderiranje, blokiranje i prijavljivanje.", "Prijava", "Unesi svoje podatke za ulazak u zajednice.", "E-pošta", "Lozinka", "Potvrdi lozinku", "Lozinke se ne podudaraju.", "Prijava", "Vrati svoj račun i nastavi igrati za nekoliko sekundi.", "Izradi račun", "Dodirni ovdje ako još nemaš račun.", "Zaboravljena lozinka", "Primi e-poštu za vraćanje pristupa računu.", "Učitavanje…", "Izradi svoj profil", "Odaberi vidljivo korisničko ime kako članovi zajednice ne bi bili anonimni.", "E-pošta", "Korisničko ime", "Nastavi", "Potvrdi profil za ulazak u aplikaciju.", "Potrebna je potvrda e-pošte", "Nakon registracije moraš potvrditi adresu e-pošte prije pristupa aplikaciji.", "Spol", "Muško", "Žensko", "Nebinarno", "Nije navedeno", "Tvoja adresa e-pošte već je potvrđena. Možeš se prijaviti.", "Previše pokušaja. Pričekaj malo prije ponovnog slanja e-pošte.", "Nastavi", "Prije pridruživanja Torpilleu", "Prihvaćam pravila EULA", "Pročitaj pravila privatnosti", "Prihvaćam pravila privatnosti", "Za nastavak su potrebna oba pristanka.", "Pregledaj moje pristanke", "Zaboravljena lozinka?", "Unesi e-poštu i lozinku.", "Izradi moj račun", "Pošalji poveznicu", "Slanje nije uspjelo", "Ukloni moju reakciju", "Odgovori", "Otkaži odgovor", "Izvorna poruka nije dostupna", "Ovaj sadržaj više nije dostupan u razgovoru.", "Sadržaj ove obavijesti nije pronađen.", "Prikaži lozinku", "Sakrij lozinku", "Najmanje 6 znakova.", "Račun nije moguće izraditi", "Pročitano i prihvaćeno", "Prije nastavka pročitaj i prihvati pravila EULA i pravila privatnosti.", "Obavezni uvjeti prije prijave ili registracije", "Prihvaćeno na ovom uređaju", "Otvori i prihvati", "Prije prijave pročitaj i prihvati EULA i pravila aplikacije.", "Prije izrade računa pročitaj i prihvati EULA i pravila aplikacije.", "Učitavanje...", "Natrag", "Zatvori", "Odustani", "Izbriši", "Pošalji", "Izradi", "Izrada...", "Galerija", "Početna", "Zajednice", "Profil", "Aktivnost", "Postavke", "Preferencije", "Preferencije po zajednici", "Odaberi kada ti svaka zajednica smije slati obavijesti.", "Aktivnost i zahtjevi", "Nema obavijesti", "Nove obavijesti pojavit će se ovdje.", "Označi sve kao pročitano", "Obavijesti se automatski brišu nakon dva tjedna.", "Obavijesti", "Nema zajednice", "Pridruži se ili izradi zajednicu za postavljanje obavijesti.", "Izradi zajednicu", "Globalna ljestvica", "Posljednja zajednica", "Prikvačene zajednice", "Brze radnje", "Još nema zajednice.", "Izradi svoju prvu zajednicu i počni igrati.", "Javna", "Privatna", "Javna", "Prikvačeno", "Javna zajednica", "Privatna zajednica", "Tvoje zajednice", "Izradi novu zajednicu", "Javni podaci", "Korisničko ime", "Profilna fotografija", "Broj prijatelja", "Uvijek javno", "Neobavezno", "Prikaži moj jezik", "Prikaži moj globalni plasman", "Spremi vidljivost", "Prijatelji", "traži po korisničkom imenu", "Blokirani korisnici", "Blokirani korisnici nestaju iz zajedničkih zajednica, objava i s karte.", "Nema blokiranih korisnika.", "Deblokiraj", "Izbrisati ovaj račun?", "Još nema prijatelja.", "Moji prijatelji", "Broj prijatelja uvijek je javno vidljiv.", "Traži korisničko ime", "Zahtjev za prijateljstvo", "prihvatio/la je tvoj zahtjev za prijateljstvo.", "odbio/la je tvoj zahtjev za prijateljstvo.", "Dodaj", "Traži korisnika", "Javni profil", "Pošalji zahtjev za prijateljstvo", "Jezik", "Nova zajednica", "Stvori ugodno mjesto, odredi tempo i pozovi svoje igrače.", "Naziv", "Vrijeme za odgovor", "Sati", "Minute", "Potvrdi postavke i otvori zajednicu.", "Pravila privatnosti", "Podrška i kontakt", "Pravne informacije i podrška", "Pogledaj informacije o svojim podacima ili se izravno obrati Torpilleu.", "Brisanje…", "Izbrisati ovu zajednicu?", "Trajno izbriši", "Sudionici", "Postavke", "Administrator", "Prijavi", "Prijavi ovaj sadržaj", "Obavezni podaci", "Neobavezni podaci", "Ime", "Prezime", "Dodaj moj datum rođenja", "Datum rođenja", "Mjesto stanovanja", "Kratko predstavljanje", "Nepotpun profil", "Potrebno za izradu zajednice ili pridruživanje:", "Blokiraj ovog korisnika", "Blokirati ovog korisnika?", "Sakrij ovog člana ovdje", "Ukloni iz zajednice", "Neviđene torpille", "Nepročitane poruke", "Napiši poruku...", "Koga želiš torpilirati?", "Odaberi metu", "Nema neviđenih torpille", "Razlog", "Povezani sadržaj", "Po potrebi dodaj kontekst", "Povezan prije manje od 30 min", "Način duha", "Dobro došao", "Odjaviti se?", "Za pristup računu morat ćeš se ponovno prijaviti.", "Izbriši moj račun", "Brisanje računa", "Karta torpilleura", "Prijava nije uspjela", "Podijeli moju lokaciju sada", "Podijeliti moju lokaciju?", "Ukloni moju lokaciju", "Sve", "Odaberi zajednicu", "Slanje torpille...", "Spremi", "Još nema sudionika.", "U redu", "Blokiraj", "Dodaj za prijatelja", "Prijavi ovog korisnika", "Učitavanje medija...", "Tekstna poruka", "Slika", "Video", "Sadržaj", "Ukloni", "Objavi", "Pauza", "Poslušaj", "Svi", "Samo ja", "Zaustavi", "Odaberi fotografiju", "Zamijeni fotografiju", "Nema nove torpille", "Torpille", "Torpille", "Torpille na čekanju", "Snimi odgovor", "Proslijedi", "Već spremljeno", "Spremi u razgovor", "Nepoznat datum", "Traži člana", "Nijedan član ne odgovara pretrazi.", "Član zajednice. Prije slanja možeš prihvatiti, odbiti ili preskočiti.", "Preskoči / odaberi drugog člana", "Odbij i otkaži", "Prihvaćam EULA i pravila Torpillea", "Pročitaj EULA i pravila moderiranja", "Nulta tolerancija", "Natrag na prijavu", "Otvori Postavke", "Kamera nije dostupna", "Dopusti kameru i mikrofon u Postavkama za snimanje torpille.", "Dopusti kameru u Postavkama za fotografiranje.", "Kameru nije moguće pokrenuti. Pokušaj ponovno za trenutak.", "Snimanje videa nije moguće pripremiti. Pokušaj ponovno za trenutak.", "Fotografiju nije moguće snimiti. Pokušaj ponovno.", "Pokreni snimanje", "Zaustavi snimanje", "Dovršavanje videa", "Snimi fotografiju", "Ponovi", "Koristi fotografiju", "Fotografija", "Video", "Promijeni kameru", "Bljeskalica isključena", "Automatska bljeskalica", "Bljeskalica uključena", "Svjetlo zaslona uključeno", "Svjetlina", "Zaključavanje AE/AF", "Zum", "Uredi", "Profilna fotografija neobavezna", "Izreži", "Zvukovi", "Bez zvuka", "Snimi svoj zvuk", "Moj zvuk", "Izvorni zvuk", "Glasnoća zvuka", "Gotovo", "Priprema…", "Medij nije moguće pripremiti. Pokušaj ponovno.", "Dopusti mikrofon u Postavkama za snimanje zvuka.", "Napetost", "Retro", "Chill", "Pobjeda", "Tik-tak", "Bum", "Početak", "Kraj"]
"""#,
        "cs": #"""
["Domů", "Komunity", "Profil", "Žebříček", "Mapa", "Vzpomínky", "Tvůj profil", "Uložit změny", "Ukládání…", "Obnovit heslo", "Zobrazit globální žebříček", "Odhlásit se", "Smazat můj účet", "Mazání účtu…", "Jazyk", "Vzpomínky", "Torpille, které jejich autoři chtěli sdílet s celou aplikací.", "Žádné zveřejněné reels", "Zveřejni torpille, kdykoli ji chceš ukázat světu.", "Komunita", "Zveřejnit také ve Vzpomínkách", "Zveřejněno", "Jazyk aplikace", "Vítej ve svých soukromých komunitách", "Torpille spojuje ověřené členy ve vybraných komunitách s moderováním, blokováním a nahlašováním.", "Přihlásit se", "Zadej své údaje a vstup do svých komunit.", "E-mail", "Heslo", "Potvrdit heslo", "Hesla se neshodují.", "Přihlásit se", "Získej zpět svůj účet a vrať se ke hrám během pár sekund.", "Vytvořit účet", "Klepni sem, pokud ještě nemáš účet.", "Zapomenuté heslo", "Získej e-mail pro obnovení přístupu k účtu.", "Načítání…", "Vytvoř si profil", "Vyber si viditelné uživatelské jméno, aby členové komunity nebyli anonymní.", "E-mail", "Uživatelské jméno", "Pokračovat", "Potvrď svůj profil a vstup do aplikace.", "Je nutné potvrdit e-mail", "Po registraci musíš potvrdit svou e-mailovou adresu, než získáš přístup do aplikace.", "Pohlaví", "Muž", "Žena", "Nebinární", "Neuvedeno", "Tvoje e-mailová adresa je už ověřená. Můžeš se přihlásit.", "Příliš mnoho pokusů. Chvíli počkej, než znovu odešleš e-mail.", "Pokračovat", "Než se připojíš k Torpille", "Přijímám pravidla EULA", "Přečíst zásady ochrany soukromí", "Přijímám zásady ochrany soukromí", "Pro pokračování jsou nutné oba souhlasy.", "Zkontrolovat mé souhlasy", "Zapomenuté heslo?", "Zadej e-mail a heslo.", "Vytvořit můj účet", "Odeslat odkaz", "Odeslání se nezdařilo", "Odebrat mou reakci", "Odpovědět", "Zrušit odpověď", "Původní zpráva není k dispozici", "Tento obsah už v konverzaci není k dispozici.", "Obsah tohoto oznámení se nepodařilo najít.", "Zobrazit heslo", "Skrýt heslo", "Alespoň 6 znaků.", "Účet se nepodařilo vytvořit", "Přečteno a přijato", "Než budeš pokračovat, přečti si a přijmi pravidla EULA a zásady ochrany soukromí.", "Povinné podmínky před přihlášením nebo registrací", "Přijato na tomto zařízení", "Otevřít a přijmout", "Před přihlášením si přečti a přijmi EULA a pravidla aplikace.", "Před vytvořením účtu si přečti a přijmi EULA a pravidla aplikace.", "Načítání...", "Zpět", "Zavřít", "Zrušit", "Smazat", "Odeslat", "Vytvořit", "Vytváření...", "Galerie", "Domů", "Komunity", "Profil", "Aktivita", "Nastavení", "Předvolby", "Předvolby podle komunity", "Vyber, kdy ti může každá komunita posílat oznámení.", "Aktivita a žádosti", "Žádná oznámení", "Nová oznámení se zobrazí zde.", "Označit vše jako přečtené", "Oznámení se automaticky mažou po dvou týdnech.", "Oznámení", "Žádná komunita", "Připoj se ke komunitě nebo ji vytvoř a nastav si oznámení.", "Vytvořit komunitu", "Globální žebříček", "Poslední komunita", "Připnuté komunity", "Rychlé akce", "Zatím žádná komunita.", "Vytvoř svou první komunitu a začni hrát.", "Veřejná", "Soukromá", "Veřejná", "Připnutá", "Veřejná komunita", "Soukromá komunita", "Tvoje komunity", "Vytvořit novou komunitu", "Veřejné informace", "Uživatelské jméno", "Profilová fotka", "Počet přátel", "Vždy veřejné", "Volitelné", "Zobrazit můj jazyk", "Zobrazit mé globální umístění", "Uložit viditelnost", "Přátelé", "hledat podle uživatelského jména", "Zablokovaní uživatelé", "Zablokovaní uživatelé zmizí ze sdílených komunit, kanálů i mapy.", "Žádní zablokovaní uživatelé.", "Odblokovat", "Smazat tento účet?", "Zatím žádní přátelé.", "Moji přátelé", "Počet přátel je vždy veřejně viditelný.", "Hledat uživatelské jméno", "Žádost o přátelství", "přijal(a) tvou žádost o přátelství.", "odmítl(a) tvou žádost o přátelství.", "Přidat", "Hledat uživatele", "Veřejný profil", "Poslat žádost o přátelství", "Jazyk", "Nová komunita", "Vytvoř přívětivé místo, nastav tempo a pozvi své hráče.", "Název", "Doba na odpověď", "Hodiny", "Minuty", "Potvrď nastavení a otevři komunitu.", "Zásady ochrany soukromí", "Podpora a kontakt", "Právní informace a podpora", "Zobraz informace o svých údajích nebo kontaktuj přímo Torpille.", "Mazání…", "Smazat tuto komunitu?", "Smazat natrvalo", "Účastníci", "Nastavení", "Správce", "Nahlásit", "Nahlásit tento obsah", "Povinné údaje", "Volitelné údaje", "Jméno", "Příjmení", "Přidat datum narození", "Datum narození", "Bydliště", "Krátké představení", "Neúplný profil", "Nutné pro vytvoření komunity nebo připojení k ní:", "Zablokovat tohoto uživatele", "Zablokovat tohoto uživatele?", "Skrýt tohoto člena zde", "Odebrat z komunity", "Nezhlédnuté torpille", "Nepřečtené zprávy", "Napiš zprávu...", "Koho chceš torpilovat?", "Vybrat cíl", "Žádná nezhlédnutá torpille", "Důvod", "Související obsah", "V případě potřeby přidej kontext", "Připojen(a) před méně než 30 min", "Režim ducha", "Vítej", "Odhlásit se?", "Pro přístup k účtu se budeš muset znovu přihlásit.", "Smazat můj účet", "Mazání účtu", "Mapa torpilleurů", "Přihlášení se nezdařilo", "Sdílet mou polohu teď", "Sdílet mou polohu?", "Odebrat mou polohu", "Vše", "Vyber komunitu", "Odesílání torpille...", "Uložit", "Zatím žádní účastníci.", "OK", "Zablokovat", "Přidat do přátel", "Nahlásit tohoto uživatele", "Načítání médií...", "Textová zpráva", "Obrázek", "Video", "Obsah", "Odebrat", "Zveřejnit", "Pozastavit", "Poslechnout", "Všichni", "Jen já", "Zastavit", "Vybrat fotku", "Nahradit fotku", "Žádná nová torpille", "Torpille", "Torpille", "Čekající torpille", "Nahrát odpověď", "Poslat dál", "Už uloženo", "Uložit do konverzace", "Neznámé datum", "Hledat člena", "Hledání neodpovídá žádný člen.", "Člen komunity. Před odesláním můžeš přijmout, odmítnout nebo přeskočit.", "Přeskočit / vybrat jiného člena", "Odmítnout a zrušit", "Přijímám EULA a pravidla Torpille", "Přečíst EULA a pravidla moderování", "Nulová tolerance", "Zpět na přihlášení", "Otevřít Nastavení", "Fotoaparát není k dispozici", "V Nastavení povol fotoaparát a mikrofon, abys mohl(a) natočit torpille.", "V Nastavení povol fotoaparát, abys mohl(a) pořídit fotku.", "Fotoaparát se nepodařilo spustit. Zkus to za chvíli znovu.", "Nahrávání videa se nepodařilo připravit. Zkus to za chvíli znovu.", "Fotku se nepodařilo pořídit. Zkus to znovu.", "Spustit nahrávání", "Zastavit nahrávání", "Dokončování videa", "Vyfotit", "Znovu", "Použít fotku", "Fotka", "Video", "Přepnout fotoaparát", "Blesk vypnutý", "Automatický blesk", "Blesk zapnutý", "Světlo obrazovky zapnuté", "Jas", "Zámek AE/AF", "Zoom", "Upravit", "Profilová fotka nepovinná", "Oříznout", "Zvuky", "Bez zvuku", "Nahrát vlastní zvuk", "Můj zvuk", "Původní zvuk", "Hlasitost zvuku", "Hotovo", "Příprava…", "Médium se nepodařilo připravit. Zkus to znovu.", "V Nastavení povol mikrofon, abys mohl(a) nahrát zvuk.", "Napětí", "Retro", "Chill", "Vítězství", "Tik-tak", "Bum", "Začátek", "Konec"]
"""#,
        "da": #"""
["Hjem", "Fællesskaber", "Profil", "Rangliste", "Kort", "Minder", "Din profil", "Gem ændringer", "Gemmer…", "Nulstil adgangskode", "Se global rangliste", "Log ud", "Slet min konto", "Sletter konto…", "Sprog", "Minder", "Torpiller, som skaberne valgte at dele med hele appen.", "Ingen offentliggjorte reels", "Offentliggør en torpille, når du vil vise den til verden.", "Fællesskab", "Offentliggør også i Minder", "Offentliggjort", "Appens sprog", "Velkommen til dine private fællesskaber", "Torpille samler identificerede medlemmer i udvalgte fællesskaber med moderation, blokering og anmeldelse.", "Log ind", "Indtast dine oplysninger for at komme til dine fællesskaber.", "E-mail", "Adgangskode", "Bekræft adgangskode", "De to adgangskoder er ikke ens.", "Log ind", "Få din konto tilbage og fortsæt dine spil på få sekunder.", "Opret en konto", "Tryk her, hvis du ikke har en konto endnu.", "Glemt adgangskode", "Modtag en e-mail for at få adgang til din konto igen.", "Indlæser…", "Opret din profil", "Vælg et synligt brugernavn, så fællesskabets medlemmer ikke er anonyme.", "E-mail", "Brugernavn", "Fortsæt", "Bekræft din profil for at åbne appen.", "Bekræftelse af e-mail påkrævet", "Efter tilmelding skal du bekræfte din e-mailadresse, før du kan bruge appen.", "Køn", "Mand", "Kvinde", "Ikke-binær", "Ikke angivet", "Din e-mailadresse er allerede bekræftet. Du kan logge ind.", "For mange forsøg. Vent lidt, før du sender en ny e-mail.", "Fortsæt", "Før du bliver en del af Torpille", "Jeg accepterer EULA-reglerne", "Læs privatlivspolitikken", "Jeg accepterer privatlivspolitikken", "Begge accepter er påkrævet for at fortsætte.", "Se mine accepter", "Glemt adgangskode?", "Indtast din e-mail og adgangskode.", "Opret min konto", "Send linket", "Kunne ikke sende", "Fjern min reaktion", "Svar", "Annuller svar", "Oprindelig besked utilgængelig", "Dette indhold er ikke længere tilgængeligt i samtalen.", "Indholdet af denne notifikation kunne ikke findes.", "Vis adgangskode", "Skjul adgangskode", "Mindst 6 tegn.", "Kontoen kunne ikke oprettes", "Læst og accepteret", "Læs og accepter EULA-reglerne og privatlivspolitikken, før du fortsætter.", "Påkrævede vilkår før login eller tilmelding", "Accepteret på denne enhed", "Åbn og accepter", "Læs og accepter EULA og appens regler, før du logger ind.", "Læs og accepter EULA og appens regler, før du opretter en konto.", "Indlæser...", "Tilbage", "Luk", "Annuller", "Slet", "Send", "Opret", "Opretter...", "Galleri", "Hjem", "Fællesskaber", "Profil", "Aktivitet", "Indstillinger", "Præferencer", "Præferencer pr. fællesskab", "Vælg, hvornår hvert fællesskab må sende dig notifikationer.", "Aktivitet og anmodninger", "Ingen notifikationer", "Nye notifikationer vises her.", "Markér alle som læst", "Notifikationer slettes automatisk efter to uger.", "Notifikationer", "Intet fællesskab", "Bliv medlem af eller opret et fællesskab for at indstille dine notifikationer.", "Opret et fællesskab", "Global rangliste", "Seneste fællesskab", "Fastgjorte fællesskaber", "Hurtige handlinger", "Intet fællesskab endnu.", "Opret dit første fællesskab for at begynde at spille.", "Offentligt", "Privat", "Offentligt", "Fastgjort", "Offentligt fællesskab", "Privat fællesskab", "Dine fællesskaber", "Opret et nyt fællesskab", "Offentlige oplysninger", "Brugernavn", "Profilbillede", "Antal venner", "Altid offentligt", "Valgfrit", "Vis mit sprog", "Vis min globale placering", "Gem synlighed", "Venner", "søg efter brugernavn", "Blokerede brugere", "Blokerede brugere forsvinder fra fælles fællesskaber, feeds og kortet.", "Ingen blokerede brugere.", "Fjern blokering", "Slet denne konto?", "Ingen venner endnu.", "Mine venner", "Antallet af venner er altid offentligt.", "Søg efter et brugernavn", "Venneanmodning", "har accepteret din venneanmodning.", "har afslået din venneanmodning.", "Tilføj", "Søg efter en bruger", "Offentlig profil", "Send venneanmodning", "Sprog", "Nyt fællesskab", "Skab et imødekommende sted, vælg tempoet og inviter dine spillere.", "Navn", "Svartid", "Timer", "Minutter", "Bekræft indstillingerne og åbn fællesskabet.", "Privatlivspolitik", "Support og kontakt", "Juridiske oplysninger og support", "Se oplysninger om dine data, eller kontakt Torpille direkte.", "Sletter…", "Slet dette fællesskab?", "Slet permanent", "Deltagere", "Indstillinger", "Administrator", "Anmeld", "Anmeld dette indhold", "Påkrævede oplysninger", "Valgfrie oplysninger", "Fornavn", "Efternavn", "Tilføj min fødselsdato", "Fødselsdato", "Bopæl", "Kort præsentation", "Profil ufuldstændig", "Påkrævet for at oprette eller blive medlem af et fællesskab:", "Bloker denne bruger", "Bloker denne bruger?", "Skjul dette medlem her", "Fjern fra fællesskabet", "Usete torpiller", "Ulæste beskeder", "Skriv en besked...", "Hvem vil du torpillere?", "Vælg mål", "Ingen uset torpille", "Årsag", "Berørt indhold", "Tilføj kontekst om nødvendigt", "Forbundet for under 30 min siden", "Spøgelsestilstand", "Velkommen", "Log ud?", "Du skal logge ind igen for at få adgang til din konto.", "Slet min konto", "Sletter konto", "Torpilleur-kort", "Kunne ikke logge ind", "Del min placering nu", "Del min placering?", "Fjern min placering", "Alle", "Vælg et fællesskab", "Sender torpille...", "Gem", "Ingen deltagere endnu.", "OK", "Bloker", "Tilføj som ven", "Anmeld denne bruger", "Indlæser medier...", "Tekstbesked", "Billede", "Video", "Indhold", "Fjern", "Offentliggør", "Pause", "Lyt", "Alle", "Kun mig", "Stop", "Vælg et foto", "Udskift foto", "Ingen ny torpille", "Torpille", "Torpiller", "Ventende torpille", "Optag svaret", "Send videre til", "Allerede gemt", "Gem i samtalen", "Ukendt dato", "Søg efter et medlem", "Intet medlem matcher søgningen.", "Fællesskabsmedlem. Du kan acceptere, afslå eller springe over, før du sender.", "Spring over / vælg et andet medlem", "Afslå og annuller", "Jeg accepterer Torpilles EULA og regler", "Læs EULA og moderationsreglerne", "Nultolerance", "Tilbage til login", "Åbn Indstillinger", "Kamera utilgængeligt", "Tillad kamera og mikrofon i Indstillinger for at filme en torpille.", "Tillad kameraet i Indstillinger for at tage et foto.", "Kameraet kunne ikke starte. Prøv igen om lidt.", "Videooptagelsen kunne ikke forberedes. Prøv igen om lidt.", "Fotoet kunne ikke tages. Prøv igen.", "Start optagelse", "Stop optagelse", "Færdiggør video", "Tag foto", "Tag om", "Brug foto", "Foto", "Video", "Skift kamera", "Blitz fra", "Automatisk blitz", "Blitz til", "Skærmlys til", "Lysstyrke", "AE/AF-lås", "Zoom", "Rediger", "Profilbillede valgfrit", "Klip", "Lyde", "Ingen lyd", "Optag min lyd", "Min lyd", "Original lyd", "Lydstyrke", "Færdig", "Forbereder…", "Mediet kunne ikke forberedes. Prøv igen.", "Tillad mikrofonen i Indstillinger for at optage en lyd.", "Spænding", "Retro", "Chill", "Sejr", "Tik-tak", "Bum", "Start", "Slut"]
"""#,
        "nl": #"""
["Home", "Communities", "Profiel", "Ranglijst", "Kaart", "Herinneringen", "Jouw profiel", "Wijzigingen opslaan", "Opslaan…", "Wachtwoord opnieuw instellen", "Wereldwijde ranglijst bekijken", "Afmelden", "Mijn account verwijderen", "Account wordt verwijderd…", "Taal", "Herinneringen", "Torpilles die hun makers met de hele app wilden delen.", "Geen gepubliceerde reels", "Publiceer een torpille wanneer je die aan de wereld wilt laten zien.", "Community", "Ook publiceren in Herinneringen", "Gepubliceerd", "Taal van de app", "Welkom in je privécommunities", "Torpille verbindt geïdentificeerde leden binnen gekozen communities, met moderatie, blokkeren en melden.", "Inloggen", "Voer je gegevens in om je communities te openen.", "E-mail", "Wachtwoord", "Bevestig wachtwoord", "De twee wachtwoorden komen niet overeen.", "Inloggen", "Krijg je account terug en ga in een paar seconden verder met je spellen.", "Account aanmaken", "Tik hier als je nog geen account hebt.", "Wachtwoord vergeten", "Ontvang een e-mail om weer toegang tot je account te krijgen.", "Laden…", "Maak je profiel aan", "Kies een zichtbare gebruikersnaam zodat communityleden niet anoniem zijn.", "E-mail", "Gebruikersnaam", "Doorgaan", "Bevestig je profiel om de app te openen.", "E-mailbevestiging vereist", "Na het aanmelden moet je je e-mailadres bevestigen voordat je de app kunt gebruiken.", "Geslacht", "Man", "Vrouw", "Non-binair", "Niet opgegeven", "Je e-mailadres is al bevestigd. Je kunt inloggen.", "Te veel pogingen. Wacht even voordat je opnieuw een e-mail verstuurt.", "Doorgaan", "Voordat je Torpille gebruikt", "Ik accepteer de EULA-regels", "Lees het privacybeleid", "Ik accepteer het privacybeleid", "Beide akkoorden zijn vereist om door te gaan.", "Mijn akkoorden bekijken", "Wachtwoord vergeten?", "Voer je e-mail en wachtwoord in.", "Mijn account aanmaken", "Link versturen", "Versturen mislukt", "Mijn reactie verwijderen", "Antwoorden", "Antwoord annuleren", "Oorspronkelijk bericht niet beschikbaar", "Deze inhoud is niet meer beschikbaar in het gesprek.", "De inhoud van deze melding is niet gevonden.", "Wachtwoord tonen", "Wachtwoord verbergen", "Minstens 6 tekens.", "Account aanmaken mislukt", "Gelezen en geaccepteerd", "Lees en accepteer de EULA-regels en het privacybeleid voordat je doorgaat.", "Verplichte voorwaarden voor inloggen of registreren", "Geaccepteerd op dit apparaat", "Openen en accepteren", "Lees en accepteer de EULA en de regels van de app voordat je inlogt.", "Lees en accepteer de EULA en de regels van de app voordat je een account aanmaakt.", "Laden...", "Terug", "Sluiten", "Annuleren", "Verwijderen", "Versturen", "Aanmaken", "Aanmaken...", "Galerij", "Home", "Communities", "Profiel", "Activiteit", "Instellingen", "Voorkeuren", "Voorkeuren per community", "Kies wanneer elke community je meldingen mag sturen.", "Activiteit en verzoeken", "Geen meldingen", "Nieuwe meldingen verschijnen hier.", "Alles als gelezen markeren", "Meldingen worden na twee weken automatisch verwijderd.", "Meldingen", "Geen community", "Word lid van of maak een community om je meldingen in te stellen.", "Community aanmaken", "Wereldwijde ranglijst", "Laatste community", "Vastgezette communities", "Snelle acties", "Nog geen community.", "Maak je eerste community aan om te beginnen met spelen.", "Openbaar", "Privé", "Openbaar", "Vastgezet", "Openbare community", "Privécommunity", "Jouw communities", "Nieuwe community aanmaken", "Openbare informatie", "Gebruikersnaam", "Profielfoto", "Aantal vrienden", "Altijd openbaar", "Optioneel", "Mijn taal tonen", "Mijn wereldwijde ranking tonen", "Zichtbaarheid opslaan", "Vrienden", "zoeken op gebruikersnaam", "Geblokkeerde gebruikers", "Geblokkeerde gebruikers verdwijnen uit gedeelde communities, feeds en de kaart.", "Geen geblokkeerde gebruikers.", "Deblokkeren", "Dit account verwijderen?", "Nog geen vrienden.", "Mijn vrienden", "Het aantal vrienden is altijd openbaar.", "Zoek een gebruikersnaam", "Vriendschapsverzoek", "heeft je vriendschapsverzoek geaccepteerd.", "heeft je vriendschapsverzoek geweigerd.", "Toevoegen", "Zoek een gebruiker", "Openbaar profiel", "Vriendschapsverzoek sturen", "Taal", "Nieuwe community", "Maak een gastvrije plek, kies het tempo en nodig je spelers uit.", "Naam", "Reactietijd", "Uren", "Minuten", "Bevestig de instellingen en open de community.", "Privacybeleid", "Ondersteuning en contact", "Juridische informatie en ondersteuning", "Bekijk informatie over je gegevens of neem rechtstreeks contact op met Torpille.", "Verwijderen…", "Deze community verwijderen?", "Definitief verwijderen", "Deelnemers", "Instellingen", "Beheerder", "Melden", "Deze inhoud melden", "Verplichte informatie", "Optionele informatie", "Voornaam", "Achternaam", "Mijn geboortedatum toevoegen", "Geboortedatum", "Woonplaats", "Korte bio", "Profiel onvolledig", "Vereist om een community aan te maken of lid te worden:", "Deze gebruiker blokkeren", "Deze gebruiker blokkeren?", "Dit lid hier verbergen", "Uit de community verwijderen", "Ongeziene torpilles", "Ongelezen berichten", "Schrijf een bericht...", "Wie wil je torpilleren?", "Kies een doelwit", "Geen ongeziene torpille", "Reden", "Betreffende inhoud", "Voeg zo nodig context toe", "Minder dan 30 min geleden verbonden", "Spookmodus", "Welkom", "Afmelden?", "Je moet opnieuw inloggen om je account te gebruiken.", "Mijn account verwijderen", "Account wordt verwijderd", "Torpilleurskaart", "Inloggen mislukt", "Mijn locatie nu delen", "Mijn locatie delen?", "Mijn locatie verwijderen", "Alle", "Kies een community", "Torpille versturen...", "Opslaan", "Nog geen deelnemers.", "OK", "Blokkeren", "Als vriend toevoegen", "Deze gebruiker melden", "Media laden...", "Tekstbericht", "Afbeelding", "Video", "Inhoud", "Verwijderen", "Publiceren", "Pauze", "Luisteren", "Iedereen", "Alleen ik", "Stoppen", "Kies een foto", "Foto vervangen", "Geen nieuwe torpille", "Torpille", "Torpilles", "Openstaande torpille", "Antwoord opnemen", "Doorsturen naar", "Al opgeslagen", "Opslaan in gesprek", "Onbekende datum", "Zoek een lid", "Geen lid komt overeen met deze zoekopdracht.", "Communitylid. Je kunt accepteren, weigeren of overslaan voordat je verstuurt.", "Overslaan / ander lid kiezen", "Weigeren en annuleren", "Ik accepteer de EULA en de regels van Torpille", "Lees de EULA en de moderatieregels", "Nultolerantie", "Terug naar inloggen", "Instellingen openen", "Camera niet beschikbaar", "Geef in Instellingen toegang tot camera en microfoon om een torpille te filmen.", "Geef in Instellingen toegang tot de camera om een foto te maken.", "Kan de camera niet starten. Probeer het zo opnieuw.", "Kan de video-opname niet voorbereiden. Probeer het zo opnieuw.", "Kan de foto niet maken. Probeer opnieuw.", "Opname starten", "Opname stoppen", "Video afronden", "Foto maken", "Opnieuw", "Foto gebruiken", "Foto", "Video", "Camera wisselen", "Flitser uit", "Automatische flitser", "Flitser aan", "Schermlicht aan", "Helderheid", "AE/AF-vergrendeling", "Zoom", "Bewerken", "Profielfoto optioneel", "Inkorten", "Geluiden", "Geen geluid", "Mijn geluid opnemen", "Mijn geluid", "Origineel geluid", "Volume van het geluid", "Klaar", "Voorbereiden…", "Kan de media niet voorbereiden. Probeer opnieuw.", "Geef in Instellingen toegang tot de microfoon om een geluid op te nemen.", "Spanning", "Retro", "Chill", "Overwinning", "Tik-tak", "Boem", "Begin", "Einde"]
"""#,
        "et": #"""
["Avaleht", "Kogukonnad", "Profiil", "Edetabel", "Kaart", "Mälestused", "Sinu profiil", "Salvesta muudatused", "Salvestamine…", "Lähtesta parool", "Vaata üldist edetabelit", "Logi välja", "Kustuta minu konto", "Konto kustutamine…", "Keel", "Mälestused", "Torpille'id, mida nende loojad otsustasid jagada kogu rakendusega.", "Avaldatud klippe pole", "Avalda torpille, kui tahad seda maailmale näidata.", "Kogukond", "Avalda ka Mälestustes", "Avaldatud", "Rakenduse keel", "Tere tulemast oma privaatsetesse kogukondadesse", "Torpille ühendab tuvastatud liikmeid valitud kogukondades, koos modereerimise, blokeerimise ja teavitamisega.", "Logi sisse", "Sisesta oma andmed, et pääseda oma kogukondadesse.", "E-post", "Parool", "Kinnita parool", "Paroolid ei kattu.", "Logi sisse", "Saa oma konto tagasi ja jätka mänge mõne sekundiga.", "Loo konto", "Puuduta siin, kui sul pole veel kontot.", "Unustasin parooli", "Saa e-kiri, et taastada juurdepääs oma kontole.", "Laadimine…", "Loo oma profiil", "Vali nähtav kasutajanimi, et kogukonna liikmed poleks anonüümsed.", "E-post", "Kasutajanimi", "Jätka", "Kinnita oma profiil, et rakendusse siseneda.", "Vajalik on e-posti kinnitus", "Pärast registreerumist pead kinnitama oma e-posti aadressi, enne kui saad rakendust kasutada.", "Sugu", "Mees", "Naine", "Mittebinaarne", "Pole määratud", "Sinu e-posti aadress on juba kinnitatud. Võid sisse logida.", "Liiga palju katseid. Oota veidi, enne kui saadad uue e-kirja.", "Jätka", "Enne Torpille'iga liitumist", "Nõustun EULA reeglitega", "Loe privaatsuspoliitikat", "Nõustun privaatsuspoliitikaga", "Jätkamiseks on vaja mõlemat nõusolekut.", "Vaata minu nõusolekuid", "Unustasid parooli?", "Sisesta e-post ja parool.", "Loo minu konto", "Saada link", "Saatmine ebaõnnestus", "Eemalda minu reaktsioon", "Vasta", "Tühista vastus", "Algne sõnum pole saadaval", "See sisu pole vestluses enam saadaval.", "Selle teavituse sisu ei leitud.", "Näita parooli", "Peida parool", "Vähemalt 6 tähemärki.", "Kontot ei õnnestunud luua", "Loetud ja nõustutud", "Loe ja nõustu EULA reeglite ja privaatsuspoliitikaga, enne kui jätkad.", "Kohustuslikud tingimused enne sisselogimist või registreerumist", "Nõustutud selles seadmes", "Ava ja nõustu", "Loe ja nõustu EULA ja rakenduse reeglitega enne sisselogimist.", "Loe ja nõustu EULA ja rakenduse reeglitega enne konto loomist.", "Laadimine...", "Tagasi", "Sulge", "Tühista", "Kustuta", "Saada", "Loo", "Loomine...", "Galerii", "Avaleht", "Kogukonnad", "Profiil", "Tegevus", "Seaded", "Eelistused", "Eelistused kogukonniti", "Vali, millal iga kogukond võib sulle teavitusi saata.", "Tegevus ja taotlused", "Teavitusi pole", "Uued teavitused ilmuvad siia.", "Märgi kõik loetuks", "Teavitused kustutatakse automaatselt kahe nädala pärast.", "Teavitused", "Kogukond puudub", "Liitu kogukonnaga või loo see, et teavitusi seadistada.", "Loo kogukond", "Üldine edetabel", "Viimane kogukond", "Kinnitatud kogukonnad", "Kiirtoimingud", "Kogukonda veel pole.", "Loo oma esimene kogukond, et mängimist alustada.", "Avalik", "Privaatne", "Avalik", "Kinnitatud", "Avalik kogukond", "Privaatne kogukond", "Sinu kogukonnad", "Loo uus kogukond", "Avalik teave", "Kasutajanimi", "Profiilipilt", "Sõprade arv", "Alati avalik", "Valikuline", "Näita minu keelt", "Näita minu kohta üldises edetabelis", "Salvesta nähtavus", "Sõbrad", "otsi kasutajanime järgi", "Blokeeritud kasutajad", "Blokeeritud kasutajad kaovad ühistest kogukondadest, voogudest ja kaardilt.", "Blokeeritud kasutajaid pole.", "Eemalda blokeering", "Kas kustutada see konto?", "Sõpru veel pole.", "Minu sõbrad", "Sõprade arv on alati avalikult nähtav.", "Otsi kasutajanime", "Sõbrakutse", "võttis su sõbrakutse vastu.", "lükkas su sõbrakutse tagasi.", "Lisa", "Otsi kasutajat", "Avalik profiil", "Saada sõbrakutse", "Keel", "Uus kogukond", "Loo sõbralik koht, määra tempo ja kutsu oma mängijad.", "Nimi", "Vastamisaeg", "Tunnid", "Minutid", "Kinnita seaded ja ava kogukond.", "Privaatsuspoliitika", "Tugi ja kontakt", "Õigusteave ja tugi", "Vaata teavet oma andmete kohta või võta otse ühendust Torpille'iga.", "Kustutamine…", "Kas kustutada see kogukond?", "Kustuta jäädavalt", "Osalejad", "Seaded", "Administraator", "Teavita", "Teavita sellest sisust", "Kohustuslik teave", "Valikuline teave", "Eesnimi", "Perekonnanimi", "Lisa minu sünnikuupäev", "Sünnikuupäev", "Elukoht", "Lühitutvustus", "Profiil pole täielik", "Vajalik kogukonna loomiseks või sellega liitumiseks:", "Blokeeri see kasutaja", "Kas blokeerida see kasutaja?", "Peida see liige siin", "Eemalda kogukonnast", "Vaatamata torpille'id", "Lugemata sõnumid", "Kirjuta sõnum...", "Keda tahad torpedeerida?", "Vali sihtmärk", "Vaatamata torpille'it pole", "Põhjus", "Seotud sisu", "Lisa vajadusel taustteavet", "Ühendatud vähem kui 30 min tagasi", "Kummitusrežiim", "Tere tulemast", "Kas logida välja?", "Konto kasutamiseks pead uuesti sisse logima.", "Kustuta minu konto", "Konto kustutamine", "Torpilleuride kaart", "Sisselogimine ebaõnnestus", "Jaga minu asukohta kohe", "Kas jagada minu asukohta?", "Eemalda minu asukoht", "Kõik", "Vali kogukond", "Torpille saatmine...", "Salvesta", "Osalejaid veel pole.", "OK", "Blokeeri", "Lisa sõbraks", "Teavita sellest kasutajast", "Meedia laadimine...", "Tekstisõnum", "Pilt", "Video", "Sisu", "Eemalda", "Avalda", "Paus", "Kuula", "Kõik", "Ainult mina", "Peata", "Vali foto", "Asenda foto", "Uut torpille'it pole", "Torpille", "Torpille'id", "Ootel torpille", "Salvesta vastus", "Saada edasi", "Juba salvestatud", "Salvesta vestlusesse", "Tundmatu kuupäev", "Otsi liiget", "Ükski liige ei vasta otsingule.", "Kogukonna liige. Enne saatmist võid nõustuda, keelduda või vahele jätta.", "Jäta vahele / vali teine liige", "Keeldu ja tühista", "Nõustun Torpille'i EULA ja reeglitega", "Loe EULA-t ja modereerimisreegleid", "Nulltolerants", "Tagasi sisselogimisse", "Ava Seaded", "Kaamera pole saadaval", "Luba Seadetes kaamera ja mikrofon, et filmida torpille.", "Luba Seadetes kaamera, et pildistada.", "Kaamerat ei õnnestunud käivitada. Proovi hetke pärast uuesti.", "Videosalvestust ei õnnestunud ette valmistada. Proovi hetke pärast uuesti.", "Pilti ei õnnestunud teha. Proovi uuesti.", "Alusta salvestamist", "Peata salvestamine", "Video lõpetamine", "Tee pilt", "Uuesti", "Kasuta pilti", "Foto", "Video", "Vaheta kaamerat", "Välk väljas", "Automaatne välk", "Välk sees", "Ekraanivalgus sees", "Heledus", "AE/AF lukk", "Suum", "Muuda", "Profiilipilt valikuline", "Kärbi", "Helid", "Heli pole", "Salvesta oma heli", "Minu heli", "Algne heli", "Helitugevus", "Valmis", "Ettevalmistamine…", "Meediat ei õnnestunud ette valmistada. Proovi uuesti.", "Luba Seadetes mikrofon, et heli salvestada.", "Põnevus", "Retro", "Chill", "Võit", "Tiksu-taksu", "Pauh", "Algus", "Lõpp"]
"""#,
        "fi": #"""
["Koti", "Yhteisöt", "Profiili", "Tulostaulu", "Kartta", "Muistot", "Profiilisi", "Tallenna muutokset", "Tallennetaan…", "Nollaa salasana", "Näytä maailmanlaajuinen tulostaulu", "Kirjaudu ulos", "Poista tilini", "Tiliä poistetaan…", "Kieli", "Muistot", "Torpillet, jotka niiden tekijät halusivat jakaa koko sovellukselle.", "Ei julkaistuja reelejä", "Julkaise torpille, kun haluat näyttää sen maailmalle.", "Yhteisö", "Julkaise myös Muistoihin", "Julkaistu", "Sovelluksen kieli", "Tervetuloa yksityisiin yhteisöihisi", "Torpille yhdistää tunnistetut jäsenet valituissa yhteisöissä moderoinnin, eston ja ilmoittamisen avulla.", "Kirjaudu sisään", "Syötä tunnuksesi päästäksesi yhteisöihisi.", "Sähköposti", "Salasana", "Vahvista salasana", "Salasanat eivät täsmää.", "Kirjaudu sisään", "Palauta tilisi ja jatka pelejäsi sekunneissa.", "Luo tili", "Napauta tästä, jos sinulla ei vielä ole tiliä.", "Unohtunut salasana", "Saat sähköpostin, jolla pääset taas tilillesi.", "Ladataan…", "Luo profiilisi", "Valitse näkyvä käyttäjänimi, jotta yhteisön jäsenet eivät ole nimettömiä.", "Sähköposti", "Käyttäjänimi", "Jatka", "Vahvista profiilisi siirtyäksesi sovellukseen.", "Sähköpostin vahvistus vaaditaan", "Rekisteröitymisen jälkeen sinun on vahvistettava sähköpostiosoitteesi ennen sovelluksen käyttöä.", "Sukupuoli", "Mies", "Nainen", "Muunsukupuolinen", "Ei ilmoitettu", "Sähköpostiosoitteesi on jo vahvistettu. Voit kirjautua sisään.", "Liian monta yritystä. Odota hetki ennen kuin lähetät uuden sähköpostin.", "Jatka", "Ennen kuin liityt Torpilleen", "Hyväksyn EULA-säännöt", "Lue tietosuojakäytäntö", "Hyväksyn tietosuojakäytännön", "Molemmat hyväksynnät vaaditaan jatkamiseen.", "Tarkista hyväksyntäni", "Unohtuiko salasana?", "Syötä sähköpostiosoitteesi ja salasanasi.", "Luo tilini", "Lähetä linkki", "Lähetys epäonnistui", "Poista reaktioni", "Vastaa", "Peruuta vastaus", "Alkuperäinen viesti ei saatavilla", "Tämä sisältö ei ole enää saatavilla keskustelussa.", "Tämän ilmoituksen sisältöä ei löytynyt.", "Näytä salasana", "Piilota salasana", "Vähintään 6 merkkiä.", "Tilin luominen epäonnistui", "Luettu ja hyväksytty", "Lue ja hyväksy EULA-säännöt ja tietosuojakäytäntö ennen kuin jatkat.", "Pakolliset ehdot ennen kirjautumista tai rekisteröitymistä", "Hyväksytty tällä laitteella", "Avaa ja hyväksy", "Lue ja hyväksy EULA ja sovelluksen säännöt ennen kirjautumista.", "Lue ja hyväksy EULA ja sovelluksen säännöt ennen tilin luomista.", "Ladataan...", "Takaisin", "Sulje", "Peruuta", "Poista", "Lähetä", "Luo", "Luodaan...", "Galleria", "Koti", "Yhteisöt", "Profiili", "Toiminta", "Asetukset", "Asetukset", "Asetukset yhteisöittäin", "Valitse, milloin kukin yhteisö voi lähettää sinulle ilmoituksia.", "Toiminta ja pyynnöt", "Ei ilmoituksia", "Uudet ilmoitukset näkyvät tässä.", "Merkitse kaikki luetuiksi", "Ilmoitukset poistetaan automaattisesti kahden viikon kuluttua.", "Ilmoitukset", "Ei yhteisöä", "Liity yhteisöön tai luo sellainen asettaaksesi ilmoitukset.", "Luo yhteisö", "Maailmanlaajuinen tulostaulu", "Viimeisin yhteisö", "Kiinnitetyt yhteisöt", "Pikatoiminnot", "Ei vielä yhteisöä.", "Luo ensimmäinen yhteisösi aloittaaksesi pelaamisen.", "Julkinen", "Yksityinen", "Julkinen", "Kiinnitetty", "Julkinen yhteisö", "Yksityinen yhteisö", "Yhteisösi", "Luo uusi yhteisö", "Julkiset tiedot", "Käyttäjänimi", "Profiilikuva", "Ystävien määrä", "Aina julkinen", "Valinnainen", "Näytä kieleni", "Näytä maailmanlaajuinen sijoitukseni", "Tallenna näkyvyys", "Ystävät", "hae käyttäjänimellä", "Estetyt käyttäjät", "Estetyt käyttäjät katoavat yhteisistä yhteisöistä, syötteistä ja kartalta.", "Ei estettyjä käyttäjiä.", "Poista esto", "Poistetaanko tämä tili?", "Ei vielä ystäviä.", "Ystäväni", "Ystävien määrä on aina julkinen.", "Hae käyttäjänimeä", "Kaveripyyntö", "hyväksyi kaveripyyntösi.", "hylkäsi kaveripyyntösi.", "Lisää", "Hae käyttäjää", "Julkinen profiili", "Lähetä kaveripyyntö", "Kieli", "Uusi yhteisö", "Luo viihtyisä paikka, valitse tahti ja kutsu pelaajasi.", "Nimi", "Vastausaika", "Tunnit", "Minuutit", "Vahvista asetukset ja avaa yhteisö.", "Tietosuojakäytäntö", "Tuki ja yhteystiedot", "Oikeudelliset tiedot ja tuki", "Katso tietoja tiedoistasi tai ota yhteyttä suoraan Torpilleen.", "Poistetaan…", "Poistetaanko tämä yhteisö?", "Poista pysyvästi", "Osallistujat", "Asetukset", "Ylläpitäjä", "Ilmoita", "Ilmoita tästä sisällöstä", "Pakolliset tiedot", "Valinnaiset tiedot", "Etunimi", "Sukunimi", "Lisää syntymäaikani", "Syntymäaika", "Asuinpaikka", "Lyhyt esittely", "Profiili keskeneräinen", "Vaaditaan yhteisön luomiseen tai siihen liittymiseen:", "Estä tämä käyttäjä", "Estetäänkö tämä käyttäjä?", "Piilota tämä jäsen täällä", "Poista yhteisöstä", "Katsomattomat torpillet", "Lukemattomat viestit", "Kirjoita viesti...", "Kenet haluat torpillata?", "Valitse kohde", "Ei katsomattomia torpillejä", "Syy", "Kyseessä oleva sisältö", "Lisää tarvittaessa taustatietoa", "Yhdistetty alle 30 min sitten", "Haamutila", "Tervetuloa", "Kirjaudutaanko ulos?", "Sinun on kirjauduttava uudelleen päästäksesi tilillesi.", "Poista tilini", "Tiliä poistetaan", "Torpilleur-kartta", "Kirjautuminen epäonnistui", "Jaa sijaintini nyt", "Jaetaanko sijaintini?", "Poista sijaintini", "Kaikki", "Valitse yhteisö", "Lähetetään torpillea...", "Tallenna", "Ei vielä osallistujia.", "OK", "Estä", "Lisää ystäväksi", "Ilmoita tästä käyttäjästä", "Ladataan mediaa...", "Tekstiviesti", "Kuva", "Video", "Sisältö", "Poista", "Julkaise", "Tauko", "Kuuntele", "Kaikki", "Vain minä", "Pysäytä", "Valitse kuva", "Vaihda kuva", "Ei uutta torpillea", "Torpille", "Torpillet", "Odottava torpille", "Nauhoita vastaus", "Lähetä eteenpäin", "Jo tallennettu", "Tallenna keskusteluun", "Tuntematon päivämäärä", "Hae jäsentä", "Yksikään jäsen ei vastaa hakua.", "Yhteisön jäsen. Voit hyväksyä, hylätä tai ohittaa ennen lähettämistä.", "Ohita / valitse toinen jäsen", "Hylkää ja peruuta", "Hyväksyn Torpillen EULA:n ja säännöt", "Lue EULA ja moderointisäännöt", "Nollatoleranssi", "Takaisin kirjautumiseen", "Avaa Asetukset", "Kamera ei ole käytettävissä", "Salli kamera ja mikrofoni Asetuksissa kuvataksesi torpillen.", "Salli kamera Asetuksissa ottaaksesi kuvan.", "Kameraa ei voitu käynnistää. Yritä hetken kuluttua uudelleen.", "Videotallennusta ei voitu valmistella. Yritä hetken kuluttua uudelleen.", "Kuvaa ei voitu ottaa. Yritä uudelleen.", "Aloita tallennus", "Lopeta tallennus", "Viimeistellään videota", "Ota kuva", "Ota uudelleen", "Käytä kuvaa", "Kuva", "Video", "Vaihda kameraa", "Salama pois", "Automaattinen salama", "Salama päällä", "Näytön valo päällä", "Kirkkaus", "AE/AF-lukitus", "Zoomaus", "Muokkaa", "Profiilikuva valinnainen", "Leikkaa", "Äänet", "Ei ääntä", "Nauhoita oma ääni", "Oma ääni", "Alkuperäinen ääni", "Äänenvoimakkuus", "Valmis", "Valmistellaan…", "Mediaa ei voitu valmistella. Yritä uudelleen.", "Salli mikrofoni Asetuksissa nauhoittaaksesi äänen.", "Jännitys", "Retro", "Chill", "Voitto", "Tik-tak", "Pum", "Alku", "Loppu"]
"""#,
        "el": #"""
["Αρχική", "Κοινότητες", "Προφίλ", "Κατάταξη", "Χάρτης", "Αναμνήσεις", "Το προφίλ σου", "Αποθήκευση αλλαγών", "Αποθήκευση…", "Επαναφορά κωδικού", "Προβολή παγκόσμιας κατάταξης", "Αποσύνδεση", "Διαγραφή του λογαριασμού μου", "Διαγραφή λογαριασμού…", "Γλώσσα", "Αναμνήσεις", "Torpille που οι δημιουργοί τους επέλεξαν να μοιραστούν με όλη την εφαρμογή.", "Δεν υπάρχουν δημοσιευμένα reels", "Δημοσίευσε μια torpille όποτε θέλεις να τη δείξεις στον κόσμο.", "Κοινότητα", "Δημοσίευση και στις Αναμνήσεις", "Δημοσιεύτηκε", "Γλώσσα εφαρμογής", "Καλώς ήρθες στις ιδιωτικές σου κοινότητες", "Το Torpille συνδέει ταυτοποιημένα μέλη σε επιλεγμένες κοινότητες, με εποπτεία, αποκλεισμό και αναφορές.", "Σύνδεση", "Εισάγαγε τα στοιχεία σου για να μπεις στις κοινότητές σου.", "Email", "Κωδικός", "Επιβεβαίωση κωδικού", "Οι δύο κωδικοί δεν ταιριάζουν.", "Σύνδεση", "Ανάκτησε τον λογαριασμό σου και συνέχισε τα παιχνίδια σου σε δευτερόλεπτα.", "Δημιουργία λογαριασμού", "Πάτησε εδώ αν δεν έχεις ακόμα λογαριασμό.", "Ξέχασα τον κωδικό", "Λάβε ένα email για να ανακτήσεις την πρόσβαση στον λογαριασμό σου.", "Φόρτωση…", "Δημιούργησε το προφίλ σου", "Διάλεξε ένα ορατό όνομα χρήστη ώστε τα μέλη της κοινότητας να μην είναι ανώνυμα.", "Email", "Όνομα χρήστη", "Συνέχεια", "Επιβεβαίωσε το προφίλ σου για να μπεις στην εφαρμογή.", "Απαιτείται επιβεβαίωση email", "Μετά την εγγραφή πρέπει να επιβεβαιώσεις τη διεύθυνση email σου πριν χρησιμοποιήσεις την εφαρμογή.", "Φύλο", "Άνδρας", "Γυναίκα", "Μη δυαδικό", "Δεν δηλώθηκε", "Η διεύθυνση email σου έχει ήδη επιβεβαιωθεί. Μπορείς να συνδεθείς.", "Πάρα πολλές προσπάθειες. Περίμενε λίγο πριν στείλεις ξανά email.", "Συνέχεια", "Πριν γίνεις μέλος του Torpille", "Αποδέχομαι τους κανόνες EULA", "Διάβασε την πολιτική απορρήτου", "Αποδέχομαι την πολιτική απορρήτου", "Και οι δύο αποδοχές απαιτούνται για να συνεχίσεις.", "Έλεγχος των αποδοχών μου", "Ξέχασες τον κωδικό;", "Εισάγαγε το email και τον κωδικό σου.", "Δημιουργία του λογαριασμού μου", "Αποστολή συνδέσμου", "Η αποστολή απέτυχε", "Αφαίρεση της αντίδρασής μου", "Απάντηση", "Ακύρωση απάντησης", "Το αρχικό μήνυμα δεν είναι διαθέσιμο", "Αυτό το περιεχόμενο δεν είναι πλέον διαθέσιμο στη συζήτηση.", "Δεν βρέθηκε το περιεχόμενο αυτής της ειδοποίησης.", "Εμφάνιση κωδικού", "Απόκρυψη κωδικού", "Τουλάχιστον 6 χαρακτήρες.", "Δεν ήταν δυνατή η δημιουργία λογαριασμού", "Διαβάστηκε και έγινε αποδεκτό", "Διάβασε και αποδέξου τους κανόνες EULA και την πολιτική απορρήτου πριν συνεχίσεις.", "Υποχρεωτικοί όροι πριν τη σύνδεση ή την εγγραφή", "Αποδεκτό σε αυτή τη συσκευή", "Άνοιγμα και αποδοχή", "Διάβασε και αποδέξου το EULA και τους κανόνες της εφαρμογής πριν συνδεθείς.", "Διάβασε και αποδέξου το EULA και τους κανόνες της εφαρμογής πριν δημιουργήσεις λογαριασμό.", "Φόρτωση...", "Πίσω", "Κλείσιμο", "Ακύρωση", "Διαγραφή", "Αποστολή", "Δημιουργία", "Δημιουργία...", "Συλλογή", "Αρχική", "Κοινότητες", "Προφίλ", "Δραστηριότητα", "Ρυθμίσεις", "Προτιμήσεις", "Προτιμήσεις ανά κοινότητα", "Διάλεξε πότε κάθε κοινότητα μπορεί να σου στέλνει ειδοποιήσεις.", "Δραστηριότητα και αιτήματα", "Καμία ειδοποίηση", "Οι νέες ειδοποιήσεις θα εμφανίζονται εδώ.", "Σήμανση όλων ως αναγνωσμένων", "Οι ειδοποιήσεις διαγράφονται αυτόματα μετά από δύο εβδομάδες.", "Ειδοποιήσεις", "Καμία κοινότητα", "Γίνε μέλος ή δημιούργησε μια κοινότητα για να ρυθμίσεις τις ειδοποιήσεις σου.", "Δημιουργία κοινότητας", "Παγκόσμια κατάταξη", "Τελευταία κοινότητα", "Καρφιτσωμένες κοινότητες", "Γρήγορες ενέργειες", "Καμία κοινότητα ακόμα.", "Δημιούργησε την πρώτη σου κοινότητα για να αρχίσεις να παίζεις.", "Δημόσια", "Ιδιωτική", "Δημόσια", "Καρφιτσωμένη", "Δημόσια κοινότητα", "Ιδιωτική κοινότητα", "Οι κοινότητές σου", "Δημιουργία νέας κοινότητας", "Δημόσιες πληροφορίες", "Όνομα χρήστη", "Φωτογραφία προφίλ", "Αριθμός φίλων", "Πάντα δημόσιο", "Προαιρετικό", "Εμφάνιση της γλώσσας μου", "Εμφάνιση της παγκόσμιας κατάταξής μου", "Αποθήκευση ορατότητας", "Φίλοι", "αναζήτηση με όνομα χρήστη", "Αποκλεισμένοι χρήστες", "Οι αποκλεισμένοι χρήστες εξαφανίζονται από κοινές κοινότητες, ροές και τον χάρτη.", "Δεν υπάρχουν αποκλεισμένοι χρήστες.", "Άρση αποκλεισμού", "Διαγραφή αυτού του λογαριασμού;", "Δεν υπάρχουν ακόμα φίλοι.", "Οι φίλοι μου", "Ο αριθμός φίλων είναι πάντα δημόσιος.", "Αναζήτηση ονόματος χρήστη", "Αίτημα φιλίας", "αποδέχτηκε το αίτημα φιλίας σου.", "απέρριψε το αίτημα φιλίας σου.", "Προσθήκη", "Αναζήτηση χρήστη", "Δημόσιο προφίλ", "Αποστολή αιτήματος φιλίας", "Γλώσσα", "Νέα κοινότητα", "Δημιούργησε έναν φιλόξενο χώρο, όρισε τον ρυθμό και κάλεσε τους παίκτες σου.", "Όνομα", "Χρόνος απάντησης", "Ώρες", "Λεπτά", "Επιβεβαίωσε τις ρυθμίσεις και άνοιξε την κοινότητα.", "Πολιτική απορρήτου", "Υποστήριξη και επικοινωνία", "Νομικές πληροφορίες και υποστήριξη", "Δες πληροφορίες για τα δεδομένα σου ή επικοινώνησε απευθείας με το Torpille.", "Διαγραφή…", "Διαγραφή αυτής της κοινότητας;", "Οριστική διαγραφή", "Συμμετέχοντες", "Ρυθμίσεις", "Διαχειριστής", "Αναφορά", "Αναφορά αυτού του περιεχομένου", "Υποχρεωτικές πληροφορίες", "Προαιρετικές πληροφορίες", "Όνομα", "Επώνυμο", "Προσθήκη ημερομηνίας γέννησης", "Ημερομηνία γέννησης", "Πόλη διαμονής", "Σύντομη παρουσίαση", "Ελλιπές προφίλ", "Απαιτείται για δημιουργία ή συμμετοχή σε κοινότητα:", "Αποκλεισμός αυτού του χρήστη", "Αποκλεισμός αυτού του χρήστη;", "Απόκρυψη αυτού του μέλους εδώ", "Αφαίρεση από την κοινότητα", "Torpille που δεν έχεις δει", "Μη αναγνωσμένα μηνύματα", "Γράψε ένα μήνυμα...", "Ποιον θέλεις να τορπιλίσεις;", "Επιλογή στόχου", "Καμία torpille που δεν έχεις δει", "Λόγος", "Σχετικό περιεχόμενο", "Πρόσθεσε πλαίσιο αν χρειάζεται", "Συνδέθηκε πριν από λιγότερο από 30 λεπτά", "Λειτουργία φάντασμα", "Καλώς ήρθες", "Αποσύνδεση;", "Θα χρειαστεί να συνδεθείς ξανά για να έχεις πρόσβαση στον λογαριασμό σου.", "Διαγραφή του λογαριασμού μου", "Διαγραφή λογαριασμού", "Χάρτης torpilleurs", "Αδυναμία σύνδεσης", "Κοινοποίηση της τοποθεσίας μου τώρα", "Κοινοποίηση της τοποθεσίας μου;", "Αφαίρεση της τοποθεσίας μου", "Όλες", "Διάλεξε κοινότητα", "Αποστολή torpille...", "Αποθήκευση", "Δεν υπάρχουν ακόμα συμμετέχοντες.", "OK", "Αποκλεισμός", "Προσθήκη ως φίλο", "Αναφορά αυτού του χρήστη", "Φόρτωση πολυμέσων...", "Μήνυμα κειμένου", "Εικόνα", "Βίντεο", "Περιεχόμενο", "Αφαίρεση", "Δημοσίευση", "Παύση", "Ακρόαση", "Όλοι", "Μόνο εγώ", "Διακοπή", "Επιλογή φωτογραφίας", "Αντικατάσταση φωτογραφίας", "Καμία νέα torpille", "Torpille", "Torpille", "Torpille σε αναμονή", "Ηχογράφηση απάντησης", "Προώθηση σε", "Ήδη αποθηκευμένο", "Αποθήκευση στη συζήτηση", "Άγνωστη ημερομηνία", "Αναζήτηση μέλους", "Κανένα μέλος δεν ταιριάζει με την αναζήτηση.", "Μέλος της κοινότητας. Πριν την αποστολή μπορείς να αποδεχτείς, να απορρίψεις ή να παραλείψεις.", "Παράλειψη / επιλογή άλλου μέλους", "Απόρριψη και ακύρωση", "Αποδέχομαι το EULA και τους κανόνες του Torpille", "Διάβασε το EULA και τους κανόνες εποπτείας", "Μηδενική ανοχή", "Επιστροφή στη σύνδεση", "Άνοιγμα Ρυθμίσεων", "Η κάμερα δεν είναι διαθέσιμη", "Επίτρεψε κάμερα και μικρόφωνο στις Ρυθμίσεις για να τραβήξεις μια torpille.", "Επίτρεψε την κάμερα στις Ρυθμίσεις για να τραβήξεις φωτογραφία.", "Δεν ήταν δυνατή η εκκίνηση της κάμερας. Δοκίμασε ξανά σε λίγο.", "Δεν ήταν δυνατή η προετοιμασία της εγγραφής βίντεο. Δοκίμασε ξανά σε λίγο.", "Δεν ήταν δυνατή η λήψη της φωτογραφίας. Δοκίμασε ξανά.", "Έναρξη εγγραφής", "Διακοπή εγγραφής", "Ολοκλήρωση βίντεο", "Λήψη φωτογραφίας", "Επανάληψη", "Χρήση φωτογραφίας", "Φωτογραφία", "Βίντεο", "Εναλλαγή κάμερας", "Φλας απενεργοποιημένο", "Αυτόματο φλας", "Φλας ενεργοποιημένο", "Φως οθόνης ενεργοποιημένο", "Φωτεινότητα", "Κλείδωμα AE/AF", "Ζουμ", "Επεξεργασία", "Φωτογραφία προφίλ προαιρετική", "Περικοπή", "Ήχοι", "Χωρίς ήχο", "Ηχογράφηση του ήχου μου", "Ο ήχος μου", "Αρχικός ήχος", "Ένταση ήχου", "Τέλος", "Προετοιμασία…", "Δεν ήταν δυνατή η προετοιμασία του πολυμέσου. Δοκίμασε ξανά.", "Επίτρεψε το μικρόφωνο στις Ρυθμίσεις για να ηχογραφήσεις έναν ήχο.", "Αγωνία", "Ρετρό", "Chill", "Νίκη", "Τικ-τακ", "Μπουμ", "Αρχή", "Τέλος"]
"""#,
        "hu": #"""
["Kezdőlap", "Közösségek", "Profil", "Ranglista", "Térkép", "Emlékek", "Profilod", "Változások mentése", "Mentés…", "Jelszó visszaállítása", "Globális ranglista megtekintése", "Kijelentkezés", "Fiókom törlése", "Fiók törlése…", "Nyelv", "Emlékek", "Torpille-k, amelyeket készítőik az egész alkalmazással megosztottak.", "Nincsenek közzétett reelek", "Tegyél közzé egy torpille-t, amikor meg akarod mutatni a világnak.", "Közösség", "Közzététel az Emlékekben is", "Közzétéve", "Az alkalmazás nyelve", "Üdv a privát közösségeidben", "A Torpille azonosított tagokat köt össze kiválasztott közösségekben, moderálással, letiltással és jelentéssel.", "Bejelentkezés", "Add meg az adataidat, hogy belépj a közösségeidbe.", "E-mail", "Jelszó", "Jelszó megerősítése", "A két jelszó nem egyezik.", "Bejelentkezés", "Szerezd vissza a fiókod, és folytasd a játékot pár másodperc alatt.", "Fiók létrehozása", "Koppints ide, ha még nincs fiókod.", "Elfelejtett jelszó", "Kapsz egy e-mailt, hogy visszaszerezd a hozzáférést a fiókodhoz.", "Betöltés…", "Hozd létre a profilod", "Válassz látható felhasználónevet, hogy a közösség tagjai ne legyenek névtelenek.", "E-mail", "Felhasználónév", "Tovább", "Erősítsd meg a profilod, hogy belépj az alkalmazásba.", "E-mail megerősítése szükséges", "Regisztráció után meg kell erősítened az e-mail-címed, mielőtt használhatod az alkalmazást.", "Nem", "Férfi", "Nő", "Nem bináris", "Nincs megadva", "Az e-mail-címed már meg van erősítve. Bejelentkezhetsz.", "Túl sok próbálkozás. Várj egy kicsit, mielőtt újra e-mailt küldesz.", "Tovább", "Mielőtt csatlakozol a Torpille-hez", "Elfogadom az EULA-szabályokat", "Az adatvédelmi szabályzat elolvasása", "Elfogadom az adatvédelmi szabályzatot", "A folytatáshoz mindkét elfogadás szükséges.", "Elfogadásaim áttekintése", "Elfelejtetted a jelszavad?", "Add meg az e-mail-címed és a jelszavad.", "Fiókom létrehozása", "Link küldése", "A küldés sikertelen", "Reakcióm eltávolítása", "Válasz", "Válasz megszakítása", "Az eredeti üzenet nem érhető el", "Ez a tartalom már nem érhető el a beszélgetésben.", "Az értesítés tartalma nem található.", "Jelszó megjelenítése", "Jelszó elrejtése", "Legalább 6 karakter.", "Nem sikerült létrehozni a fiókot", "Elolvasva és elfogadva", "A folytatás előtt olvasd el és fogadd el az EULA-szabályokat és az adatvédelmi szabályzatot.", "Kötelező feltételek bejelentkezés vagy regisztráció előtt", "Elfogadva ezen az eszközön", "Megnyitás és elfogadás", "Bejelentkezés előtt olvasd el és fogadd el az EULA-t és az alkalmazás szabályait.", "Fiók létrehozása előtt olvasd el és fogadd el az EULA-t és az alkalmazás szabályait.", "Betöltés...", "Vissza", "Bezárás", "Mégse", "Törlés", "Küldés", "Létrehozás", "Létrehozás...", "Galéria", "Kezdőlap", "Közösségek", "Profil", "Tevékenység", "Beállítások", "Preferenciák", "Preferenciák közösségenként", "Válaszd ki, mikor küldhet értesítést az egyes közösségek.", "Tevékenység és kérések", "Nincsenek értesítések", "Az új értesítések itt jelennek meg.", "Összes megjelölése olvasottként", "Az értesítések két hét után automatikusan törlődnek.", "Értesítések", "Nincs közösség", "Csatlakozz egy közösséghez vagy hozz létre egyet az értesítések beállításához.", "Közösség létrehozása", "Globális ranglista", "Legutóbbi közösség", "Kitűzött közösségek", "Gyors műveletek", "Még nincs közösség.", "Hozd létre az első közösséged, hogy elkezdj játszani.", "Nyilvános", "Privát", "Nyilvános", "Kitűzve", "Nyilvános közösség", "Privát közösség", "Közösségeid", "Új közösség létrehozása", "Nyilvános adatok", "Felhasználónév", "Profilkép", "Barátok száma", "Mindig nyilvános", "Nem kötelező", "Nyelvem megjelenítése", "Globális helyezésem megjelenítése", "Láthatóság mentése", "Barátok", "keresés felhasználónév alapján", "Letiltott felhasználók", "A letiltott felhasználók eltűnnek a közös közösségekből, hírfolyamokból és a térképről.", "Nincsenek letiltott felhasználók.", "Letiltás feloldása", "Törlöd ezt a fiókot?", "Még nincsenek barátaid.", "Barátaim", "A barátok száma mindig nyilvános.", "Felhasználónév keresése", "Ismerősnek jelölés", "elfogadta az ismerősnek jelölésedet.", "elutasította az ismerősnek jelölésedet.", "Hozzáadás", "Felhasználó keresése", "Nyilvános profil", "Ismerősnek jelölés küldése", "Nyelv", "Új közösség", "Hozz létre egy barátságos helyet, állítsd be a tempót, és hívd meg a játékosaidat.", "Név", "Válaszidő", "Óra", "Perc", "Erősítsd meg a beállításokat, és nyisd meg a közösséget.", "Adatvédelmi szabályzat", "Támogatás és kapcsolat", "Jogi információk és támogatás", "Nézd meg az adataidra vonatkozó információkat, vagy lépj kapcsolatba közvetlenül a Torpille-lel.", "Törlés…", "Törlöd ezt a közösséget?", "Végleges törlés", "Résztvevők", "Beállítások", "Adminisztrátor", "Jelentés", "Tartalom jelentése", "Kötelező adatok", "Nem kötelező adatok", "Keresztnév", "Vezetéknév", "Születési dátumom hozzáadása", "Születési dátum", "Lakóhely", "Rövid bemutatkozás", "Hiányos profil", "Közösség létrehozásához vagy csatlakozáshoz szükséges:", "Felhasználó letiltása", "Letiltod ezt a felhasználót?", "Tag elrejtése itt", "Eltávolítás a közösségből", "Meg nem nézett torpille-k", "Olvasatlan üzenetek", "Írj egy üzenetet...", "Kit akarsz megtorpillázni?", "Célpont kiválasztása", "Nincs meg nem nézett torpille", "Indok", "Érintett tartalom", "Szükség esetén adj meg részleteket", "Kevesebb mint 30 perce kapcsolódott", "Szellemmód", "Üdv", "Kijelentkezel?", "A fiókodhoz újra be kell jelentkezned.", "Fiókom törlése", "Fiók törlése", "Torpilleur-térkép", "Nem sikerült bejelentkezni", "Helyzetem megosztása most", "Megosztod a helyzeted?", "Helyzetem eltávolítása", "Mind", "Válassz közösséget", "Torpille küldése...", "Mentés", "Még nincsenek résztvevők.", "OK", "Letiltás", "Hozzáadás barátként", "Felhasználó jelentése", "Média betöltése...", "Szöveges üzenet", "Kép", "Videó", "Tartalom", "Eltávolítás", "Közzététel", "Szünet", "Meghallgatás", "Mindenki", "Csak én", "Leállítás", "Fotó kiválasztása", "Fotó cseréje", "Nincs új torpille", "Torpille", "Torpille-k", "Függő torpille", "Válasz felvétele", "Továbbküldés", "Már mentve", "Mentés a beszélgetésbe", "Ismeretlen dátum", "Tag keresése", "Egyetlen tag sem felel meg a keresésnek.", "Közösségi tag. Küldés előtt elfogadhatod, elutasíthatod vagy kihagyhatod.", "Kihagyás / másik tag választása", "Elutasítás és megszakítás", "Elfogadom a Torpille EULA-ját és szabályait", "Az EULA és a moderálási szabályok elolvasása", "Zéró tolerancia", "Vissza a bejelentkezéshez", "Beállítások megnyitása", "A kamera nem érhető el", "Engedélyezd a kamerát és a mikrofont a Beállításokban egy torpille felvételéhez.", "Engedélyezd a kamerát a Beállításokban fotó készítéséhez.", "Nem sikerült elindítani a kamerát. Próbáld újra egy kicsit később.", "Nem sikerült előkészíteni a videofelvételt. Próbáld újra egy kicsit később.", "Nem sikerült elkészíteni a fotót. Próbáld újra.", "Felvétel indítása", "Felvétel leállítása", "Videó véglegesítése", "Fotó készítése", "Újra", "Fotó használata", "Fotó", "Videó", "Kameraváltás", "Vaku ki", "Automatikus vaku", "Vaku be", "Képernyőfény be", "Fényerő", "AE/AF-zár", "Zoom", "Szerkesztés", "Profilkép nem kötelező", "Vágás", "Hangok", "Nincs hang", "Saját hang felvétele", "Saját hang", "Eredeti hang", "Hangerő", "Kész", "Előkészítés…", "Nem sikerült előkészíteni a médiát. Próbáld újra.", "Engedélyezd a mikrofont a Beállításokban hang felvételéhez.", "Feszültség", "Retró", "Chill", "Győzelem", "Tik-tak", "Bumm", "Kezdet", "Vég"]
"""#,
        "is": #"""
["Heim", "Samfélög", "Prófíll", "Stigatafla", "Kort", "Minningar", "Prófíllinn þinn", "Vista breytingar", "Vistar…", "Endurstilla lykilorð", "Sjá alþjóðlega stigatöflu", "Skrá út", "Eyða aðganginum mínum", "Eyði aðgangi…", "Tungumál", "Minningar", "Torpille-áskoranir sem höfundar þeirra völdu að deila með öllu appinu.", "Engin birt myndskeið", "Birtu torpille þegar þú vilt sýna hana heiminum.", "Samfélag", "Birta líka í Minningum", "Birt", "Tungumál appsins", "Velkomin í einkasamfélögin þín", "Torpille tengir auðkennda meðlimi innan valinna samfélaga, með stjórnun, útilokun og tilkynningum.", "Skrá inn", "Sláðu inn upplýsingarnar þínar til að komast í samfélögin þín.", "Netfang", "Lykilorð", "Staðfesta lykilorð", "Lykilorðin passa ekki saman.", "Skrá inn", "Endurheimtu aðganginn og haltu áfram að spila á nokkrum sekúndum.", "Stofna aðgang", "Ýttu hér ef þú ert ekki með aðgang.", "Gleymt lykilorð", "Fáðu tölvupóst til að endurheimta aðgang að reikningnum.", "Hleður…", "Búðu til prófílinn þinn", "Veldu sýnilegt notandanafn svo meðlimir samfélagsins séu ekki nafnlausir.", "Netfang", "Notandanafn", "Áfram", "Staðfestu prófílinn þinn til að opna appið.", "Staðfesting netfangs nauðsynleg", "Eftir skráningu þarftu að staðfesta netfangið þitt áður en þú notar appið.", "Kyn", "Karl", "Kona", "Kynsegin", "Ekki tilgreint", "Netfangið þitt er þegar staðfest. Þú getur skráð þig inn.", "Of margar tilraunir. Bíddu aðeins áður en þú sendir nýjan póst.", "Áfram", "Áður en þú gengur í Torpille", "Ég samþykki EULA-reglurnar", "Lesa persónuverndarstefnuna", "Ég samþykki persónuverndarstefnuna", "Bæði samþykkin eru nauðsynleg til að halda áfram.", "Skoða samþykkin mín", "Gleymdirðu lykilorðinu?", "Sláðu inn netfang og lykilorð.", "Stofna aðganginn minn", "Senda hlekkinn", "Ekki tókst að senda", "Fjarlægja viðbrögðin mín", "Svara", "Hætta við svar", "Upprunaleg skilaboð ekki tiltæk", "Þetta efni er ekki lengur tiltækt í samtalinu.", "Ekki fannst efni þessarar tilkynningar.", "Sýna lykilorð", "Fela lykilorð", "Að minnsta kosti 6 stafir.", "Ekki tókst að stofna aðganginn", "Lesið og samþykkt", "Lestu og samþykktu EULA-reglurnar og persónuverndarstefnuna áður en þú heldur áfram.", "Nauðsynlegir skilmálar fyrir innskráningu eða skráningu", "Samþykkt á þessu tæki", "Opna og samþykkja", "Lestu og samþykktu EULA og reglur appsins áður en þú skráir þig inn.", "Lestu og samþykktu EULA og reglur appsins áður en þú stofnar aðgang.", "Hleður...", "Til baka", "Loka", "Hætta við", "Eyða", "Senda", "Búa til", "Býr til...", "Myndasafn", "Heim", "Samfélög", "Prófíll", "Virkni", "Stillingar", "Kjörstillingar", "Kjörstillingar eftir samfélagi", "Veldu hvenær hvert samfélag má senda þér tilkynningar.", "Virkni og beiðnir", "Engar tilkynningar", "Nýjar tilkynningar birtast hér.", "Merkja allt sem lesið", "Tilkynningum er sjálfkrafa eytt eftir tvær vikur.", "Tilkynningar", "Ekkert samfélag", "Gakktu í eða búðu til samfélag til að stilla tilkynningarnar þínar.", "Búa til samfélag", "Alþjóðleg stigatafla", "Nýjasta samfélag", "Fest samfélög", "Flýtiaðgerðir", "Ekkert samfélag enn.", "Búðu til fyrsta samfélagið þitt til að byrja að spila.", "Opið", "Lokað", "Opið", "Fest", "Opið samfélag", "Lokað samfélag", "Samfélögin þín", "Búa til nýtt samfélag", "Opinberar upplýsingar", "Notandanafn", "Prófílmynd", "Fjöldi vina", "Alltaf opinbert", "Valfrjálst", "Sýna tungumálið mitt", "Sýna alþjóðlegu stöðuna mína", "Vista sýnileika", "Vinir", "leita eftir notandanafni", "Útilokaðir notendur", "Útilokaðir notendur hverfa úr sameiginlegum samfélögum, straumum og kortinu.", "Engir útilokaðir notendur.", "Afútiloka", "Eyða þessum aðgangi?", "Engir vinir enn.", "Vinir mínir", "Fjöldi vina er alltaf opinber.", "Leita að notandanafni", "Vinabeiðni", "samþykkti vinabeiðnina þína.", "hafnaði vinabeiðninni þinni.", "Bæta við", "Leita að notanda", "Opinber prófíll", "Senda vinabeiðni", "Tungumál", "Nýtt samfélag", "Búðu til notalegan stað, veldu hraðann og bjóddu leikmönnunum þínum.", "Nafn", "Svartími", "Klukkustundir", "Mínútur", "Staðfestu stillingarnar og opnaðu samfélagið.", "Persónuverndarstefna", "Aðstoð og samband", "Lagalegar upplýsingar og aðstoð", "Skoðaðu upplýsingar um gögnin þín eða hafðu beint samband við Torpille.", "Eyði…", "Eyða þessu samfélagi?", "Eyða varanlega", "Þátttakendur", "Stillingar", "Stjórnandi", "Tilkynna", "Tilkynna þetta efni", "Nauðsynlegar upplýsingar", "Valfrjálsar upplýsingar", "Fornafn", "Eftirnafn", "Bæta við fæðingardegi mínum", "Fæðingardagur", "Búseta", "Stutt kynning", "Prófíll ófullgerður", "Nauðsynlegt til að búa til eða ganga í samfélag:", "Útiloka þennan notanda", "Útiloka þennan notanda?", "Fela þennan meðlim hér", "Fjarlægja úr samfélaginu", "Óséðar torpille-áskoranir", "Ólesin skilaboð", "Skrifaðu skilaboð...", "Hvern viltu torpilla?", "Veldu skotmark", "Engin óséð torpille", "Ástæða", "Viðkomandi efni", "Bættu við samhengi ef þörf krefur", "Tengdur fyrir minna en 30 mín.", "Draugastilling", "Velkomin", "Skrá út?", "Þú þarft að skrá þig inn aftur til að fá aðgang að reikningnum.", "Eyða aðganginum mínum", "Eyði aðgangi", "Kort torpilleura", "Ekki tókst að skrá inn", "Deila staðsetningu minni núna", "Deila staðsetningu minni?", "Fjarlægja staðsetningu mína", "Öll", "Veldu samfélag", "Sendir torpille...", "Vista", "Engir þátttakendur enn.", "Í lagi", "Útiloka", "Bæta við sem vini", "Tilkynna þennan notanda", "Hleður miðli...", "Textaskilaboð", "Mynd", "Myndskeið", "Efni", "Fjarlægja", "Birta", "Hlé", "Hlusta", "Allir", "Bara ég", "Stöðva", "Veldu mynd", "Skipta um mynd", "Engin ný torpille", "Torpille", "Torpille-áskoranir", "Torpille í bið", "Taka upp svarið", "Senda áfram til", "Þegar vistað", "Vista í samtali", "Óþekkt dagsetning", "Leita að meðlimi", "Enginn meðlimur passar við leitina.", "Meðlimur samfélagsins. Þú getur samþykkt, hafnað eða sleppt áður en þú sendir.", "Sleppa / velja annan meðlim", "Hafna og hætta við", "Ég samþykki EULA og reglur Torpille", "Lesa EULA og stjórnunarreglurnar", "Ekkert umburðarlyndi", "Aftur í innskráningu", "Opna Stillingar", "Myndavél ekki tiltæk", "Leyfðu myndavél og hljóðnema í Stillingum til að taka upp torpille.", "Leyfðu myndavélina í Stillingum til að taka mynd.", "Ekki tókst að ræsa myndavélina. Reyndu aftur eftir smá stund.", "Ekki tókst að undirbúa upptöku. Reyndu aftur eftir smá stund.", "Ekki tókst að taka myndina. Reyndu aftur.", "Hefja upptöku", "Stöðva upptöku", "Lýkur myndskeiði", "Taka mynd", "Taka aftur", "Nota mynd", "Mynd", "Myndskeið", "Skipta um myndavél", "Flass af", "Sjálfvirkt flass", "Flass á", "Skjáljós á", "Birta", "AE/AF-læsing", "Aðdráttur", "Breyta", "Prófílmynd valfrjáls", "Klippa", "Hljóð", "Ekkert hljóð", "Taka upp mitt hljóð", "Mitt hljóð", "Upprunalegt hljóð", "Hljóðstyrkur", "Lokið", "Undirbý…", "Ekki tókst að undirbúa miðilinn. Reyndu aftur.", "Leyfðu hljóðnemann í Stillingum til að taka upp hljóð.", "Spenna", "Retró", "Chill", "Sigur", "Tikk-takk", "Búmm", "Byrjun", "Endir"]
"""#,
        "ga": #"""
["Baile", "Pobail", "Próifíl", "Clár ceannais", "Léarscáil", "Cuimhní", "Do phróifíl", "Sábháil na hathruithe", "Á shábháil…", "Athshocraigh an pasfhocal", "Féach ar an gclár ceannais domhanda", "Logáil amach", "Scrios mo chuntas", "Cuntas á scriosadh…", "Teanga", "Cuimhní", "Torpille a roghnaigh a gcruthaitheoirí a roinnt leis an aip ar fad.", "Níl aon reels foilsithe", "Foilsigh torpille nuair is mian leat í a thaispeáint don domhan.", "Pobal", "Foilsigh i gCuimhní freisin", "Foilsithe", "Teanga na haipe", "Fáilte chuig do phobail phríobháideacha", "Ceanglaíonn Torpille baill aitheanta laistigh de phobail roghnaithe, le modhnóireacht, blocáil agus tuairisciú.", "Sínigh isteach", "Cuir isteach do shonraí chun dul isteach i do phobail.", "Ríomhphost", "Pasfhocal", "Deimhnigh an pasfhocal", "Ní hionann an dá phasfhocal.", "Sínigh isteach", "Faigh do chuntas ar ais agus fill ar do chluichí i gceann soicindí.", "Cruthaigh cuntas", "Tapáil anseo mura bhfuil cuntas agat fós.", "Pasfhocal dearmadta", "Faigh ríomhphost chun rochtain ar do chuntas a fháil ar ais.", "Á lódáil…", "Cruthaigh do phróifíl", "Roghnaigh ainm úsáideora infheicthe ionas nach mbeidh baill an phobail gan ainm.", "Ríomhphost", "Ainm úsáideora", "Lean ar aghaidh", "Deimhnigh do phróifíl chun dul isteach san aip.", "Tá deimhniú ríomhphoist ag teastáil", "Tar éis clárú, ní mór duit do sheoladh ríomhphoist a dheimhniú sula n-úsáideann tú an aip.", "Gnéas", "Fireann", "Baineann", "Neamhdhénártha", "Gan sonrú", "Tá do sheoladh ríomhphoist deimhnithe cheana. Is féidir leat síniú isteach.", "An iomarca iarrachtaí. Fan tamall sula seolann tú ríomhphost arís.", "Lean ar aghaidh", "Sula dtéann tú isteach i Torpille", "Glacaim le rialacha EULA", "Léigh an polasaí príobháideachais", "Glacaim leis an bpolasaí príobháideachais", "Tá an dá aontú ag teastáil chun leanúint ar aghaidh.", "Athbhreithnigh m’aontuithe", "Pasfhocal dearmadta?", "Cuir isteach do ríomhphost agus do phasfhocal.", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Á lódáil...", "Siar", "Dún", "Cealaigh", "Scrios", "Seol", "Cruthaigh", "Á chruthú...", "Gailearaí", "Baile", "Pobail", "Próifíl", "Gníomhaíocht", "Socruithe", null, null, null, null, null, null, null, null, "Fógraí", null, null, "Cruthaigh pobal", "Clár ceannais domhanda", null, null, null, null, null, null, null, null, null, null, null, "Do phobail", "Cruthaigh pobal nua", null, "Ainm úsáideora", "Grianghraf próifíle", null, null, "Roghnach", null, null, null, "Cairde", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Teanga", null, null, null, null, null, null, null, "Polasaí príobháideachais", "Tacaíocht agus teagmháil", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Logáil amach?", null, null, null, null, null, null, null, null, null, null, null, "Sábháil", null, "OK", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Oscail Socruithe", "Níl an ceamara ar fáil", null, null, null, null, null, "Tosaigh an taifeadadh", "Stop an taifeadadh", null, "Tóg grianghraf", "Arís", "Úsáid an grianghraf", "Grianghraf", "Físeán", "Athraigh ceamara", null, null, null, null, "Gile", null, null, "Cuir in eagar", "Grianghraf próifíle roghnach", "Bearr", "Fuaimeanna", "Gan fuaim", "Taifead m’fhuaim", "M’fhuaim", "Fuaim bhunaidh", "Airde na fuaime", "Déanta", "Á ullmhú…", null, null, "Teannas", "Retro", "Chill", "Bua", "Tic-teac", "Bum", "Tús", "Deireadh"]
"""#,
        "lv": #"""
["Sākums", "Kopienas", "Profils", "Reitings", "Karte", "Atmiņas", "Tavs profils", "Saglabāt izmaiņas", "Saglabā…", "Atiestatīt paroli", "Skatīt kopējo reitingu", "Izrakstīties", "Dzēst manu kontu", "Dzēš kontu…", "Valoda", "Atmiņas", "Torpille, kuras to autori izvēlējās kopīgot ar visu lietotni.", "Nav publicētu reels", "Publicē torpille, kad vēlies to parādīt pasaulei.", "Kopiena", "Publicēt arī Atmiņās", "Publicēts", "Lietotnes valoda", "Laipni lūdzam tavās privātajās kopienās", "Torpille savieno identificētus dalībniekus izvēlētās kopienās ar moderēšanu, bloķēšanu un ziņošanu.", "Pierakstīties", "Ievadi savus datus, lai piekļūtu kopienām.", "E-pasts", "Parole", "Apstiprini paroli", "Paroles nesakrīt.", "Pierakstīties", "Atgūsti savu kontu un turpini spēles dažu sekunžu laikā.", "Izveidot kontu", "Pieskaries šeit, ja tev vēl nav konta.", "Aizmirsta parole", "Saņem e-pastu, lai atgūtu piekļuvi kontam.", "Ielādē…", "Izveido savu profilu", "Izvēlies redzamu lietotājvārdu, lai kopienas dalībnieki nebūtu anonīmi.", "E-pasts", "Lietotājvārds", "Turpināt", "Apstiprini profilu, lai ieietu lietotnē.", "Nepieciešams e-pasta apstiprinājums", "Pēc reģistrācijas tev jāapstiprina e-pasta adrese, pirms vari izmantot lietotni.", "Dzimums", "Vīrietis", "Sieviete", "Nebinārs", "Nav norādīts", "Tava e-pasta adrese jau ir apstiprināta. Vari pierakstīties.", "Pārāk daudz mēģinājumu. Nedaudz pagaidi, pirms atkal sūti e-pastu.", "Turpināt", "Pirms pievienojies Torpille", "Es piekrītu EULA noteikumiem", "Izlasīt privātuma politiku", "Es piekrītu privātuma politikai", "Lai turpinātu, nepieciešamas abas piekrišanas.", "Pārskatīt manas piekrišanas", "Aizmirsi paroli?", "Ievadi e-pastu un paroli.", "Izveidot manu kontu", "Nosūtīt saiti", "Neizdevās nosūtīt", "Noņemt manu reakciju", "Atbildēt", "Atcelt atbildi", "Sākotnējā ziņa nav pieejama", "Šis saturs sarunā vairs nav pieejams.", "Šī paziņojuma saturu neizdevās atrast.", "Rādīt paroli", "Slēpt paroli", "Vismaz 6 rakstzīmes.", "Kontu neizdevās izveidot", "Izlasīts un pieņemts", "Pirms turpināt, izlasi un pieņem EULA noteikumus un privātuma politiku.", "Obligātie noteikumi pirms pierakstīšanās vai reģistrācijas", "Pieņemts šajā ierīcē", "Atvērt un pieņemt", "Pirms pierakstīšanās izlasi un pieņem EULA un lietotnes noteikumus.", "Pirms konta izveides izlasi un pieņem EULA un lietotnes noteikumus.", "Ielādē...", "Atpakaļ", "Aizvērt", "Atcelt", "Dzēst", "Sūtīt", "Izveidot", "Izveido...", "Galerija", "Sākums", "Kopienas", "Profils", "Aktivitāte", "Iestatījumi", "Preferences", "Preferences pa kopienām", "Izvēlies, kad katra kopiena drīkst sūtīt tev paziņojumus.", "Aktivitāte un pieprasījumi", "Nav paziņojumu", "Jauni paziņojumi parādīsies šeit.", "Atzīmēt visus kā izlasītus", "Paziņojumi tiek automātiski dzēsti pēc divām nedēļām.", "Paziņojumi", "Nav kopienas", "Pievienojies kopienai vai izveido to, lai iestatītu paziņojumus.", "Izveidot kopienu", "Kopējais reitings", "Pēdējā kopiena", "Piespraustās kopienas", "Ātrās darbības", "Vēl nav kopienas.", "Izveido savu pirmo kopienu, lai sāktu spēlēt.", "Publiska", "Privāta", "Publiska", "Piesprausta", "Publiska kopiena", "Privāta kopiena", "Tavas kopienas", "Izveidot jaunu kopienu", "Publiskā informācija", "Lietotājvārds", "Profila foto", "Draugu skaits", "Vienmēr publisks", "Neobligāti", "Rādīt manu valodu", "Rādīt manu vietu kopējā reitingā", "Saglabāt redzamību", "Draugi", "meklēt pēc lietotājvārda", "Bloķētie lietotāji", "Bloķētie lietotāji pazūd no kopīgām kopienām, plūsmām un kartes.", "Nav bloķētu lietotāju.", "Atbloķēt", "Dzēst šo kontu?", "Vēl nav draugu.", "Mani draugi", "Draugu skaits vienmēr ir publiski redzams.", "Meklēt lietotājvārdu", "Drauga pieprasījums", "pieņēma tavu drauga pieprasījumu.", "noraidīja tavu drauga pieprasījumu.", "Pievienot", "Meklēt lietotāju", "Publiskais profils", "Sūtīt drauga pieprasījumu", "Valoda", "Jauna kopiena", "Izveido viesmīlīgu vietu, nosaki tempu un uzaicini savus spēlētājus.", "Nosaukums", "Atbildes laiks", "Stundas", "Minūtes", "Apstiprini iestatījumus un atver kopienu.", "Privātuma politika", "Atbalsts un kontakti", "Juridiskā informācija un atbalsts", "Skati informāciju par saviem datiem vai sazinies tieši ar Torpille.", "Dzēš…", "Dzēst šo kopienu?", "Dzēst neatgriezeniski", "Dalībnieki", "Iestatījumi", "Administrators", "Ziņot", "Ziņot par šo saturu", "Obligātā informācija", "Neobligātā informācija", "Vārds", "Uzvārds", "Pievienot manu dzimšanas datumu", "Dzimšanas datums", "Dzīvesvieta", "Īss apraksts", "Nepilnīgs profils", "Nepieciešams, lai izveidotu kopienu vai tai pievienotos:", "Bloķēt šo lietotāju", "Bloķēt šo lietotāju?", "Paslēpt šo dalībnieku šeit", "Noņemt no kopienas", "Neskatītās torpille", "Nelasītās ziņas", "Raksti ziņu...", "Ko tu gribi torpedēt?", "Izvēlies mērķi", "Nav neskatītu torpille", "Iemesls", "Saistītais saturs", "Ja vajag, pievieno kontekstu", "Pieslēgts pirms mazāk nekā 30 min", "Spoka režīms", "Laipni lūdzam", "Izrakstīties?", "Lai piekļūtu kontam, tev būs jāpierakstās vēlreiz.", "Dzēst manu kontu", "Dzēš kontu", "Torpilleur karte", "Neizdevās pierakstīties", "Kopīgot manu atrašanās vietu tagad", "Kopīgot manu atrašanās vietu?", "Noņemt manu atrašanās vietu", "Visas", "Izvēlies kopienu", "Sūta torpille...", "Saglabāt", "Vēl nav dalībnieku.", "Labi", "Bloķēt", "Pievienot draugos", "Ziņot par šo lietotāju", "Ielādē multividi...", "Teksta ziņa", "Attēls", "Video", "Saturs", "Noņemt", "Publicēt", "Pauze", "Klausīties", "Visi", "Tikai es", "Apturēt", "Izvēlēties foto", "Aizstāt foto", "Nav jaunu torpille", "Torpille", "Torpille", "Gaidoša torpille", "Ierakstīt atbildi", "Pārsūtīt", "Jau saglabāts", "Saglabāt sarunā", "Nezināms datums", "Meklēt dalībnieku", "Neviens dalībnieks neatbilst meklēšanai.", "Kopienas dalībnieks. Pirms sūtīšanas vari pieņemt, noraidīt vai izlaist.", "Izlaist / izvēlēties citu dalībnieku", "Noraidīt un atcelt", "Es piekrītu Torpille EULA un noteikumiem", "Izlasīt EULA un moderēšanas noteikumus", "Nulles tolerance", "Atpakaļ uz pierakstīšanos", "Atvērt Iestatījumus", "Kamera nav pieejama", "Atļauj kameru un mikrofonu Iestatījumos, lai nofilmētu torpille.", "Atļauj kameru Iestatījumos, lai uzņemtu foto.", "Kameru neizdevās palaist. Mēģini vēlreiz pēc brīža.", "Video ierakstu neizdevās sagatavot. Mēģini vēlreiz pēc brīža.", "Foto neizdevās uzņemt. Mēģini vēlreiz.", "Sākt ierakstu", "Apturēt ierakstu", "Pabeidz video", "Uzņemt foto", "Vēlreiz", "Izmantot foto", "Foto", "Video", "Mainīt kameru", "Zibspuldze izslēgta", "Automātiskā zibspuldze", "Zibspuldze ieslēgta", "Ekrāna gaisma ieslēgta", "Spilgtums", "AE/AF bloķēšana", "Tālummaiņa", "Rediģēt", "Profila foto neobligāts", "Apgriezt", "Skaņas", "Bez skaņas", "Ierakstīt savu skaņu", "Mana skaņa", "Oriģinālā skaņa", "Skaņas skaļums", "Gatavs", "Sagatavo…", "Multividi neizdevās sagatavot. Mēģini vēlreiz.", "Atļauj mikrofonu Iestatījumos, lai ierakstītu skaņu.", "Spriedze", "Retro", "Chill", "Uzvara", "Tik-tak", "Bum", "Sākums", "Beigas"]
"""#,
        "lt": #"""
["Pradžia", "Bendruomenės", "Profilis", "Reitingas", "Žemėlapis", "Prisiminimai", "Tavo profilis", "Išsaugoti pakeitimus", "Išsaugoma…", "Atkurti slaptažodį", "Peržiūrėti bendrą reitingą", "Atsijungti", "Ištrinti mano paskyrą", "Paskyra trinama…", "Kalba", "Prisiminimai", "Torpille, kuriomis jų kūrėjai nusprendė pasidalyti su visa programėle.", "Nėra paskelbtų reels", "Paskelbk torpille, kai nori ją parodyti pasauliui.", "Bendruomenė", "Paskelbti ir Prisiminimuose", "Paskelbta", "Programėlės kalba", "Sveiki atvykę į savo privačias bendruomenes", "Torpille sujungia patvirtintus narius pasirinktose bendruomenėse, su moderavimu, blokavimu ir pranešimais.", "Prisijungti", "Įvesk savo duomenis, kad patektum į bendruomenes.", "El. paštas", "Slaptažodis", "Patvirtink slaptažodį", "Slaptažodžiai nesutampa.", "Prisijungti", "Atgauk paskyrą ir per kelias sekundes tęsk žaidimus.", "Sukurti paskyrą", "Bakstelėk čia, jei dar neturi paskyros.", "Pamirštas slaptažodis", "Gauk el. laišką, kad atkurtum prieigą prie paskyros.", "Įkeliama…", "Susikurk profilį", "Pasirink matomą naudotojo vardą, kad bendruomenės nariai nebūtų anonimiški.", "El. paštas", "Naudotojo vardas", "Tęsti", "Patvirtink profilį, kad patektum į programėlę.", "Reikia patvirtinti el. paštą", "Užsiregistravęs turi patvirtinti el. pašto adresą prieš naudodamasis programėle.", "Lytis", "Vyras", "Moteris", "Nebinarinė", "Nenurodyta", "Tavo el. pašto adresas jau patvirtintas. Gali prisijungti.", "Per daug bandymų. Šiek tiek palauk prieš vėl siųsdamas laišką.", "Tęsti", "Prieš prisijungiant prie Torpille", "Sutinku su EULA taisyklėmis", "Perskaityti privatumo politiką", "Sutinku su privatumo politika", "Norint tęsti, reikia abiejų sutikimų.", "Peržiūrėti mano sutikimus", "Pamiršai slaptažodį?", "Įvesk el. paštą ir slaptažodį.", "Sukurti mano paskyrą", "Siųsti nuorodą", "Nepavyko išsiųsti", "Pašalinti mano reakciją", "Atsakyti", "Atšaukti atsakymą", "Pradinė žinutė nepasiekiama", "Šis turinys pokalbyje nebepasiekiamas.", "Nepavyko rasti šio pranešimo turinio.", "Rodyti slaptažodį", "Slėpti slaptažodį", "Bent 6 simboliai.", "Nepavyko sukurti paskyros", "Perskaityta ir sutikta", "Prieš tęsdamas perskaityk ir sutik su EULA taisyklėmis ir privatumo politika.", "Privalomos sąlygos prieš prisijungiant ar registruojantis", "Sutikta šiame įrenginyje", "Atidaryti ir sutikti", "Prieš prisijungdamas perskaityk ir sutik su EULA bei programėlės taisyklėmis.", "Prieš kurdamas paskyrą perskaityk ir sutik su EULA bei programėlės taisyklėmis.", "Įkeliama...", "Atgal", "Uždaryti", "Atšaukti", "Ištrinti", "Siųsti", "Sukurti", "Kuriama...", "Galerija", "Pradžia", "Bendruomenės", "Profilis", "Veikla", "Nustatymai", "Nuostatos", "Nuostatos pagal bendruomenę", "Pasirink, kada kiekviena bendruomenė gali siųsti tau pranešimus.", "Veikla ir užklausos", "Pranešimų nėra", "Nauji pranešimai bus rodomi čia.", "Pažymėti viską kaip perskaitytą", "Pranešimai automatiškai ištrinami po dviejų savaičių.", "Pranešimai", "Nėra bendruomenės", "Prisijunk prie bendruomenės arba ją sukurk, kad nustatytum pranešimus.", "Sukurti bendruomenę", "Bendras reitingas", "Paskutinė bendruomenė", "Prisegtos bendruomenės", "Greiti veiksmai", "Dar nėra bendruomenės.", "Sukurk pirmąją bendruomenę ir pradėk žaisti.", "Vieša", "Privati", "Vieša", "Prisegta", "Vieša bendruomenė", "Privati bendruomenė", "Tavo bendruomenės", "Sukurti naują bendruomenę", "Vieša informacija", "Naudotojo vardas", "Profilio nuotrauka", "Draugų skaičius", "Visada vieša", "Neprivaloma", "Rodyti mano kalbą", "Rodyti mano vietą bendrame reitinge", "Išsaugoti matomumą", "Draugai", "ieškoti pagal naudotojo vardą", "Užblokuoti naudotojai", "Užblokuoti naudotojai dingsta iš bendrų bendruomenių, srautų ir žemėlapio.", "Užblokuotų naudotojų nėra.", "Atblokuoti", "Ištrinti šią paskyrą?", "Dar nėra draugų.", "Mano draugai", "Draugų skaičius visada matomas viešai.", "Ieškoti naudotojo vardo", "Draugystės kvietimas", "priėmė tavo draugystės kvietimą.", "atmetė tavo draugystės kvietimą.", "Pridėti", "Ieškoti naudotojo", "Viešas profilis", "Siųsti draugystės kvietimą", "Kalba", "Nauja bendruomenė", "Sukurk jaukią vietą, nustatyk tempą ir pakviesk savo žaidėjus.", "Pavadinimas", "Atsakymo laikas", "Valandos", "Minutės", "Patvirtink nustatymus ir atidaryk bendruomenę.", "Privatumo politika", "Pagalba ir kontaktai", "Teisinė informacija ir pagalba", "Peržiūrėk informaciją apie savo duomenis arba susisiek tiesiogiai su Torpille.", "Trinama…", "Ištrinti šią bendruomenę?", "Ištrinti visam laikui", "Dalyviai", "Nustatymai", "Administratorius", "Pranešti", "Pranešti apie šį turinį", "Privaloma informacija", "Neprivaloma informacija", "Vardas", "Pavardė", "Pridėti mano gimimo datą", "Gimimo data", "Gyvenamoji vieta", "Trumpas prisistatymas", "Nepilnas profilis", "Būtina norint sukurti bendruomenę arba prie jos prisijungti:", "Užblokuoti šį naudotoją", "Užblokuoti šį naudotoją?", "Slėpti šį narį čia", "Pašalinti iš bendruomenės", "Neperžiūrėtos torpille", "Neperskaitytos žinutės", "Parašyk žinutę...", "Ką nori torpeduoti?", "Pasirinkti taikinį", "Nėra neperžiūrėtų torpille", "Priežastis", "Susijęs turinys", "Jei reikia, pridėk kontekstą", "Prisijungęs mažiau nei prieš 30 min.", "Vaiduoklio režimas", "Sveiki atvykę", "Atsijungti?", "Norėdamas pasiekti paskyrą turėsi prisijungti iš naujo.", "Ištrinti mano paskyrą", "Paskyra trinama", "Torpilleurų žemėlapis", "Nepavyko prisijungti", "Bendrinti mano vietą dabar", "Bendrinti mano vietą?", "Pašalinti mano vietą", "Visos", "Pasirink bendruomenę", "Siunčiama torpille...", "Išsaugoti", "Dar nėra dalyvių.", "Gerai", "Blokuoti", "Pridėti prie draugų", "Pranešti apie šį naudotoją", "Įkeliama medija...", "Teksto žinutė", "Vaizdas", "Vaizdo įrašas", "Turinys", "Pašalinti", "Paskelbti", "Pauzė", "Klausyti", "Visi", "Tik aš", "Stabdyti", "Pasirinkti nuotrauką", "Pakeisti nuotrauką", "Nėra naujos torpille", "Torpille", "Torpille", "Laukianti torpille", "Įrašyti atsakymą", "Persiųsti", "Jau išsaugota", "Išsaugoti pokalbyje", "Nežinoma data", "Ieškoti nario", "Joks narys neatitinka paieškos.", "Bendruomenės narys. Prieš siųsdamas gali sutikti, atmesti arba praleisti.", "Praleisti / pasirinkti kitą narį", "Atmesti ir atšaukti", "Sutinku su Torpille EULA ir taisyklėmis", "Perskaityti EULA ir moderavimo taisykles", "Nulinė tolerancija", "Atgal į prisijungimą", "Atidaryti Nustatymus", "Kamera nepasiekiama", "Nustatymuose leisk naudoti kamerą ir mikrofoną, kad nufilmuotum torpille.", "Nustatymuose leisk naudoti kamerą, kad nufotografuotum.", "Nepavyko paleisti kameros. Netrukus bandyk dar kartą.", "Nepavyko paruošti vaizdo įrašymo. Netrukus bandyk dar kartą.", "Nepavyko nufotografuoti. Bandyk dar kartą.", "Pradėti įrašymą", "Stabdyti įrašymą", "Baigiamas vaizdo įrašas", "Fotografuoti", "Iš naujo", "Naudoti nuotrauką", "Nuotrauka", "Vaizdo įrašas", "Perjungti kamerą", "Blykstė išjungta", "Automatinė blykstė", "Blykstė įjungta", "Ekrano šviesa įjungta", "Ryškumas", "AE/AF užraktas", "Mastelis", "Redaguoti", "Profilio nuotrauka neprivaloma", "Apkarpyti", "Garsai", "Be garso", "Įrašyti savo garsą", "Mano garsas", "Originalus garsas", "Garso stiprumas", "Atlikta", "Ruošiama…", "Nepavyko paruošti medijos. Bandyk dar kartą.", "Nustatymuose leisk naudoti mikrofoną, kad įrašytum garsą.", "Įtampa", "Retro", "Chill", "Pergalė", "Tik-tak", "Bum", "Pradžia", "Pabaiga"]
"""#,
        "lb": #"""
["Doheem", "Communautéiten", "Profil", "Classement", "Kaart", "Erënnerungen", "Däi Profil", "Ännerunge späicheren", "Gëtt gespäichert…", "Passwuert zrécksetzen", "Globale Classement kucken", "Ofmellen", "Mäi Kont läschen", "Kont gëtt geläscht…", "Sprooch", "Erënnerungen", "Torpillen, déi hir Creatoren mat der ganzer App deele wollten.", "Keng publizéiert Reels", "Publizéier eng Torpille, wann s du se der Welt weise wëlls.", "Communautéit", "Och an den Erënnerunge publizéieren", "Publizéiert", "Sprooch vun der App", "Wëllkomm an dénge private Communautéiten", "Torpille verbënnt identifizéiert Memberen a gewielte Communautéiten, mat Moderatioun, Blockéieren a Mellen.", "Umellen", "Gëff deng Donnéeën an, fir an deng Communautéiten ze kommen.", "E-Mail", "Passwuert", "Passwuert bestätegen", "Déi zwee Passwierder stëmmen net iwwerteneen.", "Umellen", "Kréi däi Kont zréck a spill a puer Sekonne weider.", "Kont uleeën", "Tipp hei, wann s du nach kee Kont hues.", "Passwuert vergiess", "Kréi eng E-Mail, fir erëm Zougang zu dengem Kont ze kréien.", "Gëtt gelueden…", "Leeë däi Profil un", "Wiel e siichtbare Benotzernumm, fir datt d'Memberen net anonym sinn.", "E-Mail", "Benotzernumm", "Weider", "Bestäteg däi Profil, fir an d'App ze kommen.", "E-Mail-Bestätegung néideg", "No der Umeldung muss du deng E-Mail-Adress bestätegen, ier s du d'App benotze kanns.", "Geschlecht", "Mann", "Fra", "Net-binär", "Net uginn", "Deng E-Mail-Adress ass schonn bestätegt. Du kanns dech umellen.", "Ze vill Versich. Waart e bëssen, ier s du nach eng E-Mail schécks.", "Weider", "Ier s du bei Torpille mataachs", "Ech akzeptéieren d'EULA-Reegelen", "Dateschutzerklärung liesen", "Ech akzeptéieren d'Dateschutzerklärung", "Béid Zoustëmmunge sinn néideg, fir weiderzemaachen.", "Meng Zoustëmmunge kucken", "Passwuert vergiess?", "Gëff deng E-Mail an däi Passwuert an.", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Gëtt gelueden...", "Zréck", "Zoumaachen", "Ofbriechen", "Läschen", "Schécken", "Uleeën", "Gëtt ugeluecht...", "Galerie", "Doheem", "Communautéiten", "Profil", "Aktivitéit", "Astellungen", null, null, null, null, null, null, null, null, "Notifikatiounen", null, null, "Communautéit uleeën", "Globale Classement", null, null, null, null, null, null, null, null, null, null, null, "Deng Communautéiten", "Nei Communautéit uleeën", null, "Benotzernumm", "Profilfoto", null, null, "Fakultativ", null, null, null, "Frënn", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Sprooch", null, null, null, null, null, null, null, "Dateschutzerklärung", "Support a Kontakt", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Ofmellen?", null, null, null, null, null, null, null, null, null, null, null, "Späicheren", null, "OK", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Astellungen opmaachen", "Kamera net disponibel", null, null, null, null, null, "Opnam starten", "Opnam stoppen", null, "Foto maachen", "Nach eng Kéier", "Foto benotzen", "Foto", "Video", "Kamera wiesselen", null, null, null, null, "Hellegkeet", null, null, "Änneren", "Profilfoto fakultativ", "Kierzen", "Téin", "Keen Toun", "Mäin Toun ophuelen", "Mäin Toun", "Originaltoun", "Lautstäerkt", "Fäerdeg", "Gëtt preparéiert…", null, null, "Spannung", "Retro", "Chill", "Victoire", "Tick-tack", "Bumm", "Ufank", "Enn"]
"""#,
        "mk": #"""
["Почетна", "Заедници", "Профил", "Рангирање", "Мапа", "Спомени", "Твојот профил", "Зачувај ги промените", "Се зачувува…", "Ресетирај лозинка", "Види глобално рангирање", "Одјави се", "Избриши ја мојата сметка", "Се брише сметката…", "Јазик", "Спомени", "Torpille што нивните автори избрале да ги споделат со целата апликација.", "Нема објавени ролни", "Објави torpille кога сакаш да ја покажеш на светот.", "Заедница", "Објави и во Спомени", "Објавено", "Јазик на апликацијата", "Добредојде во твоите приватни заедници", "Torpille поврзува потврдени членови во избрани заедници, со модерирање, блокирање и пријавување.", "Најави се", "Внеси ги своите податоци за да влезеш во заедниците.", "Е-пошта", "Лозинка", "Потврди лозинка", "Двете лозинки не се совпаѓаат.", "Најави се", "Врати ја сметката и продолжи со игрите за неколку секунди.", "Создај сметка", "Допри тука ако сè уште немаш сметка.", "Заборавена лозинка", "Добиј е-пошта за да го вратиш пристапот до сметката.", "Се вчитува…", "Создај го својот профил", "Избери видливо корисничко име за членовите на заедницата да не бидат анонимни.", "Е-пошта", "Корисничко име", "Продолжи", "Потврди го профилот за да влезеш во апликацијата.", "Потребна е потврда на е-пошта", "По регистрацијата мораш да ја потврдиш адресата на е-пошта пред да ја користиш апликацијата.", "Пол", "Машки", "Женски", "Небинарно", "Не е наведено", "Твојата адреса на е-пошта е веќе потврдена. Можеш да се најавиш.", "Премногу обиди. Почекај малку пред повторно да испратиш е-пошта.", "Продолжи", "Пред да се приклучиш на Torpille", "Ги прифаќам правилата на EULA", "Прочитај ја политиката за приватност", "Ја прифаќам политиката за приватност", "Двете согласности се потребни за да продолжиш.", "Прегледај ги моите согласности", "Заборавена лозинка?", "Внеси е-пошта и лозинка.", "Создај ја мојата сметка", "Испрати ја врската", "Испраќањето не успеа", "Отстрани ја мојата реакција", "Одговори", "Откажи одговор", "Оригиналната порака не е достапна", "Оваа содржина повеќе не е достапна во разговорот.", "Содржината на ова известување не е пронајдена.", "Прикажи лозинка", "Сокриј лозинка", "Најмалку 6 знаци.", "Сметката не можеше да се создаде", "Прочитано и прифатено", "Прочитај ги и прифати ги правилата на EULA и политиката за приватност пред да продолжиш.", "Задолжителни услови пред најава или регистрација", "Прифатено на овој уред", "Отвори и прифати", "Прочитај ги и прифати ги EULA и правилата на апликацијата пред најава.", "Прочитај ги и прифати ги EULA и правилата на апликацијата пред да создадеш сметка.", "Се вчитува...", "Назад", "Затвори", "Откажи", "Избриши", "Испрати", "Создај", "Се создава...", "Галерија", "Почетна", "Заедници", "Профил", "Активност", "Поставки", "Претпочитања", "Претпочитања по заедница", "Избери кога секоја заедница може да ти праќа известувања.", "Активност и барања", "Нема известувања", "Новите известувања ќе се појават тука.", "Означи сè како прочитано", "Известувањата автоматски се бришат по две недели.", "Известувања", "Нема заедница", "Приклучи се или создај заедница за да ги поставиш известувањата.", "Создај заедница", "Глобално рангирање", "Последна заедница", "Закачени заедници", "Брзи дејства", "Сè уште нема заедница.", "Создај ја првата заедница за да почнеш да играш.", "Јавна", "Приватна", "Јавна", "Закачено", "Јавна заедница", "Приватна заедница", "Твоите заедници", "Создај нова заедница", "Јавни информации", "Корисничко име", "Профилна фотографија", "Број на пријатели", "Секогаш јавно", "Незадолжително", "Прикажи го мојот јазик", "Прикажи го моето глобално рангирање", "Зачувај видливост", "Пријатели", "барај по корисничко име", "Блокирани корисници", "Блокираните корисници исчезнуваат од заедничките заедници, објавите и мапата.", "Нема блокирани корисници.", "Одблокирај", "Да се избрише ли оваа сметка?", "Сè уште нема пријатели.", "Мои пријатели", "Бројот на пријатели е секогаш јавно видлив.", "Барај корисничко име", "Барање за пријателство", "го прифати твоето барање за пријателство.", "го одби твоето барање за пријателство.", "Додај", "Барај корисник", "Јавен профил", "Испрати барање за пријателство", "Јазик", "Нова заедница", "Создај пријатно место, одреди го темпото и покани ги играчите.", "Име", "Време за одговор", "Часови", "Минути", "Потврди ги поставките и отвори ја заедницата.", "Политика за приватност", "Поддршка и контакт", "Правни информации и поддршка", "Види информации за твоите податоци или контактирај го директно Torpille.", "Се брише…", "Да се избрише ли оваа заедница?", "Избриши трајно", "Учесници", "Поставки", "Администратор", "Пријави", "Пријави ја оваа содржина", "Задолжителни информации", "Незадолжителни информации", "Име", "Презиме", "Додај го мојот датум на раѓање", "Датум на раѓање", "Место на живеење", "Кратко претставување", "Некомплетен профил", "Потребно за да создадеш или да се приклучиш на заедница:", "Блокирај го овој корисник", "Да се блокира ли овој корисник?", "Сокриј го овој член тука", "Отстрани од заедницата", "Невидени torpille", "Непрочитани пораки", "Напиши порака...", "Кого сакаш да го торпилираш?", "Избери цел", "Нема невидени torpille", "Причина", "Поврзана содржина", "Додај контекст ако е потребно", "Поврзан пред помалку од 30 мин", "Режим дух", "Добредојде", "Да се одјавиш?", "Ќе мораш повторно да се најавиш за пристап до сметката.", "Избриши ја мојата сметка", "Се брише сметката", "Мапа на торпилери", "Најавата не успеа", "Сподели ја мојата локација сега", "Да ја споделам ли мојата локација?", "Отстрани ја мојата локација", "Сите", "Избери заедница", "Се испраќа torpille...", "Зачувај", "Сè уште нема учесници.", "Во ред", "Блокирај", "Додај како пријател", "Пријави го овој корисник", "Се вчитуваат медиуми...", "Текстуална порака", "Слика", "Видео", "Содржина", "Отстрани", "Објави", "Пауза", "Слушај", "Сите", "Само јас", "Запри", "Избери фотографија", "Замени фотографија", "Нема нова torpille", "Torpille", "Torpille", "Torpille на чекање", "Сними го одговорот", "Препрати до", "Веќе зачувано", "Зачувај во разговорот", "Непознат датум", "Барај член", "Ниеден член не одговара на пребарувањето.", "Член на заедницата. Пред испраќање можеш да прифатиш, одбиеш или прескокнеш.", "Прескокни / избери друг член", "Одбиј и откажи", "Ги прифаќам EULA и правилата на Torpille", "Прочитај ги EULA и правилата за модерирање", "Нулта толеранција", "Назад на најава", "Отвори Поставки", "Камерата не е достапна", "Дозволи камера и микрофон во Поставки за да снимиш torpille.", "Дозволи камера во Поставки за да фотографираш.", "Камерата не може да се стартува. Обиди се повторно за момент.", "Видеоснимањето не може да се подготви. Обиди се повторно за момент.", "Фотографијата не можеше да се направи. Обиди се повторно.", "Започни снимање", "Запри снимање", "Се завршува видеото", "Фотографирај", "Повтори", "Користи ја фотографијата", "Фотографија", "Видео", "Смени камера", "Блиц исклучен", "Автоматски блиц", "Блиц вклучен", "Светло од екранот вклучено", "Осветленост", "Заклучување AE/AF", "Зум", "Уреди", "Профилна фотографија незадолжителна", "Скрати", "Звуци", "Без звук", "Сними свој звук", "Мој звук", "Оригинален звук", "Јачина на звук", "Готово", "Се подготвува…", "Медиумот не може да се подготви. Обиди се повторно.", "Дозволи микрофон во Поставки за да снимиш звук.", "Напнатост", "Ретро", "Чил", "Победа", "Тик-так", "Бум", "Почеток", "Крај"]
"""#,
        "mt": #"""
["Dar", "Komunitajiet", "Profil", "Klassifika", "Mappa", "Tifkiriet", "Il-profil tiegħek", "Issejvja l-bidliet", "Qed jissejvja…", "Irrisettja l-password", "Ara l-klassifika globali", "Oħroġ", "Ħassar il-kont tiegħi", "Il-kont qed jitħassar…", "Lingwa", "Tifkiriet", "Torpille li l-ħallieqa tagħhom għażlu li jaqsmu mal-app kollha.", "L-ebda reel ippubblikat", "Ippubblika torpille meta trid turiha lid-dinja.", "Komunità", "Ippubblika wkoll fit-Tifkiriet", "Ippubblikat", "Il-lingwa tal-app", "Merħba fil-komunitajiet privati tiegħek", "Torpille tgħaqqad membri identifikati fi ħdan komunitajiet magħżula, b’moderazzjoni, imblokkar u rapportar.", "Idħol", "Daħħal il-kredenzjali tiegħek biex tidħol fil-komunitajiet tiegħek.", "Email", "Password", "Ikkonferma l-password", "Iż-żewġ passwords ma jaqblux.", "Idħol", "Ikseb lura l-kont tiegħek u erġa’ lura għal-logħob f’ftit sekondi.", "Oħloq kont", "Agħfas hawn jekk għad m’għandekx kont.", "Insejt il-password", "Irċievi email biex terġa’ tikseb aċċess għall-kont tiegħek.", "Qed jillowdja…", "Oħloq il-profil tiegħek", "Agħżel isem tal-utent viżibbli biex il-membri tal-komunità ma jkunux anonimi.", "Email", "Isem tal-utent", "Kompli", "Ikkonferma l-profil tiegħek biex tidħol fl-app.", "Meħtieġa konferma tal-email", "Wara r-reġistrazzjoni, trid tikkonferma l-indirizz tal-email qabel tuża l-app.", "Sess", "Raġel", "Mara", "Mhux binarju", "Mhux speċifikat", "L-indirizz tal-email tiegħek diġà kkonfermat. Tista’ tidħol.", "Wisq tentattivi. Stenna ftit qabel terġa’ tibgħat email.", "Kompli", "Qabel ma tissieħeb f’Torpille", "Naċċetta r-regoli tal-EULA", "Aqra l-politika tal-privatezza", "Naċċetta l-politika tal-privatezza", "Iż-żewġ approvazzjonijiet huma meħtieġa biex tkompli.", "Irrevedi l-approvazzjonijiet tiegħi", "Insejt il-password?", "Daħħal l-email u l-password tiegħek.", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Qed jillowdja...", "Lura", "Agħlaq", "Ikkanċella", "Ħassar", "Ibgħat", "Oħloq", "Qed jinħoloq...", "Gallerija", "Dar", "Komunitajiet", "Profil", "Attività", "Settings", null, null, null, null, null, null, null, null, "Notifiki", null, null, "Oħloq komunità", "Klassifika globali", null, null, null, null, null, null, null, null, null, null, null, "Il-komunitajiet tiegħek", "Oħloq komunità ġdida", null, "Isem tal-utent", "Ritratt tal-profil", null, null, "Fakultattiv", null, null, null, "Ħbieb", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Lingwa", null, null, null, null, null, null, null, "Politika tal-privatezza", "Appoġġ u kuntatt", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Toħroġ?", null, null, null, null, null, null, null, null, null, null, null, "Issejvja", null, "OK", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Iftaħ is-Settings", "Il-kamera mhix disponibbli", null, null, null, null, null, "Ibda r-reġistrazzjoni", "Waqqaf ir-reġistrazzjoni", null, "Ħu ritratt", "Erġa’ ħu", "Uża r-ritratt", "Ritratt", "Vidjo", "Biddel il-kamera", null, null, null, null, "Luminożità", null, null, "Editja", "Ritratt tal-profil fakultattiv", "Aqta’", "Ħsejjes", "Ebda ħoss", "Irreġistra l-ħoss tiegħi", "Il-ħoss tiegħi", "Ħoss oriġinali", "Volum tal-ħoss", "Lest", "Qed jitħejja…", null, null, "Suspense", "Retro", "Chill", "Rebħa", "Tik-tak", "Bum", "Bidu", "Tmiem"]
"""#,
        "cnr": #"""
["Početna", "Zajednice", "Profil", "Rang-lista", "Karta", "Uspomene", "Tvoj profil", "Sačuvaj promjene", "Čuvanje…", "Poništi lozinku", "Prikaži globalnu rang-listu", "Odjava", "Izbriši moj račun", "Brisanje računa…", "Jezik", "Uspomene", "Torpille koje su njihovi autori odlučili podijeliti s cijelom aplikacijom.", "Nema objavljenih reelsa", "Objavi torpille kad god je želiš pokazati svijetu.", "Zajednica", "Objavi i u Uspomenama", "Objavljeno", "Jezik aplikacije", "Dobro došao u svoje privatne zajednice", "Torpille povezuje identificirane članove u odabranim zajednicama, uz moderiranje, blokiranje i prijavljivanje.", "Prijava", "Unesi svoje podatke za ulazak u zajednice.", "E-pošta", "Lozinka", "Potvrdi lozinku", "Lozinke se ne podudaraju.", "Prijava", "Vrati svoj račun i nastavi igrati za nekoliko sekundi.", "Napravi račun", "Dodirni ovdje ako još nemaš račun.", "Zaboravljena lozinka", "Primi e-poštu za vraćanje pristupa računu.", "Učitavanje…", "Napravi svoj profil", "Odaberi vidljivo korisničko ime kako članovi zajednice ne bi bili anonimni.", "E-pošta", "Korisničko ime", "Nastavi", "Potvrdi profil za ulazak u aplikaciju.", "Potrebna je potvrda e-pošte", "Nakon registracije moraš potvrditi adresu e-pošte prije pristupa aplikaciji.", "Spol", "Muško", "Žensko", "Nebinarno", "Nije navedeno", "Tvoja adresa e-pošte već je potvrđena. Možeš se prijaviti.", "Previše pokušaja. Pričekaj malo prije ponovog slanja e-pošte.", "Nastavi", "Prije pridruživanja Torpilleu", "Prihvaćam pravila EULA", "Pročitaj pravila privatnosti", "Prihvaćam pravila privatnosti", "Za nastavak su potrebna oba pristanka.", "Pregledaj moje pristanke", "Zaboravljena lozinka?", "Unesi e-poštu i lozinku.", "Napravi moj račun", "Pošalji link", "Slanje nije uspjelo", "Ukloni moju reakciju", "Odgovori", "Otkaži odgovor", "Izvorna poruka nije dostupna", "Ovaj sadržaj više nije dostupan u razgovoru.", "Sadržaj ove obavještenja nije pronađen.", "Prikaži lozinku", "Sakrij lozinku", "Najmanje 6 znakova.", "Račun nije moguće napraviti", "Pročitano i prihvaćeno", "Prije nastavka pročitaj i prihvati pravila EULA i pravila privatnosti.", "Obavezni uvjeti prije prijave ili registracije", "Prihvaćeno na ovom uređaju", "Otvori i prihvati", "Prije prijave pročitaj i prihvati EULA i pravila aplikacije.", "Prije izrade računa pročitaj i prihvati EULA i pravila aplikacije.", "Učitavanje...", "Natrag", "Zatvori", "Otkaži", "Izbriši", "Pošalji", "Napravi", "Kreiranje...", "Galerija", "Početna", "Zajednice", "Profil", "Aktivnost", "Postavke", "Preferencije", "Preferencije po zajednici", "Odaberi kada ti svaka zajednica smije slati obavještenja.", "Aktivnost i zahtjevi", "Nema obavještenja", "Nove obavještenja pojavit će se ovdje.", "Označi sve kao pročitano", "Obavještenja se automatski brišu nakon dva sedmice.", "Obavještenja", "Nema zajednice", "Pridruži se ili napravi zajednicu za postavljanje obavještenja.", "Napravi zajednicu", "Globalna rang-lista", "Posljednja zajednica", "Prikvačene zajednice", "Brze radnje", "Još nema zajednice.", "Napravi svoju prvu zajednicu i počni igrati.", "Javna", "Privatna", "Javna", "Prikvačeno", "Javna zajednica", "Privatna zajednica", "Tvoje zajednice", "Napravi novu zajednicu", "Javni podaci", "Korisničko ime", "Profilna fotografija", "Broj prijatelja", "Uvijek javno", "Neobavezno", "Prikaži moj jezik", "Prikaži moj globalni plasman", "Sačuvaj vidljivost", "Prijatelji", "traži po korisničkom imenu", "Blokirani korisnici", "Blokirani korisnici nestaju iz zajedničkih zajednica, objava i s karte.", "Nema blokiranih korisnika.", "Deblokiraj", "Izbrisati ovaj račun?", "Još nema prijatelja.", "Moji prijatelji", "Broj prijatelja uvijek je javno vidljiv.", "Traži korisničko ime", "Zahtjev za prijateljstvo", "prihvatio/la je tvoj zahtjev za prijateljstvo.", "odbio/la je tvoj zahtjev za prijateljstvo.", "Dodaj", "Traži korisnika", "Javni profil", "Pošalji zahtjev za prijateljstvo", "Jezik", "Nova zajednica", "Stvori ugodno mjesto, odredi tempo i pozovi svoje igrače.", "Naziv", "Vrijeme za odgovor", "Sati", "Minute", "Potvrdi postavke i otvori zajednicu.", "Pravila privatnosti", "Podrška i kontakt", "Pravne informacije i podrška", "Pogledaj informacije o svojim podacima ili se izravno obrati Torpilleu.", "Brisanje…", "Izbrisati ovu zajednicu?", "Trajno izbriši", "Sudionici", "Postavke", "Administrator", "Prijavi", "Prijavi ovaj sadržaj", "Obavezni podaci", "Neobavezni podaci", "Ime", "Prezime", "Dodaj moj datum rođenja", "Datum rođenja", "Mjesto stanovanja", "Kratko predstavljanje", "Nepotpun profil", "Potrebno za kreiranje zajednice ili pridruživanje:", "Blokiraj ovog korisnika", "Blokirati ovog korisnika?", "Sakrij ovog člana ovdje", "Ukloni iz zajednice", "Neviđene torpille", "Nepročitane poruke", "Napiši poruku...", "Koga želiš torpilirati?", "Odaberi metu", "Nema neviđenih torpille", "Razlog", "Povezani sadržaj", "Po potrebi dodaj kontekst", "Povezan prije manje od 30 min", "Način duha", "Dobro došao", "Odjaviti se?", "Za pristup računu morat ćeš se ponovo prijaviti.", "Izbriši moj račun", "Brisanje računa", "Karta torpilleura", "Prijava nije uspjela", "Podijeli moju lokaciju sada", "Podijeliti moju lokaciju?", "Ukloni moju lokaciju", "Sve", "Odaberi zajednicu", "Slanje torpille...", "Sačuvaj", "Još nema sudionika.", "U redu", "Blokiraj", "Dodaj za prijatelja", "Prijavi ovog korisnika", "Učitavanje medija...", "Tekstna poruka", "Slika", "Video", "Sadržaj", "Ukloni", "Objavi", "Pauza", "Poslušaj", "Svi", "Samo ja", "Zaustavi", "Odaberi fotografiju", "Zamijeni fotografiju", "Nema nove torpille", "Torpille", "Torpille", "Torpille na čekanju", "Snimi odgovor", "Proslijedi", "Već sačuvano", "Sačuvaj u razgovor", "Nepoznat datum", "Traži člana", "Nijedan član ne odgovara pretrazi.", "Član zajednice. Prije slanja možeš prihvatiti, odbiti ili preskočiti.", "Preskoči / odaberi drugog člana", "Odbij i otkaži", "Prihvaćam EULA i pravila Torpillea", "Pročitaj EULA i pravila moderiranja", "Nulta tolerancija", "Natrag na prijavu", "Otvori Postavke", "Kamera nije dostupna", "Dopusti kameru i mikrofon u Postavkama za snimanje torpille.", "Dopusti kameru u Postavkama za fotografisanje.", "Kameru nije moguće pokrenuti. Pokušaj ponovo za trenutak.", "Snimanje videa nije moguće pripremiti. Pokušaj ponovo za trenutak.", "Fotografiju nije moguće snimiti. Pokušaj ponovo.", "Pokreni snimanje", "Zaustavi snimanje", "Dovršavanje videa", "Snimi fotografiju", "Ponovi", "Koristi fotografiju", "Fotografija", "Video", "Promijeni kameru", "Blic isključena", "Automatska blic", "Blic uključena", "Svjetlo ekrana uključeno", "Osvjetljenje", "Zaključavanje AE/AF", "Zum", "Uredi", "Profilna fotografija neobavezna", "Izreži", "Zvukovi", "Bez zvuka", "Snimi svoj zvuk", "Moj zvuk", "Izvorni zvuk", "Jačina zvuka", "Gotovo", "Priprema…", "Medij nije moguće pripremiti. Pokušaj ponovo.", "Dopusti mikrofon u Postavkama za snimanje zvuka.", "Napetost", "Retro", "Chill", "Pobjeda", "Tik-tak", "Bum", "Početak", "Kraj"]
"""#,
        "nb": #"""
["Hjem", "Fellesskap", "Profil", "Rangering", "Kart", "Minner", "Din profil", "Lagre endringer", "Lagrer…", "Tilbakestill passord", "Se global rangering", "Logg ut", "Slett kontoen min", "Sletter konto…", "Språk", "Minner", "Torpiller som skaperne valgte å dele med hele appen.", "Ingen publiserte reels", "Publiser en torpille når du vil vise den til verden.", "Fellesskap", "Publiser også i Minner", "Publisert", "Appens språk", "Velkommen til dine private fellesskap", "Torpille samler identifiserte medlemmer i utvalgte fellesskap, med moderering, blokkering og rapportering.", "Logg inn", "Skriv inn opplysningene dine for å komme til fellesskapene dine.", "E-post", "Passord", "Bekreft passord", "De to passordene er ikke like.", "Logg inn", "Få tilbake kontoen din og fortsett spillene på sekunder.", "Opprett en konto", "Trykk her hvis du ikke har en konto ennå.", "Glemt passord", "Få en e-post for å få tilgang til kontoen din igjen.", "Laster inn…", "Opprett profilen din", "Velg et synlig brukernavn slik at medlemmene i fellesskapet ikke er anonyme.", "E-post", "Brukernavn", "Fortsett", "Bekreft profilen din for å åpne appen.", "E-postbekreftelse kreves", "Etter registrering må du bekrefte e-postadressen din før du kan bruke appen.", "Kjønn", "Mann", "Kvinne", "Ikke-binær", "Ikke oppgitt", "E-postadressen din er allerede bekreftet. Du kan logge inn.", "For mange forsøk. Vent litt før du sender en ny e-post.", "Fortsett", "Før du blir med i Torpille", "Jeg godtar EULA-reglene", "Les personvernerklæringen", "Jeg godtar personvernerklæringen", "Begge godkjenningene kreves for å fortsette.", "Se godkjenningene mine", "Glemt passordet?", "Skriv inn e-post og passord.", "Opprett kontoen min", "Send lenken", "Kunne ikke sende", "Fjern reaksjonen min", "Svar", "Avbryt svar", "Opprinnelig melding utilgjengelig", "Dette innholdet er ikke lenger tilgjengelig i samtalen.", "Fant ikke innholdet i dette varselet.", "Vis passord", "Skjul passord", "Minst 6 tegn.", "Kunne ikke opprette kontoen", "Lest og godtatt", "Les og godta EULA-reglene og personvernerklæringen før du fortsetter.", "Obligatoriske vilkår før innlogging eller registrering", "Godtatt på denne enheten", "Åpne og godta", "Les og godta EULA og appens regler før du logger inn.", "Les og godta EULA og appens regler før du oppretter en konto.", "Laster inn...", "Tilbake", "Lukk", "Avbryt", "Slett", "Send", "Opprett", "Oppretter...", "Galleri", "Hjem", "Fellesskap", "Profil", "Aktivitet", "Innstillinger", "Preferanser", "Preferanser per fellesskap", "Velg når hvert fellesskap kan sende deg varsler.", "Aktivitet og forespørsler", "Ingen varsler", "Nye varsler vises her.", "Merk alle som lest", "Varsler slettes automatisk etter to uker.", "Varsler", "Ingen fellesskap", "Bli med i eller opprett et fellesskap for å stille inn varslene dine.", "Opprett et fellesskap", "Global rangering", "Siste fellesskap", "Festede fellesskap", "Hurtighandlinger", "Ingen fellesskap ennå.", "Opprett ditt første fellesskap for å begynne å spille.", "Offentlig", "Privat", "Offentlig", "Festet", "Offentlig fellesskap", "Privat fellesskap", "Dine fellesskap", "Opprett et nytt fellesskap", "Offentlig informasjon", "Brukernavn", "Profilbilde", "Antall venner", "Alltid offentlig", "Valgfritt", "Vis språket mitt", "Vis min globale plassering", "Lagre synlighet", "Venner", "søk etter brukernavn", "Blokkerte brukere", "Blokkerte brukere forsvinner fra felles fellesskap, feeder og kartet.", "Ingen blokkerte brukere.", "Opphev blokkering", "Slette denne kontoen?", "Ingen venner ennå.", "Vennene mine", "Antall venner er alltid offentlig.", "Søk etter et brukernavn", "Venneforespørsel", "har godtatt venneforespørselen din.", "har avslått venneforespørselen din.", "Legg til", "Søk etter en bruker", "Offentlig profil", "Send venneforespørsel", "Språk", "Nytt fellesskap", "Lag et inkluderende sted, velg tempoet og inviter spillerne dine.", "Navn", "Svartid", "Timer", "Minutter", "Bekreft innstillingene og åpne fellesskapet.", "Personvernerklæring", "Støtte og kontakt", "Juridisk informasjon og støtte", "Se informasjon om dataene dine eller kontakt Torpille direkte.", "Sletter…", "Slette dette fellesskapet?", "Slett permanent", "Deltakere", "Innstillinger", "Administrator", "Rapporter", "Rapporter dette innholdet", "Obligatorisk informasjon", "Valgfri informasjon", "Fornavn", "Etternavn", "Legg til fødselsdatoen min", "Fødselsdato", "Bosted", "Kort presentasjon", "Ufullstendig profil", "Kreves for å opprette eller bli med i et fellesskap:", "Blokker denne brukeren", "Blokkere denne brukeren?", "Skjul dette medlemmet her", "Fjern fra fellesskapet", "Usette torpiller", "Uleste meldinger", "Skriv en melding...", "Hvem vil du torpillere?", "Velg mål", "Ingen usett torpille", "Årsak", "Berørt innhold", "Legg til kontekst ved behov", "Tilkoblet for under 30 min siden", "Spøkelsesmodus", "Velkommen", "Logge ut?", "Du må logge inn igjen for å få tilgang til kontoen din.", "Slett kontoen min", "Sletter konto", "Torpilleur-kart", "Kunne ikke logge inn", "Del posisjonen min nå", "Dele posisjonen min?", "Fjern posisjonen min", "Alle", "Velg et fellesskap", "Sender torpille...", "Lagre", "Ingen deltakere ennå.", "OK", "Blokker", "Legg til som venn", "Rapporter denne brukeren", "Laster inn medier...", "Tekstmelding", "Bilde", "Video", "Innhold", "Fjern", "Publiser", "Pause", "Lytt", "Alle", "Bare meg", "Stopp", "Velg et bilde", "Bytt bilde", "Ingen ny torpille", "Torpille", "Torpiller", "Ventende torpille", "Ta opp svaret", "Send videre til", "Allerede lagret", "Lagre i samtalen", "Ukjent dato", "Søk etter et medlem", "Ingen medlemmer samsvarer med søket.", "Medlem av fellesskapet. Du kan godta, avslå eller hoppe over før du sender.", "Hopp over / velg et annet medlem", "Avslå og avbryt", "Jeg godtar Torpilles EULA og regler", "Les EULA og modereringsreglene", "Nulltoleranse", "Tilbake til innlogging", "Åpne Innstillinger", "Kameraet er utilgjengelig", "Gi tilgang til kamera og mikrofon i Innstillinger for å filme en torpille.", "Gi tilgang til kameraet i Innstillinger for å ta et bilde.", "Kunne ikke starte kameraet. Prøv igjen om litt.", "Kunne ikke forberede videoopptaket. Prøv igjen om litt.", "Kunne ikke ta bildet. Prøv igjen.", "Start opptak", "Stopp opptak", "Fullfører video", "Ta bilde", "Ta på nytt", "Bruk bilde", "Bilde", "Video", "Bytt kamera", "Blits av", "Automatisk blits", "Blits på", "Skjermlys på", "Lysstyrke", "AE/AF-lås", "Zoom", "Rediger", "Profilbilde valgfritt", "Klipp", "Lyder", "Ingen lyd", "Ta opp min lyd", "Min lyd", "Originallyd", "Lydvolum", "Ferdig", "Forbereder…", "Kunne ikke forberede mediet. Prøv igjen.", "Gi tilgang til mikrofonen i Innstillinger for å ta opp en lyd.", "Spenning", "Retro", "Chill", "Seier", "Tikk-takk", "Bom", "Start", "Slutt"]
"""#,
        "pl": #"""
["Start", "Społeczności", "Profil", "Ranking", "Mapa", "Wspomnienia", "Twój profil", "Zapisz zmiany", "Zapisywanie…", "Zresetuj hasło", "Zobacz ranking globalny", "Wyloguj się", "Usuń moje konto", "Usuwanie konta…", "Język", "Wspomnienia", "Torpille, które ich autorzy chcieli udostępnić całej aplikacji.", "Brak opublikowanych rolek", "Opublikuj torpille, kiedy chcesz pokazać ją światu.", "Społeczność", "Opublikuj także we Wspomnieniach", "Opublikowano", "Język aplikacji", "Witaj w swoich prywatnych społecznościach", "Torpille łączy zidentyfikowanych członków w wybranych społecznościach, z moderacją, blokowaniem i zgłaszaniem.", "Zaloguj się", "Wpisz dane logowania, aby wejść do swoich społeczności.", "E-mail", "Hasło", "Potwierdź hasło", "Hasła nie są takie same.", "Zaloguj się", "Odzyskaj konto i wróć do gier w kilka sekund.", "Utwórz konto", "Dotknij tutaj, jeśli nie masz jeszcze konta.", "Nie pamiętam hasła", "Otrzymaj e-mail, aby odzyskać dostęp do konta.", "Ładowanie…", "Utwórz swój profil", "Wybierz widoczną nazwę użytkownika, aby członkowie społeczności nie byli anonimowi.", "E-mail", "Nazwa użytkownika", "Dalej", "Potwierdź profil, aby wejść do aplikacji.", "Wymagane potwierdzenie e-maila", "Po rejestracji musisz potwierdzić adres e-mail, zanim uzyskasz dostęp do aplikacji.", "Płeć", "Mężczyzna", "Kobieta", "Niebinarna", "Nie podano", "Twój adres e-mail jest już potwierdzony. Możesz się zalogować.", "Zbyt wiele prób. Odczekaj chwilę przed ponownym wysłaniem e-maila.", "Dalej", "Zanim dołączysz do Torpille", "Akceptuję zasady EULA", "Przeczytaj politykę prywatności", "Akceptuję politykę prywatności", "Obie zgody są wymagane, aby kontynuować.", "Przejrzyj moje zgody", "Nie pamiętasz hasła?", "Wpisz e-mail i hasło.", "Utwórz moje konto", "Wyślij link", "Nie udało się wysłać", "Usuń moją reakcję", "Odpowiedz", "Anuluj odpowiedź", "Oryginalna wiadomość niedostępna", "Ta treść nie jest już dostępna w rozmowie.", "Nie można odnaleźć treści tego powiadomienia.", "Pokaż hasło", "Ukryj hasło", "Co najmniej 6 znaków.", "Nie udało się utworzyć konta", "Przeczytano i zaakceptowano", "Przeczytaj i zaakceptuj zasady EULA oraz politykę prywatności, zanim przejdziesz dalej.", "Wymagane warunki przed zalogowaniem lub rejestracją", "Zaakceptowano na tym urządzeniu", "Otwórz i zaakceptuj", "Przeczytaj i zaakceptuj EULA oraz zasady aplikacji przed zalogowaniem.", "Przeczytaj i zaakceptuj EULA oraz zasady aplikacji przed utworzeniem konta.", "Ładowanie...", "Wstecz", "Zamknij", "Anuluj", "Usuń", "Wyślij", "Utwórz", "Tworzenie...", "Galeria", "Start", "Społeczności", "Profil", "Aktywność", "Ustawienia", "Preferencje", "Preferencje według społeczności", "Wybierz, kiedy każda społeczność może wysyłać ci powiadomienia.", "Aktywność i prośby", "Brak powiadomień", "Nowe powiadomienia pojawią się tutaj.", "Oznacz wszystkie jako przeczytane", "Powiadomienia są automatycznie usuwane po dwóch tygodniach.", "Powiadomienia", "Brak społeczności", "Dołącz do społeczności lub ją utwórz, aby skonfigurować powiadomienia.", "Utwórz społeczność", "Ranking globalny", "Ostatnia społeczność", "Przypięte społeczności", "Szybkie akcje", "Brak społeczności.", "Utwórz pierwszą społeczność, aby zacząć grać.", "Publiczna", "Prywatna", "Publiczna", "Przypięta", "Społeczność publiczna", "Społeczność prywatna", "Twoje społeczności", "Utwórz nową społeczność", "Informacje publiczne", "Nazwa użytkownika", "Zdjęcie profilowe", "Liczba znajomych", "Zawsze publiczne", "Opcjonalne", "Pokaż mój język", "Pokaż moją pozycję w rankingu globalnym", "Zapisz widoczność", "Znajomi", "szukaj po nazwie użytkownika", "Zablokowani użytkownicy", "Zablokowani użytkownicy znikają ze wspólnych społeczności, kanałów i mapy.", "Brak zablokowanych użytkowników.", "Odblokuj", "Usunąć to konto?", "Brak znajomych.", "Moi znajomi", "Liczba znajomych jest zawsze widoczna publicznie.", "Szukaj nazwy użytkownika", "Zaproszenie do znajomych", "zaakceptował(a) twoje zaproszenie do znajomych.", "odrzucił(a) twoje zaproszenie do znajomych.", "Dodaj", "Szukaj użytkownika", "Profil publiczny", "Wyślij zaproszenie do znajomych", "Język", "Nowa społeczność", "Stwórz przyjazne miejsce, ustal tempo i zaproś graczy.", "Nazwa", "Czas na odpowiedź", "Godziny", "Minuty", "Potwierdź ustawienia i otwórz społeczność.", "Polityka prywatności", "Pomoc i kontakt", "Informacje prawne i pomoc", "Sprawdź informacje o swoich danych lub skontaktuj się bezpośrednio z Torpille.", "Usuwanie…", "Usunąć tę społeczność?", "Usuń na stałe", "Uczestnicy", "Ustawienia", "Administrator", "Zgłoś", "Zgłoś tę treść", "Wymagane informacje", "Informacje opcjonalne", "Imię", "Nazwisko", "Dodaj moją datę urodzenia", "Data urodzenia", "Miejsce zamieszkania", "Krótki opis", "Profil niekompletny", "Wymagane, aby utworzyć społeczność lub do niej dołączyć:", "Zablokuj tego użytkownika", "Zablokować tego użytkownika?", "Ukryj tego członka tutaj", "Usuń ze społeczności", "Nieobejrzane torpille", "Nieprzeczytane wiadomości", "Napisz wiadomość...", "Kogo chcesz storpilować?", "Wybierz cel", "Brak nieobejrzanych torpille", "Powód", "Powiązana treść", "Dodaj kontekst, jeśli trzeba", "Połączony mniej niż 30 min temu", "Tryb ducha", "Witaj", "Wylogować się?", "Aby uzyskać dostęp do konta, musisz zalogować się ponownie.", "Usuń moje konto", "Usuwanie konta", "Mapa torpilleurów", "Nie można się zalogować", "Udostępnij teraz moją lokalizację", "Udostępnić moją lokalizację?", "Usuń moją lokalizację", "Wszystkie", "Wybierz społeczność", "Wysyłanie torpille...", "Zapisz", "Brak uczestników.", "OK", "Zablokuj", "Dodaj do znajomych", "Zgłoś tego użytkownika", "Ładowanie multimediów...", "Wiadomość tekstowa", "Obraz", "Wideo", "Treść", "Usuń", "Opublikuj", "Pauza", "Odsłuchaj", "Wszyscy", "Tylko ja", "Zatrzymaj", "Wybierz zdjęcie", "Zmień zdjęcie", "Brak nowej torpille", "Torpille", "Torpille", "Oczekująca torpille", "Nagraj odpowiedź", "Przekaż do", "Już zapisano", "Zapisz w rozmowie", "Nieznana data", "Szukaj członka", "Żaden członek nie pasuje do wyszukiwania.", "Członek społeczności. Przed wysłaniem możesz zaakceptować, odrzucić lub pominąć.", "Pomiń / wybierz innego członka", "Odrzuć i anuluj", "Akceptuję EULA i zasady Torpille", "Przeczytaj EULA i zasady moderacji", "Zero tolerancji", "Wróć do logowania", "Otwórz Ustawienia", "Aparat niedostępny", "Zezwól w Ustawieniach na dostęp do aparatu i mikrofonu, aby nagrać torpille.", "Zezwól w Ustawieniach na dostęp do aparatu, aby zrobić zdjęcie.", "Nie można uruchomić aparatu. Spróbuj ponownie za chwilę.", "Nie można przygotować nagrywania wideo. Spróbuj ponownie za chwilę.", "Nie można zrobić zdjęcia. Spróbuj ponownie.", "Rozpocznij nagrywanie", "Zatrzymaj nagrywanie", "Kończenie wideo", "Zrób zdjęcie", "Powtórz", "Użyj zdjęcia", "Zdjęcie", "Wideo", "Zmień aparat", "Lampa wyłączona", "Lampa automatyczna", "Lampa włączona", "Światło ekranu włączone", "Jasność", "Blokada AE/AF", "Zoom", "Edytuj", "Zdjęcie profilowe opcjonalne", "Przytnij", "Dźwięki", "Bez dźwięku", "Nagraj mój dźwięk", "Mój dźwięk", "Dźwięk oryginalny", "Głośność dźwięku", "Gotowe", "Przygotowywanie…", "Nie można przygotować multimediów. Spróbuj ponownie.", "Zezwól w Ustawieniach na dostęp do mikrofonu, aby nagrać dźwięk.", "Napięcie", "Retro", "Chill", "Zwycięstwo", "Tik-tak", "Bum", "Początek", "Koniec"]
"""#,
        "ro": #"""
["Acasă", "Comunități", "Profil", "Clasament", "Hartă", "Amintiri", "Profilul tău", "Salvează modificările", "Se salvează…", "Resetează parola", "Vezi clasamentul global", "Deconectare", "Șterge-mi contul", "Se șterge contul…", "Limbă", "Amintiri", "Torpile pe care autorii lor au ales să le împărtășească cu toată aplicația.", "Niciun reel publicat", "Publică o torpilă oricând vrei s-o arăți lumii.", "Comunitate", "Publică și în Amintiri", "Publicat", "Limba aplicației", "Bine ai venit în comunitățile tale private", "Torpille conectează membri identificați în comunități alese, cu moderare, blocare și raportare.", "Conectare", "Introdu datele tale pentru a intra în comunitățile tale.", "E-mail", "Parolă", "Confirmă parola", "Cele două parole nu coincid.", "Conectare", "Recuperează-ți contul și revino la jocuri în câteva secunde.", "Creează un cont", "Atinge aici dacă nu ai încă un cont.", "Parolă uitată", "Primește un e-mail pentru a recupera accesul la cont.", "Se încarcă…", "Creează-ți profilul", "Alege un nume de utilizator vizibil, ca membrii comunității să nu fie anonimi.", "E-mail", "Nume de utilizator", "Continuă", "Confirmă-ți profilul pentru a intra în aplicație.", "Confirmarea e-mailului este necesară", "După înscriere, trebuie să-ți confirmi adresa de e-mail înainte de a folosi aplicația.", "Sex", "Bărbat", "Femeie", "Non-binar", "Nespecificat", "Adresa ta de e-mail este deja confirmată. Te poți conecta.", "Prea multe încercări. Așteaptă puțin înainte de a retrimite un e-mail.", "Continuă", "Înainte să te alături Torpille", "Accept regulile EULA", "Citește politica de confidențialitate", "Accept politica de confidențialitate", "Ambele acorduri sunt necesare pentru a continua.", "Revizuiește acordurile mele", "Ai uitat parola?", "Introdu e-mailul și parola.", "Creează-mi contul", "Trimite linkul", "Trimitere eșuată", "Elimină reacția mea", "Răspunde", "Anulează răspunsul", "Mesajul original nu este disponibil", "Acest conținut nu mai este disponibil în conversație.", "Conținutul acestei notificări nu a fost găsit.", "Arată parola", "Ascunde parola", "Cel puțin 6 caractere.", "Contul nu a putut fi creat", "Citit și acceptat", "Citește și acceptă regulile EULA și politica de confidențialitate înainte de a continua.", "Condiții obligatorii înainte de conectare sau înscriere", "Acceptat pe acest dispozitiv", "Deschide și acceptă", "Citește și acceptă EULA și regulile aplicației înainte de conectare.", "Citește și acceptă EULA și regulile aplicației înainte de a crea un cont.", "Se încarcă...", "Înapoi", "Închide", "Anulează", "Șterge", "Trimite", "Creează", "Se creează...", "Galerie", "Acasă", "Comunități", "Profil", "Activitate", "Setări", "Preferințe", "Preferințe pe comunitate", "Alege când îți poate trimite notificări fiecare comunitate.", "Activitate și cereri", "Nicio notificare", "Notificările noi vor apărea aici.", "Marchează tot ca citit", "Notificările se șterg automat după două săptămâni.", "Notificări", "Nicio comunitate", "Alătură-te sau creează o comunitate pentru a-ți configura notificările.", "Creează o comunitate", "Clasament global", "Ultima comunitate", "Comunități fixate", "Acțiuni rapide", "Încă nicio comunitate.", "Creează-ți prima comunitate ca să începi să joci.", "Publică", "Privată", "Publică", "Fixată", "Comunitate publică", "Comunitate privată", "Comunitățile tale", "Creează o comunitate nouă", "Informații publice", "Nume de utilizator", "Fotografie de profil", "Număr de prieteni", "Întotdeauna public", "Opțional", "Arată limba mea", "Arată clasarea mea globală", "Salvează vizibilitatea", "Prieteni", "caută după numele de utilizator", "Utilizatori blocați", "Utilizatorii blocați dispar din comunitățile comune, fluxuri și hartă.", "Niciun utilizator blocat.", "Deblochează", "Ștergi acest cont?", "Încă niciun prieten.", "Prietenii mei", "Numărul de prieteni este întotdeauna public.", "Caută un nume de utilizator", "Cerere de prietenie", "a acceptat cererea ta de prietenie.", "a refuzat cererea ta de prietenie.", "Adaugă", "Caută un utilizator", "Profil public", "Trimite cerere de prietenie", "Limbă", "Comunitate nouă", "Creează un loc primitor, stabilește ritmul și invită-ți jucătorii.", "Nume", "Timp de răspuns", "Ore", "Minute", "Confirmă setările și deschide comunitatea.", "Politica de confidențialitate", "Asistență și contact", "Informații legale și asistență", "Vezi informații despre datele tale sau contactează direct Torpille.", "Se șterge…", "Ștergi această comunitate?", "Șterge definitiv", "Participanți", "Setări", "Administrator", "Raportează", "Raportează acest conținut", "Informații obligatorii", "Informații opționale", "Prenume", "Nume", "Adaugă data mea de naștere", "Data nașterii", "Localitatea de domiciliu", "Scurtă prezentare", "Profil incomplet", "Necesar pentru a crea sau a te alătura unei comunități:", "Blochează acest utilizator", "Blochezi acest utilizator?", "Ascunde acest membru aici", "Elimină din comunitate", "Torpile nevăzute", "Mesaje necitite", "Scrie un mesaj...", "Pe cine vrei să torpilezi?", "Alege ținta", "Nicio torpilă nevăzută", "Motiv", "Conținut vizat", "Adaugă context dacă e nevoie", "Conectat acum mai puțin de 30 min", "Mod fantomă", "Bine ai venit", "Te deconectezi?", "Va trebui să te conectezi din nou pentru a-ți accesa contul.", "Șterge-mi contul", "Se șterge contul", "Harta torpilorilor", "Conectare imposibilă", "Partajează-mi locația acum", "Partajezi locația ta?", "Elimină locația mea", "Toate", "Alege o comunitate", "Se trimite torpila...", "Salvează", "Încă niciun participant.", "OK", "Blochează", "Adaugă ca prieten", "Raportează acest utilizator", "Se încarcă media...", "Mesaj text", "Imagine", "Video", "Conținut", "Elimină", "Publică", "Pauză", "Ascultă", "Toți", "Doar eu", "Oprește", "Alege o fotografie", "Înlocuiește fotografia", "Nicio torpilă nouă", "Torpilă", "Torpile", "Torpilă în așteptare", "Înregistrează răspunsul", "Trimite mai departe", "Deja salvat", "Salvează în conversație", "Dată necunoscută", "Caută un membru", "Niciun membru nu corespunde căutării.", "Membru al comunității. Poți accepta, refuza sau sări peste înainte de trimitere.", "Sari peste / alege alt membru", "Refuză și anulează", "Accept EULA și regulile Torpille", "Citește EULA și regulile de moderare", "Toleranță zero", "Înapoi la conectare", "Deschide Setări", "Camera nu este disponibilă", "Permite camera și microfonul în Setări pentru a filma o torpilă.", "Permite camera în Setări pentru a face o fotografie.", "Camera nu a putut porni. Încearcă din nou peste puțin timp.", "Înregistrarea video nu a putut fi pregătită. Încearcă din nou peste puțin timp.", "Fotografia nu a putut fi făcută. Încearcă din nou.", "Începe înregistrarea", "Oprește înregistrarea", "Se finalizează videoclipul", "Fă o fotografie", "Refă", "Folosește fotografia", "Fotografie", "Video", "Schimbă camera", "Bliț oprit", "Bliț automat", "Bliț pornit", "Lumina ecranului pornită", "Luminozitate", "Blocare AE/AF", "Zoom", "Editează", "Fotografie de profil opțională", "Taie", "Sunete", "Fără sunet", "Înregistrează sunetul meu", "Sunetul meu", "Sunet original", "Volumul sunetului", "Gata", "Se pregătește…", "Media nu a putut fi pregătită. Încearcă din nou.", "Permite microfonul în Setări pentru a înregistra un sunet.", "Suspans", "Retro", "Chill", "Victorie", "Tic-tac", "Bum", "Început", "Sfârșit"]
"""#,
        "rm": #"""
["Pagina principala", "Cuminanzas", "Profil", "Classament", "Charta", "Regurdientschas", "Tes profil", "Memorisar las midadas", "Memorisar…", "Reinizialisar il pled-clav", "Mussar il classament global", "S'annunziar giu", "Stizzar mes conto", "Stizzar il conto…", "Lingua", "Regurdientschas", "Torpilles che lur auturs han vulì cundivider cun l'entira app.", "Nagins reels publitgads", "Publitgescha ina torpille cura che ti vuls la mussar al mund.", "Cuminanza", "Publitgar er en las Regurdientschas", "Publitgà", "Lingua da l'app", "Bainvegni en tias cuminanzas privatas", "Torpille collia commembers identifitgads en cuminanzas tschernidas, cun moderaziun, blocar e annunziar.", "S'annunziar", "Endatescha tias datas per entrar en tias cuminanzas.", "E-mail", "Pled-clav", "Confermar il pled-clav", "Ils dus pleds-clav na correspundan betg.", "S'annunziar", "Survegna enavos tes conto e cuntinuescha a giugar en paucs secunds.", "Crear in conto", "Tutga qua sche ti n'has anc nagin conto.", "Pled-clav emblidà", "Retschaiva in e-mail per survegnir puspè access a tes conto.", "Chargiar…", "Crea tes profil", "Tscherna in num d'utilisader visibel, uschia che las commembras e commembers n'èn betg anonims.", "E-mail", "Num d'utilisader", "Cuntinuar", "Conferma tes profil per entrar en l'app.", "Conferma da l'e-mail necessaria", "Suenter l'annunzia stos ti confermar tia adressa d'e-mail avant che utilisar l'app.", "Schlattaina", "Um", "Dunna", "Betg binar", "Betg indicà", "Tia adressa d'e-mail è gia confermada. Ti pos t'annunziar.", "Memia bleras emprovas. Spetga in mument avant che trametter puspè in e-mail.", "Cuntinuar", "Avant che entrar en Torpille", "Jau accept las reglas EULA", "Leger las directivas da protecziun da datas", "Jau accept las directivas da protecziun da datas", "Omaduas acceptanzas èn necessarias per cuntinuar.", "Repassar mias acceptanzas", "Emblidà il pled-clav?", "Endatescha tes e-mail e tes pled-clav.", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Chargiar...", "Enavos", "Serrar", "Interrumper", "Stizzar", "Trametter", "Crear", "Crear...", "Galaria", "Pagina principala", "Cuminanzas", "Profil", "Activitad", "Parameters", null, null, null, null, null, null, null, null, "Notificaziuns", null, null, "Crear ina cuminanza", "Classament global", null, null, null, null, null, null, null, null, null, null, null, "Tias cuminanzas", "Crear ina nova cuminanza", null, "Num d'utilisader", "Fotografia dal profil", null, null, "Facultativ", null, null, null, "Amis", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Lingua", null, null, null, null, null, null, null, "Directivas da protecziun da datas", "Agid e contact", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "S'annunziar giu?", null, null, null, null, null, null, null, null, null, null, null, "Memorisar", null, "OK", null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, "Avrir ils Parameters", "Camera betg disponibla", null, null, null, null, null, "Cumenzar la registraziun", "Fermar la registraziun", null, "Far ina fotografia", "Repeter", "Utilisar la fotografia", "Fotografia", "Video", "Midar la camera", null, null, null, null, "Clerezza", null, null, "Modifitgar", "Fotografia dal profil facultativa", "Scursanir", "Tuns", "Nagin tun", "Registrar mes tun", "Mes tun", "Tun original", "Volumen dal tun", "Finì", "Preparar…", null, null, "Suspens", "Retro", "Chill", "Victoria", "Tic-tac", "Bum", "Entschatta", "Fin"]
"""#,
        "ru": #"""
["Главная", "Сообщества", "Профиль", "Рейтинг", "Карта", "Воспоминания", "Твой профиль", "Сохранить изменения", "Сохранение…", "Сбросить пароль", "Открыть общий рейтинг", "Выйти", "Удалить мой аккаунт", "Удаление аккаунта…", "Язык", "Воспоминания", "Torpille, которыми их авторы решили поделиться со всем приложением.", "Нет опубликованных роликов", "Опубликуй torpille, когда захочешь показать её миру.", "Сообщество", "Также опубликовать в Воспоминаниях", "Опубликовано", "Язык приложения", "Добро пожаловать в твои закрытые сообщества", "Torpille объединяет проверенных участников в выбранных сообществах с модерацией, блокировкой и жалобами.", "Войти", "Введи свои данные, чтобы попасть в сообщества.", "Эл. почта", "Пароль", "Подтверди пароль", "Пароли не совпадают.", "Войти", "Верни доступ к аккаунту и продолжай играть за несколько секунд.", "Создать аккаунт", "Нажми здесь, если у тебя ещё нет аккаунта.", "Забыли пароль", "Получи письмо, чтобы восстановить доступ к аккаунту.", "Загрузка…", "Создай свой профиль", "Выбери видимое имя пользователя, чтобы участники сообщества не были анонимными.", "Эл. почта", "Имя пользователя", "Продолжить", "Подтверди профиль, чтобы войти в приложение.", "Требуется подтверждение эл. почты", "После регистрации нужно подтвердить адрес эл. почты, прежде чем пользоваться приложением.", "Пол", "Мужской", "Женский", "Небинарный", "Не указан", "Твой адрес эл. почты уже подтверждён. Можешь войти.", "Слишком много попыток. Подожди немного, прежде чем снова отправлять письмо.", "Продолжить", "Прежде чем присоединиться к Torpille", "Я принимаю правила EULA", "Прочитать политику конфиденциальности", "Я принимаю политику конфиденциальности", "Для продолжения нужны оба согласия.", "Просмотреть мои согласия", "Забыли пароль?", "Введи эл. почту и пароль.", "Создать мой аккаунт", "Отправить ссылку", "Не удалось отправить", "Убрать мою реакцию", "Ответить", "Отменить ответ", "Исходное сообщение недоступно", "Этот контент больше недоступен в обсуждении.", "Не удалось найти содержимое этого уведомления.", "Показать пароль", "Скрыть пароль", "Не менее 6 символов.", "Не удалось создать аккаунт", "Прочитано и принято", "Прочитай и прими правила EULA и политику конфиденциальности, прежде чем продолжить.", "Обязательные условия перед входом или регистрацией", "Принято на этом устройстве", "Открыть и принять", "Прочитай и прими EULA и правила приложения перед входом.", "Прочитай и прими EULA и правила приложения перед созданием аккаунта.", "Загрузка...", "Назад", "Закрыть", "Отмена", "Удалить", "Отправить", "Создать", "Создание...", "Галерея", "Главная", "Сообщества", "Профиль", "Активность", "Настройки", "Предпочтения", "Предпочтения по сообществам", "Выбери, когда каждое сообщество может присылать тебе уведомления.", "Активность и запросы", "Нет уведомлений", "Новые уведомления появятся здесь.", "Отметить все как прочитанные", "Уведомления автоматически удаляются через две недели.", "Уведомления", "Нет сообщества", "Вступи в сообщество или создай его, чтобы настроить уведомления.", "Создать сообщество", "Общий рейтинг", "Последнее сообщество", "Закреплённые сообщества", "Быстрые действия", "Пока нет сообществ.", "Создай своё первое сообщество, чтобы начать играть.", "Открытое", "Закрытое", "Открытое", "Закреплено", "Открытое сообщество", "Закрытое сообщество", "Твои сообщества", "Создать новое сообщество", "Публичная информация", "Имя пользователя", "Фото профиля", "Количество друзей", "Всегда публично", "Необязательно", "Показывать мой язык", "Показывать моё место в общем рейтинге", "Сохранить видимость", "Друзья", "поиск по имени пользователя", "Заблокированные пользователи", "Заблокированные пользователи исчезают из общих сообществ, лент и карты.", "Нет заблокированных пользователей.", "Разблокировать", "Удалить этот аккаунт?", "Пока нет друзей.", "Мои друзья", "Количество друзей всегда видно всем.", "Найти имя пользователя", "Запрос в друзья", "принял(а) твой запрос в друзья.", "отклонил(а) твой запрос в друзья.", "Добавить", "Найти пользователя", "Публичный профиль", "Отправить запрос в друзья", "Язык", "Новое сообщество", "Создай уютное место, задай темп и пригласи игроков.", "Название", "Время на ответ", "Часы", "Минуты", "Подтверди настройки и открой сообщество.", "Политика конфиденциальности", "Поддержка и контакты", "Правовая информация и поддержка", "Посмотри информацию о своих данных или свяжись напрямую с Torpille.", "Удаление…", "Удалить это сообщество?", "Удалить навсегда", "Участники", "Настройки", "Администратор", "Пожаловаться", "Пожаловаться на этот контент", "Обязательная информация", "Дополнительная информация", "Имя", "Фамилия", "Добавить дату рождения", "Дата рождения", "Город проживания", "Коротко о себе", "Профиль не заполнен", "Необходимо для создания сообщества или вступления в него:", "Заблокировать этого пользователя", "Заблокировать этого пользователя?", "Скрыть этого участника здесь", "Удалить из сообщества", "Непросмотренные torpille", "Непрочитанные сообщения", "Напиши сообщение...", "Кого ты хочешь торпедировать?", "Выбрать цель", "Нет непросмотренных torpille", "Причина", "Связанный контент", "Добавь контекст при необходимости", "В сети менее 30 мин назад", "Режим призрака", "Добро пожаловать", "Выйти?", "Чтобы войти в аккаунт, нужно будет снова авторизоваться.", "Удалить мой аккаунт", "Удаление аккаунта", "Карта торпильеров", "Не удалось войти", "Поделиться местоположением сейчас", "Поделиться моим местоположением?", "Удалить моё местоположение", "Все", "Выбери сообщество", "Отправка torpille...", "Сохранить", "Пока нет участников.", "ОК", "Заблокировать", "Добавить в друзья", "Пожаловаться на пользователя", "Загрузка медиа...", "Текстовое сообщение", "Изображение", "Видео", "Контент", "Убрать", "Опубликовать", "Пауза", "Слушать", "Все", "Только я", "Стоп", "Выбрать фото", "Заменить фото", "Нет новых torpille", "Torpille", "Torpille", "Ожидающая torpille", "Записать ответ", "Переслать", "Уже сохранено", "Сохранить в чате", "Неизвестная дата", "Найти участника", "Ни один участник не соответствует поиску.", "Участник сообщества. Перед отправкой можно принять, отклонить или пропустить.", "Пропустить / выбрать другого участника", "Отклонить и отменить", "Я принимаю EULA и правила Torpille", "Прочитать EULA и правила модерации", "Нулевая терпимость", "Вернуться ко входу", "Открыть Настройки", "Камера недоступна", "Разреши доступ к камере и микрофону в Настройках, чтобы снять torpille.", "Разреши доступ к камере в Настройках, чтобы сделать фото.", "Не удалось запустить камеру. Попробуй ещё раз чуть позже.", "Не удалось подготовить запись видео. Попробуй ещё раз чуть позже.", "Не удалось сделать фото. Попробуй ещё раз.", "Начать запись", "Остановить запись", "Завершение видео", "Сделать фото", "Переснять", "Использовать фото", "Фото", "Видео", "Сменить камеру", "Вспышка выкл.", "Автовспышка", "Вспышка вкл.", "Подсветка экрана вкл.", "Яркость", "Блокировка AE/AF", "Зум", "Изменить", "Фото профиля необязательно", "Обрезать", "Звуки", "Без звука", "Записать свой звук", "Мой звук", "Оригинальный звук", "Громкость звука", "Готово", "Подготовка…", "Не удалось подготовить медиа. Попробуй ещё раз.", "Разреши доступ к микрофону в Настройках, чтобы записать звук.", "Саспенс", "Ретро", "Чилл", "Победа", "Тик-так", "Бум", "Начало", "Конец"]
"""#,
        "sr": #"""
["Почетна", "Заједнице", "Профил", "Ранг-листа", "Карта", "Успомене", "Твој профил", "Сачувај промене", "Чување…", "Ресетуј лозинку", "Прикажи глобалну ранг-листу", "Одјава", "Избриши мој рачун", "Брисање рачуна…", "Језик", "Успомене", "Torpille које су њихови аутори одлучили поделити с целом апликацијом.", "Нема објављених reelsa", "Објави torpille кад год је желиш показати свијету.", "Заједница", "Објави и у Успоменама", "Објављено", "Језик апликације", "Добро дошли у своје приватне заједнице", "Torpille повезује идентифициране чланове у одабраним заједницама, уз модерирање, блокирање и пријављивање.", "Пријава", "Унеси своје податке за улазак у заједнице.", "Е-пошта", "Лозинка", "Потврди лозинку", "Лозинке се не подударају.", "Пријава", "Врати свој рачун и настави играти за неколико секунди.", "Направи рачун", "Додирни овдје ако још немаш рачун.", "Заборављена лозинка", "Прими е-пошту за враћање приступа рачуну.", "Учитавање…", "Направи свој профил", "Изабери видљиво корисничко име како чланови заједнице не би били анонимни.", "Е-пошта", "Корисничко име", "Настави", "Потврди профил за улазак у апликацију.", "Потребна је потврда е-поште", "Након регистрације мораш потврдити адресу е-поште пре приступа апликацији.", "Пол", "Мушки", "Женски", "Небинарно", "Није наведено", "Твоја адреса е-поште већ је потврђена. Можеш се пријавити.", "Превише покушаја. Причекај мало пре поновог слања е-поште.", "Настави", "Пре придруживања Torpilleu", "Прихваћам правила EULA", "Прочитај правила приватности", "Прихваћам правила приватности", "За наставак су потребна оба пристанка.", "Прегледај моје пристанке", "Заборављена лозинка?", "Унеси е-пошту и лозинку.", "Направи мој рачун", "Пошаљи линк", "Слање није успјело", "Уклони моју реакцију", "Одговори", "Откажи одговор", "Изворна порука није доступна", "Овај садржај више није доступан у разговору.", "Садржај ове обавештења није пронађен.", "Прикажи лозинку", "Сакриј лозинку", "Најмање 6 знакова.", "Рачун није могуће направити", "Прочитано и прихваћено", "Пре наставка прочитај и прихвати правила EULA и правила приватности.", "Обавезни увјети пре пријаве или регистрације", "Прихваћено на овом уређају", "Отвори и прихвати", "Пре пријаве прочитај и прихвати EULA и правила апликације.", "Пре израде рачуна прочитај и прихвати EULA и правила апликације.", "Учитавање...", "Натраг", "Затвори", "Откажи", "Избриши", "Пошаљи", "Направи", "Креирање...", "Галерија", "Почетна", "Заједнице", "Профил", "Активност", "Подешавања", "Преференције", "Преференције по заједници", "Изабери када ти свака заједница смије слати обавештења.", "Активност и захтјеви", "Нема обавештења", "Нове обавештења појавиће се овдје.", "Означи све као прочитано", "Обавештења се аутоматски бришу након два недеље.", "Обавештења", "Нема заједнице", "Придружи се или направи заједницу за постављање обавештења.", "Направи заједницу", "Глобална ранг-листа", "Посљедња заједница", "Закачене заједнице", "Брзе радње", "Још нема заједнице.", "Направи своју прву заједницу и почни играти.", "Јавна", "Приватна", "Јавна", "Закачено", "Јавна заједница", "Приватна заједница", "Твоје заједнице", "Направи нову заједницу", "Јавни подаци", "Корисничко име", "Профилна фотографија", "Број пријатеља", "Увек јавно", "Необавезно", "Прикажи мој језик", "Прикажи мој глобални пласман", "Сачувај видљивост", "Пријатељи", "тражи по корисничком имену", "Блокирани корисници", "Блокирани корисници нестају из заједничких заједница, објава и с карте.", "Нема блокираних корисника.", "Деблокирај", "Избрисати овај рачун?", "Још нема пријатеља.", "Моји пријатељи", "Број пријатеља увек је јавно видљив.", "Тражи корисничко име", "Захтјев за пријатељство", "прихватио/ла је твој захтјев за пријатељство.", "одбио/ла је твој захтјев за пријатељство.", "Додај", "Тражи корисника", "Јавни профил", "Пошаљи захтјев за пријатељство", "Језик", "Нова заједница", "Створи угодно место, одреди темпо и позови своје играче.", "Назив", "Време за одговор", "Сати", "Минуте", "Потврди подешавања и отвори заједницу.", "Правила приватности", "Подршка и контакт", "Правне информације и подршка", "Погледај информације о својим подацима или се изравно обрати Torpilleu.", "Брисање…", "Избрисати ову заједницу?", "Трајно избриши", "Судионици", "Подешавања", "Администратор", "Пријави", "Пријави овај садржај", "Обавезни подаци", "Необавезни подаци", "Име", "Презиме", "Додај мој датум рођења", "Датум рођења", "Место становања", "Кратко представљање", "Непотпун профил", "Потребно за креирање заједнице или придруживање:", "Блокирај овог корисника", "Блокирати овог корисника?", "Сакриј овог члана овдје", "Уклони из заједнице", "Невиђене torpille", "Непрочитане поруке", "Напиши поруку...", "Кога желиш торпилирати?", "Изабери мету", "Нема невиђених torpille", "Разлог", "Повезани садржај", "По потреби додај контекст", "Повезан пре мање од 30 мин", "Начин духа", "Добро дошли", "Одјавити се?", "За приступ рачуну мораћеш се поново пријавити.", "Избриши мој рачун", "Брисање рачуна", "Карта torpilleура", "Пријава није успјела", "Подели моју локацију сада", "Поделити моју локацију?", "Уклони моју локацију", "Све", "Изабери заједницу", "Слање torpille...", "Сачувај", "Још нема судионика.", "У реду", "Блокирај", "Додај за пријатеља", "Пријави овог корисника", "Учитавање медија...", "Текстна порука", "Слика", "Видео", "Садржај", "Уклони", "Објави", "Пауза", "Послушај", "Сви", "Само ја", "Заустави", "Изабери фотографију", "Замијени фотографију", "Нема нове torpille", "Torpille", "Torpille", "Torpille на чекању", "Сними одговор", "Проследи", "Већ сачувано", "Сачувај у разговор", "Непознат датум", "Тражи члана", "Ниједан члан не одговара претрази.", "Члан заједнице. Пре слања можеш прихватити, одбити или прескочити.", "Прескочи / изабери другог члана", "Одбиј и откажи", "Прихваћам EULA и правила Torpillea", "Прочитај EULA и правила модерирања", "Нулта толеранција", "Натраг на пријаву", "Отвори Подешавања", "Камера није доступна", "Дозволи камеру и микрофон у Подешавањима за снимање torpille.", "Дозволи камеру у Подешавањима за фотографисање.", "Камеру није могуће покренути. Покушај поново за тренутак.", "Снимање видеа није могуће припремити. Покушај поново за тренутак.", "Фотографију није могуће снимити. Покушај поново.", "Покрени снимање", "Заустави снимање", "Довршавање видеа", "Фотографиши", "Понови", "Користи фотографију", "Фотографија", "Видео", "Промијени камеру", "Блиц искључена", "Аутоматска блиц", "Блиц укључена", "Светло екрана укључено", "Осветљење", "Закључавање AE/AF", "Зум", "Уреди", "Профилна фотографија необавезна", "Исеци", "Звукови", "Без звука", "Сними свој звук", "Мој звук", "Оригинални звук", "Јачина звука", "Готово", "Припрема…", "Медиј није могуће припремити. Покушај поново.", "Дозволи микрофон у Подешавањима за снимање звука.", "Напетост", "Ретро", "Chill", "Победа", "Тик-так", "Бум", "Почетак", "Крај"]
"""#,
        "sk": #"""
["Domov", "Komunity", "Profil", "Rebríček", "Mapa", "Spomienky", "Tvoj profil", "Uložiť zmeny", "Ukladá sa…", "Obnoviť heslo", "Zobraziť globálny rebríček", "Odhlásiť sa", "Odstrániť môj účet", "Odstraňuje sa účet…", "Jazyk", "Spomienky", "Torpille, ktoré sa ich autori rozhodli zdieľať s celou aplikáciou.", "Žiadne zverejnené reels", "Zverejni torpille, kedykoľvek ju chceš ukázať svetu.", "Komunita", "Zverejniť aj v Spomienkach", "Zverejnené", "Jazyk aplikácie", "Vitaj vo svojich súkromných komunitách", "Torpille spája overených členov vo vybraných komunitách s moderovaním, blokovaním a nahlasovaním.", "Prihlásiť sa", "Zadaj svoje údaje a vstúp do svojich komunít.", "E-mail", "Heslo", "Potvrdiť heslo", "Heslá sa nezhodujú.", "Prihlásiť sa", "Získaj späť svoj účet a vráť sa k hrám za pár sekúnd.", "Vytvoriť účet", "Ťukni sem, ak ešte nemáš účet.", "Zabudnuté heslo", "Dostaneš e-mail na obnovenie prístupu k účtu.", "Načítava sa…", "Vytvor si profil", "Vyber si viditeľné používateľské meno, aby členovia komunity neboli anonymní.", "E-mail", "Používateľské meno", "Pokračovať", "Potvrď svoj profil a vstúp do aplikácie.", "Je potrebné potvrdiť e-mail", "Po registrácii musíš potvrdiť svoju e-mailovú adresu, kým získaš prístup do aplikácie.", "Pohlavie", "Muž", "Žena", "Nebinárne", "Neuvedené", "Tvoja e-mailová adresa je už overená. Môžeš sa prihlásiť.", "Príliš veľa pokusov. Chvíľu počkaj, kým znova odošleš e-mail.", "Pokračovať", "Skôr než sa pridáš k Torpille", "Prijímam pravidlá EULA", "Prečítať zásady ochrany súkromia", "Prijímam zásady ochrany súkromia", "Na pokračovanie sú potrebné oba súhlasy.", "Skontrolovať moje súhlasy", "Zabudnuté heslo?", "Zadaj e-mail a heslo.", "Vytvoriť môj účet", "Odoslať odkaz", "Odoslanie zlyhalo", "Odstrániť moju reakciu", "Odpovedať", "Zrušiť odpoveď", "Pôvodná správa nie je dostupná", "Tento obsah už v konverzácii nie je dostupný.", "Obsah tohto upozornenia sa nepodarilo nájsť.", "Zobraziť heslo", "Skryť heslo", "Aspoň 6 znakov.", "Účet sa nepodarilo vytvoriť", "Prečítané a prijaté", "Pred pokračovaním si prečítaj a prijmi pravidlá EULA a zásady ochrany súkromia.", "Povinné podmienky pred prihlásením alebo registráciou", "Prijaté na tomto zariadení", "Otvoriť a prijať", "Pred prihlásením si prečítaj a prijmi EULA a pravidlá aplikácie.", "Pred vytvorením účtu si prečítaj a prijmi EULA a pravidlá aplikácie.", "Načítava sa...", "Späť", "Zavrieť", "Zrušiť", "Odstrániť", "Odoslať", "Vytvoriť", "Vytvára sa...", "Galéria", "Domov", "Komunity", "Profil", "Aktivita", "Nastavenia", "Predvoľby", "Predvoľby podľa komunity", "Vyber, kedy ti môže každá komunita posielať upozornenia.", "Aktivita a žiadosti", "Žiadne upozornenia", "Nové upozornenia sa zobrazia tu.", "Označiť všetko ako prečítané", "Upozornenia sa automaticky odstraňujú po dvoch týždňoch.", "Upozornenia", "Žiadna komunita", "Pridaj sa ku komunite alebo ju vytvor a nastav si upozornenia.", "Vytvoriť komunitu", "Globálny rebríček", "Posledná komunita", "Pripnuté komunity", "Rýchle akcie", "Zatiaľ žiadna komunita.", "Vytvor svoju prvú komunitu a začni hrať.", "Verejná", "Súkromná", "Verejná", "Pripnutá", "Verejná komunita", "Súkromná komunita", "Tvoje komunity", "Vytvoriť novú komunitu", "Verejné informácie", "Používateľské meno", "Profilová fotka", "Počet priateľov", "Vždy verejné", "Voliteľné", "Zobraziť môj jazyk", "Zobraziť moje globálne umiestnenie", "Uložiť viditeľnosť", "Priatelia", "hľadať podľa používateľského mena", "Zablokovaní používatelia", "Zablokovaní používatelia zmiznú zo spoločných komunít, kanálov aj mapy.", "Žiadni zablokovaní používatelia.", "Odblokovať", "Odstrániť tento účet?", "Zatiaľ žiadni priatelia.", "Moji priatelia", "Počet priateľov je vždy verejne viditeľný.", "Hľadať používateľské meno", "Žiadosť o priateľstvo", "prijal(a) tvoju žiadosť o priateľstvo.", "odmietol(-la) tvoju žiadosť o priateľstvo.", "Pridať", "Hľadať používateľa", "Verejný profil", "Poslať žiadosť o priateľstvo", "Jazyk", "Nová komunita", "Vytvor prívetivé miesto, nastav tempo a pozvi svojich hráčov.", "Názov", "Čas na odpoveď", "Hodiny", "Minúty", "Potvrď nastavenia a otvor komunitu.", "Zásady ochrany súkromia", "Podpora a kontakt", "Právne informácie a podpora", "Pozri si informácie o svojich údajoch alebo kontaktuj priamo Torpille.", "Odstraňuje sa…", "Odstrániť túto komunitu?", "Odstrániť natrvalo", "Účastníci", "Nastavenia", "Správca", "Nahlásiť", "Nahlásiť tento obsah", "Povinné údaje", "Voliteľné údaje", "Meno", "Priezvisko", "Pridať dátum narodenia", "Dátum narodenia", "Bydlisko", "Krátke predstavenie", "Neúplný profil", "Potrebné na vytvorenie komunity alebo pripojenie k nej:", "Zablokovať tohto používateľa", "Zablokovať tohto používateľa?", "Skryť tohto člena tu", "Odstrániť z komunity", "Nevidené torpille", "Neprečítané správy", "Napíš správu...", "Koho chceš torpilovať?", "Vybrať cieľ", "Žiadna nevidená torpille", "Dôvod", "Súvisiaci obsah", "V prípade potreby pridaj kontext", "Pripojený(-á) pred menej ako 30 min", "Režim ducha", "Vitaj", "Odhlásiť sa?", "Na prístup k účtu sa budeš musieť znova prihlásiť.", "Odstrániť môj účet", "Odstraňuje sa účet", "Mapa torpilleurov", "Prihlásenie zlyhalo", "Zdieľať moju polohu teraz", "Zdieľať moju polohu?", "Odstrániť moju polohu", "Všetko", "Vyber komunitu", "Odosiela sa torpille...", "Uložiť", "Zatiaľ žiadni účastníci.", "OK", "Zablokovať", "Pridať medzi priateľov", "Nahlásiť tohto používateľa", "Načítavajú sa médiá...", "Textová správa", "Obrázok", "Video", "Obsah", "Odstrániť", "Zverejniť", "Pozastaviť", "Vypočuť", "Všetci", "Len ja", "Zastaviť", "Vybrať fotku", "Nahradiť fotku", "Žiadna nová torpille", "Torpille", "Torpille", "Čakajúca torpille", "Nahrať odpoveď", "Poslať ďalej", "Už uložené", "Uložiť do konverzácie", "Neznámy dátum", "Hľadať člena", "Vyhľadávaniu nezodpovedá žiadny člen.", "Člen komunity. Pred odoslaním môžeš prijať, odmietnuť alebo preskočiť.", "Preskočiť / vybrať iného člena", "Odmietnuť a zrušiť", "Prijímam EULA a pravidlá Torpille", "Prečítať EULA a pravidlá moderovania", "Nulová tolerancia", "Späť na prihlásenie", "Otvoriť Nastavenia", "Fotoaparát nie je dostupný", "V Nastaveniach povoľ fotoaparát a mikrofón, aby si mohol(-la) natočiť torpille.", "V Nastaveniach povoľ fotoaparát, aby si mohol(-la) odfotiť.", "Fotoaparát sa nepodarilo spustiť. Skús to o chvíľu znova.", "Nahrávanie videa sa nepodarilo pripraviť. Skús to o chvíľu znova.", "Fotku sa nepodarilo urobiť. Skús to znova.", "Spustiť nahrávanie", "Zastaviť nahrávanie", "Dokončuje sa video", "Odfotiť", "Znova", "Použiť fotku", "Fotka", "Video", "Prepnúť fotoaparát", "Blesk vypnutý", "Automatický blesk", "Blesk zapnutý", "Svetlo obrazovky zapnuté", "Jas", "Zámok AE/AF", "Zoom", "Upraviť", "Profilová fotka nepovinná", "Orezať", "Zvuky", "Bez zvuku", "Nahrať vlastný zvuk", "Môj zvuk", "Pôvodný zvuk", "Hlasitosť zvuku", "Hotovo", "Pripravuje sa…", "Médium sa nepodarilo pripraviť. Skús to znova.", "V Nastaveniach povoľ mikrofón, aby si mohol(-la) nahrať zvuk.", "Napätie", "Retro", "Chill", "Víťazstvo", "Tik-tak", "Bum", "Začiatok", "Koniec"]
"""#,
        "sl": #"""
["Domov", "Skupnosti", "Profil", "Lestvica", "Zemljevid", "Spomini", "Tvoj profil", "Shrani spremembe", "Shranjevanje …", "Ponastavi geslo", "Prikaži svetovno lestvico", "Odjava", "Izbriši moj račun", "Brisanje računa …", "Jezik", "Spomini", "Torpille, ki so jih ustvarjalci delili s celotno aplikacijo.", "Ni objavljenih posnetkov", "Objavi torpille, kadar jo želiš pokazati svetu.", "Skupnost", "Objavi tudi v Spominih", "Objavljeno", "Jezik aplikacije", "Dobrodošel v svojih zasebnih skupnostih", "Torpille povezuje preverjene člane v izbranih skupnostih, z moderiranjem, blokiranjem in prijavami.", "Prijava", "Vnesi svoje podatke za vstop v skupnosti.", "E-pošta", "Geslo", "Potrdi geslo", "Gesli se ne ujemata.", "Prijava", "Pridobi nazaj svoj račun in v nekaj sekundah nadaljuj z igrami.", "Ustvari račun", "Tapni tukaj, če še nimaš računa.", "Pozabljeno geslo", "Prejmi e-pošto za ponovni dostop do računa.", "Nalaganje …", "Ustvari svoj profil", "Izberi vidno uporabniško ime, da člani skupnosti ne bodo anonimni.", "E-pošta", "Uporabniško ime", "Nadaljuj", "Potrdi profil za vstop v aplikacijo.", "Potrebna je potrditev e-pošte", "Po registraciji moraš potrditi e-poštni naslov, preden lahko uporabljaš aplikacijo.", "Spol", "Moški", "Ženska", "Nebinarno", "Ni navedeno", "Tvoj e-poštni naslov je že potrjen. Lahko se prijaviš.", "Preveč poskusov. Malo počakaj, preden znova pošlješ e-pošto.", "Nadaljuj", "Preden se pridružiš Torpillu", "Sprejemam pravila EULA", "Preberi pravilnik o zasebnosti", "Sprejemam pravilnik o zasebnosti", "Za nadaljevanje sta potrebni obe soglasji.", "Preglej moja soglasja", "Pozabljeno geslo?", "Vnesi e-pošto in geslo.", "Ustvari moj račun", "Pošlji povezavo", "Pošiljanje ni uspelo", "Odstrani mojo reakcijo", "Odgovori", "Prekliči odgovor", "Izvirno sporočilo ni na voljo", "Ta vsebina v pogovoru ni več na voljo.", "Vsebine tega obvestila ni mogoče najti.", "Pokaži geslo", "Skrij geslo", "Vsaj 6 znakov.", "Računa ni bilo mogoče ustvariti", "Prebrano in sprejeto", "Pred nadaljevanjem preberi in sprejmi pravila EULA in pravilnik o zasebnosti.", "Obvezni pogoji pred prijavo ali registracijo", "Sprejeto v tej napravi", "Odpri in sprejmi", "Pred prijavo preberi in sprejmi EULA in pravila aplikacije.", "Pred ustvarjanjem računa preberi in sprejmi EULA in pravila aplikacije.", "Nalaganje ...", "Nazaj", "Zapri", "Prekliči", "Izbriši", "Pošlji", "Ustvari", "Ustvarjanje ...", "Galerija", "Domov", "Skupnosti", "Profil", "Dejavnost", "Nastavitve", "Nastavitve", "Nastavitve po skupnostih", "Izberi, kdaj ti lahko vsaka skupnost pošilja obvestila.", "Dejavnost in prošnje", "Ni obvestil", "Nova obvestila se bodo prikazala tukaj.", "Označi vse kot prebrano", "Obvestila se samodejno izbrišejo po dveh tednih.", "Obvestila", "Ni skupnosti", "Pridruži se skupnosti ali jo ustvari, da nastaviš obvestila.", "Ustvari skupnost", "Svetovna lestvica", "Zadnja skupnost", "Pripete skupnosti", "Hitra dejanja", "Še ni skupnosti.", "Ustvari svojo prvo skupnost in začni igrati.", "Javna", "Zasebna", "Javna", "Pripeto", "Javna skupnost", "Zasebna skupnost", "Tvoje skupnosti", "Ustvari novo skupnost", "Javni podatki", "Uporabniško ime", "Profilna fotografija", "Število prijateljev", "Vedno javno", "Neobvezno", "Pokaži moj jezik", "Pokaži mojo svetovno uvrstitev", "Shrani vidnost", "Prijatelji", "iskanje po uporabniškem imenu", "Blokirani uporabniki", "Blokirani uporabniki izginejo iz skupnih skupnosti, objav in zemljevida.", "Ni blokiranih uporabnikov.", "Odblokiraj", "Izbrišem ta račun?", "Še ni prijateljev.", "Moji prijatelji", "Število prijateljev je vedno javno vidno.", "Išči uporabniško ime", "Prošnja za prijateljstvo", "je sprejel(a) tvojo prošnjo za prijateljstvo.", "je zavrnil(a) tvojo prošnjo za prijateljstvo.", "Dodaj", "Išči uporabnika", "Javni profil", "Pošlji prošnjo za prijateljstvo", "Jezik", "Nova skupnost", "Ustvari prijazen prostor, določi tempo in povabi svoje igralce.", "Ime", "Čas za odgovor", "Ure", "Minute", "Potrdi nastavitve in odpri skupnost.", "Pravilnik o zasebnosti", "Podpora in stik", "Pravne informacije in podpora", "Oglej si informacije o svojih podatkih ali se neposredno obrni na Torpille.", "Brisanje …", "Izbrišem to skupnost?", "Trajno izbriši", "Udeleženci", "Nastavitve", "Skrbnik", "Prijavi", "Prijavi to vsebino", "Obvezni podatki", "Neobvezni podatki", "Ime", "Priimek", "Dodaj datum rojstva", "Datum rojstva", "Kraj bivanja", "Kratka predstavitev", "Nepopoln profil", "Potrebno za ustvarjanje skupnosti ali pridružitev:", "Blokiraj tega uporabnika", "Blokiram tega uporabnika?", "Skrij tega člana tukaj", "Odstrani iz skupnosti", "Neogledane torpille", "Neprebrana sporočila", "Napiši sporočilo ...", "Koga želiš torpilirati?", "Izberi tarčo", "Ni neogledanih torpille", "Razlog", "Povezana vsebina", "Po potrebi dodaj kontekst", "Povezan pred manj kot 30 min", "Način duha", "Dobrodošel", "Odjava?", "Za dostop do računa se boš moral(a) znova prijaviti.", "Izbriši moj račun", "Brisanje računa", "Zemljevid torpilleurjev", "Prijava ni uspela", "Deli mojo lokacijo zdaj", "Delim svojo lokacijo?", "Odstrani mojo lokacijo", "Vse", "Izberi skupnost", "Pošiljanje torpille ...", "Shrani", "Še ni udeležencev.", "V redu", "Blokiraj", "Dodaj med prijatelje", "Prijavi tega uporabnika", "Nalaganje predstavnosti ...", "Besedilno sporočilo", "Slika", "Videoposnetek", "Vsebina", "Odstrani", "Objavi", "Premor", "Poslušaj", "Vsi", "Samo jaz", "Ustavi", "Izberi fotografijo", "Zamenjaj fotografijo", "Ni nove torpille", "Torpille", "Torpille", "Čakajoča torpille", "Posnemi odgovor", "Posreduj naprej", "Že shranjeno", "Shrani v pogovor", "Neznan datum", "Išči člana", "Nobeden od članov se ne ujema z iskanjem.", "Član skupnosti. Pred pošiljanjem lahko sprejmeš, zavrneš ali preskočiš.", "Preskoči / izberi drugega člana", "Zavrni in prekliči", "Sprejemam EULA in pravila Torpilla", "Preberi EULA in pravila moderiranja", "Ničelna toleranca", "Nazaj na prijavo", "Odpri Nastavitve", "Kamera ni na voljo", "V Nastavitvah dovoli kamero in mikrofon, da posnameš torpille.", "V Nastavitvah dovoli kamero, da posnameš fotografijo.", "Kamere ni bilo mogoče zagnati. Poskusi znova čez trenutek.", "Snemanja videa ni bilo mogoče pripraviti. Poskusi znova čez trenutek.", "Fotografije ni bilo mogoče posneti. Poskusi znova.", "Začni snemanje", "Ustavi snemanje", "Dokončevanje videa", "Posnemi fotografijo", "Ponovi", "Uporabi fotografijo", "Fotografija", "Videoposnetek", "Zamenjaj kamero", "Bliskavica izklopljena", "Samodejna bliskavica", "Bliskavica vklopljena", "Lučka zaslona vklopljena", "Svetlost", "Zaklep AE/AF", "Povečava", "Uredi", "Profilna fotografija neobvezna", "Obreži", "Zvoki", "Brez zvoka", "Posnemi svoj zvok", "Moj zvok", "Izvirni zvok", "Glasnost zvoka", "Končano", "Pripravljanje …", "Predstavnosti ni bilo mogoče pripraviti. Poskusi znova.", "V Nastavitvah dovoli mikrofon, da posnameš zvok.", "Napetost", "Retro", "Chill", "Zmaga", "Tik-tak", "Bum", "Začetek", "Konec"]
"""#,
        "sv": #"""
["Hem", "Communities", "Profil", "Topplista", "Karta", "Minnen", "Din profil", "Spara ändringar", "Sparar…", "Återställ lösenord", "Visa global topplista", "Logga ut", "Radera mitt konto", "Raderar konto…", "Språk", "Minnen", "Torpiller som skaparna valde att dela med hela appen.", "Inga publicerade reels", "Publicera en torpille när du vill visa den för världen.", "Community", "Publicera även i Minnen", "Publicerad", "Appens språk", "Välkommen till dina privata communities", "Torpille samlar identifierade medlemmar i utvalda communities, med moderering, blockering och rapportering.", "Logga in", "Ange dina uppgifter för att komma till dina communities.", "E-post", "Lösenord", "Bekräfta lösenord", "Lösenorden stämmer inte överens.", "Logga in", "Få tillbaka ditt konto och fortsätt spela på några sekunder.", "Skapa ett konto", "Tryck här om du inte har ett konto än.", "Glömt lösenord", "Få ett e-postmeddelande för att återfå åtkomst till ditt konto.", "Laddar…", "Skapa din profil", "Välj ett synligt användarnamn så att communitymedlemmarna inte är anonyma.", "E-post", "Användarnamn", "Fortsätt", "Bekräfta din profil för att öppna appen.", "E-postbekräftelse krävs", "Efter registreringen måste du bekräfta din e-postadress innan du kan använda appen.", "Kön", "Man", "Kvinna", "Icke-binär", "Ej angivet", "Din e-postadress är redan bekräftad. Du kan logga in.", "För många försök. Vänta en stund innan du skickar ett nytt mejl.", "Fortsätt", "Innan du går med i Torpille", "Jag godkänner EULA-reglerna", "Läs integritetspolicyn", "Jag godkänner integritetspolicyn", "Båda godkännandena krävs för att fortsätta.", "Granska mina godkännanden", "Glömt lösenordet?", "Ange din e-post och ditt lösenord.", "Skapa mitt konto", "Skicka länken", "Kunde inte skicka", "Ta bort min reaktion", "Svara", "Avbryt svar", "Ursprungligt meddelande otillgängligt", "Det här innehållet är inte längre tillgängligt i samtalet.", "Det gick inte att hitta innehållet i den här aviseringen.", "Visa lösenord", "Dölj lösenord", "Minst 6 tecken.", "Kunde inte skapa kontot", "Läst och godkänt", "Läs och godkänn EULA-reglerna och integritetspolicyn innan du fortsätter.", "Obligatoriska villkor före inloggning eller registrering", "Godkänt på den här enheten", "Öppna och godkänn", "Läs och godkänn EULA och appens regler innan du loggar in.", "Läs och godkänn EULA och appens regler innan du skapar ett konto.", "Laddar...", "Tillbaka", "Stäng", "Avbryt", "Radera", "Skicka", "Skapa", "Skapar...", "Galleri", "Hem", "Communities", "Profil", "Aktivitet", "Inställningar", "Inställningar", "Inställningar per community", "Välj när varje community får skicka aviseringar till dig.", "Aktivitet och förfrågningar", "Inga aviseringar", "Nya aviseringar visas här.", "Markera alla som lästa", "Aviseringar raderas automatiskt efter två veckor.", "Aviseringar", "Ingen community", "Gå med i eller skapa en community för att ställa in dina aviseringar.", "Skapa en community", "Global topplista", "Senaste community", "Fästa communities", "Snabbåtgärder", "Ingen community än.", "Skapa din första community för att börja spela.", "Offentlig", "Privat", "Offentlig", "Fäst", "Offentlig community", "Privat community", "Dina communities", "Skapa en ny community", "Offentlig information", "Användarnamn", "Profilbild", "Antal vänner", "Alltid offentligt", "Valfritt", "Visa mitt språk", "Visa min globala placering", "Spara synlighet", "Vänner", "sök på användarnamn", "Blockerade användare", "Blockerade användare försvinner från gemensamma communities, flöden och kartan.", "Inga blockerade användare.", "Avblockera", "Radera det här kontot?", "Inga vänner än.", "Mina vänner", "Antalet vänner är alltid offentligt.", "Sök ett användarnamn", "Vänförfrågan", "har accepterat din vänförfrågan.", "har avböjt din vänförfrågan.", "Lägg till", "Sök efter en användare", "Offentlig profil", "Skicka vänförfrågan", "Språk", "Ny community", "Skapa en välkomnande plats, välj takten och bjud in dina spelare.", "Namn", "Svarstid", "Timmar", "Minuter", "Bekräfta inställningarna och öppna communityn.", "Integritetspolicy", "Support och kontakt", "Juridisk information och support", "Se information om dina uppgifter eller kontakta Torpille direkt.", "Raderar…", "Radera den här communityn?", "Radera permanent", "Deltagare", "Inställningar", "Admin", "Rapportera", "Rapportera det här innehållet", "Obligatorisk information", "Valfri information", "Förnamn", "Efternamn", "Lägg till mitt födelsedatum", "Födelsedatum", "Bostadsort", "Kort presentation", "Ofullständig profil", "Krävs för att skapa eller gå med i en community:", "Blockera den här användaren", "Blockera den här användaren?", "Dölj den här medlemmen här", "Ta bort från communityn", "Osedda torpiller", "Olästa meddelanden", "Skriv ett meddelande...", "Vem vill du torpillera?", "Välj mål", "Ingen osedd torpille", "Anledning", "Berört innehåll", "Lägg till sammanhang vid behov", "Ansluten för mindre än 30 min sedan", "Spökläge", "Välkommen", "Logga ut?", "Du måste logga in igen för att komma åt ditt konto.", "Radera mitt konto", "Raderar konto", "Torpilleurkarta", "Det gick inte att logga in", "Dela min plats nu", "Dela min plats?", "Ta bort min plats", "Alla", "Välj en community", "Skickar torpille...", "Spara", "Inga deltagare än.", "OK", "Blockera", "Lägg till som vän", "Rapportera den här användaren", "Laddar media...", "Textmeddelande", "Bild", "Video", "Innehåll", "Ta bort", "Publicera", "Paus", "Lyssna", "Alla", "Bara jag", "Stoppa", "Välj ett foto", "Byt foto", "Ingen ny torpille", "Torpille", "Torpiller", "Väntande torpille", "Spela in svaret", "Skicka vidare till", "Redan sparat", "Spara i samtalet", "Okänt datum", "Sök en medlem", "Ingen medlem matchar sökningen.", "Communitymedlem. Du kan acceptera, avböja eller hoppa över innan du skickar.", "Hoppa över / välj en annan medlem", "Avböj och avbryt", "Jag godkänner Torpilles EULA och regler", "Läs EULA och modereringsreglerna", "Nolltolerans", "Tillbaka till inloggning", "Öppna Inställningar", "Kameran är inte tillgänglig", "Tillåt kamera och mikrofon i Inställningar för att filma en torpille.", "Tillåt kameran i Inställningar för att ta ett foto.", "Kunde inte starta kameran. Försök igen om en stund.", "Kunde inte förbereda videoinspelningen. Försök igen om en stund.", "Kunde inte ta fotot. Försök igen.", "Starta inspelning", "Stoppa inspelning", "Slutför video", "Ta foto", "Ta om", "Använd foto", "Foto", "Video", "Byt kamera", "Blixt av", "Automatisk blixt", "Blixt på", "Skärmljus på", "Ljusstyrka", "AE/AF-lås", "Zoom", "Redigera", "Profilbild valfri", "Klipp", "Ljud", "Inget ljud", "Spela in mitt ljud", "Mitt ljud", "Originalljud", "Ljudvolym", "Klar", "Förbereder…", "Kunde inte förbereda mediet. Försök igen.", "Tillåt mikrofonen i Inställningar för att spela in ett ljud.", "Spänning", "Retro", "Chill", "Seger", "Tick-tack", "Bom", "Början", "Slut"]
"""#,
        "tr": #"""
["Ana sayfa", "Topluluklar", "Profil", "Sıralama", "Harita", "Anılar", "Profilin", "Değişiklikleri kaydet", "Kaydediliyor…", "Şifreyi sıfırla", "Genel sıralamayı gör", "Çıkış yap", "Hesabımı sil", "Hesap siliniyor…", "Dil", "Anılar", "Oluşturanların tüm uygulamayla paylaşmayı seçtiği torpille'ler.", "Yayınlanmış reel yok", "Bir torpille'i dünyaya göstermek istediğinde yayınla.", "Topluluk", "Anılar'da da yayınla", "Yayınlandı", "Uygulama dili", "Özel topluluklarına hoş geldin", "Torpille, seçilen topluluklardaki doğrulanmış üyeleri moderasyon, engelleme ve bildirimle bir araya getirir.", "Giriş yap", "Topluluklarına girmek için bilgilerini gir.", "E-posta", "Şifre", "Şifreyi onayla", "İki şifre eşleşmiyor.", "Giriş yap", "Hesabını geri al ve birkaç saniyede oyunlarına dön.", "Hesap oluştur", "Henüz hesabın yoksa buraya dokun.", "Şifremi unuttum", "Hesabına yeniden erişmek için bir e-posta al.", "Yükleniyor…", "Profilini oluştur", "Topluluk üyeleri anonim kalmasın diye görünür bir kullanıcı adı seç.", "E-posta", "Kullanıcı adı", "Devam", "Uygulamaya girmek için profilini onayla.", "E-posta onayı gerekli", "Kaydolduktan sonra uygulamayı kullanmadan önce e-posta adresini onaylaman gerekir.", "Cinsiyet", "Erkek", "Kadın", "Non-binary", "Belirtilmedi", "E-posta adresin zaten onaylandı. Giriş yapabilirsin.", "Çok fazla deneme. Yeniden e-posta göndermeden önce biraz bekle.", "Devam", "Torpille'e katılmadan önce", "EULA kurallarını kabul ediyorum", "Gizlilik politikasını oku", "Gizlilik politikasını kabul ediyorum", "Devam etmek için iki onay da gerekli.", "Onaylarımı gözden geçir", "Şifreni mi unuttun?", "E-postanı ve şifreni gir.", "Hesabımı oluştur", "Bağlantıyı gönder", "Gönderilemedi", "Tepkimi kaldır", "Yanıtla", "Yanıtı iptal et", "Orijinal mesaj kullanılamıyor", "Bu içerik artık sohbette mevcut değil.", "Bu bildirimin içeriği bulunamadı.", "Şifreyi göster", "Şifreyi gizle", "En az 6 karakter.", "Hesap oluşturulamadı", "Okundu ve kabul edildi", "Devam etmeden önce EULA kurallarını ve gizlilik politikasını oku ve kabul et.", "Giriş veya kayıt öncesi zorunlu koşullar", "Bu cihazda kabul edildi", "Aç ve kabul et", "Giriş yapmadan önce EULA'yı ve uygulama kurallarını oku ve kabul et.", "Hesap oluşturmadan önce EULA'yı ve uygulama kurallarını oku ve kabul et.", "Yükleniyor...", "Geri", "Kapat", "İptal", "Sil", "Gönder", "Oluştur", "Oluşturuluyor...", "Galeri", "Ana sayfa", "Topluluklar", "Profil", "Etkinlik", "Ayarlar", "Tercihler", "Topluluğa göre tercihler", "Her topluluğun sana ne zaman bildirim gönderebileceğini seç.", "Etkinlik ve istekler", "Bildirim yok", "Yeni bildirimler burada görünecek.", "Tümünü okundu işaretle", "Bildirimler iki hafta sonra otomatik olarak silinir.", "Bildirimler", "Topluluk yok", "Bildirimlerini ayarlamak için bir topluluğa katıl veya oluştur.", "Topluluk oluştur", "Genel sıralama", "Son topluluk", "Sabitlenen topluluklar", "Hızlı işlemler", "Henüz topluluk yok.", "Oynamaya başlamak için ilk topluluğunu oluştur.", "Herkese açık", "Özel", "Herkese açık", "Sabitlendi", "Herkese açık topluluk", "Özel topluluk", "Toplulukların", "Yeni topluluk oluştur", "Herkese açık bilgiler", "Kullanıcı adı", "Profil fotoğrafı", "Arkadaş sayısı", "Her zaman herkese açık", "İsteğe bağlı", "Dilimi göster", "Genel sıralamamı göster", "Görünürlüğü kaydet", "Arkadaşlar", "kullanıcı adına göre ara", "Engellenen kullanıcılar", "Engellenen kullanıcılar ortak topluluklardan, akışlardan ve haritadan kaybolur.", "Engellenen kullanıcı yok.", "Engeli kaldır", "Bu hesap silinsin mi?", "Henüz arkadaş yok.", "Arkadaşlarım", "Arkadaş sayısı her zaman herkese açıktır.", "Kullanıcı adı ara", "Arkadaşlık isteği", "arkadaşlık isteğini kabul etti.", "arkadaşlık isteğini reddetti.", "Ekle", "Kullanıcı ara", "Herkese açık profil", "Arkadaşlık isteği gönder", "Dil", "Yeni topluluk", "Sıcak bir alan oluştur, temposunu belirle ve oyuncularını davet et.", "Ad", "Yanıt süresi", "Saat", "Dakika", "Ayarları onayla ve topluluğu aç.", "Gizlilik politikası", "Destek ve iletişim", "Yasal bilgiler ve destek", "Verilerinle ilgili bilgilere bak veya doğrudan Torpille ile iletişime geç.", "Siliniyor…", "Bu topluluk silinsin mi?", "Kalıcı olarak sil", "Katılımcılar", "Ayarlar", "Yönetici", "Bildir", "Bu içeriği bildir", "Zorunlu bilgiler", "İsteğe bağlı bilgiler", "Ad", "Soyad", "Doğum tarihimi ekle", "Doğum tarihi", "Yaşadığı şehir", "Kısa tanıtım", "Profil eksik", "Topluluk oluşturmak veya katılmak için gerekli:", "Bu kullanıcıyı engelle", "Bu kullanıcı engellensin mi?", "Bu üyeyi burada gizle", "Topluluktan çıkar", "Görülmemiş torpille'ler", "Okunmamış mesajlar", "Bir mesaj yaz...", "Kimi torpillemek istiyorsun?", "Hedef seç", "Görülmemiş torpille yok", "Neden", "İlgili içerik", "Gerekirse bağlam ekle", "30 dakikadan kısa süre önce bağlandı", "Hayalet modu", "Hoş geldin", "Çıkış yapılsın mı?", "Hesabına erişmek için yeniden giriş yapman gerekecek.", "Hesabımı sil", "Hesap siliniyor", "Torpilleur haritası", "Giriş yapılamadı", "Konumumu şimdi paylaş", "Konumum paylaşılsın mı?", "Konumumu kaldır", "Tümü", "Bir topluluk seç", "Torpille gönderiliyor...", "Kaydet", "Henüz katılımcı yok.", "Tamam", "Engelle", "Arkadaş olarak ekle", "Bu kullanıcıyı bildir", "Medya yükleniyor...", "Metin mesajı", "Görsel", "Video", "İçerik", "Kaldır", "Yayınla", "Duraklat", "Dinle", "Herkes", "Sadece ben", "Durdur", "Fotoğraf seç", "Fotoğrafı değiştir", "Yeni torpille yok", "Torpille", "Torpille'ler", "Bekleyen torpille", "Yanıtı kaydet", "İlet", "Zaten kaydedildi", "Sohbete kaydet", "Bilinmeyen tarih", "Üye ara", "Aramayla eşleşen üye yok.", "Topluluk üyesi. Göndermeden önce kabul edebilir, reddedebilir veya atlayabilirsin.", "Atla / başka bir üye seç", "Reddet ve iptal et", "Torpille'in EULA'sını ve kurallarını kabul ediyorum", "EULA'yı ve moderasyon kurallarını oku", "Sıfır tolerans", "Girişe dön", "Ayarlar'ı aç", "Kamera kullanılamıyor", "Torpille çekmek için Ayarlar'da kamera ve mikrofona izin ver.", "Fotoğraf çekmek için Ayarlar'da kameraya izin ver.", "Kamera başlatılamadı. Biraz sonra tekrar dene.", "Video kaydı hazırlanamadı. Biraz sonra tekrar dene.", "Fotoğraf çekilemedi. Tekrar dene.", "Kaydı başlat", "Kaydı durdur", "Video tamamlanıyor", "Fotoğraf çek", "Yeniden çek", "Fotoğrafı kullan", "Fotoğraf", "Video", "Kamerayı değiştir", "Flaş kapalı", "Otomatik flaş", "Flaş açık", "Ekran ışığı açık", "Parlaklık", "AE/AF kilidi", "Yakınlaştır", "Düzenle", "Profil fotoğrafı isteğe bağlı", "Kırp", "Sesler", "Ses yok", "Kendi sesimi kaydet", "Sesim", "Orijinal ses", "Ses düzeyi", "Bitti", "Hazırlanıyor…", "Medya hazırlanamadı. Tekrar dene.", "Ses kaydetmek için Ayarlar'da mikrofona izin ver.", "Gerilim", "Retro", "Chill", "Zafer", "Tik-tak", "Bum", "Başlangıç", "Bitiş"]
"""#,
        "uk": #"""
["Головна", "Спільноти", "Профіль", "Рейтинг", "Мапа", "Спогади", "Твій профіль", "Зберегти зміни", "Збереження…", "Скинути пароль", "Переглянути загальний рейтинг", "Вийти", "Видалити мій акаунт", "Видалення акаунта…", "Мова", "Спогади", "Torpille, якими їхні автори вирішили поділитися з усім застосунком.", "Немає опублікованих роликів", "Опублікуй torpille, коли захочеш показати її світу.", "Спільнота", "Також опублікувати в Спогадах", "Опубліковано", "Мова застосунку", "Ласкаво просимо до твоїх приватних спільнот", "Torpille об’єднує перевірених учасників у вибраних спільнотах із модерацією, блокуванням і скаргами.", "Увійти", "Введи свої дані, щоб потрапити до спільнот.", "Ел. пошта", "Пароль", "Підтверди пароль", "Паролі не збігаються.", "Увійти", "Поверни доступ до акаунта й продовжуй грати за кілька секунд.", "Створити акаунт", "Торкнися тут, якщо в тебе ще немає акаунта.", "Забули пароль", "Отримай лист, щоб відновити доступ до акаунта.", "Завантаження…", "Створи свій профіль", "Вибери видиме ім’я користувача, щоб учасники спільноти не були анонімними.", "Ел. пошта", "Ім’я користувача", "Продовжити", "Підтверди профіль, щоб увійти в застосунок.", "Потрібне підтвердження ел. пошти", "Після реєстрації потрібно підтвердити адресу ел. пошти, перш ніж користуватися застосунком.", "Стать", "Чоловіча", "Жіноча", "Небінарна", "Не вказано", "Твою адресу ел. пошти вже підтверджено. Можеш увійти.", "Забагато спроб. Зачекай трохи, перш ніж знову надсилати лист.", "Продовжити", "Перш ніж приєднатися до Torpille", "Я приймаю правила EULA", "Прочитати політику конфіденційності", "Я приймаю політику конфіденційності", "Для продовження потрібні обидві згоди.", "Переглянути мої згоди", "Забули пароль?", "Введи ел. пошту й пароль.", "Створити мій акаунт", "Надіслати посилання", "Не вдалося надіслати", "Прибрати мою реакцію", "Відповісти", "Скасувати відповідь", "Початкове повідомлення недоступне", "Цей вміст більше недоступний в обговоренні.", "Не вдалося знайти вміст цього сповіщення.", "Показати пароль", "Сховати пароль", "Щонайменше 6 символів.", "Не вдалося створити акаунт", "Прочитано й прийнято", "Прочитай і прийми правила EULA та політику конфіденційності, перш ніж продовжити.", "Обов’язкові умови перед входом або реєстрацією", "Прийнято на цьому пристрої", "Відкрити й прийняти", "Прочитай і прийми EULA та правила застосунку перед входом.", "Прочитай і прийми EULA та правила застосунку перед створенням акаунта.", "Завантаження...", "Назад", "Закрити", "Скасувати", "Видалити", "Надіслати", "Створити", "Створення...", "Галерея", "Головна", "Спільноти", "Профіль", "Активність", "Налаштування", "Уподобання", "Уподобання за спільнотами", "Вибери, коли кожна спільнота може надсилати тобі сповіщення.", "Активність і запити", "Немає сповіщень", "Нові сповіщення з’являтимуться тут.", "Позначити все як прочитане", "Сповіщення автоматично видаляються через два тижні.", "Сповіщення", "Немає спільноти", "Приєднайся до спільноти або створи її, щоб налаштувати сповіщення.", "Створити спільноту", "Загальний рейтинг", "Остання спільнота", "Закріплені спільноти", "Швидкі дії", "Поки немає спільнот.", "Створи свою першу спільноту, щоб почати грати.", "Відкрита", "Приватна", "Відкрита", "Закріплено", "Відкрита спільнота", "Приватна спільнота", "Твої спільноти", "Створити нову спільноту", "Публічна інформація", "Ім’я користувача", "Фото профілю", "Кількість друзів", "Завжди публічно", "Необов’язково", "Показувати мою мову", "Показувати моє місце в загальному рейтингу", "Зберегти видимість", "Друзі", "пошук за ім’ям користувача", "Заблоковані користувачі", "Заблоковані користувачі зникають зі спільних спільнот, стрічок і мапи.", "Немає заблокованих користувачів.", "Розблокувати", "Видалити цей акаунт?", "Поки немає друзів.", "Мої друзі", "Кількість друзів завжди видно всім.", "Знайти ім’я користувача", "Запит у друзі", "прийняв(-ла) твій запит у друзі.", "відхилив(-ла) твій запит у друзі.", "Додати", "Знайти користувача", "Публічний профіль", "Надіслати запит у друзі", "Мова", "Нова спільнота", "Створи затишне місце, задай темп і запроси гравців.", "Назва", "Час на відповідь", "Години", "Хвилини", "Підтверди налаштування й відкрий спільноту.", "Політика конфіденційності", "Підтримка й контакти", "Правова інформація та підтримка", "Переглянь інформацію про свої дані або зв’яжися безпосередньо з Torpille.", "Видалення…", "Видалити цю спільноту?", "Видалити назавжди", "Учасники", "Налаштування", "Адміністратор", "Поскаржитися", "Поскаржитися на цей вміст", "Обов’язкова інформація", "Додаткова інформація", "Ім’я", "Прізвище", "Додати дату народження", "Дата народження", "Місто проживання", "Коротко про себе", "Профіль не заповнено", "Потрібно для створення спільноти або вступу до неї:", "Заблокувати цього користувача", "Заблокувати цього користувача?", "Сховати цього учасника тут", "Видалити зі спільноти", "Непереглянуті torpille", "Непрочитані повідомлення", "Напиши повідомлення...", "Кого ти хочеш торпедувати?", "Вибрати ціль", "Немає непереглянутих torpille", "Причина", "Пов’язаний вміст", "Додай контекст за потреби", "У мережі менше 30 хв тому", "Режим привида", "Ласкаво просимо", "Вийти?", "Щоб увійти в акаунт, потрібно буде знову авторизуватися.", "Видалити мій акаунт", "Видалення акаунта", "Мапа торпільєрів", "Не вдалося увійти", "Поділитися місцем зараз", "Поділитися моїм місцем?", "Прибрати моє місце", "Усі", "Вибери спільноту", "Надсилання torpille...", "Зберегти", "Поки немає учасників.", "ОК", "Заблокувати", "Додати в друзі", "Поскаржитися на користувача", "Завантаження медіа...", "Текстове повідомлення", "Зображення", "Відео", "Вміст", "Прибрати", "Опублікувати", "Пауза", "Слухати", "Усі", "Лише я", "Стоп", "Вибрати фото", "Замінити фото", "Немає нових torpille", "Torpille", "Torpille", "Очікувана torpille", "Записати відповідь", "Переслати", "Уже збережено", "Зберегти в чаті", "Невідома дата", "Знайти учасника", "Жоден учасник не відповідає пошуку.", "Учасник спільноти. Перед надсиланням можна прийняти, відхилити або пропустити.", "Пропустити / вибрати іншого учасника", "Відхилити й скасувати", "Я приймаю EULA та правила Torpille", "Прочитати EULA та правила модерації", "Нульова толерантність", "Повернутися до входу", "Відкрити Налаштування", "Камера недоступна", "Дозволь доступ до камери й мікрофона в Налаштуваннях, щоб зняти torpille.", "Дозволь доступ до камери в Налаштуваннях, щоб зробити фото.", "Не вдалося запустити камеру. Спробуй ще раз трохи згодом.", "Не вдалося підготувати запис відео. Спробуй ще раз трохи згодом.", "Не вдалося зробити фото. Спробуй ще раз.", "Почати запис", "Зупинити запис", "Завершення відео", "Зробити фото", "Перезняти", "Використати фото", "Фото", "Відео", "Змінити камеру", "Спалах вимк.", "Автоспалах", "Спалах увімк.", "Підсвічування екрана увімк.", "Яскравість", "Блокування AE/AF", "Зум", "Редагувати", "Фото профілю необов’язкове", "Обрізати", "Звуки", "Без звуку", "Записати свій звук", "Мій звук", "Оригінальний звук", "Гучність звуку", "Готово", "Підготовка…", "Не вдалося підготувати медіа. Спробуй ще раз.", "Дозволь доступ до мікрофона в Налаштуваннях, щоб записати звук.", "Напруга", "Ретро", "Чіл", "Перемога", "Тік-так", "Бум", "Початок", "Кінець"]
"""#,
    ]
}
