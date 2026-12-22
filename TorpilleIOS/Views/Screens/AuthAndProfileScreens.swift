import SwiftUI
import UIKit

struct VerifyEmailScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var vm: AuthViewModel
    @ObservedObject private var languageService: AppLanguageService
    let repository: AuthRepository
    let onVerified: () async throws -> Void
    let onSignedOut: () -> Void

    init(env: AppEnvironment, onVerified: @escaping () async throws -> Void, onSignedOut: @escaping () -> Void) {
        repository = env.authRepository
        self.onVerified = onVerified
        self.onSignedOut = onSignedOut
        _languageService = ObservedObject(wrappedValue: env.languageService)
        _vm = StateObject(wrappedValue: AuthViewModel(authRepository: env.authRepository, languageService: env.languageService))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let message = vm.error ?? vm.infoMessage {
                    Text(languageService.localizedRuntimeMessage(message))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("auth.verificationNotice")
                }
                Text(languageService.phrase("Vérifie ton adresse e-mail"))
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(languageService.phrase("Ouvre le lien envoyé par e-mail, puis reviens ici."))
                Text(repository.currentEmail)
                    .textSelection(.enabled)
                    .foregroundStyle(.secondary)
                Button(languageService.phrase("J’ai vérifié mon e-mail")) {
                    checkVerification(showUnverifiedMessage: true)
                }
                .buttonStyle(.borderedProminent)
                Button(languageService.phrase("Renvoyer le lien")) {
                    vm.resendVerificationEmail()
                }
                Button(languageService.phrase("Changer de compte")) {
                    vm.changeAccount(onSignedOut: onSignedOut)
                }
                if vm.isLoading { ProgressView() }
            }
            .disabled(vm.isLoading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .navigationTitle("Torpille")
        .task(id: scenePhase) {
            if scenePhase == .active {
                checkVerification(showUnverifiedMessage: false)
            }
        }
    }

    private func checkVerification(showUnverifiedMessage: Bool) {
        vm.checkEmailVerification(showUnverifiedMessage: showUnverifiedMessage, refreshToken: {
            try await repository.refreshIDToken()
        }, onVerified: onVerified)
    }
}

struct AuthScreen: View {
    @StateObject private var vm: AuthViewModel
    private enum AuthPage: String, Identifiable, Hashable {
        case signIn, signUp, forgotPassword
        var id: String { rawValue }
    }
    /// Page pushed from the choice screen (nil = choice screen).
    @State private var page: AuthPage?
    /// Page to open once the legal documents have been accepted.
    @State private var pageAfterLegal: AuthPage?
    @State private var presentedLegalDocument: LegalDocument?
    @State private var legalAcceptance = LegalAcceptanceDraft()
    @State private var hasContinuedFromLegal = false
    @State private var showsLegalAcceptance = false
    @State private var completingSignIn = false
    @State private var showsPassword = false
    private enum Field: Hashable { case email, password, passwordConfirmation }
    @FocusState private var focusedField: Field?
    @ObservedObject private var languageService: AppLanguageService
    let onSignedIn: () async throws -> Void
    let onSignedUp: () async throws -> Void
    /// Vrai quand l'app a été ouverte depuis un lien d'invitation (join?cid=…).
    let hasPendingInvitation: Bool

    init(onSignedIn: @escaping () async throws -> Void, onSignedUp: @escaping () async throws -> Void, hasPendingInvitation: Bool = false, env: AppEnvironment) {
        self.onSignedIn = onSignedIn
        self.onSignedUp = onSignedUp
        self.hasPendingInvitation = hasPendingInvitation
        _languageService = ObservedObject(wrappedValue: env.languageService)
        _vm = StateObject(wrappedValue: AuthViewModel(authRepository: env.authRepository, languageService: env.languageService))
    }

    var body: some View {
        Group {
            if showsLegalAcceptance { legalWelcomePage }
            else { choicePage }
        }
        .navigationTitle("Torpille")
        .navigationDestination(item: $page) { page in
            authPage(page)
        }
        .onAppear {
            if !vm.currentUID.isEmpty && !DeviceLegalAcceptance.hasAcceptedCurrentVersion {
                completingSignIn = true
                showsLegalAcceptance = true
            }
        }
        .sheet(item: $presentedLegalDocument) { document in
            LegalDocumentSheet(document: document, languageService: languageService) {
                legalAcceptance.acceptsEULA = true
                legalAcceptance.acceptsPrivacyPolicy = true
                presentedLegalDocument = nil
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    private var legalWelcomePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Image("TorpilleLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                Text(languageService.phrase("Avant de rejoindre Torpille"))
                    .font(.largeTitle.bold())
                Text(languageService.phrase("Accepte en une fois les règles EULA et la politique de confidentialité pour accéder à la connexion ou à la création de compte."))
                    .foregroundStyle(.secondary)
                Picker(languageService.text(.appLanguage), selection: $languageService.choice) {
                    ForEach(LanguageChoice.menuOrder) { choice in
                        Text(choice.menuLabel).tag(choice)
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    // Lecture facultative : l'acceptation se fait en une seule fois ci-dessous.
                    Button { presentedLegalDocument = .eula } label: {
                        Label(languageService.phrase("Lire les règles EULA"), systemImage: "doc.text")
                    }
                    Link(destination: AppExternalLinks.privacyPolicy(language: languageService.effectiveLanguage)) {
                        Label(languageService.phrase("Lire la politique de confidentialité"), systemImage: "arrow.up.right.square")
                    }
                    Toggle(languageService.phrase("J’accepte les règles EULA et la politique de confidentialité"), isOn: Binding(
                        get: { legalAcceptance.canContinue },
                        set: { accepted in
                            legalAcceptance.acceptsEULA = accepted
                            legalAcceptance.acceptsPrivacyPolicy = accepted
                        }
                    ))
                    .accessibilityIdentifier("legal.acceptAll")
                }
                .padding(18)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))

                Button {
                    if completingSignIn {
                        guard DeviceLegalAcceptance.recordForAccount(legalAcceptance, uid: vm.currentUID) else { return }
                        vm.completeSignIn {
                            try await onSignedIn()
                            showsLegalAcceptance = false
                        }
                    } else {
                        guard DeviceLegalAcceptance.record(legalAcceptance) else { return }
                        hasContinuedFromLegal = true
                        showsLegalAcceptance = false
                        if let next = pageAfterLegal {
                            pageAfterLegal = nil
                            page = next
                        }
                    }
                } label: {
                    Text(languageService.phrase("Continuer"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!legalAcceptance.canContinue || vm.isLoading)

                if !completingSignIn {
                    // Opened from the sign-up choice or "review": let the user go back.
                    Button(languageService.phrase("Retour")) {
                        showsLegalAcceptance = false
                        pageAfterLegal = nil
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("legal.back")
                }
            }
            .padding(24)
        }
        .background(Color(.systemBackground))
        .alert(languageService.phrase("Connexion impossible"), isPresented: showsAuthError) {
            Button("OK", role: .cancel) { vm.error = nil }
        } message: {
            Text(languageService.localizedRuntimeMessage(vm.error ?? ""))
        }
    }

    private var showsAuthError: Binding<Bool> {
        Binding(get: { vm.error != nil }, set: { if !$0 { vm.error = nil } })
    }

    private var invitationBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "envelope.badge.fill")
                .font(.title2)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(languageService.phrase("Tu as été invité à rejoindre une communauté."))
                    .font(.headline)
                Text(languageService.phrase("Connecte-toi ou crée ton compte : tu la rejoindras automatiquement."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var choicePage: some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 14) {
                    Image("TorpilleLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 96, height: 96)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .accessibilityHidden(true)
                    Text(languageService.text(.authWelcomeTitle))
                        .font(.title.bold())
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                if hasPendingInvitation {
                    invitationBanner
                }

                VStack(spacing: 12) {
                    choiceButton(.signIn, title: languageService.text(.authSignIn),
                                 systemImage: "person.crop.circle.badge.checkmark", illustration: "lock.shield.fill", accent: .meadow)
                    choiceButton(.signUp, title: languageService.text(.authSignUp),
                                 systemImage: "person.badge.plus.fill", illustration: "sparkles", accent: .sunset)
                    choiceButton(.forgotPassword, title: languageService.text(.authForgotPassword),
                                 systemImage: "key.fill", illustration: "envelope.open.fill", accent: .gold)
                }

                VStack(spacing: 12) {
                    Picker(languageService.text(.appLanguage), selection: $languageService.choice) {
                        ForEach(LanguageChoice.menuOrder) { choice in
                            Text(choice.menuLabel).tag(choice)
                        }
                    }
                    Button(languageService.phrase("Revoir mes acceptations")) {
                        pageAfterLegal = nil
                        showsLegalAcceptance = true
                    }
                    HStack(spacing: 18) {
                        Link(destination: AppExternalLinks.privacyPolicy(language: languageService.effectiveLanguage)) {
                            Text(languageService.phrase("Politique de confidentialité"))
                        }
                        Link(destination: AppExternalLinks.support) {
                            Text(languageService.phrase("Support et contact"))
                        }
                        Link(destination: AppExternalLinks.legalNotice) {
                            Text(languageService.phrase("Mentions légales"))
                        }
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
    }

    private func choiceButton(_ target: AuthPage, title: String, systemImage: String, illustration: String, accent: ActionAccent) -> some View {
        Button {
            open(target)
        } label: {
            IllustratedActionButton(title: title, subtitle: nil, systemImage: systemImage,
                                    illustrationSymbol: illustration, accent: accent)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("auth.choice.\(target.rawValue)")
    }

    private func authPage(_ page: AuthPage) -> some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let info = vm.infoMessage {
                        Label(info, systemImage: "checkmark.circle.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.primary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.green.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .id("auth.infoMessage")
                            .accessibilityIdentifier("auth.infoMessage")
                    }

                    // One plain instruction per page.
                    Text(instruction(for: page))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    authField(systemImage: "envelope") {
                        TextField(languageService.text(.authEmailPlaceholder), text: $vm.email)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            // « username » : iOS associe ce compte au mot de passe (y compris
                            // le mot de passe robuste proposé) et l’enregistre dans Mots de passe.
                            .textContentType(.username)
                            .autocorrectionDisabled()
                            .submitLabel(page == .forgotPassword ? .send : .next)
                            .focused($focusedField, equals: .email)
                            .onSubmit {
                                if page == .forgotPassword { performPrimary(page) } else { focusedField = .password }
                            }
                            .accessibilityIdentifier("auth.email")
                    }

                    if page != .forgotPassword {
                        authField(systemImage: "lock") {
                            Group {
                                if showsPassword {
                                    TextField(languageService.text(.authPasswordPlaceholder), text: $vm.password)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                } else {
                                    SecureField(languageService.text(.authPasswordPlaceholder), text: $vm.password)
                                }
                            }
                            .textContentType(page == .signUp ? .newPassword : .password)
                            .focused($focusedField, equals: .password)
                            .submitLabel(page == .signUp ? .next : .go)
                            .onSubmit {
                                if page == .signUp { focusedField = .passwordConfirmation } else { performPrimary(page) }
                            }
                            .accessibilityIdentifier("auth.password")
                            showPasswordButton
                        }
                    }

                    if page == .signUp {
                        authField(systemImage: "lock.rotation") {
                            Group {
                                if showsPassword {
                                    TextField(languageService.text(.authConfirmPasswordPlaceholder), text: $vm.passwordConfirmation)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                } else {
                                    SecureField(languageService.text(.authConfirmPasswordPlaceholder), text: $vm.passwordConfirmation)
                                }
                            }
                            .textContentType(.newPassword)
                            .focused($focusedField, equals: .passwordConfirmation)
                            .submitLabel(.done)
                            .onSubmit { performPrimary(page) }
                            .accessibilityIdentifier("auth.passwordConfirmation")
                        }
                    }

                    if page == .signUp {
                        // Simple déclaration, demandée une seule fois à l’inscription.
                        Toggle(languageService.phrase("Je confirme avoir 18 ans ou plus"), isOn: $vm.confirmsAdult)
                            .font(.subheadline)
                            .accessibilityIdentifier("auth.confirmsAdult")
                    }

                    Button {
                        performPrimary(page)
                    } label: {
                        HStack(spacing: 10) {
                            if vm.isLoading { ProgressView().tint(.white) }
                            Text(vm.isLoading ? languageService.text(.authLoading) : primaryTitle(for: page))
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent(for: page).tint)
                    .disabled(vm.isLoading)
                    .accessibilityIdentifier("auth.submit.\(page.rawValue)")

                    if page == .signIn {
                        Button(languageService.phrase("Mot de passe oublié ?")) {
                            vm.error = nil
                            vm.infoMessage = nil
                            self.page = .forgotPassword
                        }
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .disabled(vm.isLoading)
                    }
                }
                .padding()
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemBackground))
            .navigationTitle(primaryPageTitle(for: page))
            .navigationBarTitleDisplayMode(.large)
            .scrollDismissesKeyboard(.interactively)
            .task {
                // Put the cursor where the user has to type first.
                try? await Task.sleep(nanoseconds: 450_000_000)
                focusedField = (page == .forgotPassword || vm.email.isEmpty) ? .email : .password
            }
            .onChange(of: vm.infoMessage) { _, message in
                guard let message else { return }
                focusedField = nil
                // Scroll after the notice is inserted and the keyboard starts closing.
                Task { @MainActor in
                    await Task.yield()
                    guard vm.infoMessage == message else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        scrollProxy.scrollTo("auth.infoMessage", anchor: .top)
                    }
                    UIAccessibility.post(notification: .announcement, argument: message)
                }
            }
            .alert(languageService.phrase(errorTitle(for: page)), isPresented: showsAuthError) {
                Button("OK", role: .cancel) { vm.error = nil }
            } message: {
                Text(languageService.localizedRuntimeMessage(vm.error ?? ""))
            }
        }
    }

    private func instruction(for page: AuthPage) -> String {
        switch page {
        case .signIn:
            return languageService.phrase("Entre ton email et ton mot de passe.")
        case .signUp:
            return languageService.phrase("Choisis ton email et un mot de passe d’au moins 6 caractères. Tu recevras un email pour confirmer ton adresse.")
        case .forgotPassword:
            return languageService.phrase("Entre l’email de ton compte. Tu recevras un lien pour choisir un nouveau mot de passe.")
        }
    }

    private func primaryPageTitle(for page: AuthPage) -> String {
        switch page {
        case .signIn: return languageService.text(.authSignIn)
        case .signUp: return languageService.text(.authSignUp)
        case .forgotPassword: return languageService.text(.authForgotPassword)
        }
    }

    private func primaryTitle(for page: AuthPage) -> String {
        switch page {
        case .signIn: return languageService.text(.authSignIn)
        case .signUp: return languageService.phrase("Créer mon compte")
        case .forgotPassword: return languageService.phrase("Envoyer le lien")
        }
    }

    private func errorTitle(for page: AuthPage) -> String {
        switch page {
        case .signIn: return "Connexion impossible"
        case .signUp: return "Création du compte impossible"
        case .forgotPassword: return "Envoi impossible"
        }
    }

    private func accent(for page: AuthPage) -> ActionAccent {
        switch page {
        case .signIn: return .meadow
        case .signUp: return .sunset
        case .forgotPassword: return .gold
        }
    }

    private var showPasswordButton: some View {
        Button {
            showsPassword.toggle()
        } label: {
            Image(systemName: showsPassword ? "eye.slash" : "eye")
                .foregroundStyle(.secondary)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(languageService.phrase(showsPassword ? "Masquer le mot de passe" : "Afficher le mot de passe"))
    }

    private func authField<Content: View>(systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
                .frame(width: 20)
                .accessibilityHidden(true)
            content()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func open(_ target: AuthPage) {
        vm.error = nil
        vm.infoMessage = nil
        vm.password = ""
        vm.passwordConfirmation = ""
        showsPassword = false
        if target == .signUp && !acceptsRequiredDocuments {
            // Creating an account requires reading and accepting both documents first.
            legalAcceptance = LegalAcceptanceDraft()
            hasContinuedFromLegal = false
            pageAfterLegal = .signUp
            showsLegalAcceptance = true
        } else {
            page = target
        }
    }

    private func performPrimary(_ page: AuthPage) {
        focusedField = nil
        switch page {
        case .signIn:
            performSignIn()
        case .signUp:
            vm.signUp(hasAcceptedRequiredDocuments: acceptsRequiredDocuments) {
                try await onSignedUp()
                self.page = nil
            }
        case .forgotPassword:
            vm.resetPassword()
        }
    }

    private func performSignIn() {
        focusedField = nil
        vm.signIn(hasAcceptedRequiredDocuments: true) {
            if DeviceLegalAcceptance.hasAcceptedCurrentVersion {
                try await onSignedIn()
                page = nil
            } else {
                legalAcceptance = LegalAcceptanceDraft()
                completingSignIn = true
                page = nil
                showsLegalAcceptance = true
            }
        }
    }

    private var acceptsRequiredDocuments: Bool {
        hasContinuedFromLegal && legalAcceptance.canContinue && DeviceLegalAcceptance.hasAcceptedCurrentVersion
    }

    private func authLegalDocumentButton(document: LegalDocument, isAccepted: Bool) -> some View {
        Button { presentedLegalDocument = document } label: {
            HStack(spacing: 12) {
                Image(systemName: isAccepted ? "checkmark.seal.fill" : "doc.text.fill")
                    .foregroundStyle(isAccepted ? .green : ActionAccent.ocean.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(document.localizedTitle(languageService.effectiveLanguage))
                        .font(.subheadline.weight(.semibold))
                    Text(languageService.phrase(isAccepted ? "Lu et accepté" : "Ouvrir et accepter"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private enum LegalDocument: String, Identifiable {
    case eula
    var id: String { rawValue }

    func localizedTitle(_ language: AppLanguage) -> String {
        switch language {
        case .english: return "EULA rules"
        case .spanish: return "Reglas EULA"
        case .german: return "EULA-Regeln"
        case .italian: return "Regole EULA"
        case .portuguese: return "Regras EULA"
        case .system, .french: return "Règles EULA"
        }
    }

    func localizedParagraphs(_ language: AppLanguage) -> [String] {
        switch language {
        case .english: return [
            "By creating a Torpille account, you receive a personal, limited, revocable and non-transferable right to use the app in accordance with its features and these terms.",
            "You are responsible for keeping your credentials confidential, for the accuracy of your profile and for activity performed through your account. You must not bypass app protections, disrupt the service or use Torpille unlawfully.",
            "You remain responsible for content you publish and confirm that you have the rights required to share it. You grant Torpille the technical rights necessary to host, display and moderate that content within the app.",
            "Sound of Memories: if you allow it for a Memory, you grant other Torpille users a free, non-exclusive licence to reuse its sound (up to 15 seconds) in their own torpilles within the app. Only allow it for sounds you own: no commercial music or sound you did not create. You can withdraw this permission at any time; the sound is then no longer offered, but content already created with it remains. Report any infringement with the “Copyright” reason.",
            "Torpille may remove content, restrict features, suspend or close an account that violates these EULA rules, the law or another person's rights. You may stop using the service and request account deletion in the app settings.",
            "Torpille does not allow objectionable content or abusive behavior. Explicit sexual content, child exploitation, harassment, threats, hate speech, violence, impersonation, spam and unlawful use are prohibited.",
            "You must respect other users. Do not intimidate, target or humiliate anyone, publish private information without permission, or encourage dangerous behavior.",
            "Torpilles and dares must stay safe. Do not send or take on a dare that endangers anyone's health or safety, pushes someone to break the law, drink excessively or take illegal drugs, or humiliates a person. Report any such dare with the “Dangerous dare” reason.",
            "Torpille is for people aged 18 and over. By creating an account, you confirm that you are at least 18.",
            "When content is removed or an account is suspended, Torpille emails the person concerned with the reason. They can appeal the decision by replying to that email or writing to torpille.app@gmail.com.",
            "You can report content or accounts and immediately block a user. Reports are reviewed promptly; affected content may be filtered, hidden, quarantined or removed.",
            "Users who break these rules may have content removed and accounts suspended or permanently banned. Torpille applies this policy without exception to objectionable content and abusive users."
        ]
        case .spanish: return [
            "Al crear una cuenta de Torpille, recibes un derecho personal, limitado, revocable e intransferible para usar la aplicación de acuerdo con sus funciones y estas condiciones.",
            "Eres responsable de mantener la confidencialidad de tus credenciales, de la exactitud de tu perfil y de la actividad realizada desde tu cuenta. No debes eludir las protecciones, perturbar el servicio ni usar Torpille ilegalmente.",
            "Sigues siendo responsable del contenido que publicas y confirmas que tienes los derechos necesarios para compartirlo. Concedes a Torpille los derechos técnicos necesarios para alojarlo, mostrarlo y moderarlo.",
            "Sonido de las Memories: si lo permites para una Memory, concedes a los demás usuarios de Torpille una licencia gratuita y no exclusiva para reutilizar su sonido (hasta 15 segundos) en sus propias torpilles dentro de la aplicación. Permítelo solo con sonidos que te pertenezcan: nada de música comercial ni sonidos que no hayas creado. Puedes retirar este permiso en cualquier momento; el sonido deja de ofrecerse, pero el contenido ya creado con él se mantiene. Denuncia cualquier infracción con el motivo «Derechos de autor».",
            "Torpille puede retirar contenido, limitar funciones, suspender o cerrar una cuenta que infrinja este acuerdo, las reglas, la ley o los derechos de terceros. Puedes dejar el servicio y solicitar la eliminación de tu cuenta en los ajustes.",
            "Torpille no permite contenido objetable ni conductas abusivas. Se prohíben el contenido sexual explícito, la explotación infantil, el acoso, las amenazas, el odio, la violencia, la suplantación, el spam y el uso ilegal.",
            "Debes respetar a los demás usuarios. No intimides, ataques ni humilles a nadie, no publiques información privada sin permiso ni fomentes conductas peligrosas.",
            "Las torpilles y los retos deben ser seguros. Está prohibido lanzar o aceptar un reto que ponga en peligro la salud o la seguridad de alguien, que incite a infringir la ley, a beber alcohol en exceso o a consumir sustancias ilegales, o que humille a una persona. Denuncia cualquier reto así con el motivo «Reto peligroso».",
            "Torpille está reservada a personas de 18 años o más. Al crear una cuenta, confirmas que tienes al menos 18 años.",
            "Cuando se retira un contenido o se suspende una cuenta, Torpille indica el motivo por correo electrónico a la persona afectada. Puede impugnar la decisión respondiendo a ese correo o escribiendo a torpille.app@gmail.com.",
            "Puedes denunciar contenido o cuentas y bloquear inmediatamente a un usuario. Las denuncias se revisan rápidamente y el contenido puede filtrarse, ocultarse, ponerse en cuarentena o eliminarse.",
            "Quienes incumplan estas reglas pueden perder su contenido y ver su cuenta suspendida o expulsada permanentemente."
        ]
        case .german: return [
            "Mit der Erstellung eines Torpille-Kontos erhältst du ein persönliches, beschränktes, widerrufliches und nicht übertragbares Recht, die App gemäß ihren Funktionen und diesen Bedingungen zu nutzen.",
            "Du bist für die Vertraulichkeit deiner Zugangsdaten, die Richtigkeit deines Profils und alle Aktivitäten über dein Konto verantwortlich. Schutzmaßnahmen dürfen nicht umgangen und der Dienst nicht gestört oder rechtswidrig genutzt werden.",
            "Für veröffentlichte Inhalte bleibst du verantwortlich und bestätigst, dass du die nötigen Rechte besitzt. Du gewährst Torpille die technischen Rechte, die zum Hosten, Anzeigen und Moderieren erforderlich sind.",
            "Sound von Memories: Wenn du es für eine Memory erlaubst, räumst du anderen Torpille-Nutzern eine kostenlose, nicht exklusive Lizenz ein, ihren Sound (bis zu 15 Sekunden) in ihren eigenen Torpilles innerhalb der App zu verwenden. Erlaube es nur für Sounds, die dir gehören: keine kommerzielle Musik und keine Sounds, die du nicht selbst erstellt hast. Du kannst die Erlaubnis jederzeit widerrufen; der Sound wird dann nicht mehr angeboten, bereits erstellte Inhalte bleiben bestehen. Melde Verstöße mit dem Grund „Urheberrecht“.",
            "Torpille kann Inhalte entfernen, Funktionen einschränken und Konten sperren oder schließen, wenn diese EULA-Regeln, Gesetze oder Rechte Dritter verletzt werden.",
            "Torpille erlaubt keine anstößigen Inhalte oder missbräuchliches Verhalten. Explizit sexuelle Inhalte, Ausbeutung Minderjähriger, Belästigung, Drohungen, Hassrede, Gewalt, Identitätsmissbrauch, Spam und rechtswidrige Nutzung sind verboten.",
            "Respektiere andere Nutzer. Niemand darf eingeschüchtert, gezielt angegriffen oder gedemütigt werden. Private Informationen dürfen nicht ohne Erlaubnis veröffentlicht und gefährliches Verhalten nicht gefördert werden.",
            "Torpilles und Mutproben müssen ungefährlich bleiben. Verboten sind Mutproben, die die Gesundheit oder Sicherheit anderer gefährden, zu Gesetzesverstößen, übermäßigem Alkoholkonsum oder dem Konsum illegaler Drogen verleiten oder eine Person demütigen. Melde solche Mutproben mit dem Grund „Gefährliche Mutprobe“.",
            "Torpille ist Personen ab 18 Jahren vorbehalten. Mit der Erstellung eines Kontos bestätigst du, dass du mindestens 18 Jahre alt bist.",
            "Wird ein Inhalt entfernt oder ein Konto gesperrt, teilt Torpille der betroffenen Person den Grund per E-Mail mit. Sie kann die Entscheidung anfechten, indem sie auf diese E-Mail antwortet oder an torpille.app@gmail.com schreibt.",
            "Du kannst Inhalte oder Konten melden und Nutzer sofort blockieren. Meldungen werden zeitnah geprüft; Inhalte können gefiltert, verborgen, isoliert oder entfernt werden.",
            "Bei Regelverstößen können Inhalte entfernt und Konten vorübergehend oder dauerhaft gesperrt werden."
        ]
        case .italian: return [
            "Creando un account Torpille, ricevi un diritto personale, limitato, revocabile e non trasferibile di usare l'app secondo le sue funzionalità e queste condizioni.",
            "Sei responsabile della riservatezza delle credenziali, dell'esattezza del profilo e delle attività svolte dal tuo account. Non devi aggirare le protezioni, disturbare il servizio o usare Torpille illegalmente.",
            "Resti responsabile dei contenuti pubblicati e confermi di avere i diritti necessari per condividerli. Concedi a Torpille i diritti tecnici necessari per ospitarli, mostrarli e moderarli.",
            "Suono delle Memories: se lo consenti per una Memory, concedi agli altri utenti di Torpille una licenza gratuita e non esclusiva per riutilizzarne il suono (fino a 15 secondi) nelle proprie torpilles all’interno dell’app. Consentilo solo per suoni che ti appartengono: niente musica commerciale né suoni che non hai creato. Puoi revocare il permesso in qualsiasi momento; il suono non viene più proposto, ma i contenuti già creati restano. Segnala ogni violazione con il motivo «Diritto d’autore».",
            "Torpille può rimuovere contenuti, limitare funzioni, sospendere o chiudere account che violano questo accordo, le regole, la legge o i diritti altrui.",
            "Torpille non consente contenuti discutibili o comportamenti abusivi. Sono vietati contenuti sessuali espliciti, sfruttamento di minori, molestie, minacce, odio, violenza, furto d'identità, spam e usi illegali.",
            "Devi rispettare gli altri utenti. Non intimidire, prendere di mira o umiliare nessuno, non pubblicare informazioni private senza permesso e non incoraggiare comportamenti pericolosi.",
            "Le torpilles e le sfide devono restare sicure. È vietato lanciare o accettare una sfida che metta in pericolo la salute o la sicurezza di qualcuno, che spinga a violare la legge, a bere alcol in eccesso o ad assumere sostanze illegali, o che umili una persona. Segnala ogni sfida di questo tipo con il motivo «Sfida pericolosa».",
            "Torpille è riservata alle persone di almeno 18 anni. Creando un account, confermi di avere almeno 18 anni.",
            "Quando un contenuto viene rimosso o un account sospeso, Torpille comunica il motivo via email alla persona interessata, che può contestare la decisione rispondendo a quell'email o scrivendo a torpille.app@gmail.com.",
            "Puoi segnalare contenuti o account e bloccare subito un utente. Le segnalazioni vengono esaminate rapidamente; i contenuti possono essere filtrati, nascosti, messi in quarantena o rimossi.",
            "Chi viola queste regole può vedere rimossi i propri contenuti e l'account sospeso o escluso definitivamente."
        ]
        case .portuguese: return [
            "Ao criar uma conta Torpille, você recebe um direito pessoal, limitado, revogável e intransferível de usar o app conforme seus recursos e estes termos.",
            "Você é responsável pela confidencialidade das credenciais, pela exatidão do perfil e pelas atividades realizadas na conta. Não deve contornar proteções, prejudicar o serviço nem usar o Torpille ilegalmente.",
            "Você continua responsável pelo conteúdo publicado e confirma possuir os direitos necessários para compartilhá-lo. Concede ao Torpille os direitos técnicos necessários para hospedá-lo, exibi-lo e moderá-lo.",
            "Som das Memories: se você permitir para uma Memory, concede aos outros usuários do Torpille uma licença gratuita e não exclusiva para reutilizar o som dela (até 15 segundos) nas próprias torpilles dentro do app. Permita apenas para sons que pertencem a você: nada de música comercial nem sons que você não criou. Você pode retirar a permissão a qualquer momento; o som deixa de ser oferecido, mas o conteúdo já criado com ele permanece. Denuncie qualquer violação com o motivo “Direitos de autor”.",
            "O Torpille pode remover conteúdo, limitar recursos, suspender ou encerrar contas que violem este acordo, as regras, a lei ou direitos de terceiros.",
            "O Torpille não permite conteúdo impróprio nem comportamento abusivo. Conteúdo sexual explícito, exploração de menores, assédio, ameaças, ódio, violência, falsidade ideológica, spam e uso ilegal são proibidos.",
            "Respeite os outros usuários. Não intimide, persiga ou humilhe ninguém, não publique informações privadas sem permissão nem incentive comportamentos perigosos.",
            "As torpilles e os desafios devem ser seguros. É proibido lançar ou aceitar um desafio que coloque em risco a saúde ou a segurança de alguém, que incentive a violar a lei, a beber álcool em excesso ou a usar substâncias ilegais, ou que humilhe uma pessoa. Denuncie qualquer desafio assim com o motivo “Desafio perigoso”.",
            "O Torpille é reservado a pessoas com 18 anos ou mais. Ao criar uma conta, você confirma ter pelo menos 18 anos.",
            "Quando um conteúdo é removido ou uma conta é suspensa, o Torpille informa o motivo por email à pessoa afetada. Ela pode contestar a decisão respondendo a esse email ou escrevendo para torpille.app@gmail.com.",
            "Você pode denunciar conteúdo ou contas e bloquear imediatamente um usuário. As denúncias são analisadas rapidamente; o conteúdo pode ser filtrado, ocultado, colocado em quarentena ou removido.",
            "Quem violar estas regras poderá ter conteúdo removido e a conta suspensa ou banida permanentemente."
        ]
        case .system, .french: return [
            "En créant un compte Torpille, tu obtiens un droit personnel, limité, révocable et non transférable d'utiliser l'application conformément à ses fonctionnalités et aux présentes conditions.",
            "Tu es responsable de la confidentialité de tes identifiants, de l'exactitude des informations de ton profil et de toute activité réalisée depuis ton compte. Tu ne dois pas contourner les protections, perturber le service ou utiliser Torpille à des fins illégales.",
            "Les contenus que tu publies restent sous ta responsabilité. Tu garantis disposer des droits nécessaires pour les partager et accordes à Torpille les droits techniques indispensables à leur hébergement, leur affichage et leur modération.",
            "Son des Memories : si tu l'autorises pour une Memory, tu accordes aux autres utilisateurs de Torpille une licence gratuite et non exclusive pour réutiliser son son (15 secondes au maximum) dans leurs propres torpilles, à l'intérieur de l'application. Ne l'autorise que pour des sons qui t'appartiennent : pas de musique du commerce ni de son que tu n'as pas créé. Tu peux retirer cette autorisation à tout moment ; le son n'est alors plus proposé, mais les contenus déjà créés avec lui restent en ligne. Signale toute atteinte avec le motif « Droits d'auteur ».",
            "Torpille peut retirer un contenu, limiter une fonctionnalité, suspendre ou fermer un compte en cas de violation de ces règles EULA, de la loi ou des droits d'autrui.",
            "Torpille n'autorise aucun contenu répréhensible ni comportement abusif. Sont notamment interdits : les contenus sexuels explicites, l'exploitation de mineurs, le harcèlement, les menaces, les discours haineux, la violence, l'usurpation d'identité, le spam et toute utilisation illégale.",
            "Tu dois respecter les autres utilisateurs. Il est interdit d'intimider, de cibler ou d'humilier une personne, de publier ses informations privées sans autorisation ou d'encourager un comportement dangereux.",
            "Les torpilles et les défis doivent rester sans danger. Il est interdit de lancer ou de relever un défi qui met en danger la santé ou la sécurité de quiconque, qui pousse à enfreindre la loi, à une consommation excessive d'alcool ou à la prise de substances illicites, ou qui humilie une personne. Signale tout défi de ce type avec le motif « Défi dangereux ».",
            "Torpille est réservée aux personnes de 18 ans et plus. En créant un compte, tu confirmes avoir au moins 18 ans.",
            "Lorsqu'un contenu est retiré ou qu'un compte est suspendu, Torpille en indique le motif par email à la personne concernée. Elle peut contester la décision en répondant à cet email ou en écrivant à torpille.app@gmail.com.",
            "Tu peux signaler un contenu ou un compte et bloquer immédiatement un utilisateur. Les signalements sont examinés rapidement ; les contenus concernés peuvent être filtrés, masqués, mis en quarantaine ou supprimés.",
            "Tout utilisateur qui enfreint ces règles peut voir son contenu supprimé et son compte suspendu ou définitivement exclu."
        ]
        }
    }
}

private struct LegalDocumentSheet: View {
    @Environment(\.dismiss) private var dismiss
    let document: LegalDocument
    @ObservedObject var languageService: AppLanguageService
    let onAccept: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Label(title, systemImage: "doc.text.fill")
                        .font(.title2.bold())
                        .foregroundStyle(ActionAccent.ocean.tint)

                    ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        Text(languageService.phrase(paragraph))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Divider()

                    Text(acceptanceNotice)
                        .font(.headline)

                    Button(action: onAccept) {
                        Label(acceptLabel, systemImage: "checkmark.seal.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(closeLabel) { dismiss() }
                }
            }
        }
    }

    private var paragraphs: [String] {
        document.localizedParagraphs(languageService.effectiveLanguage)
    }

    private var title: String { document.localizedTitle(languageService.effectiveLanguage) }

    private var acceptanceNotice: String {
        switch languageService.effectiveLanguage {
        case .english: return "By tapping Accept, you confirm that you have read and accepted this document."
        case .spanish: return "Al pulsar Aceptar, confirmas que has leído y aceptado este documento."
        case .german: return "Mit Akzeptieren bestätigst du, dass du dieses Dokument gelesen und angenommen hast."
        case .italian: return "Toccando Accetta, confermi di aver letto e accettato questo documento."
        case .portuguese: return "Ao tocar em Aceitar, você confirma que leu e aceitou este documento."
        case .system, .french: return "En appuyant sur Accepter, tu confirmes avoir lu et accepté ce document."
        }
    }

    private var acceptLabel: String {
        switch languageService.effectiveLanguage {
        case .english: return "Accept"
        case .spanish: return "Aceptar"
        case .german: return "Akzeptieren"
        case .italian: return "Accetta"
        case .portuguese: return "Aceitar"
        case .system, .french: return "Accepter"
        }
    }

    private var closeLabel: String {
        switch languageService.effectiveLanguage {
        case .english: return "Close"
        case .spanish: return "Cerrar"
        case .german: return "Schließen"
        case .italian: return "Chiudi"
        case .portuguese: return "Fechar"
        case .system, .french: return "Fermer"
        }
    }
}

struct ProfileSetupScreen: View {
    @StateObject private var vm: ProfileViewModel
    @State private var presentedLegalDocument: LegalDocument?
    @State private var isShowingAccountDeletionConfirmation = false
    @ObservedObject private var languageService: AppLanguageService
    let onDone: () -> Void
    let onBack: () -> Void

    init(onDone: @escaping () -> Void, onBack: @escaping () -> Void, env: AppEnvironment) {
        self.onDone = onDone
        self.onBack = onBack
        _languageService = ObservedObject(wrappedValue: env.languageService)
        _vm = StateObject(wrappedValue: ProfileViewModel(repo: env.userRepository, authRepository: env.authRepository))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                WelcomeHeroCard(
                    title: languageService.text(.profileSetupTitle),
                    subtitle: languageService.text(.profileSetupSubtitle),
                    primarySymbol: "person.crop.circle.fill",
                    secondarySymbol: "camera.aperture",
                    cornerSymbol: "pencil.circle.fill",
                    accent: .violet
                )

                // Création du compte : seul le pseudo est demandé. Photo, icône, prénom,
                // nom et autres informations s’ajoutent ensuite depuis l’écran Profil.
                VStack(alignment: .leading, spacing: 16) {
                    // Photo de profil proposée mais facultative : sans photo,
                    // l’icône par défaut est appliquée.
                    HStack {
                        Spacer()
                        if vm.selectedPhotoData == nil {
                            EmojiAvatarView(profileIcon: vm.selectedProfileIcon, size: 96)
                        } else {
                            ProfileAvatarImageView(
                                imageData: vm.selectedPhotoData,
                                photoURL: nil,
                                fallbackSymbol: "person.crop.circle.fill",
                                size: 96
                            )
                        }
                        Spacer()
                    }

                    ProfilePhotoPicker(selectedImageData: $vm.selectedPhotoData)

                    Text(languageService.phrase("Photo de profil facultative"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)

                    TextField(languageService.text(.profilePseudoPlaceholder), text: $vm.pseudo)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.continue)
                        .onSubmit { vm.save(onDone: onDone) }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .accessibilityIdentifier("profileSetup.pseudo")

                    if !vm.acceptsRequiredDocuments {
                        Text(legalSectionTitle)
                            .font(.headline)

                        legalDocumentButton(document: .eula, isAccepted: vm.acceptsEULA)
                        Label(languageService.phrase("Politique de confidentialité"), systemImage: vm.acceptsPrivacyPolicy ? "checkmark.seal.fill" : "hand.raised.fill")
                            .foregroundStyle(vm.acceptsPrivacyPolicy ? Color.green : Color.secondary)

                        Text(legalRequirementText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(18)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

                HStack(spacing: 18) {
                    Link(destination: AppExternalLinks.privacyPolicy(language: languageService.effectiveLanguage)) {
                        Label(languageService.phrase("Politique de confidentialité"), systemImage: "hand.raised.fill")
                    }
                    Link(destination: AppExternalLinks.support) {
                        Label(languageService.phrase("Support et contact"), systemImage: "envelope.fill")
                    }
                }
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    vm.save(onDone: onDone)
                } label: {
                    IllustratedActionButton(
                        title: vm.isSaving ? languageService.text(.saving) : languageService.text(.profileContinue),
                        subtitle: nil,
                        systemImage: "arrow.right.circle.fill",
                        illustrationSymbol: "checkmark.seal.fill",
                        accent: .meadow
                    )
                }
                .buttonStyle(.plain)
                .disabled(vm.isSaving || vm.isDeletingAccount || !vm.canSubmitProfile)

                if let error = vm.error {
                    Text(languageService.localizedRuntimeMessage(error))
                        .foregroundStyle(.red)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding()
        }
        .background(Color(.systemBackground))
        .navigationTitle(languageService.text(.profile))
        .task {
            await vm.loadExistingProfile()
        }
        .sheet(item: $presentedLegalDocument) { document in
            LegalDocumentSheet(document: document, languageService: languageService) {
                vm.acceptEULA()
                presentedLegalDocument = nil
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .iosBackSwipe {
            isShowingAccountDeletionConfirmation = true
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(languageService.phrase("Retour")) {
                    isShowingAccountDeletionConfirmation = true
                }
                .disabled(vm.isSaving || vm.isDeletingAccount)
                .accessibilityLabel(languageService.phrase("Retour"))
            }
        }
        .alert(cancelAccountTitle, isPresented: $isShowingAccountDeletionConfirmation) {
            Button(languageService.phrase("Annuler"), role: .cancel) {}
            Button(languageService.text(.deleteAccount), role: .destructive) {
                vm.deleteIncompleteAccount(onDone: onBack)
            }
        } message: {
            Text(cancelAccountMessage)
        }
        .overlay {
            if vm.isDeletingAccount {
                ZStack {
                    Color.black.opacity(0.12).ignoresSafeArea()
                    TorpilleLoadingView(languageService.text(.deleteAccountProgress))
                        .padding()
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private func legalDocumentButton(document: LegalDocument, isAccepted: Bool) -> some View {
        Button { presentedLegalDocument = document } label: {
            HStack(spacing: 12) {
                Image(systemName: isAccepted ? "checkmark.seal.fill" : "doc.text.magnifyingglass")
                    .foregroundStyle(isAccepted ? Color.green : ActionAccent.ocean.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(document.localizedTitle(languageService.effectiveLanguage))
                        .font(.subheadline.weight(.semibold))
                    Text(isAccepted ? acceptedLabel : readToAcceptLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var legalSectionTitle: String {
        switch languageService.effectiveLanguage {
        case .english: return "Required agreements"
        case .spanish: return "Acuerdos obligatorios"
        case .german: return "Erforderliche Zustimmungen"
        case .italian: return "Accordi obbligatori"
        case .portuguese: return "Aceites obrigatórios"
        case .system, .french: return "Acceptations obligatoires"
        }
    }

    private var acceptedLabel: String {
        switch languageService.effectiveLanguage {
        case .english: return "Read and accepted"
        case .spanish: return "Leído y aceptado"
        case .german: return "Gelesen und akzeptiert"
        case .italian: return "Letto e accettato"
        case .portuguese: return "Lido e aceito"
        case .system, .french: return "Lu et accepté"
        }
    }

    private var readToAcceptLabel: String {
        switch languageService.effectiveLanguage {
        case .english: return "Open and scroll to accept"
        case .spanish: return "Abrir y desplazarse para aceptar"
        case .german: return "Öffnen und zum Akzeptieren scrollen"
        case .italian: return "Apri e scorri per accettare"
        case .portuguese: return "Abra e role para aceitar"
        case .system, .french: return "Ouvrir et faire défiler pour accepter"
        }
    }

    private var legalRequirementText: String {
        switch languageService.effectiveLanguage {
        case .english: return "Read and accept both documents before continuing."
        case .spanish: return "Lee y acepta ambos documentos antes de continuar."
        case .german: return "Lies und akzeptiere beide Dokumente, bevor du fortfährst."
        case .italian: return "Leggi e accetta entrambi i documenti prima di continuare."
        case .portuguese: return "Leia e aceite os dois documentos antes de continuar."
        case .system, .french: return "Lis et accepte les deux documents avant de continuer."
        }
    }

    private var cancelAccountTitle: String {
        switch languageService.effectiveLanguage {
        case .english: return "Cancel account creation?"
        case .spanish: return "¿Cancelar la creación de la cuenta?"
        case .german: return "Kontoerstellung abbrechen?"
        case .italian: return "Annullare la creazione dell'account?"
        case .portuguese: return "Cancelar a criação da conta?"
        case .system, .french: return "Annuler la création du compte ?"
        }
    }

    private var cancelAccountMessage: String {
        switch languageService.effectiveLanguage {
        case .english: return "Your account and all associated data will be deleted. Reusing this email will require a new email verification."
        case .spanish: return "Tu cuenta y todos los datos asociados se eliminarán. Si reutilizas este correo, tendrás que verificarlo de nuevo."
        case .german: return "Dein Konto und alle zugehörigen Daten werden gelöscht. Bei erneuter Verwendung dieser E-Mail ist eine neue Bestätigung erforderlich."
        case .italian: return "Il tuo account e tutti i dati associati verranno eliminati. Riutilizzando questa email dovrai verificarla di nuovo."
        case .portuguese: return "Sua conta e todos os dados associados serão excluídos. Ao reutilizar este email, será necessária uma nova verificação."
        case .system, .french: return "Ton compte et toutes les données associées seront supprimés. Si tu réutilises cet email, tu devras le vérifier à nouveau."
        }
    }
}
