/**
 Fichier : ViewModels.swift
 Rôle :
 - Contient les view models SwiftUI de l'application iOS.

 Ce que fait ce fichier :
 - Reprend la logique de navigation et d'état de l'application Android.
 - Expose les données nécessaires aux écrans : auth, profil, accueil,
   communautés, chat, carte et infos de communauté.
 - Encapsule les listeners Firestore et les actions utilisateur.

 Pourquoi c'est utile :
 - Les vues restent déclaratives.
 - La logique d'appel Firebase, de validation et de navigation reste testable.
 */

import Foundation
import CoreLocation
import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import FirebaseFunctions
import UIKit

struct LegalAcceptanceDraft {
    var acceptsEULA = false
    var acceptsPrivacyPolicy = false
    var canContinue: Bool { acceptsEULA && acceptsPrivacyPolicy }
}

enum DeviceLegalAcceptance {
    static let currentVersion = "2026-09-27"
    static let eulaVersionKey = "acceptedEULAVersion"
    static let privacyPolicyVersionKey = "acceptedPrivacyPolicyVersion"
    private static let fallbackInstallationIdentifierKey = "legalFallbackInstallationIdentifier"

    static var currentAcceptanceValue: String {
        let defaults = UserDefaults.standard
        let deviceIdentifier: String
        if let identifierForVendor = UIDevice.current.identifierForVendor?.uuidString {
            deviceIdentifier = identifierForVendor
        } else if let storedFallback = defaults.string(forKey: fallbackInstallationIdentifierKey) {
            deviceIdentifier = storedFallback
        } else {
            let newFallback = UUID().uuidString
            defaults.set(newFallback, forKey: fallbackInstallationIdentifierKey)
            deviceIdentifier = newFallback
        }
        return "\(currentVersion):\(deviceIdentifier)"
    }

    static var hasAcceptedCurrentVersion: Bool {
        hasAcceptedCurrentVersion(for: Auth.auth().currentUser?.uid, in: .standard)
    }

    static func hasAcceptedCurrentVersion(in defaults: UserDefaults) -> Bool {
        hasAcceptedCurrentVersion(for: nil, in: defaults)
    }

    static func hasAcceptedCurrentVersion(for uid: String?, in defaults: UserDefaults = .standard) -> Bool {
        let suffix = uid.map { ".account.\($0)" } ?? ""
        return defaults.string(forKey: eulaVersionKey + suffix) == currentAcceptanceValue
            && defaults.string(forKey: privacyPolicyVersionKey + suffix) == currentAcceptanceValue
    }

    static func bindToCurrentAccount() {
        guard let uid = Auth.auth().currentUser?.uid,
              hasAcceptedCurrentVersion(in: .standard) else { return }
        recordForAccount(LegalAcceptanceDraft(acceptsEULA: true, acceptsPrivacyPolicy: true), uid: uid)
    }

    static func migrateExistingSession(uid: String) {
        let defaults = UserDefaults.standard
        let key = "legalAccountMigrationCompleted"
        guard !defaults.bool(forKey: key) else { return }
        if hasAcceptedCurrentVersion(in: defaults) {
            recordForAccount(LegalAcceptanceDraft(acceptsEULA: true, acceptsPrivacyPolicy: true), uid: uid)
        }
        defaults.set(true, forKey: key)
    }

    @discardableResult
    static func recordForAccount(_ acceptance: LegalAcceptanceDraft, uid: String, in defaults: UserDefaults = .standard) -> Bool {
        guard acceptance.canContinue, !uid.isEmpty else { return false }
        defaults.set(currentAcceptanceValue, forKey: eulaVersionKey + ".account." + uid)
        defaults.set(currentAcceptanceValue, forKey: privacyPolicyVersionKey + ".account." + uid)
        return true
    }

    @discardableResult
    static func record(_ acceptance: LegalAcceptanceDraft, in defaults: UserDefaults = .standard) -> Bool {
        guard acceptance.canContinue else { return false }
        defaults.set(currentAcceptanceValue, forKey: eulaVersionKey)
        defaults.set(currentAcceptanceValue, forKey: privacyPolicyVersionKey)
        return true
    }

}
/// Maintien de la session après une mise à jour de l’app (22/11/2026).
enum SessionPersistence {
    static let completeProfileKeyPrefix = "profileComplete.account."

    /// Erreurs Firebase Auth qui signifient que la session n’est plus valable.
    /// Les erreurs réseau ou temporaires n’en font pas partie.
    static func invalidatesSession(_ error: Error) -> Bool {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain else { return false }
        return [
            AuthErrorCode.userNotFound.rawValue,
            AuthErrorCode.userDisabled.rawValue,
            AuthErrorCode.userTokenExpired.rawValue,
            AuthErrorCode.invalidUserToken.rawValue
        ].contains(nsError.code)
    }

    static func rememberCompleteProfile(_ isComplete: Bool, uid: String, in defaults: UserDefaults = .standard) {
        guard !uid.isEmpty else { return }
        defaults.set(isComplete, forKey: completeProfileKeyPrefix + uid)
    }

    static func hadCompleteProfile(uid: String, in defaults: UserDefaults = .standard) -> Bool {
        !uid.isEmpty && defaults.bool(forKey: completeProfileKeyPrefix + uid)
    }
}

/// Attestation de majorité : une simple déclaration demandée une seule fois,
/// à l’inscription. Aucune vérification d’identité n’est demandée.
enum AdultConfirmation {
    static let keyPrefix = "adultConfirmedAt.account."

    static func record(uid: String, in defaults: UserDefaults = .standard) {
        guard !uid.isEmpty, defaults.object(forKey: keyPrefix + uid) == nil else { return }
        defaults.set(Date(), forKey: keyPrefix + uid)
    }
}
import UniformTypeIdentifiers

private func isMissingProfileError(_ error: Error) -> Bool {
    guard let torpilleError = error as? TorpilleError else { return false }
    if case .missingData(let message) = torpilleError {
        return message.localizedCaseInsensitiveContains("profil introuvable")
            || message.localizedCaseInsensitiveContains("profil n’est pas encore configuré")
    }
    return false
}

private func splitResponseTime(_ seconds: Int64) -> (hours: Int, minutes: Int) {
    let totalSeconds = max(seconds, 0)
    let hours = Int(totalSeconds / 3600)
    let minutes = Int((totalSeconds % 3600) / 60)
    return (hours, minutes)
}

func formatResponseTime(_ seconds: Int64) -> String {
    let components = splitResponseTime(seconds)
    switch (components.hours, components.minutes) {
    case (0, let minutes):
        return "\(minutes) min"
    case (let hours, 0):
        return hours == 1 ? "1 h" : "\(hours) h"
    case (let hours, let minutes):
        let hourText = hours == 1 ? "1 h" : "\(hours) h"
        return "\(hourText) \(minutes) min"
    }
}

enum AppRoute: Equatable {
    case splash
    case auth
    case verifyEmail
    case profile
    case home
    case memories
    case createCommunity
    case join(String)
    case community(String)
    case communityInfo(String)
    case globalLeaderboard
    case notificationCenter

    var acceptsNotificationNavigation: Bool {
        switch self {
        case .splash, .auth, .verifyEmail, .profile: return false
        default: return true
        }
    }
}

@MainActor
final class AppRootViewModel: ObservableObject {
    @Published var route: AppRoute = .splash
    @Published var pendingJoinCommunityId: String?
    @Published var communityNotificationFocus: NotificationNavigation?
    let env: AppEnvironment

    init(env: AppEnvironment) {
        self.env = env
        DeviceLegalAcceptance.migrateExistingSession(uid: env.authRepository.currentUID)
    }

    func bootstrap() async {
        let uid = env.authRepository.currentUID
        guard !uid.isEmpty else {
            env.notificationCenterService.stop()
            route = .auth
            return
        }

        // Une acceptation enregistrée sur l’appareil vaut pour le compte connecté :
        // une mise à jour de l’app ne doit jamais redemander la connexion.
        if !DeviceLegalAcceptance.hasAcceptedCurrentVersion {
            DeviceLegalAcceptance.bindToCurrentAccount()
        }
        guard DeviceLegalAcceptance.hasAcceptedCurrentVersion else {
            env.notificationCenterService.stop()
            route = .auth
            return
        }

        do {
            try await env.authRepository.reloadCurrentUser()
            try await env.authRepository.refreshIDToken(forcingRefresh: false)
        } catch {
            // Réseau lent ou absent au premier lancement après une mise à jour :
            // on garde la session enregistrée. Seul un compte réellement invalide
            // (supprimé, désactivé, jeton révoqué) renvoie vers la connexion.
            if SessionPersistence.invalidatesSession(error) {
                env.notificationCenterService.stop()
                try? env.authRepository.signOut()
                route = .auth
                return
            }
        }

        guard env.authRepository.isCurrentUserEmailVerified else {
            env.notificationCenterService.stop()
            route = .verifyEmail
            return
        }

        env.notificationCenterService.start()
        async let initialProfile = env.userRepository.getMeOrThrow()

        do {
            let me: UserProfile
            do {
                me = try await initialProfile
            } catch let error where !isMissingProfileError(error) {
                // Une seule nouvelle tentative avant de décider (réseau au démarrage).
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                me = try await env.userRepository.getMeOrThrow()
            }
            SessionPersistence.rememberCompleteProfile(me.hasRequiredIdentity, uid: uid)
            if let communityId = pendingJoinCommunityId, me.hasRequiredIdentity {
                route = .join(communityId)
            } else {
                route = me.hasRequiredIdentity ? .home : .profile
            }
        } catch {
            if isMissingProfileError(error) {
                route = .profile
            } else if SessionPersistence.hadCompleteProfile(uid: uid) {
                // Profil déjà complet sur cet appareil : on reste connecté, les écrans
                // se rechargeront quand le réseau reviendra.
                route = pendingJoinCommunityId.map { AppRoute.join($0) } ?? .home
            } else {
                route = .auth
            }
        }
    }

    func handleIncomingURL(_ url: URL) {
        guard let communityId = extractCommunityId(from: url) else { return }

        pendingJoinCommunityId = communityId

        if env.authRepository.currentUID.isEmpty {
            env.notificationCenterService.stop()
            route = .auth
            return
        }

        guard route != .auth, route != .splash, route != .verifyEmail else { return }
        Task {
            await resumePendingJoinIfPossible()
        }
    }

    func resumePendingJoinIfPossible() async {
        do { try await finishAuthentication() }
        catch { route = .auth }
    }

    /// The explicit sign-in flow must propagate profile errors to the form.
    /// Otherwise a successful Firebase login can appear to do nothing.
    func finishAuthentication() async throws {
        guard DeviceLegalAcceptance.hasAcceptedCurrentVersion,
              !env.authRepository.currentUID.isEmpty else {
            throw TorpilleError.notAuthenticated
        }
        guard env.authRepository.isCurrentUserEmailVerified else {
            env.notificationCenterService.stop()
            route = .verifyEmail
            return
        }
        do {
            let me = try await env.userRepository.getMeOrThrow()
            try Task.checkCancellation()
            env.notificationCenterService.start()
            if !me.hasRequiredIdentity {
                route = .profile
            } else if let communityId = pendingJoinCommunityId {
                route = .join(communityId)
            } else {
                route = .home
            }
        } catch {
            try Task.checkCancellation()
            guard isMissingProfileError(error) else { throw error }
            env.notificationCenterService.start()
            route = .profile
        }
    }

    func clearPendingJoin() {
        pendingJoinCommunityId = nil
    }

    func returnToInitialAuthentication() {
        pendingJoinCommunityId = nil
        env.notificationCenterService.resetForSignedOutUser()
        route = .auth
    }


    func openNotificationCenter() {
        env.notificationCenterService.markAllAsRead()
        route = .notificationCenter
    }

    func openCommunityFromNotification(_ communityId: String, focus: NotificationNavigation? = nil) {
        let cleanCommunityId = communityId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanCommunityId.isEmpty else { return }
        guard route.acceptsNotificationNavigation else { return }
        guard DeviceLegalAcceptance.hasAcceptedCurrentVersion,
              env.authRepository.isCurrentUserEmailVerified,
              !env.authRepository.currentUID.isEmpty else {
            route = .auth
            return
        }
        communityNotificationFocus = focus
        route = .community(cleanCommunityId)
    }

    private func extractCommunityId(from url: URL) -> String? {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)

        if url.scheme == "torpille" {
            if url.host == "join" || url.path == "/join" {
                return components?.queryItems?.first(where: { $0.name == "cid" })?.value
            }
        }

        if let host = url.host,
           url.scheme == "https",
           host == "torpille-38783.web.app",
           ["/join", "/join.html"].contains(url.path) {
            return components?.queryItems?.first(where: { $0.name == "cid" })?.value
        }

        return nil
    }
}

@MainActor
final class AuthViewModel: ObservableObject {
    var currentUID: String { authRepository.currentUID }
    @Published var email = ""
    @Published var password = ""
    @Published var passwordConfirmation = ""
    @Published var isLoading = false
    @Published var error: String?
    @Published var infoMessage: String?
    /// Attestation « 18 ans ou plus », demandée une seule fois, à l’inscription.
    @Published var confirmsAdult = false
    private let authRepository: AuthSessionManaging
    private let languageService: AppLanguageService

    private let operationTimeout: TimeInterval
    private var operationID = 0
    private var operationTask: Task<Void, Never>?
    private var timeoutTask: Task<Void, Never>?

    init(authRepository: AuthSessionManaging, languageService: AppLanguageService, operationTimeout: TimeInterval = 25) {
        self.authRepository = authRepository
        self.languageService = languageService
        self.operationTimeout = operationTimeout
    }

    func signIn(hasAcceptedRequiredDocuments: Bool, onSuccess: @escaping () async throws -> Void) {
        guard !isLoading else { return }
        guard let cleanEmail = validatedEmail() else { return }
        let cleanPassword = password
        guard !cleanPassword.isEmpty else {
            error = "Renseigne ton mot de passe."
            return
        }

        run(onSuccess: onSuccess) {
            try await self.authRepository.signIn(email: cleanEmail, password: cleanPassword)
        }
    }

    func completeSignIn(onSuccess: @escaping () async throws -> Void) {
        run(onSuccess: onSuccess) { }
    }

    func signUp(hasAcceptedRequiredDocuments: Bool, onSuccess: @escaping () async throws -> Void) {
        guard !isLoading else { return }
        guard hasAcceptedRequiredDocuments && DeviceLegalAcceptance.hasAcceptedCurrentVersion else {
            error = languageService.phrase("Lis et accepte les règles EULA et la politique de confidentialité avant de continuer.")
            return
        }
        guard confirmsAdult else {
            error = languageService.phrase("Confirme que tu as 18 ans ou plus pour créer un compte.")
            return
        }
        guard let cleanEmail = validatedEmail() else { return }
        let cleanPassword = password
        guard cleanPassword.count >= 6 else {
            error = "Choisis un mot de passe d'au moins 6 caractères."
            return
        }
        let cleanPasswordConfirmation = passwordConfirmation
        guard cleanPassword == cleanPasswordConfirmation else {
            error = languageService.text(.authPasswordsMismatch)
            return
        }

        run(onSuccess: onSuccess) {
            do {
                try await self.authRepository.signUp(email: cleanEmail, password: cleanPassword)
            } catch {
                let authError = error as NSError
                guard authError.domain == AuthErrorDomain,
                      authError.code == AuthErrorCode.emailAlreadyInUse.rawValue else { throw error }
                try await self.authRepository.signIn(email: cleanEmail, password: cleanPassword)
            }
            DeviceLegalAcceptance.bindToCurrentAccount()
            AdultConfirmation.record(uid: self.authRepository.currentUID)
            do {
                try Task.checkCancellation()
                if !self.authRepository.isCurrentUserEmailVerified {
                    self.authRepository.setLanguageCode(self.languageService.firebaseAuthLanguageCode)
                    try await self.authRepository.sendEmailVerification()
                    try Task.checkCancellation()
                }
            } catch {
                try? self.authRepository.signOut()
                throw error
            }
        }
    }

    func checkEmailVerification(showUnverifiedMessage: Bool = true, refreshToken: @escaping () async throws -> Void, onVerified: @escaping () async throws -> Void) {
        run(onSuccess: {}) {
            try await self.authRepository.reloadCurrentUser()
            try Task.checkCancellation()
            guard self.authRepository.isCurrentUserEmailVerified else {
                if showUnverifiedMessage {
                    self.infoMessage = self.languageService.phrase("L’adresse n’est pas encore vérifiée.")
                }
                return
            }
            try await refreshToken()
            try Task.checkCancellation()
            try await onVerified()
        }
    }

    func resendVerificationEmail() {
        run(onSuccess: {}) {
            self.authRepository.setLanguageCode(self.languageService.firebaseAuthLanguageCode)
            try await self.authRepository.sendEmailVerification()
            try Task.checkCancellation()
            self.infoMessage = self.languageService.phrase("E-mail de vérification envoyé.")
        }
    }

    func changeAccount(onSignedOut: () -> Void) {
        guard !isLoading else { return }
        do {
            try authRepository.signOut()
            onSignedOut()
        } catch {
            self.error = userErrorMessage(error)
        }
    }

    func resetPassword() {
        guard !isLoading else { return }
        guard let cleanEmail = validatedEmail(emptyMessage: languageService.localizedResetPasswordPrompt()) else { return }

        run(onSuccess: {}) {
            self.authRepository.setLanguageCode(self.languageService.firebaseAuthLanguageCode)
            try await self.authRepository.sendPasswordReset(email: cleanEmail)
            try Task.checkCancellation()
            self.infoMessage = self.languageService.localizedResetPasswordInfo(for: cleanEmail)
        }
    }

    private func normalizedEmail() -> String {
        email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .lowercased()
    }

    private func validatedEmail(emptyMessage: String = "Renseigne ton email.") -> String? {
        let cleanEmail = normalizedEmail()
        email = cleanEmail

        guard !cleanEmail.isEmpty else {
            error = emptyMessage
            return nil
        }

        guard cleanEmail.contains("@"),
              cleanEmail.contains("."),
              cleanEmail.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil else {
            error = "Adresse email invalide. Vérifie le format, par exemple nom@example.com."
            return nil
        }

        error = nil
        return cleanEmail
    }

    private func run(onSuccess: @escaping () async throws -> Void, _ block: @escaping () async throws -> Void) {
        guard !isLoading else { return }
        error = nil
        infoMessage = nil
        isLoading = true
        operationID += 1
        let id = operationID

        // Use an independent watchdog: Firebase continuations are not always
        // cancellation-aware, so a structured task-group timeout could hang too.
        timeoutTask = Task { [weak self, operationTimeout] in
            do { try await Task.sleep(nanoseconds: UInt64(max(operationTimeout, 0.001) * 1_000_000_000)) }
            catch { return }
            guard let self, self.operationID == id, self.isLoading else { return }
            self.operationID += 1
            self.operationTask?.cancel()
            self.operationTask = nil
            self.isLoading = false
            self.error = self.languageService.phrase("La connexion prend trop de temps. Vérifie ta connexion Internet puis réessaie.")
        }
        operationTask = Task { [weak self] in
            guard let self else { return }
            defer {
                if self.operationID == id {
                    self.timeoutTask?.cancel()
                    self.timeoutTask = nil
                    self.operationTask = nil
                    self.isLoading = false
                }
            }
            do {
                try await block()
                guard self.operationID == id, !Task.isCancelled else { return }
                try await onSuccess()
            } catch {
                guard self.operationID == id, !Task.isCancelled else { return }
                self.error = userErrorMessage(error)
            }
        }
    }
}

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var pseudo = ""
    @Published var birthDate: Date?
    @Published var sex: ProfileSex?
    @Published var city = ""
    @Published var bio = ""
    @Published var isSaving = false
    @Published var error: String?
    @Published var selectedPhotoData: Data?
    @Published var selectedProfileIcon = "🎯"
    @Published private(set) var isDeletingAccount = false
    @Published private(set) var acceptsEULA = false
    @Published private(set) var acceptsPrivacyPolicy = false
    
    private let repo: UserRepository
    private let authRepository: AuthRepository

    var email: String {
        authRepository.currentEmail
    }

    init(repo: UserRepository, authRepository: AuthRepository) {
        self.repo = repo
        self.authRepository = authRepository
        acceptsEULA = DeviceLegalAcceptance.hasAcceptedCurrentVersion
        acceptsPrivacyPolicy = DeviceLegalAcceptance.hasAcceptedCurrentVersion
    }

    func loadExistingProfile() async {
        guard let profile = try? await repo.getMeOrThrow() else { return }
        firstName = profile.firstName
        lastName = profile.lastName
        pseudo = profile.pseudo
        birthDate = profile.birthDate?.dateValue()
        sex = profile.sex
        city = profile.city ?? ""
        bio = profile.bio ?? ""
        selectedProfileIcon = profile.profileIcon ?? selectedProfileIcon
        acceptsEULA = DeviceLegalAcceptance.hasAcceptedCurrentVersion
        acceptsPrivacyPolicy = DeviceLegalAcceptance.hasAcceptedCurrentVersion
    }

    var acceptsRequiredDocuments: Bool { acceptsEULA && acceptsPrivacyPolicy && DeviceLegalAcceptance.hasAcceptedCurrentVersion }

    func acceptEULA() { acceptsEULA = true }


    /// À la création du compte, seul le pseudo est demandé (22/11/2026).
    /// Les autres informations s’ajoutent ensuite, si on le souhaite, depuis le profil.
    var canSubmitProfile: Bool {
        !pseudo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (selectedPhotoData != nil || !selectedProfileIcon.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && acceptsRequiredDocuments
    }

    func save(onDone: @escaping () -> Void) {
        error = nil
        guard canSubmitProfile else {
            showCompletionRequirement()
            return
        }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await repo.updateProfile(
                    firstName: firstName,
                    lastName: lastName,
                    pseudo: pseudo,
                    birthDate: birthDate,
                    sex: sex,
                    city: city,
                    bio: bio,
                    imageData: selectedPhotoData,
                    profileIcon: selectedPhotoData == nil ? selectedProfileIcon : nil,
                    acceptsTerms: acceptsRequiredDocuments
                )
                let me = try await repo.getMeOrThrow()
                guard me.hasRequiredIdentity else {
                    throw TorpilleError.missingData("Le profil a été enregistré mais reste incomplet.")
                }
                onDone()
            } catch {
                let nsError = error as NSError
                if case TorpilleError.pseudoAlreadyUsed = error {
                    self.error = TorpilleError.pseudoAlreadyUsed.localizedDescription
                } else if nsError.domain == FirestoreErrorDomain,
                   nsError.code == FirestoreErrorCode.permissionDenied.rawValue {
                    self.error = "Impossible d’enregistrer ton profil pour le moment. Réessaie plus tard."
                } else {
                    self.error = userErrorMessage(error)
                }
            }
        }
    }

    func showCompletionRequirement() {
        error = "Choisis un pseudo, puis accepte les règles EULA et la politique de confidentialité avant de continuer."
    }

    func cancelSetup(onDone: @escaping () -> Void) {
        do {
            try authRepository.signOut()
            onDone()
        } catch {
            self.error = userErrorMessage(error)
        }
    }

    func deleteIncompleteAccount(onDone: @escaping () -> Void) {
        guard !isDeletingAccount else { return }
        error = nil
        isDeletingAccount = true

        Task {
            defer { isDeletingAccount = false }
            do {
                try await authRepository.reloadCurrentUser()
                try await authRepository.refreshIDToken()
                do {
                    try await repo.deleteCurrentAccountServerSide()
                } catch {
                    // A verified account that has not completed onboarding owns
                    // little or no Firestore data. If an older backend revision
                    // fails its cleanup, still remove Firebase Auth so the email
                    // is released and a future signup must verify it again.
                    try await authRepository.deleteCurrentUser()
                }
                try? authRepository.signOut()
                onDone()
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }
}

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var isLoadingProfile = true
    @Published var isLoadingCommunities = true
    @Published var me: UserProfile?
    @Published var communities: [Community] = []
    @Published var error: String?
    @Published var infoMessage: String?
    @Published var profileSaveMessage: String?
    @Published var profileSaveSucceeded = false
    @Published var isDeletingAccount = false
    @Published private(set) var isResettingPassword = false
    @Published var blockedUsers: [BlockedUser] = []
    @Published var friends: [PublicFriend] = []
    @Published var friendSearchResults: [UserProfile] = []
    @Published var isSearchingFriends = false
    @Published var selectedPublicProfile: UserProfile?

    private let authRepository: AuthRepository
    private let userRepository: UserRepository
    private let communityRepository: CommunityRepository
    private let languageService: AppLanguageService
    private var meRegistration: ListenerRegistration?
    private var communitiesRegistration: ListenerRegistration?
    private var blockedUsersRegistration: ListenerRegistration?
    private var friendsRegistration: ListenerRegistration?

    init(authRepository: AuthRepository, userRepository: UserRepository, communityRepository: CommunityRepository, languageService: AppLanguageService) {
        self.authRepository = authRepository
        self.userRepository = userRepository
        self.communityRepository = communityRepository
        self.languageService = languageService
    }

    var email: String {
        authRepository.currentEmail
    }

    var pinnedCommunityIds: [String] {
        Array((me?.pinnedCommunityIds ?? []).prefix(3))
    }

    var pinnedCommunities: [Community] {
        HomeCommunityPresentation.pinnedCommunities(from: communities, pinnedCommunityIds: pinnedCommunityIds)
    }

    var latestCommunity: Community? {
        communities.first
    }

    var homeCommunities: [Community] {
        HomeCommunityPresentation.homeCommunities(
            from: communities,
            pinnedCommunityIds: pinnedCommunityIds
        )
    }

    var orderedCommunities: [Community] {
        HomeCommunityPresentation.orderedCommunities(
            from: communities,
            pinnedCommunityIds: pinnedCommunityIds
        )
    }

    func start() {
        guard meRegistration == nil else { return }

        meRegistration = userRepository.observeMe { [weak self] profile in
            DispatchQueue.main.async {
                self?.me = profile
                self?.isLoadingProfile = false
            }
        }
        communitiesRegistration = communityRepository.observeCommunitiesForMe(onPartial: { [weak self] values in
            DispatchQueue.main.async {
                guard self?.isLoadingCommunities == true else { return }
                self?.communities = values
            }
        }, handler: { [weak self] values in
            DispatchQueue.main.async {
                self?.communities = values
                self?.isLoadingCommunities = false
            }
        })
        blockedUsersRegistration = communityRepository.observeBlockedUsers { [weak self] values in
            DispatchQueue.main.async { self?.blockedUsers = values }
        }
        friendsRegistration = userRepository.observeFriends { [weak self] values in
            DispatchQueue.main.async { self?.friends = values }
        }

        Task {
            do {
                let communityIds = try await communityRepository.myCommunityIds()
                if communityIds.isEmpty {
                    try await communityRepository.syncMyTotalXP()
                } else {
                    for communityId in communityIds {
                        try await communityRepository.syncXPState(communityId: communityId)
                    }
                }
            } catch {
                print("⚠️ HomeViewModel.start non-blocking sync error:", userErrorMessage(error))
            }
        }
    }

    func saveProfile(firstName: String, lastName: String, pseudo: String, birthDate: Date?, sex: ProfileSex?, city: String, bio: String, imageData: Data?, profileIcon: String?, acceptsTerms: Bool) async -> Bool {
        error = nil
        infoMessage = nil
        profileSaveMessage = nil
        profileSaveSucceeded = false
        do {
            try await userRepository.updateProfile(
                firstName: firstName,
                lastName: lastName,
                pseudo: pseudo,
                birthDate: birthDate,
                sex: sex,
                city: city,
                bio: bio,
                imageData: imageData,
                profileIcon: profileIcon,
                acceptsTerms: acceptsTerms
            )
            let refreshedProfile = try await userRepository.getMeOrThrow()
            guard refreshedProfile.hasRequiredIdentity else {
                throw TorpilleError.missingData(
                    "Profil encore incomplet : \(refreshedProfile.missingRequiredProfileFields.joined(separator: ", "))."
                )
            }
            infoMessage = "Profil mis à jour."
            profileSaveMessage = "Profil mis à jour."
            profileSaveSucceeded = true
            return true
        } catch {
            let nsError = error as NSError
            if nsError.domain == "UserRepository" && nsError.code == 409 {
                self.error = "Ce pseudo est déjà utilisé."
            } else {
                self.error = userErrorMessage(error)
            }
            profileSaveMessage = self.error
            profileSaveSucceeded = false
            return false
        }
    }

    func savePublicSettings(languageCode: String?, isLanguagePublic: Bool, isLeaderboardPublic: Bool) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await userRepository.updatePublicProfileSettings(
                    languageCode: languageCode,
                    isLanguagePublic: isLanguagePublic,
                    isLeaderboardPublic: isLeaderboardPublic
                )
                infoMessage = "Préférences publiques enregistrées."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func searchFriends(query: String) {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else {
            friendSearchResults = []
            return
        }
        isSearchingFriends = true
        Task {
            defer { isSearchingFriends = false }
            do {
                friendSearchResults = try await userRepository.searchUsersByPseudo(clean)
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func sendFriendRequest(to profile: UserProfile) {
        Task {
            _ = await sendFriendRequestAndWait(to: profile)
        }
    }

    func sendFriendRequestAndWait(to profile: UserProfile) async -> Bool {
        error = nil
        infoMessage = nil
        do {
            try await userRepository.sendFriendRequest(to: profile)
            infoMessage = "Demande d'ami envoyée à @\(profile.pseudo)."
            return true
        } catch {
            self.error = userErrorMessage(error)
            return false
        }
    }

    func removeFriendAndWait(_ friend: PublicFriend) async -> Bool {
        error = nil
        infoMessage = nil
        do {
            try await userRepository.removeFriend(friend)
            infoMessage = "@\(friend.pseudo) a été retiré de tes amis."
            return true
        } catch {
            self.error = userErrorMessage(error)
            return false
        }
    }

    func openPublicProfile(for friend: PublicFriend) {
        error = nil
        Task {
            do {
                selectedPublicProfile = try await communityRepository.publicUserProfile(uid: friend.uid)
            } catch {
                selectedPublicProfile = UserProfile(
                    uid: friend.uid,
                    email: "",
                    pseudo: friend.pseudo,
                    pseudoKey: "",
                    photoUrl: friend.photoUrl,
                    profileIcon: friend.profileIcon,
                    communityIds: [],
                    pinnedCommunityIds: [],
                    communityXP: [:],
                    xpTotal: 0,
                    fcmToken: nil,
                    termsAcceptedAt: nil,
                    moderationRulesAcceptedAt: nil,
                    updatedAt: nil
                )
            }
        }
    }

    func resetPassword() {
        guard !isResettingPassword else { return }
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty else {
            error = languageService.localizedResetPasswordPrompt()
            return
        }

        error = nil
        infoMessage = nil
        isResettingPassword = true
        Task {
            defer { isResettingPassword = false }
            do {
                authRepository.setLanguageCode(languageService.firebaseAuthLanguageCode)
                try await authRepository.sendPasswordReset(email: cleanEmail)
                infoMessage = languageService.localizedResetPasswordInfo(for: cleanEmail)
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func signOut(onDone: @escaping () -> Void) {
        do {
            try authRepository.signOut()
            onDone()
        } catch {
            self.error = userErrorMessage(error)
        }
    }

    func deleteAccount(onDone: @escaping () -> Void) {
        guard !isDeletingAccount else { return }

        error = nil
        infoMessage = nil
        isDeletingAccount = true

        Task {
            defer { isDeletingAccount = false }

            do {
                try await authRepository.reloadCurrentUser()
                try await authRepository.refreshIDToken()
                try await userRepository.deleteCurrentAccountServerSide()

                // La Cloud Function vient de supprimer l'utilisateur Firebase Auth.
                // La déconnexion locale reste nécessaire, mais elle ne doit pas empêcher
                // le retour à l'écran initial si Firebase considère déjà la session invalide.
                try? authRepository.signOut()
                onDone()
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func unblockUser(_ blockedUser: BlockedUser) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await communityRepository.unblockUser(blockedUser.id)
                infoMessage = "@\(blockedUser.pseudo) a été débloqué."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func togglePinnedCommunity(_ community: Community) {
        error = nil
        infoMessage = nil

        let communityId = community.stableId
        let currentlyPinned = pinnedCommunityIds

        if currentlyPinned.contains(communityId) {
            let updatedIds = currentlyPinned.filter { $0 != communityId }
            Task {
                do {
                    try await userRepository.updatePinnedCommunities(updatedIds)
                    infoMessage = "Communauté retirée de l’accueil."
                } catch {
                    self.error = userErrorMessage(error)
                }
            }
            return
        }

        guard currentlyPinned.count < 3 else {
            error = "Tu peux épingler jusqu’à 3 communautés."
            return
        }

        Task {
            do {
                try await userRepository.updatePinnedCommunities(currentlyPinned + [communityId])
                infoMessage = "Communauté épinglée dans l’accueil."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func isPinned(_ community: Community) -> Bool {
        pinnedCommunityIds.contains(community.stableId)
    }

    deinit {
        meRegistration?.remove()
        communitiesRegistration?.remove()
        blockedUsersRegistration?.remove()
        friendsRegistration?.remove()
    }
}

enum HomeCommunityPresentation {
    static func pinnedCommunities(from communities: [Community], pinnedCommunityIds: [String]) -> [Community] {
        let communitiesById = Dictionary(uniqueKeysWithValues: communities.map { ($0.stableId, $0) })
        return Array(pinnedCommunityIds.prefix(3)).compactMap { communitiesById[$0] }
    }

    static func homeCommunities(from communities: [Community], pinnedCommunityIds: [String]) -> [Community] {
        let pinned = pinnedCommunities(from: communities, pinnedCommunityIds: pinnedCommunityIds)
        if pinned.isEmpty {
            return communities.first.map { [$0] } ?? []
        }
        return pinned
    }

    static func orderedCommunities(from communities: [Community], pinnedCommunityIds: [String]) -> [Community] {
        let pinned = pinnedCommunities(from: communities, pinnedCommunityIds: pinnedCommunityIds)
        let pinnedIds = Set(pinned.map(\.stableId))
        let others = communities.filter { pinnedIds.contains($0.stableId) == false }
        return pinned + others
    }
}

enum LeaderboardXP {
    static func displayedXP(for player: UserProfile, selectedCommunityIds: Set<String>) -> Int64 {
        guard !selectedCommunityIds.isEmpty else { return player.effectiveTotalXP }
        return selectedCommunityIds.reduce(into: Int64(0)) { partial, communityId in
            partial += player.communityXP[communityId] ?? 0
        }
    }
}

@MainActor
final class GlobalLeaderboardViewModel: ObservableObject {
    @Published var players: [UserProfile] = []
    /// Top 10 et mon rang, calculés par le serveur (01/12/2026). Personne ne
    /// reçoit plus le classement complet de tous les joueurs.
    @Published var leaderboard = GlobalLeaderboardResult()
    @Published var isLoading = false
    @Published var loadError: String?
    private var loadTask: Task<Void, Never>?
    @Published var availableCommunities: [Community] = []
    @Published var selectedCommunityIds: Set<String> = []
    @Published var currentUserId: String?
    @Published var selectedPublicProfile: UserProfile?

    private let repo: UserRepository
    private let authRepository: AuthRepository
    private let communityRepository: CommunityRepository
    private var leaderboardRegistration: ListenerRegistration?
    private var communitiesRegistration: ListenerRegistration?
    private var allPlayers: [UserProfile] = []
    /// XP en direct lu dans les communautés de l'utilisateur :
    /// [communityId: [uid: xpInCommunity]]. Plus à jour que la copie stockée
    /// dans les profils, qui n'est rafraîchie que par le serveur ou le joueur.
    private var liveXPByCommunity: [String: [String: Int64]] = [:]
    private var memberRegistrations: [String: ListenerRegistration] = [:]

    init(repo: UserRepository, authRepository: AuthRepository, communityRepository: CommunityRepository) {
        self.repo = repo
        self.authRepository = authRepository
        self.communityRepository = communityRepository
        self.currentUserId = authRepository.currentUID
    }

    var hasActiveCommunityFilter: Bool {
        !selectedCommunityIds.isEmpty
    }

    var filterDescription: String {
        guard hasActiveCommunityFilter else {
            return "Tous les utilisateurs de l'app"
        }

        let names = availableCommunities
            .filter { selectedCommunityIds.contains($0.stableId) }
            .map(\.name)
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

        guard !names.isEmpty else {
            return "Communautés sélectionnées"
        }

        return names.joined(separator: ", ")
    }

    func start() {
        communitiesRegistration?.remove()
        currentUserId = authRepository.currentUID

        communitiesRegistration = communityRepository.observeCommunitiesForMe { [weak self] values in
            DispatchQueue.main.async {
                guard let self else { return }
                self.availableCommunities = values
                let validIds = Set(values.map(\.stableId))
                let filtered = self.selectedCommunityIds.intersection(validIds)
                if filtered != self.selectedCommunityIds {
                    self.selectedCommunityIds = filtered
                    self.reload()
                }
            }
        }

        Task {
            do {
                let communityIds = try await communityRepository.myCommunityIds()
                if communityIds.isEmpty {
                    try await communityRepository.syncMyTotalXP()
                } else {
                    for communityId in communityIds {
                        try await communityRepository.syncXPState(communityId: communityId)
                    }
                }
            } catch {
                print(userErrorMessage(error))
            }
            reload()
        }
        reload()
    }

    /// Recharge le top 10 et mon rang depuis le serveur.
    func reload() {
        loadTask?.cancel()
        let filters = Array(selectedCommunityIds).sorted()
        isLoading = true
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await self.repo.fetchGlobalLeaderboard(communityIds: filters)
                guard !Task.isCancelled else { return }
                self.leaderboard = result
                self.players = result.top.map(Self.profile(from:))
                self.loadError = nil
            } catch {
                guard !Task.isCancelled else { return }
                self.loadError = userErrorMessage(error)
            }
            self.isLoading = false
        }
    }

    func toggleCommunity(_ communityId: String) {
        if selectedCommunityIds.contains(communityId) {
            selectedCommunityIds.remove(communityId)
        } else {
            selectedCommunityIds.insert(communityId)
        }
        reload()
    }

    func clearCommunityFilters() {
        selectedCommunityIds.removeAll()
        reload()
    }

    func rank(of player: UserProfile) -> Int {
        leaderboard.top.first { $0.uid == player.uid }?.rank ?? 0
    }

    nonisolated static func profile(from entry: GlobalLeaderboardEntry) -> UserProfile {
        UserProfile(
            uid: entry.uid,
            email: "",
            pseudo: entry.pseudo,
            pseudoKey: "",
            photoUrl: entry.photoUrl,
            profileIcon: entry.profileIcon,
            communityIds: [],
            pinnedCommunityIds: [],
            communityXP: [:],
            xpTotal: entry.xp,
            fcmToken: nil,
            termsAcceptedAt: nil,
            moderationRulesAcceptedAt: nil,
            updatedAt: nil
        )
    }

    /// Remplace, pour les communautés suivies en direct, l'XP stocké dans les
    /// profils par l'XP réel des membres (ajoute l'appartenance si elle manque).
    nonisolated static func applyingLiveXP(_ liveXPByCommunity: [String: [String: Int64]], to profiles: [UserProfile]) -> [UserProfile] {
        guard !liveXPByCommunity.isEmpty else { return profiles }
        return profiles.map { profile in
            var updated = profile
            for (communityId, xpByUser) in liveXPByCommunity {
                if let xp = xpByUser[profile.uid] {
                    updated.communityXP[communityId] = xp
                    if !updated.communityIds.contains(communityId) {
                        updated.communityIds.append(communityId)
                    }
                }
            }
            return updated
        }
    }

    /// Classement affiché : profils avec pseudo, joueurs ayant choisi d'apparaître
    /// (toujours l'utilisateur courant), filtrés par communauté si besoin, triés par XP.
    nonisolated static func rankedPlayers(_ profiles: [UserProfile], selectedCommunityIds: Set<String>, currentUserId: String?) -> [UserProfile] {
        profiles
            .filter { !$0.pseudo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .filter { $0.isLeaderboardPublic || $0.uid == currentUserId }
            .filter { selectedCommunityIds.isEmpty || !selectedCommunityIds.isDisjoint(with: Set($0.communityIds)) }
            .sorted { lhs, rhs in
                let lhsXP = LeaderboardXP.displayedXP(for: lhs, selectedCommunityIds: selectedCommunityIds)
                let rhsXP = LeaderboardXP.displayedXP(for: rhs, selectedCommunityIds: selectedCommunityIds)
                if lhsXP != rhsXP { return lhsXP > rhsXP }
                let nameOrder = lhs.pseudo.localizedCaseInsensitiveCompare(rhs.pseudo)
                if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
                return lhs.uid < rhs.uid
            }
    }

    func displayedXP(for player: UserProfile) -> Int64 {
        leaderboard.top.first { $0.uid == player.uid }?.xp ?? player.xpTotal
    }

    func openPublicProfile(_ player: UserProfile) {
        Task {
            selectedPublicProfile = (try? await communityRepository.publicUserProfile(uid: player.uid)) ?? player
        }
    }

    deinit {
        loadTask?.cancel()
        leaderboardRegistration?.remove()
        communitiesRegistration?.remove()
        memberRegistrations.values.forEach { $0.remove() }
    }
}

@MainActor
final class CreateCommunityViewModel: ObservableObject {
    @Published var name = ""
    @Published var responseHours = 1
    @Published var responseMinutes = 0
    @Published var isPublic = true
    @Published var isLoading = false
    @Published var error: String?

    private let repo: CommunityRepository
    private let userRepo: UserRepository

    init(repo: CommunityRepository, userRepo: UserRepository) {
        self.repo = repo
        self.userRepo = userRepo
    }

    func create(onCreated: @escaping (String) -> Void) {
        error = nil
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                let response = Int64((responseHours * 3600) + (responseMinutes * 60))
                guard response > 0 else {
                    throw TorpilleError.invalidResponseTime
                }
                let me = try await userRepo.getMeOrThrow()
                let id = try await repo.createCommunity(name: name, isPublic: isPublic, responseTimeSeconds: response, me: me)
                self.error = nil
                onCreated(id)
            } catch {
                if let torpilleError = error as? TorpilleError,
                   case .missingData(let message) = torpilleError {
                    self.error = message
                } else if isMissingProfileError(error) {
                    self.error = "Ton profil n'existe plus ou n'est pas encore terminé. Ouvre l'écran Profil et complète les informations obligatoires, puis réessaie."
                } else {
                    self.error = userErrorMessage(error)
                }
            }
        }
    }
}

@MainActor
final class JoinCommunityViewModel: ObservableObject {
    @Published var loading = false
    @Published var error: String?
    @Published var infoMessage: String?

    private let repo: CommunityRepository
    private let userRepo: UserRepository

    init(repo: CommunityRepository, userRepo: UserRepository) {
        self.repo = repo
        self.userRepo = userRepo
    }

    func join(_ communityId: String, onJoined: @escaping () -> Void) async {
        loading = true
        error = nil
        defer { loading = false }

        do {
            let me = try await userRepo.getMeOrThrow()
            let outcome = try await repo.joinCommunity(communityId: communityId, me: me)
            switch outcome {
            case .joined:
                onJoined()
            case .requestPending:
                infoMessage = "Ta demande a été envoyée à l'administrateur. Tu recevras une notification après sa décision."
            }
        } catch {
            if isMissingProfileError(error) {
                self.error = "Ton profil n'existe plus ou n'est pas encore terminé. Ouvre l'écran Profil, enregistre ton pseudo, puis réessaie."
            } else {
                self.error = userErrorMessage(error)
            }
        }
    }
}

@MainActor
final class CommunityInfoViewModel: ObservableObject {
    @Published var community: Community?
    @Published var members: [Member] = []
    @Published var friends: [PublicFriend] = []
    @Published var savedMessageCount = 0
    @Published var responseHours = 1
    @Published var responseMinutes = 0
    @Published var isPublic = true
    @Published var eliminationMode = false
    @Published var rankingSchedule = RankingSchedule()
    @Published var rawAllowlist = ""
    @Published var error: String?
    @Published var infoMessage: String?
    @Published var selectedPublicProfile: UserProfile?
    @Published var hiddenMemberIds: Set<String> = []
    @Published var pendingJoinRequests: [CommunityJoinRequest] = []
    @Published var isDeletingCommunity = false

    private let repo: CommunityRepository
    private let userRepo: UserRepository
    private var communityRegistration: ListenerRegistration?
    private var membersRegistration: ListenerRegistration?
    private var savedMessagesRegistration: ListenerRegistration?
    private var friendsRegistration: ListenerRegistration?
    private var hiddenMembersRegistration: ListenerRegistration?
    private var joinRequestsRegistration: ListenerRegistration?

    init(repo: CommunityRepository, userRepo: UserRepository) {
        self.repo = repo
        self.userRepo = userRepo
    }

    func start(communityId: String) {
        communityRegistration?.remove()
        membersRegistration?.remove()
        savedMessagesRegistration?.remove()
        hiddenMembersRegistration?.remove()
        joinRequestsRegistration?.remove()
        hiddenMemberIds = []

        communityRegistration = repo.observeCommunity(communityId) { [weak self] value in
            DispatchQueue.main.async {
                self?.community = value
                self?.isPublic = value?.isPublic ?? true
                self?.eliminationMode = value?.eliminationMode == true
                self?.rankingSchedule = value?.rankingSchedule ?? RankingSchedule()
                let components = splitResponseTime(value?.responseTimeSeconds ?? 3600)
                self?.responseHours = components.hours
                self?.responseMinutes = components.minutes
                self?.joinRequestsRegistration?.remove()
                self?.joinRequestsRegistration = nil
                if value?.adminUid == self?.repo.currentUID {
                    self?.joinRequestsRegistration = self?.repo.observePendingJoinRequests(communityId: communityId) { [weak self] values in
                        DispatchQueue.main.async { self?.pendingJoinRequests = values }
                    }
                } else {
                    self?.pendingJoinRequests = []
                }
            }
        }

        membersRegistration = repo.observeDiscussionParticipants(communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.members = values
            }
        }

        savedMessagesRegistration = repo.observeSavedMessages(communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.savedMessageCount = values.count
            }
        }

        hiddenMembersRegistration = repo.observeHiddenMemberIds(communityId: communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.hiddenMemberIds = values
            }
        }

        friendsRegistration = userRepo.observeFriends { [weak self] values in
            DispatchQueue.main.async {
                self?.friends = values
            }
        }

    }

    func resolveJoinRequest(_ request: CommunityJoinRequest, accept: Bool) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.resolveJoinRequest(request, accept: accept)
                infoMessage = accept
                    ? "@\(request.requesterPseudo) a rejoint la communauté."
                    : "La demande de @\(request.requesterPseudo) a été refusée."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func saveSettings(communityId: String) {
        error = nil
        infoMessage = nil
        Task {
            do {
                let response = Int64((responseHours * 3600) + (responseMinutes * 60))
                guard response > 0 else {
                    throw TorpilleError.invalidResponseTime
                }
                try await repo.updateCommunitySettings(communityId: communityId, isPublic: isPublic, responseTimeSeconds: response, eliminationMode: eliminationMode, rankingSchedule: rankingSchedule)
                infoMessage = "Parametres enregistres."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func deleteCommunity(communityId: String, onDeleted: @escaping () -> Void) {
        guard !isDeletingCommunity else { return }
        error = nil
        infoMessage = nil
        isDeletingCommunity = true
        Task {
            defer { isDeletingCommunity = false }
            do {
                try await repo.deleteCommunityPermanently(communityId: communityId)
                onDeleted()
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    var canModerateMembers: Bool {
        guard let community else { return false }
        return community.adminUid == repo.currentUID
    }

    func removeMember(communityId: String, member: Member) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.removeMember(communityId: communityId, memberUid: member.uid)
                infoMessage = "@\(member.displayName) a ete retire de la communaute."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func banMember(communityId: String, member: Member) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.banMember(communityId: communityId, member: member)
                infoMessage = "@\(member.displayName) a ete banni."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func hideContentFromMember(communityId: String, member: Member) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.hideMemberContent(communityId: communityId, member: member)
                infoMessage = "Les contenus de @\(member.displayName) sont masqués dans cette communauté."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func showContentFromMember(communityId: String, member: Member) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.showMemberContent(communityId: communityId, memberUid: member.uid)
                infoMessage = "Les contenus de @\(member.displayName) sont réaffichés dans cette communauté."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func isContentHidden(for member: Member) -> Bool {
        hiddenMemberIds.contains(member.uid)
    }

    func blockMember(_ member: Member) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.blockUser(member)
                infoMessage = "@\(member.displayName) a été bloqué."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func reportMember(communityId: String, member: Member, reason: ReportReason, details: String) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.reportContent(
                    communityId: communityId,
                    contentId: member.uid,
                    contentType: .profile,
                    authorUid: member.uid,
                    authorPseudo: member.displayName,
                    reason: reason,
                    details: details
                )
                infoMessage = "Signalement envoyé. Une confirmation te sera transmise."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func sendFriendRequest(to member: Member) {
        error = nil
        infoMessage = nil
        Task {
            do {
                let profile = try await repo.publicUserProfile(uid: member.uid)
                try await userRepo.sendFriendRequest(to: profile)
                infoMessage = "Demande d'ami envoyée à @\(profile.pseudo)."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func isFriend(_ member: Member) -> Bool {
        friends.contains { $0.uid == member.uid }
    }

    func openPublicProfile(for member: Member) {
        error = nil
        Task {
            do {
                selectedPublicProfile = try await repo.publicUserProfile(uid: member.uid)
            } catch {
                selectedPublicProfile = UserProfile(
                    uid: member.uid,
                    email: "",
                    pseudo: member.displayName,
                    pseudoKey: "",
                    photoUrl: member.photoUrl,
                    profileIcon: member.profileIcon,
                    communityIds: [],
                    pinnedCommunityIds: [],
                    communityXP: [:],
                    xpTotal: member.xpInCommunity,
                    fcmToken: nil,
                    termsAcceptedAt: nil,
                    moderationRulesAcceptedAt: nil,
                    updatedAt: nil
                )
            }
        }
    }

    deinit {
        communityRegistration?.remove()
        membersRegistration?.remove()
        savedMessagesRegistration?.remove()
        friendsRegistration?.remove()
        hiddenMembersRegistration?.remove()
    }
}

/// Owns the recorded response until the server confirms its discussion message.
@MainActor
final class TorpilleResponseDraft: ObservableObject {
    @Published private(set) var fileURL: URL?
    @Published private(set) var pendingTorpilleId: String?
    @Published private(set) var isSending = false

    @discardableResult
    func record(_ url: URL, pendingTorpilleId: String) -> Bool {
        guard !isSending, !pendingTorpilleId.isEmpty,
              FileManager.default.fileExists(atPath: url.path) else { return false }
        if let oldURL = fileURL, oldURL != url {
            try? FileManager.default.removeItem(at: oldURL)
        }
        fileURL = url
        self.pendingTorpilleId = pendingTorpilleId
        return true
    }

    func send(using sender: (URL, String) async -> Bool) async -> Bool {
        guard !isSending, let fileURL, let pendingTorpilleId else { return false }
        isSending = true
        defer { isSending = false }
        guard await sender(fileURL, pendingTorpilleId) else { return false }
        try? FileManager.default.removeItem(at: fileURL)
        self.fileURL = nil
        self.pendingTorpilleId = nil
        return true
    }
}

@MainActor
final class CommunityViewModel: ObservableObject {
    @Published private(set) var notificationFocusedMessageId: String?
    @Published var isLoadingMessages = true
    @Published var community: Community?
    @Published var messages: [Message] = []
    @Published var members: [Member] = []
    @Published var torpilleTargetMembers: [Member] = []
    @Published var myMember: Member?
    @Published var me: UserProfile?
    @Published private(set) var unseenTorpilles: [Torpille] = []
    @Published var error: String?
    @Published var isSending = false
    @Published var infoMessage: String?
    @Published var firstUnreadMessageId: String?
    @Published var unreadReferenceDate: Date?
    @Published var publishNextTorpilleToReels = false
    @Published var publishResponseToReels = false
    @Published var selectedPublicProfile: UserProfile?

    private let communityRepo: CommunityRepository
    private let userRepo: UserRepository
    private var communityRegistration: ListenerRegistration?
    private var notificationLoadTask: Task<Void, Never>?
    private var messagesRegistration: ListenerRegistration?
    private var membersRegistration: ListenerRegistration?
    private var torpilleTargetMembersRegistration: ListenerRegistration?
    private var myMemberRegistration: ListenerRegistration?
    private var meRegistration: ListenerRegistration?
    private var storyCommunitiesRegistration: ListenerRegistration?
    private var storyRegistrations: [String: [ListenerRegistration]] = [:]
    private var storyMembers: [String: Member] = [:]
    private var storyTorpilles: [String: [Torpille]] = [:]
    private var storyGeneration = UUID()
    private var lastMarkedMessageTimestamp: Timestamp?
    private var didCaptureInitialConnectionDate = false

    init(communityRepo: CommunityRepository, userRepo: UserRepository) {
        self.communityRepo = communityRepo
        self.userRepo = userRepo
    }

    func start(communityId: String, notificationFocus: NotificationNavigation? = nil) {
        communityRegistration?.remove()
        messagesRegistration?.remove()
        membersRegistration?.remove()
        torpilleTargetMembersRegistration?.remove()
        myMemberRegistration?.remove()
        meRegistration?.remove()
        startAccountStories()
        didCaptureInitialConnectionDate = false
        unreadReferenceDate = nil
        firstUnreadMessageId = nil
        lastMarkedMessageTimestamp = nil

        meRegistration = userRepo.observeMe { [weak self] value in
            DispatchQueue.main.async { self?.me = value }
        }
        communityRegistration = communityRepo.observeCommunity(communityId) { [weak self] value in
            DispatchQueue.main.async { self?.community = value }
        }
        notificationFocusedMessageId = nil
        isLoadingMessages = true
        notificationLoadTask?.cancel()
        notificationLoadTask = Task { [weak self] in
            guard let self else { return }
            var startingAt: Timestamp?
            if let notificationFocus, notificationFocus.hasContentTarget {
                do {
                    let message = try await communityRepo.notificationMessage(communityId: communityId, target: notificationFocus)
                    guard !Task.isCancelled else { return }
                    startingAt = message?.createdAt
                    notificationFocusedMessageId = message?.stableId
                    if message == nil { infoMessage = "Ce contenu n’est plus disponible dans la discussion." }
                } catch {
                    guard !Task.isCancelled else { return }
                    self.error = userErrorMessage(error)
                    infoMessage = "Impossible de retrouver le contenu de cette notification."
                }
            }
            guard !Task.isCancelled else { return }
            messagesRegistration = communityRepo.observeMessages(communityId, startingAt: startingAt) { [weak self] values in
                DispatchQueue.main.async {
                    self?.messages = values
                    self?.isLoadingMessages = false
                    self?.refreshUnreadMessages()
                }
            }
        }
        membersRegistration = communityRepo.observeMembers(communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.members = values
            }
        }
        torpilleTargetMembersRegistration = communityRepo.observeTorpilleTargetMembers(communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.torpilleTargetMembers = values
            }
        }
        Task {
            do {
                let initialMember = try await communityRepo.fetchMyMember(communityId: communityId)
                await MainActor.run {
                    if self.didCaptureInitialConnectionDate == false {
                        self.captureUnreadReferenceDate(from: initialMember)
                    }
                    self.myMember = initialMember
                    self.refreshUnreadMessages()
                    self.observeMyMemberChanges(communityId: communityId)
                }
                // Background bookkeeping must not replace the conversation with
                // an error banner when the user has not requested an action.
                do { try await communityRepo.markCommunityOpened(communityId) }
                catch { logDiagnostic(error) }
                do { try await communityRepo.syncXPState(communityId: communityId) }
                catch { logDiagnostic(error) }
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    private func observeMyMemberChanges(communityId: String) {
        myMemberRegistration?.remove()
        myMemberRegistration = communityRepo.observeMyMember(communityId) { [weak self] value in
            DispatchQueue.main.async {
                self?.myMember = value
                self?.refreshUnreadMessages()
            }
        }
    }

    private func captureUnreadReferenceDate(from member: Member?) {
        unreadReferenceDate = member?.lastOpenedAt?.dateValue()
        didCaptureInitialConnectionDate = true
    }

    private func startAccountStories() {
        storyCommunitiesRegistration?.remove()
        for registrations in storyRegistrations.values {
            registrations.forEach { $0.remove() }
        }
        storyRegistrations.removeAll()
        storyMembers.removeAll()
        storyTorpilles.removeAll()
        unseenTorpilles = []
        let generation = UUID()
        storyGeneration = generation
        let uid = communityRepo.currentUID
        guard !uid.isEmpty else { return }
        storyCommunitiesRegistration = communityRepo.observeCommunitiesForMe { [weak self] communities in
            DispatchQueue.main.async {
                guard let self, self.storyGeneration == generation, self.communityRepo.currentUID == uid else { return }
                self.updateStoryListeners(communities, generation: generation, uid: uid)
            }
        }
    }

    private func updateStoryListeners(_ communities: [Community], generation: UUID, uid: String) {
        let communityIDs = Set(communities.map(\.stableId).filter { !$0.isEmpty })
        for id in Set(storyRegistrations.keys).subtracting(communityIDs) {
            storyRegistrations.removeValue(forKey: id)?.forEach { $0.remove() }
            storyMembers.removeValue(forKey: id)
            storyTorpilles.removeValue(forKey: id)
        }
        for community in communities {
            let id = community.stableId
            guard !id.isEmpty, storyRegistrations[id] == nil else { continue }
            let membership = communityRepo.observeMyMember(id) { [weak self] member in
                DispatchQueue.main.async {
                    guard let self, self.storyGeneration == generation, self.storyRegistrations[id] != nil else { return }
                    self.storyMembers[id] = member
                    self.refreshUnseenTorpilles(for: uid)
                }
            }
            let torpilles = communityRepo.observeRecentTorpilles(id) { [weak self] torpilles in
                DispatchQueue.main.async {
                    guard let self, self.storyGeneration == generation, self.storyRegistrations[id] != nil else { return }
                    self.storyTorpilles[id] = torpilles.map { torpille in
                        var story = torpille
                        story.communityId = id
                        story.communityName = community.name
                        return story
                    }
                    self.refreshUnseenTorpilles(for: uid)
                }
            }
            storyRegistrations[id] = [membership, torpilles].compactMap { $0 }
        }
        refreshUnseenTorpilles(for: uid)
    }

    private func refreshUnseenTorpilles(for uid: String) {
        guard communityRepo.currentUID == uid else {
            unseenTorpilles = []
            return
        }
        unseenTorpilles = storyMembers.flatMap { communityID, member in
            let lastSeen = member.lastSeenTorpilleAt?.dateValue() ?? .distantPast
            return (storyTorpilles[communityID] ?? []).filter { torpille in
                torpille.fromUid != uid && !torpille.toUid.isEmpty &&
                    (torpille.createdAt?.dateValue() ?? .distantPast) > lastSeen
            }
        }.sorted { ($0.createdAt?.dateValue() ?? .distantPast) > ($1.createdAt?.dateValue() ?? .distantPast) }
    }

    private func refreshUnreadMessages() {
        let threshold = didCaptureInitialConnectionDate
            ? (unreadReferenceDate ?? .distantPast)
            : (myMember?.lastOpenedAt?.dateValue() ?? .distantPast)
        firstUnreadMessageId = messages.first(where: { ($0.createdAt?.dateValue() ?? .distantPast) > threshold })?.stableId
    }

    private func resolveSenderPseudo() async throws -> String {
        if let pseudo = me?.pseudo.trimmingCharacters(in: .whitespacesAndNewlines), !pseudo.isEmpty {
            return pseudo
        }

        let profile = try await userRepo.getMeOrThrow()
        let pseudo = profile.pseudo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !pseudo.isEmpty else {
            throw TorpilleError.invalidPseudo
        }

        self.me = profile
        return pseudo
    }

    func sendText(communityId: String, text: String, replyToMessageId: String? = nil) async -> Bool {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return false }
        error = nil
        infoMessage = nil
        do {
            let senderPseudo = try await resolveSenderPseudo()
            try await communityRepo.sendText(communityId: communityId, senderPseudo: senderPseudo,
                                             text: trimmedText, replyToMessageId: replyToMessageId)
            return true
        } catch {
            self.error = userErrorMessage(error)
            return false
        }
    }

    func sendCapturedMedia(communityId: String, fileURL: URL, replyToMessageId: String? = nil) {
        error = nil
        infoMessage = nil
        isSending = true
        Task {
            defer {
                self.isSending = false
                try? FileManager.default.removeItem(at: fileURL)
            }
            do {
                let senderPseudo = try await resolveSenderPseudo()
                if isImageMedia(fileURL) {
                    try await communityRepo.sendImageMessage(communityId: communityId, senderPseudo: senderPseudo, localFileURL: fileURL, replyToMessageId: replyToMessageId)
                } else {
                    try await communityRepo.sendCapturedVideoMessage(communityId: communityId, senderPseudo: senderPseudo, localFileURL: fileURL, replyToMessageId: replyToMessageId)
                }
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func sendCapturedMediaBatch(communityId: String, fileURLs: [URL], replyToMessageId: String? = nil) {
        guard !fileURLs.isEmpty else { return }
        error = nil
        infoMessage = nil
        isSending = true
        Task {
            defer {
                self.isSending = false
                fileURLs.forEach { try? FileManager.default.removeItem(at: $0) }
            }
            do {
                let senderPseudo = try await resolveSenderPseudo()
                for fileURL in fileURLs {
                    if isImageMedia(fileURL) {
                        try await communityRepo.sendImageMessage(
                            communityId: communityId,
                            senderPseudo: senderPseudo,
                            localFileURL: fileURL,
                            replyToMessageId: replyToMessageId
                        )
                    } else {
                        try await communityRepo.sendCapturedVideoMessage(
                            communityId: communityId,
                            senderPseudo: senderPseudo,
                            localFileURL: fileURL,
                            replyToMessageId: replyToMessageId
                        )
                    }
                    try? FileManager.default.removeItem(at: fileURL)
                }
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    private func isImageMedia(_ fileURL: URL) -> Bool {
        UTType(filenameExtension: fileURL.pathExtension)?.conforms(to: .image) == true
    }

    func sendAudioMessage(communityId: String, fileURL: URL, durationSeconds: Double, replyToMessageId: String? = nil) {
        error = nil
        infoMessage = nil
        isSending = true
        Task {
            defer {
                self.isSending = false
                try? FileManager.default.removeItem(at: fileURL)
            }
            do {
                let senderPseudo = try await resolveSenderPseudo()
                try await communityRepo.sendAudioMessage(
                    communityId: communityId,
                    senderPseudo: senderPseudo,
                    localFileURL: fileURL,
                    durationSeconds: durationSeconds,
                    replyToMessageId: replyToMessageId
                )
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func sendVideoTorpille(communityId: String, fileURL: URL, taggedMember: Member?, fallbackPseudoText: String, publishToReels: Bool, tagX: Double, tagY: Double) {
        let cleanFallbackPseudoText = fallbackPseudoText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let taggedMember else {
            error = "Choisis un membre de la communauté avant d'envoyer la torpille."
            return
        }

        error = nil
        infoMessage = nil
        isSending = true
        Task {
            defer {
                self.isSending = false
                try? FileManager.default.removeItem(at: fileURL)
            }
            do {
                let senderPseudo = try await resolveSenderPseudo()
                try await communityRepo.sendVideoTorpille(
                    communityId: communityId,
                    senderPseudo: senderPseudo,
                    localFileURL: fileURL,
                    taggedUid: taggedMember.uid,
                    taggedPseudo: taggedMember.displayName.isEmpty ? cleanFallbackPseudoText : taggedMember.displayName,
                    publishToReels: publishToReels,
                    tagX: tagX,
                    tagY: tagY
                )
                self.publishNextTorpilleToReels = false
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func respond(communityId: String, fileURL: URL, pendingTorpilleId: String, nextTaggedMember: Member, publishToReels: Bool, tagX: Double, tagY: Double) async -> Bool {
        guard !isSending else { return false }
        guard !pendingTorpilleId.isEmpty else {
            error = "Cette torpille ne peut plus recevoir de réponse."
            return false
        }
        error = nil
        infoMessage = nil
        isSending = true
        defer { isSending = false }
        do {
            let senderPseudo = try await resolveSenderPseudo()
            try await communityRepo.respondWithVideo(
                communityId: communityId,
                senderPseudo: senderPseudo,
                localFileURL: fileURL,
                pendingTorpilleId: pendingTorpilleId,
                nextTaggedUid: nextTaggedMember.uid,
                nextTaggedPseudo: nextTaggedMember.displayName,
                publishToReels: publishToReels,
                tagX: tagX,
                tagY: tagY
            )
            publishResponseToReels = false
            return true
        } catch {
            self.error = userErrorMessage(error)
            return false
        }
    }

    func markTorpillesSeen(communityId: String, upTo timestamp: Timestamp) {
        Task {
            do {
                try await communityRepo.markTorpillesSeen(communityId: communityId, upTo: timestamp)
            } catch {
                logDiagnostic(error)
            }
        }
    }

    func markMessagesSeenIfNeeded(communityId: String) {
        guard let latestTimestamp = messages.last?.createdAt else { return }
        let alreadySeenAt = myMember?.lastSeenMessageAt?.dateValue() ?? .distantPast
        guard latestTimestamp.dateValue() > alreadySeenAt else { return }
        if let lastMarkedMessageTimestamp, lastMarkedMessageTimestamp.dateValue() >= latestTimestamp.dateValue() {
            return
        }

        lastMarkedMessageTimestamp = latestTimestamp
        Task {
            do {
                try await communityRepo.markMessagesSeen(communityId: communityId, upTo: latestTimestamp)
            } catch {
                logDiagnostic(error)
            }
        }
    }

    /// Mention « Vu par » du dernier message : membres (hors auteur et moi) dont
    /// le dernier passage dans la discussion couvre ce message, du premier au dernier lecteur.
    var lastMessageSeenBy: (viewers: [Member], everyone: Bool) {
        guard let last = messages.last, last.type != "system",
              let createdAt = last.createdAt?.dateValue() else { return ([], false) }
        let myUid = [me?.uid, myMember?.uid].compactMap { $0 }.first { !$0.isEmpty } ?? ""
        let others = members.filter { !$0.uid.isEmpty && $0.uid != last.senderUid && $0.uid != myUid }
        let viewers = others
            .filter { ($0.lastSeenMessageAt?.dateValue() ?? .distantPast) >= createdAt }
            .sorted {
                ($0.lastSeenMessageAt?.dateValue() ?? .distantPast) < ($1.lastSeenMessageAt?.dateValue() ?? .distantPast)
            }
        return (viewers, !viewers.isEmpty && viewers.count == others.count && others.count > 3)
    }

    /// Toggles the current user's reaction: same emoji removes it, another one replaces it.
    func toggleReaction(communityId: String, message: Message, emoji: String) {
        guard let messageId = message.id, !messageId.isEmpty, message.type != "system" else { return }
        let uid = [me?.uid, myMember?.uid].compactMap { $0 }.first { !$0.isEmpty }
        let newValue: String? = message.reaction(of: uid) == emoji ? nil : emoji

        // Optimistic update so the chip reacts instantly; the listener confirms it.
        if let uid, let index = messages.firstIndex(where: { $0.id == messageId }) {
            var reactions = messages[index].reactions ?? [:]
            reactions[uid] = newValue
            messages[index].reactions = reactions
        }
        Task {
            do {
                try await communityRepo.setReaction(communityId: communityId, messageId: messageId, emoji: newValue)
            } catch {
                // Roll back to what the server has.
                if let index = self.messages.firstIndex(where: { $0.id == messageId }) {
                    self.messages[index].reactions = message.reactions
                }
                self.error = userErrorMessage(error)
            }
        }
    }

    func saveMessage(communityId: String, message: Message) {
        guard !message.isSaved else {
            infoMessage = "Ce contenu est deja enregistre."
            return
        }
        guard let messageId = message.id, !messageId.isEmpty else {
            error = "Impossible d'enregistrer ce contenu."
            return
        }

        error = nil
        infoMessage = nil
        Task {
            do {
                let saverPseudo = try await resolveSenderPseudo()
                try await communityRepo.saveMessage(
                    communityId: communityId,
                    messageId: messageId,
                    savedByPseudo: saverPseudo
                )
                infoMessage = "Contenu enregistre dans la discussion."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func deleteMessage(communityId: String, message: Message) {
        guard message.senderUid == me?.uid, !message.isDeleted else { return }
        guard let messageId = message.id ?? message.documentId, !messageId.isEmpty else {
            error = "Impossible de supprimer ce contenu."
            return
        }
        error = nil
        infoMessage = nil
        Task {
            do {
                try await communityRepo.deleteMyMessage(communityId: communityId, messageId: messageId)
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func reportMessage(communityId: String, message: Message, reason: ReportReason, details: String) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await communityRepo.reportContent(
                    communityId: communityId,
                    contentId: message.stableId,
                    contentType: .message,
                    authorUid: message.senderUid,
                    authorPseudo: message.senderPseudo,
                    reason: reason,
                    details: details
                )
                infoMessage = "Signalement envoyé. Notre équipe vérifie la situation."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func hideContentFromSender(communityId: String, message: Message) {
        guard let member = members.first(where: { $0.uid == message.senderUid }) else { return }
        error = nil
        infoMessage = nil
        Task {
            do {
                try await communityRepo.hideMemberContent(communityId: communityId, member: member)
                infoMessage = "Les contenus de @\(member.displayName) sont masqués dans cette communauté."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func blockSender(message: Message) {
        guard let member = members.first(where: { $0.uid == message.senderUid }) else { return }
        error = nil
        infoMessage = nil
        Task {
            do {
                try await communityRepo.blockUser(member)
                infoMessage = "@\(member.displayName) a été bloqué."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func openPublicProfile(for message: Message) {
        error = nil
        let member = members.first { $0.uid == message.senderUid }
        Task {
            do {
                selectedPublicProfile = try await communityRepo.publicUserProfile(uid: message.senderUid)
            } catch {
                selectedPublicProfile = UserProfile(
                    uid: message.senderUid,
                    email: "",
                    pseudo: message.senderPseudo,
                    pseudoKey: "",
                    photoUrl: member?.photoUrl,
                    profileIcon: member?.profileIcon,
                    communityIds: [],
                    pinnedCommunityIds: [],
                    communityXP: [:],
                    xpTotal: member?.xpInCommunity ?? 0,
                    fcmToken: nil,
                    termsAcceptedAt: nil,
                    moderationRulesAcceptedAt: nil,
                    updatedAt: nil
                )
            }
        }
    }

    func resolvePlaybackURL(for message: Message) async throws -> URL {
        if message.type == "audio", let directURL = message.audioUrl, let url = URL(string: directURL) {
            return url
        }
        if message.type == "video", let directURL = message.videoUrl, let url = URL(string: directURL) {
            return url
        }
        if message.type == "image", let directURL = message.imageUrl, let url = URL(string: directURL) {
            return url
        }

        if let imagePath = message.imagePath {
            return try await communityRepo.getStoragePlaybackURL(path: imagePath, bucket: message.imageBucket)
        }
        if let audioPath = message.audioPath {
            return try await communityRepo.getStoragePlaybackURL(path: audioPath, bucket: message.audioBucket)
        }
        if let videoPath = message.videoPath {
            do {
                return try await communityRepo.getSignedPlaybackURL(videoPath: videoPath, videoBucket: message.videoBucket)
            } catch {
                return try await communityRepo.getStoragePlaybackURL(path: videoPath, bucket: message.videoBucket)
            }
        }
        throw TorpilleError.videoNotAvailable
    }

    func resolvePlaybackURL(for torpille: Torpille) async throws -> URL {
        if let directURL = torpille.videoUrl, let url = URL(string: directURL) {
            return url
        }
        if let videoPath = torpille.videoPath {
            do {
                return try await communityRepo.getSignedPlaybackURL(videoPath: videoPath, videoBucket: torpille.videoBucket)
            } catch {
                return try await communityRepo.getStoragePlaybackURL(path: videoPath, bucket: torpille.videoBucket)
            }
        }
        throw TorpilleError.videoNotAvailable
    }

    deinit {
        notificationLoadTask?.cancel()
        communityRegistration?.remove()
        messagesRegistration?.remove()
        membersRegistration?.remove()
        torpilleTargetMembersRegistration?.remove()
        myMemberRegistration?.remove()
        meRegistration?.remove()
        storyCommunitiesRegistration?.remove()
        for registrations in storyRegistrations.values {
            registrations.forEach { $0.remove() }
        }
    }
}

@MainActor
final class SavedCommunityMessagesViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var error: String?
    @Published var infoMessage: String?
    @Published var publishedTorpilleIds: Set<String> = []

    private let repo: CommunityRepository
    private var registration: ListenerRegistration?
    private var publishedReelsRegistration: ListenerRegistration?

    init(repo: CommunityRepository) {
        self.repo = repo
    }

    func start(communityId: String) {
        registration?.remove()
        publishedReelsRegistration?.remove()
        registration = repo.observeSavedMessages(communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.messages = values
            }
        }
        publishedReelsRegistration = repo.observePublishedReelsForCommunity(communityId) { [weak self] values in
            DispatchQueue.main.async {
                self?.publishedTorpilleIds = Set(values.map(\.torpilleId).filter { !$0.isEmpty })
            }
        }
    }

    func publishToMemories(communityId: String, message: Message) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.publishSavedTorpilleToReels(communityId: communityId, message: message)
                infoMessage = "La torpille a ete publiee dans Memories."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func removeFromMemories(communityId: String, message: Message) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.unpublishSavedTorpilleFromReels(communityId: communityId, message: message)
                infoMessage = "La torpille a ete retiree des Memories."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func canPublishToMemories(_ message: Message) -> Bool {
        message.type == "video"
            && message.senderUid == repo.currentUID
            && message.torpilleId?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    func isPublishedInMemories(_ message: Message) -> Bool {
        guard let torpilleId = message.torpilleId?.trimmingCharacters(in: .whitespacesAndNewlines), !torpilleId.isEmpty else {
            return false
        }
        return publishedTorpilleIds.contains(torpilleId)
    }

    func resolvePlaybackURL(for message: Message) async throws -> URL {
        if message.type == "audio", let directURL = message.audioUrl, let url = URL(string: directURL) {
            return url
        }
        if message.type == "video", let directURL = message.videoUrl, let url = URL(string: directURL) {
            return url
        }
        if message.type == "image", let directURL = message.imageUrl, let url = URL(string: directURL) {
            return url
        }
        if let imagePath = message.imagePath {
            return try await repo.getStoragePlaybackURL(path: imagePath, bucket: message.imageBucket)
        }
        if let audioPath = message.audioPath {
            return try await repo.getStoragePlaybackURL(path: audioPath, bucket: message.audioBucket)
        }
        if let videoPath = message.videoPath {
            do {
                return try await repo.getSignedPlaybackURL(videoPath: videoPath, videoBucket: message.videoBucket)
            } catch {
                return try await repo.getStoragePlaybackURL(path: videoPath, bucket: message.videoBucket)
            }
        }
        throw TorpilleError.videoNotAvailable
    }

    deinit {
        registration?.remove()
        publishedReelsRegistration?.remove()
    }
}

@MainActor
final class ReelsViewModel: ObservableObject {
    @Published var reels: [PublishedReel] = []
    @Published var error: String?
    @Published var infoMessage: String?
    @Published var selectedPublicProfile: UserProfile?
    @Published var isLoadingPublicProfile = false

    private let repo: CommunityRepository
    private var registration: ListenerRegistration?

    init(repo: CommunityRepository) {
        self.repo = repo
    }

    func start() {
        registration?.remove()
        registration = repo.observePublishedReels { [weak self] values in
            DispatchQueue.main.async {
                self?.reels = values
            }
        }
        checkSoundConsentPrompt()
    }

    // MARK: Sons des Memories

    @Published var showsSoundConsentPrompt = false
    private var soundConsentChecked = false

    /// Une seule fois : si j'ai des Memories sans choix sur leur son, je propose
    /// de les autoriser toutes, aucune, ou de choisir une par une.
    private func checkSoundConsentPrompt() {
        let uid = repo.currentUID
        guard !soundConsentChecked, !uid.isEmpty, !MemorySoundConsent.wasAsked(uid: uid) else { return }
        soundConsentChecked = true
        Task {
            guard let mine = try? await repo.myPublishedReels() else { return }
            if mine.contains(where: { $0.soundReusable == nil }) {
                showsSoundConsentPrompt = true
            }
        }
    }

    func answerSoundConsentForAll(_ reusable: Bool) {
        error = nil
        infoMessage = nil
        MemorySoundConsent.markAsked(uid: repo.currentUID)
        Task {
            do {
                try await repo.setAllMyReelsSoundReusable(reusable)
                infoMessage = reusable
                    ? "Le son de tes Memories peut être réutilisé par les autres membres."
                    : "Le son de tes Memories ne sera pas réutilisé."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func chooseSoundConsentOneByOne() {
        MemorySoundConsent.markAsked(uid: repo.currentUID)
        infoMessage = "Choisis pour chaque Memory avec le bouton « Son réutilisable »."
    }

    func setSoundReusable(_ reel: PublishedReel, reusable: Bool) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.setReelSoundReusable(reel, reusable: reusable)
                infoMessage = reusable
                    ? "Le son de cette Memory peut être réutilisé."
                    : "Le son de cette Memory n'est plus réutilisable."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func removeFromMemories(_ reel: PublishedReel) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.unpublishReel(reel)
                infoMessage = "La torpille a ete retiree des Memories."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func canDelete(_ reel: PublishedReel) -> Bool {
        reel.authorUid == repo.currentUID
    }

    func canReport(_ reel: PublishedReel) -> Bool {
        !reel.authorUid.isEmpty && reel.authorUid != repo.currentUID
    }

    func report(_ reel: PublishedReel, reason: ReportReason, details: String) {
        error = nil
        infoMessage = nil
        Task {
            do {
                try await repo.reportContent(
                    communityId: reel.communityId,
                    contentId: reel.stableId,
                    contentType: .reel,
                    authorUid: reel.authorUid,
                    authorPseudo: reel.authorPseudo,
                    reason: reason,
                    details: details
                )
                infoMessage = "Signalement envoyé. Notre équipe vérifie ce contenu."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func blockAuthor(of reel: PublishedReel) {
        guard canReport(reel) else { return }
        error = nil
        infoMessage = nil
        Task {
            do {
                let member = Member(
                    uid: reel.authorUid,
                    pseudo: reel.authorPseudo,
                    photoUrl: reel.authorPhotoUrl,
                    profileIcon: reel.authorProfileIcon
                )
                try await repo.blockUser(member)
                infoMessage = "@\(reel.authorPseudo) a été bloqué. Ses contenus sont désormais masqués."
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func resolvePlaybackURL(for reel: PublishedReel) async throws -> URL {
        if let directURL = reel.videoUrl, let url = URL(string: directURL) {
            return url
        }
        if let videoPath = reel.videoPath {
            do {
                return try await repo.getSignedPlaybackURL(videoPath: videoPath, videoBucket: reel.videoBucket)
            } catch {
                return try await repo.getStoragePlaybackURL(path: videoPath, bucket: reel.videoBucket)
            }
        }
        throw TorpilleError.videoNotAvailable
    }

    func openPublicProfile(for reel: PublishedReel) {
        error = nil
        isLoadingPublicProfile = true
        Task {
            defer { isLoadingPublicProfile = false }
            do {
                selectedPublicProfile = try await repo.publicUserProfile(uid: reel.authorUid)
            } catch {
                selectedPublicProfile = UserProfile(
                    uid: reel.authorUid,
                    email: "",
                    pseudo: reel.authorPseudo,
                    pseudoKey: "",
                    photoUrl: reel.authorPhotoUrl,
                    profileIcon: reel.authorProfileIcon,
                    communityIds: [],
                    pinnedCommunityIds: [],
                    communityXP: [:],
                    xpTotal: 0,
                    fcmToken: nil,
                    termsAcceptedAt: nil,
                    moderationRulesAcceptedAt: nil,
                    updatedAt: nil
                )
            }
        }
    }

    deinit {
        registration?.remove()
    }
}

@MainActor
final class MapViewModel: ObservableObject {
    @Published var communities: [Community] = []
    @Published var selectedCommunityId = ""
    @Published var members: [Member] = []
    @Published var showOnlyRecentlyConnected = false
    @Published var error: String?
    @Published var hasPublishedMyLocation = false
    @Published var myLocationAnnotation: MapMemberAnnotation?
    @Published var isSendingTorpille = false
    @Published var selectedPublicProfile: UserProfile?
    @Published private(set) var isGhostMode: Bool
    @Published private(set) var isUpdatingGhostMode = false
    /// Partage automatique accepté sur cet appareil et mode fantôme désactivé.
    @Published private(set) var isAutoSharingEnabled: Bool

    private let repo: CommunityRepository
    private let userRepository: UserRepository
    private let locationService: LocationService
    private let languageService: AppLanguageService
    private var communitiesRegistration: ListenerRegistration?
    private var locationPrivacyRegistration: ListenerRegistration?
    private var membersRegistration: ListenerRegistration?
    private var sharedCommunityRegistrations: [String: ListenerRegistration] = [:]
    private var memberUIDsByCommunity: [String: Set<String>] = [:]
    private var membersByCommunity: [String: [Member]] = [:]
    @Published private(set) var locationDisplayDate = Date()
    private var checkInDate: Date?

    init(repo: CommunityRepository, userRepository: UserRepository, locationService: LocationService, languageService: AppLanguageService) {
        self.repo = repo
        self.userRepository = userRepository
        self.locationService = locationService
        self.languageService = languageService
        let ghost = UserDefaults.standard.bool(forKey: Self.ghostModeStorageKey(for: repo.currentUID))
        self.isGhostMode = ghost
        self.isAutoSharingEnabled = !ghost && AutoLocationSharing.isEnabled(for: repo.currentUID)
    }

    var currentUserId: String {
        repo.currentUID
    }

    func start() {
        communitiesRegistration?.remove()
        removeSharedCommunityListeners()
        memberUIDsByCommunity = [:]
        membersByCommunity = [:]
        observeLocationPrivacy()
        // Opening the map never requests or publishes a location.
        communitiesRegistration = repo.observeCommunitiesForMe { [weak self] values in
            DispatchQueue.main.async {
                guard let self else { return }
                self.communities = values
                self.updateSharedCommunityListeners(with: values)
                if values.contains(where: { $0.stableId == self.selectedCommunityId }) == false {
                    if values.first != nil {
                        self.selectedCommunityId = ""
                        self.members = self.allSharedMembers
                    } else {
                        self.selectedCommunityId = ""
                        self.members = []
                    }
                } else if self.selectedCommunityId.isEmpty {
                    self.members = self.allSharedMembers
                }

            }
        }

    }

    private func observeLocationPrivacy() {
        locationPrivacyRegistration?.remove()
        let uid = currentUserId
        guard !uid.isEmpty else { return }

        locationPrivacyRegistration = userRepository.observeMe { [weak self] profile in
            guard let profile else { return }
            DispatchQueue.main.async {
                guard let self, self.currentUserId == uid else { return }
                self.applyGhostMode(profile.isGhostMode, for: uid)
            }
        }
    }

    private func applyGhostMode(_ enabled: Bool, for uid: String) {
        isGhostMode = enabled
        UserDefaults.standard.set(enabled, forKey: Self.ghostModeStorageKey(for: uid))
        if enabled {
            myLocationAnnotation = nil
            checkInDate = nil
            hasPublishedMyLocation = false
            isAutoSharingEnabled = false
            AutoLocationSharing.setEnabled(false, for: uid)
        }
    }

    /// Accord donné une fois : la position se met ensuite à jour toute seule
    /// quand l'app est ouverte (voir LaunchLocationSyncViewModel).
    func enableAutoSharing() {
        checkIn(enablingSharing: true)
    }

    func selectCommunity(_ communityId: String) {
        selectedCommunityId = communityId
        if communityId.isEmpty {
            membersRegistration?.remove()
            members = allSharedMembers
        } else {
            listenMembers(for: communityId)
        }
    }

    func checkIn(enablingSharing: Bool = false) {
        let uid = currentUserId
        guard !uid.isEmpty, !isUpdatingGhostMode, enablingSharing || isAutoSharingEnabled else { return }
        isUpdatingGhostMode = true
        error = nil
        Task {
            defer { isUpdatingGhostMode = false }
            do {
                let location = try await locationService.currentLocation()
                let knownCommunityIds = communities.map(\.stableId).filter { !$0.isEmpty }
                let communityIds = knownCommunityIds.isEmpty ? (try await repo.myCommunityIds()) : knownCommunityIds
                let profile = try? await userRepository.getMeOrThrow()
                guard currentUserId == uid else { return }
                if enablingSharing {
                    try await repo.setGhostMode(false, in: communityIds)
                    applyGhostMode(false, for: uid)
                }
                let didPublish = try await repo.updateMyLocation(in: communityIds, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
                guard currentUserId == uid else { return }
                guard didPublish, !isGhostMode else {
                    applyGhostMode(true, for: uid)
                    return
                }
                if enablingSharing {
                    AutoLocationSharing.setEnabled(true, for: uid)
                    isAutoSharingEnabled = true
                }
                let pseudo = profile?.pseudo.trimmingCharacters(in: .whitespacesAndNewlines)
                let displayPseudo = (pseudo?.isEmpty == false ? pseudo : nil) ?? "Moi"
                self.myLocationAnnotation = MapMemberAnnotation(
                    id: self.currentUserId,
                    pseudo: displayPseudo,
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    subtitle: languageService.myCurrentLocationLabel,
                    photoUrl: profile?.photoUrl,
                    profileIcon: profile?.profileIcon,
                    lastTorpilleTimeText: "",
                    locationUpdatedAt: Date()
                )
                self.checkInDate = Date()
                self.locationDisplayDate = Date()
                self.hasPublishedMyLocation = true
                AutoLocationSharing.markPublished(for: self.currentUserId)
            } catch {
                self.hasPublishedMyLocation = false
                if !locationService.isAuthorized {
                    self.isAutoSharingEnabled = false
                    AutoLocationSharing.setEnabled(false, for: self.currentUserId)
                }
                self.error = userErrorMessage(error)
            }
        }
    }

    func hideMyLocation() {
        let enabled = true
        guard !isUpdatingGhostMode else { return }
        let previousValue = isGhostMode
        isGhostMode = enabled
        isAutoSharingEnabled = false
        AutoLocationSharing.setEnabled(false, for: currentUserId)
        myLocationAnnotation = nil
        checkInDate = nil
        hasPublishedMyLocation = false
        UserDefaults.standard.set(enabled, forKey: Self.ghostModeStorageKey(for: currentUserId))
        error = nil
        isUpdatingGhostMode = true

        Task {
            defer { isUpdatingGhostMode = false }
            do {
                // Carte pas encore chargée : on retire quand même la position de
                // toutes les adhésions, pas seulement du profil.
                let knownCommunityIds = communities.map(\.stableId).filter { !$0.isEmpty }
                let communityIds = knownCommunityIds.isEmpty ? (try await repo.myCommunityIds()) : knownCommunityIds
                try await repo.setGhostMode(enabled, in: communityIds)
            } catch {
                isGhostMode = previousValue
                UserDefaults.standard.set(previousValue, forKey: Self.ghostModeStorageKey(for: currentUserId))
                self.error = userErrorMessage(error)
            }
        }
    }

    func sharedCommunities(with memberId: String) -> [Community] {
        communities.filter { community in
            let communityId = community.stableId
            return memberUIDsByCommunity[communityId]?.contains(memberId) == true
        }
        .sorted { lhs, rhs in
            lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    func sendVideoTorpille(fileURL: URL, to member: MapMemberAnnotation, in communityId: String) {
        error = nil
        isSendingTorpille = true

        Task {
            defer { isSendingTorpille = false }

            do {
                let profile = try await userRepository.getMeOrThrow()
                let senderPseudo = profile.pseudo.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanSenderPseudo = senderPseudo.isEmpty ? profile.uid : senderPseudo

                try await repo.sendVideoTorpille(
                    communityId: communityId,
                    senderPseudo: cleanSenderPseudo,
                    localFileURL: fileURL,
                    taggedUid: member.id,
                    taggedPseudo: member.pseudo,
                    publishToReels: false,
                    tagX: 0.5,
                    tagY: 0.2
                )
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    func openPublicProfile(for member: MapMemberAnnotation) {
        error = nil
        Task {
            do {
                selectedPublicProfile = try await repo.publicUserProfile(uid: member.id)
            } catch {
                selectedPublicProfile = UserProfile(
                    uid: member.id,
                    email: "",
                    pseudo: member.pseudo,
                    pseudoKey: "",
                    photoUrl: member.photoUrl,
                    profileIcon: member.profileIcon,
                    communityIds: [],
                    pinnedCommunityIds: [],
                    communityXP: [:],
                    xpTotal: 0,
                    fcmToken: nil,
                    termsAcceptedAt: nil,
                    moderationRulesAcceptedAt: nil,
                    updatedAt: nil
                )
            }
        }
    }

    var annotations: [MapMemberAnnotation] {
        // Réciprocité (01/12/2026) : en mode fantôme, on cache sa position ET on
        // ne voit plus celle des autres.
        guard isAutoSharingEnabled, !isGhostMode else { return [] }
        // Comme Snap Map : chaque membre reste affiché à sa dernière position
        // enregistrée, avec l'heure de cette mise à jour. Le mode fantôme
        // efface la position côté serveur, elle disparaît donc d'elle-même.
        var values = filteredMembers.compactMap { member -> MapMemberAnnotation? in
            if member.uid == currentUserId && (myLocationAnnotation != nil || isGhostMode) { return nil }
            guard let updatedAt = member.lastLocationUpdatedAt?.dateValue() else { return nil }
            guard let latitude = member.lastLatitude, let longitude = member.lastLongitude,
                  CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(latitude: latitude, longitude: longitude)) else { return nil }
            return MapMemberAnnotation(
                id: member.id,
                pseudo: member.displayName,
                latitude: latitude,
                longitude: longitude,
                subtitle: languageService.mapMemberSubtitle(
                    lastTorpilledAt: member.lastTorpilledAt,
                    locationUpdatedAt: member.lastLocationUpdatedAt
                ),
                photoUrl: member.photoUrl,
                profileIcon: member.profileIcon,
                lastTorpilleTimeText: member.mapLastTorpilleTimeText,
                locationUpdatedAt: updatedAt
            )
        }
        if let myLocationAnnotation, checkInDate != nil {
            values.removeAll { $0.id == myLocationAnnotation.id }
            values.append(myLocationAnnotation)
        }
        return values
    }

    /// Écart d'horloge toléré entre appareils / serveur pour un pointage « dans le futur ».
    static let clockSkewTolerance: TimeInterval = 5 * 60

    static func isCheckInVisible(_ date: Date, at now: Date) -> Bool {
        let age = now.timeIntervalSince(date)
        return age >= -clockSkewTolerance && age < 30 * 60
    }

    func updateLocationDisplayDate(_ date: Date) {
        // Les positions ne périment plus : seule l'étiquette « il y a … » change.
        locationDisplayDate = date
    }

    func blockMapUser(_ annotation: MapMemberAnnotation) {
        Task {
            do {
                try await repo.blockUser(Member(uid: annotation.id, pseudo: annotation.pseudo,
                                                photoUrl: annotation.photoUrl, profileIcon: annotation.profileIcon))
                selectedPublicProfile = nil
            } catch {
                self.error = userErrorMessage(error)
            }
        }
    }

    static func ghostModeStorageKey(for uid: String) -> String {
        "torpille.ghostMode.\(uid.isEmpty ? "anonymous" : uid)"
    }

    var visibleMembersCount: Int {
        annotations.count
    }

    private var filteredMembers: [Member] {
        let sourceMembers = selectedCommunityId.isEmpty ? allSharedMembers : members
        guard showOnlyRecentlyConnected else {
            return sourceMembers
        }
        let limitDate = Date().addingTimeInterval(-1800)
        return sourceMembers.filter { member in
            let activityDate = member.lastActiveAt?.dateValue() ?? member.lastOpenedAt?.dateValue()
            guard let activityDate else { return false }
            return activityDate >= limitDate
        }
    }

    private var allSharedMembers: [Member] {
        let uniqueMembers = membersByCommunity.values
            .flatMap { $0 }
            .reduce(into: [String: Member]()) { partialResult, member in
                if let existing = partialResult[member.uid] {
                    partialResult[member.uid] = mergeMapMember(existing, with: member)
                } else {
                    partialResult[member.uid] = member
                }
            }
        return uniqueMembers.values.sorted { lhs, rhs in
            lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }
    }

    private func mergeMapMember(_ existing: Member, with incoming: Member) -> Member {
        var merged = existing

        if merged.pseudo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            merged.pseudo = incoming.pseudo
        }
        merged.photoUrl = merged.photoUrl ?? incoming.photoUrl
        merged.profileIcon = merged.profileIcon ?? incoming.profileIcon
        merged.xpInCommunity = max(merged.xpInCommunity, incoming.xpInCommunity)
        merged.lastTorpilledAt = newestTimestamp(merged.lastTorpilledAt, incoming.lastTorpilledAt)
        merged.lastTorpilleSentAt = newestTimestamp(merged.lastTorpilleSentAt, incoming.lastTorpilleSentAt)
        merged.lastOpenedAt = newestTimestamp(merged.lastOpenedAt, incoming.lastOpenedAt)
        merged.lastActiveAt = newestTimestamp(merged.lastActiveAt, incoming.lastActiveAt)

        let existingLocationDate = merged.lastLocationUpdatedAt?.dateValue() ?? .distantPast
        let incomingLocationDate = incoming.lastLocationUpdatedAt?.dateValue() ?? .distantPast
        if merged.lastLatitude == nil
            || merged.lastLongitude == nil
            || incomingLocationDate >= existingLocationDate {
            merged.lastLatitude = incoming.lastLatitude ?? merged.lastLatitude
            merged.lastLongitude = incoming.lastLongitude ?? merged.lastLongitude
            merged.lastLocationUpdatedAt = newestTimestamp(merged.lastLocationUpdatedAt, incoming.lastLocationUpdatedAt)
        }

        return merged
    }

    private func newestTimestamp(_ lhs: Timestamp?, _ rhs: Timestamp?) -> Timestamp? {
        switch (lhs, rhs) {
        case let (left?, right?):
            return left.dateValue() >= right.dateValue() ? left : right
        case let (left?, nil):
            return left
        case let (nil, right?):
            return right
        case (nil, nil):
            return nil
        }
    }

    private func listenMembers(for communityId: String) {
        membersRegistration?.remove()
        guard !communityId.isEmpty else {
            members = []
            return
        }
        membersRegistration = repo.observeMembersForMap(communityId) { [weak self] values in
            DispatchQueue.main.async { self?.members = values }
        }
    }

    private func updateSharedCommunityListeners(with communities: [Community]) {
        let desiredIds = Set(communities.map(\.stableId))
        let currentIds = Set(sharedCommunityRegistrations.keys)

        for communityId in currentIds.subtracting(desiredIds) {
            sharedCommunityRegistrations[communityId]?.remove()
            sharedCommunityRegistrations.removeValue(forKey: communityId)
            memberUIDsByCommunity.removeValue(forKey: communityId)
            membersByCommunity.removeValue(forKey: communityId)
        }

        for communityId in desiredIds.subtracting(currentIds) {
            sharedCommunityRegistrations[communityId] = repo.observeMembersForMap(communityId) { [weak self] members in
                DispatchQueue.main.async {
                    self?.memberUIDsByCommunity[communityId] = Set(members.map(\.uid).filter { !$0.isEmpty })
                    self?.membersByCommunity[communityId] = members
                    if self?.selectedCommunityId.isEmpty == true {
                        self?.members = self?.allSharedMembers ?? []
                    }
                }
            }
        }
    }

    private func removeSharedCommunityListeners() {
        for registration in sharedCommunityRegistrations.values {
            registration.remove()
        }
        sharedCommunityRegistrations.removeAll()
        membersByCommunity.removeAll()
    }

    deinit {
        communitiesRegistration?.remove()
        locationPrivacyRegistration?.remove()
        membersRegistration?.remove()
        for registration in sharedCommunityRegistrations.values {
            registration.remove()
        }
    }
}


@MainActor
final class LaunchLocationSyncViewModel: ObservableObject {
    @Published var lastError: String?

    private let authRepository: AuthRepository
    private let repo: CommunityRepository
    private let locationService: LocationService
    private var hasSyncedInThisSession = false
    private var lastPresenceSyncAt: Date?
    private var isPublishingLocation = false

    init(authRepository: AuthRepository, repo: CommunityRepository, locationService: LocationService) {
        self.authRepository = authRepository
        self.repo = repo
        self.locationService = locationService
    }

    /// Tant que l'app est au premier plan : publie la position à l'ouverture
    /// puis toutes les 5 minutes, uniquement si l'utilisateur a activé le
    /// partage automatique, n'est pas en mode fantôme et a déjà autorisé la
    /// localisation (aucune demande système n'est affichée d'ici).
    // MARK: Proposition de partage automatique (01/12/2026)
    //
    // Le partage n'est jamais activé sans accord (RGPD : protection des données
    // par défaut, pas de case pré-cochée). L'app le propose une seule fois après
    // la connexion ; si la personne accepte, la position se partage ensuite
    // toute seule chaque fois que l'app est active.

    @Published var showsAutoSharingPrompt = false

    func checkAutoSharingPrompt() async {
        let uid = authRepository.currentUID
        guard !uid.isEmpty, authRepository.isCurrentUserEmailVerified,
              !AutoLocationSharing.isEnabled(for: uid),
              !AutoLocationSharing.wasAsked(for: uid),
              !UserDefaults.standard.bool(forKey: MapViewModel.ghostModeStorageKey(for: uid)) else { return }
        // Laisse d'abord passer la demande de notifications.
        try? await Task.sleep(for: .seconds(2))
        guard !Task.isCancelled, authRepository.currentUID == uid else { return }
        showsAutoSharingPrompt = true
    }

    func acceptAutoSharing() {
        let uid = authRepository.currentUID
        AutoLocationSharing.markAsked(for: uid)
        Task {
            do {
                let location = try await locationService.currentLocation()
                let communityIds = try await repo.myCommunityIds()
                try await repo.setGhostMode(false, in: communityIds)
                UserDefaults.standard.set(false, forKey: MapViewModel.ghostModeStorageKey(for: uid))
                AutoLocationSharing.setEnabled(true, for: uid)
                if try await repo.updateMyLocation(in: communityIds,
                                                   latitude: location.coordinate.latitude,
                                                   longitude: location.coordinate.longitude) {
                    AutoLocationSharing.markPublished(for: uid)
                }
            } catch {
                AutoLocationSharing.setEnabled(false, for: uid)
                lastError = userErrorMessage(error)
            }
        }
    }

    func declineAutoSharing() {
        AutoLocationSharing.markAsked(for: authRepository.currentUID)
    }

    func runAutoLocationWhileActive() async {
        while !Task.isCancelled {
            await publishAutoLocationIfNeeded()
            try? await Task.sleep(for: .seconds(AutoLocationSharing.minimumInterval))
        }
    }

    func publishAutoLocationIfNeeded() async {
        let uid = authRepository.currentUID
        guard !uid.isEmpty, authRepository.isCurrentUserEmailVerified, !isPublishingLocation,
              AutoLocationSharing.isEnabled(for: uid),
              !UserDefaults.standard.bool(forKey: MapViewModel.ghostModeStorageKey(for: uid)),
              locationService.isAuthorized,
              AutoLocationSharing.isDue(for: uid) else { return }
        isPublishingLocation = true
        defer { isPublishingLocation = false }
        do {
            let location = try await locationService.currentLocation()
            let communityIds = try await repo.myCommunityIds()
            let didPublish = try await repo.updateMyLocation(
                in: communityIds,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
            if didPublish {
                AutoLocationSharing.markPublished(for: uid)
            } else {
                // Mode fantôme activé depuis un autre appareil.
                AutoLocationSharing.setEnabled(false, for: uid)
                UserDefaults.standard.set(true, forKey: MapViewModel.ghostModeStorageKey(for: uid))
            }
        } catch {
            logDiagnostic(error)
        }
    }

    func syncOnAppOpenIfNeeded() async {
        guard !hasSyncedInThisSession else { return }
        guard !authRepository.currentUID.isEmpty, authRepository.isCurrentUserEmailVerified else { return }
        hasSyncedInThisSession = true
        await syncPresenceIfPossible()
    }

    func syncOnAppActive() async {
        guard !authRepository.currentUID.isEmpty, authRepository.isCurrentUserEmailVerified else { return }
        if let lastPresenceSyncAt, Date().timeIntervalSince(lastPresenceSyncAt) < 60 {
            return
        }
        await syncPresenceIfPossible()
    }

    private func syncPresenceIfPossible() async {
        lastError = nil

        do {
            let communityIds = try await repo.myCommunityIds()
            guard !communityIds.isEmpty else { return }
            try await repo.markMeActive(in: communityIds)
            lastPresenceSyncAt = Date()
        } catch {
            lastError = userErrorMessage(error)
            return
        }

        // The system location prompt is only shown from the map, when the user
        // turns automatic sharing on. Launching the app never causes a prompt.
    }
}


@MainActor
final class HomeAnnouncementStore: ObservableObject {
    @Published private(set) var announcements: [HomeAnnouncement] = []
    private var registration: ListenerRegistration?

    func start() {
        guard registration == nil else { return }
        registration = Firestore.firestore().collection("appAnnouncements")
            .whereField("published", isEqualTo: true).addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                guard error == nil else { self.announcements = []; return }
                self.announcements = (snapshot?.documents ?? []).compactMap {
                    HomeAnnouncement(id: $0.documentID, data: $0.data())
                }.sorted { $0.priority == $1.priority ? $0.id < $1.id : $0.priority > $1.priority }
            }
    }

    func stop() { registration?.remove(); registration = nil; announcements = [] }
    deinit { registration?.remove() }
}


/// Préférence « Partager ma position automatiquement », propre à chaque compte
/// et à chaque appareil. Désactivée par défaut : rien n'est partagé sans accord.
enum AutoLocationSharing {
    static let minimumInterval: TimeInterval = 5 * 60

    private static func enabledKey(_ uid: String) -> String { "torpille.autoLocation.\(uid)" }
    private static func lastPublishKey(_ uid: String) -> String { "torpille.autoLocation.last.\(uid)" }

    static func isEnabled(for uid: String) -> Bool {
        !uid.isEmpty && UserDefaults.standard.bool(forKey: enabledKey(uid))
    }

    static func setEnabled(_ enabled: Bool, for uid: String) {
        guard !uid.isEmpty else { return }
        UserDefaults.standard.set(enabled, forKey: enabledKey(uid))
    }

    /// La proposition « partager automatiquement ? » a déjà été faite sur cet appareil.
    static func wasAsked(for uid: String) -> Bool {
        !uid.isEmpty && UserDefaults.standard.bool(forKey: "torpille.autoLocation.asked.\(uid)")
    }

    static func markAsked(for uid: String) {
        guard !uid.isEmpty else { return }
        UserDefaults.standard.set(true, forKey: "torpille.autoLocation.asked.\(uid)")
    }

    static func markPublished(for uid: String, at date: Date = Date()) {
        guard !uid.isEmpty else { return }
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: lastPublishKey(uid))
    }

    static func isDue(for uid: String, now: Date = Date()) -> Bool {
        let last = UserDefaults.standard.double(forKey: lastPublishKey(uid))
        guard last > 0 else { return true }
        // Petite marge pour que la boucle de 5 min ne saute pas un tour.
        return now.timeIntervalSince1970 - last >= minimumInterval - 15
    }
}
