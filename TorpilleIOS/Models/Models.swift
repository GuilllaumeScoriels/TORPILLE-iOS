import Foundation
import FirebaseFirestore

enum ProfileSex: String, Codable, CaseIterable, Identifiable {
    case male
    case female
    case nonBinary = "non_binary"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .male: return "Homme"
        case .female: return "Femme"
        case .nonBinary: return "Non binaire"
        }
    }
}

struct UserProfile: Codable, Identifiable {
    @DocumentID var documentId: String?
    var uid: String = ""
    var email: String?
    var firstName: String = ""
    var lastName: String = ""
    var pseudo: String = ""
    var pseudoKey: String = ""
    var photoUrl: String?
    var profileIcon: String?
    var communityIds: [String] = []
    var pinnedCommunityIds: [String] = []
    var communityXP: [String: Int64] = [:]
    var xpTotal: Int64 = 0
    var fcmToken: String?
    var languageCode: String?
    var isLanguagePublic: Bool = true
    var isLeaderboardPublic: Bool = true
    var isGhostMode: Bool = false
    var friendsCount: Int = 0
    var birthDate: Timestamp?
    /// Jour et mois d'anniversaire « MM-dd », sans l'année (01/12/2026).
    var birthdayMonthDay: String?
    /// nil ou true : 🎂 affiché à côté du pseudo le jour de l'anniversaire.
    var showsBirthday: Bool?
    var sex: ProfileSex?
    var city: String?
    var bio: String?
    var lastLatitude: Double?
    var lastLongitude: Double?
    var lastLocationUpdatedAt: Timestamp?
    var termsAcceptedAt: Timestamp?
    var moderationRulesAcceptedAt: Timestamp?
    var updatedAt: Timestamp?

    var id: String { uid.isEmpty ? (documentId ?? UUID().uuidString) : uid }
    var communityXPTotal: Int64 { communityXP.values.reduce(0, +) }

    /// XP total = somme des XP de l'utilisateur dans toutes les communautés
    /// auxquelles il appartient. Les entrées restées dans `communityXP` pour des
    /// communautés quittées ou supprimées ne sont pas comptées. `xpTotal` ne sert
    /// que pour les anciens profils qui n'ont pas encore de détail par communauté.
    var effectiveTotalXP: Int64 {
        guard !communityXP.isEmpty else { return xpTotal }
        let memberships = Set(communityIds
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty })
        guard !memberships.isEmpty else { return communityXPTotal }
        return memberships.reduce(Int64(0)) { total, communityId in
            total + (communityXP[communityId] ?? 0)
        }
    }

    var hasRequiredIdentity: Bool {
        let hasPseudo = !pseudo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasAvatar = photoUrl?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            || profileIcon?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        return hasPseudo && hasAvatar && termsAcceptedAt != nil && moderationRulesAcceptedAt != nil
    }

    var missingRequiredProfileFields: [String] {
        var fields: [String] = []
        if pseudo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { fields.append("pseudo") }
        if photoUrl?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false,
           profileIcon?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false { fields.append("avatar") }
        if termsAcceptedAt == nil || moderationRulesAcceptedAt == nil { fields.append("acceptation des règles") }
        return fields
    }
}

struct Community: Codable, Identifiable {
    @DocumentID var documentId: String?
    var id: String?
    var name: String = ""
    var isPublic: Bool = true
    var adminUid: String = ""
    var rankingSchedule: RankingSchedule?
    var eliminationMode: Bool?
    var responseTimeSeconds: Int64 = 3600
    var createdAt: Timestamp?

    var stableId: String {
        if let id, !id.isEmpty {
            return id
        }
        return documentId ?? UUID().uuidString
    }

    var isDefaultCommunity: Bool { stableId == DefaultCommunity.id }

    /// La communauté par défaut s'affiche avec un nom traduit dans la langue
    /// choisie par l'utilisateur ; les autres gardent leur nom.
    func localizedForDisplay() -> Community {
        guard isDefaultCommunity else { return self }
        var copy = self
        copy.name = DefaultCommunity.localizedName()
        return copy
    }
}

/// Communauté publique « Nouveaux utilisateurs », créée par le serveur :
/// chaque utilisateur y est ajouté à l'inscription, et le code 00000000
/// permet à n'importe qui de la rejoindre.
enum DefaultCommunity {
    static let id = "nouveaux-utilisateurs"
    static let joinCode = "00000000"

    static func localizedName(languageRawValue: String? = UserDefaults.standard.string(forKey: "torpille.appLanguage")) -> String {
        switch AppLanguage(rawValue: languageRawValue ?? "") ?? .system {
        case .english: return "New users"
        case .spanish: return "Nuevos usuarios"
        case .german: return "Neue Nutzer"
        case .italian: return "Nuovi utenti"
        case .portuguese: return "Novos usuários"
        case .french, .system: return "Nouveaux utilisateurs"
        }
    }
}

enum CommunityJoinRequestStatus: String, Codable {
    case pending
    case accepted
    case rejected
}

struct CommunityJoinRequest: Codable, Identifiable {
    @DocumentID var documentId: String?
    var communityId: String = ""
    var communityName: String = ""
    var requesterUid: String = ""
    var requesterPseudo: String = ""
    var requesterPhotoUrl: String?
    var requesterProfileIcon: String?
    var adminUid: String = ""
    var status: String = CommunityJoinRequestStatus.pending.rawValue
    var createdAt: Timestamp?
    var updatedAt: Timestamp?
    var resolvedAt: Timestamp?
    var reminderSentAt: Timestamp?

    var id: String { documentId ?? "\(communityId)_\(requesterUid)" }
}

struct Member: Codable, Identifiable {
    @DocumentID var documentId: String?
    var uid: String = ""
    var pseudo: String = ""
    var photoUrl: String?
    var profileIcon: String?
    var xpInCommunity: Int64 = 0
    var pendingTorpilleId: String?
    var pendingDeadlineAt: Timestamp?
    var pendingFromPseudo: String?
    var lastTorpilledAt: Timestamp?
    var lastTorpilleSentAt: Timestamp?
    var lastRespondedAt: Timestamp?
    var overdueCount: Int64 = 0
    var lastLatitude: Double?
    var lastLongitude: Double?
    var lastLocationUpdatedAt: Timestamp?
    var lastSeenTorpilleAt: Timestamp?
    var lastSeenMessageAt: Timestamp?
    var lastOpenedAt: Timestamp?
    var lastActiveAt: Timestamp?

    var id: String { uid.isEmpty ? (documentId ?? UUID().uuidString) : uid }
}

/// Emojis members can react with. Must stay identical to the list in firestore.rules
/// (isValidMessageReactionUpdate).
enum MessageReaction {
    static let allowed = ["👍", "❤️", "😂", "😮", "😢", "🔥"]
}

struct MessageReactionCount: Hashable {
    let emoji: String
    let count: Int
}

struct Message: Codable, Identifiable {
    @DocumentID var documentId: String?
    var id: String?
    var systemEvent: String?
    var type: String = "text"
    var senderUid: String = ""
    var senderPseudo: String = ""
    var text: String?
    var videoUrl: String?
    var videoBucket: String?
    var videoPath: String?
    var audioUrl: String?
    var audioBucket: String?
    var audioPath: String?
    var audioDurationSeconds: Double?
    var imageUrl: String?
    var imageBucket: String?
    var imagePath: String?
    var taggedUid: String?
    var taggedPseudo: String?
    var tagX: Double?
    var tagY: Double?
    var torpilleId: String?
    var createdAt: Timestamp?
    var savedAt: Timestamp?
    var savedByUid: String?
    var savedByPseudo: String?
    var moderationStatus: String?
    var reportCount: Int64?
    /// Emoji reactions, one per member: uid -> emoji (see MessageReaction.allowed).
    var reactions: [String: String]? = nil
    var replyToMessageId: String? = nil
    /// Renseignés quand l’auteur a supprimé le contenu (type « deleted »).
    var deletedAt: Timestamp? = nil
    var deletedByUid: String? = nil

    var stableId: String {
        if let id, !id.isEmpty {
            return id
        }
        return documentId ?? UUID().uuidString
    }

    var isSaved: Bool {
        savedAt != nil
    }

    /// Reaction counts in the fixed display order, ignoring unknown values.
    var reactionSummary: [MessageReactionCount] {
        let values = Array((reactions ?? [:]).values)
        return MessageReaction.allowed.compactMap { emoji in
            let count = values.filter { $0 == emoji }.count
            return count > 0 ? MessageReactionCount(emoji: emoji, count: count) : nil
        }
    }

    func reaction(of uid: String?) -> String? {
        guard let uid, !uid.isEmpty, let value = reactions?[uid],
              MessageReaction.allowed.contains(value) else { return nil }
        return value
    }

    var isQuarantined: Bool {
        moderationStatus != nil && moderationStatus != "visible"
    }

    /// Contenu supprimé par son auteur : seule une mention reste dans le fil.
    var isDeleted: Bool {
        type == "deleted"
    }
}

struct Torpille: Codable, Identifiable {
    var responseRequired: Bool?
    @DocumentID var documentId: String?
    var id: String?
    var fromUid: String = ""
    var fromPseudo: String?
    var toUid: String = ""
    var communityId: String = ""
    var videoUrl: String?
    var videoBucket: String?
    var videoPath: String?
    var taggedPseudo: String?
    var tagX: Double?
    var tagY: Double?
    var createdAt: Timestamp?
    var deadlineAt: Timestamp?
    var responded: Bool = false
    var respondedAt: Timestamp?
    var nextToUid: String?
    var penaltyApplied: Bool = false
    var isPublished: Bool = false
    var publishedAt: Timestamp?
    var publishedByUid: String?
    var publishedByPseudo: String?
    var communityName: String?
    var moderationStatus: String?
    var reportCount: Int64?

    var stableId: String {
        if let id, !id.isEmpty {
            return id
        }
        return documentId ?? UUID().uuidString
    }

    var isQuarantined: Bool {
        moderationStatus != nil && moderationStatus != "visible"
    }
}

struct PublishedReel: Codable, Identifiable {
    @DocumentID var documentId: String?
    var id: String?
    var torpilleId: String = ""
    var sourceMessageId: String?
    var communityId: String = ""
    var communityName: String = ""
    var authorUid: String = ""
    var authorPseudo: String = ""
    var authorPhotoUrl: String?
    var authorProfileIcon: String?
    var videoUrl: String?
    var videoBucket: String?
    var videoPath: String?
    var taggedPseudo: String?
    var createdAt: Timestamp?
    var publishedAt: Timestamp?
    var moderationStatus: String?
    var reportCount: Int64?
    /// Accord explicite de l'auteur pour que les autres utilisateurs réutilisent
    /// le son de cette Memory sur leurs torpilles. Absent = pas d'accord.
    var soundReusable: Bool?
    var soundConsentAt: Timestamp?

    var stableId: String {
        if let id, !id.isEmpty {
            return id
        }
        return documentId ?? UUID().uuidString
    }

    var allowsSoundReuse: Bool { soundReusable == true }

    var isQuarantined: Bool {
        moderationStatus != nil && moderationStatus != "visible"
    }

    enum CodingKeys: String, CodingKey {
        case documentId
        case id
        case torpilleId
        case sourceMessageId
        case communityId
        case communityName
        case authorUid
        case authorPseudo
        case authorPhotoUrl
        case authorProfileIcon
        case videoUrl
        case videoBucket
        case videoPath
        case taggedPseudo
        case createdAt
        case publishedAt
        case moderationStatus
        case reportCount
        case soundReusable
        case soundConsentAt
    }
}

/// Une ligne du classement global calculé par le serveur (top 10 ou mon rang).
struct GlobalLeaderboardEntry: Identifiable, Equatable {
    let rank: Int
    let uid: String
    let pseudo: String
    let photoUrl: String?
    let profileIcon: String?
    let xp: Int64
    var id: String { uid }

    init?(_ value: Any?) {
        guard let dict = value as? [String: Any], let uid = dict["uid"] as? String, !uid.isEmpty else { return nil }
        self.uid = uid
        self.rank = (dict["rank"] as? NSNumber)?.intValue ?? 0
        self.pseudo = dict["pseudo"] as? String ?? ""
        self.photoUrl = dict["photoUrl"] as? String
        self.profileIcon = dict["profileIcon"] as? String
        self.xp = (dict["xp"] as? NSNumber)?.int64Value ?? 0
    }
}

/// Réponse de la fonction serveur getGlobalLeaderboard.
struct GlobalLeaderboardResult: Equatable {
    var top: [GlobalLeaderboardEntry] = []
    var me: GlobalLeaderboardEntry?
    var totalPlayers: Int = 0
}

/// Son d'une Memory que son auteur a autorisé à réutiliser.
struct MemorySound: Identifiable, Equatable {
    let id: String
    let authorUid: String
    let authorPseudo: String
    let videoUrl: String?
    let videoPath: String?
    let videoBucket: String?
}

/// Choix de l'utilisateur sur la réutilisation du son de ses Memories,
/// retenu sur l'appareil : nil = jamais répondu.
enum MemorySoundConsent {
    private static func key(_ uid: String) -> String { "memorySoundsDefault.\(uid)" }

    static func defaultChoice(uid: String) -> Bool? {
        guard !uid.isEmpty, UserDefaults.standard.object(forKey: key(uid)) != nil else { return nil }
        return UserDefaults.standard.bool(forKey: key(uid))
    }

    static func setDefaultChoice(_ value: Bool, uid: String) {
        guard !uid.isEmpty else { return }
        UserDefaults.standard.set(value, forKey: key(uid))
    }

    /// La question « toutes mes Memories ? » a déjà été posée sur cet appareil.
    static func wasAsked(uid: String) -> Bool {
        defaultChoice(uid: uid) != nil || UserDefaults.standard.bool(forKey: "memorySoundsAsked.\(uid)")
    }

    static func markAsked(uid: String) {
        guard !uid.isEmpty else { return }
        UserDefaults.standard.set(true, forKey: "memorySoundsAsked.\(uid)")
    }
}

/// Fournit les sons des Memories à l'éditeur vidéo (VideoPicker), qui n'a pas
/// accès aux repositories. Branché au démarrage de l'app.
@MainActor
enum MemorySoundLibrary {
    static var loadSounds: (() async -> [MemorySound])?
    static var resolveURL: ((MemorySound) async throws -> URL)?
}

enum ReportReason: String, Codable, CaseIterable, Identifiable {
    case harassment
    case sexualContent
    case violenceThreat
    case dangerousChallenge
    case hateSpeech
    case spam
    case unwantedContent
    case copyright
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .harassment: return "Harcèlement"
        case .sexualContent: return "Contenu sexuel"
        case .violenceThreat: return "Violence ou menace"
        case .dangerousChallenge: return "Défi dangereux"
        case .hateSpeech: return "Discours haineux"
        case .spam: return "Spam"
        case .unwantedContent: return "Contenu non désiré"
        case .copyright: return "Droits d'auteur"
        case .other: return "Autre"
        }
    }
}

enum ReportedContentType: String, Codable {
    case message
    case torpille
    case reel
    case profile
}

struct BlockedUser: Codable, Identifiable {
    @DocumentID var documentId: String?
    var blockedUid: String = ""
    var pseudo: String = ""
    var photoUrl: String?
    var profileIcon: String?
    var createdAt: Timestamp?

    var id: String { blockedUid.isEmpty ? (documentId ?? UUID().uuidString) : blockedUid }
}

struct UploadedVideo {
    let bucket: String
    let storagePath: String
    let downloadURL: String
}

struct UploadedAudio {
    let bucket: String
    let storagePath: String
    let downloadURL: String
    let durationSeconds: Double
}

struct UploadedImage {
    let bucket: String
    let storagePath: String
    let downloadURL: String
}

struct SignedURLResponse: Codable {
    let signedUrl: String
}

struct MapMemberAnnotation: Identifiable, Equatable {
    let id: String
    let pseudo: String
    let latitude: Double
    let longitude: Double
    let subtitle: String
    let photoUrl: String?
    let profileIcon: String?
    let lastTorpilleTimeText: String
    var locationUpdatedAt: Date? = nil
}


enum CommunityNotificationMode: String, Codable, CaseIterable, Identifiable {
    case all
    case mentionsOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "Tout"
        case .mentionsOnly:
            return "Seulement moi"
        }
    }
}

struct CommunityNotificationPreference: Codable, Identifiable {
    var communityId: String
    var communityName: String
    var mode: CommunityNotificationMode = .all
    var updatedAt: Timestamp?

    var id: String { communityId }
}

/// One atomic navigation request, retained until authentication and profile setup finish.
struct NotificationNavigation: Equatable, Identifiable {
    let id = UUID()
    let destination: String
    let communityId: String?
    let messageId: String?
    let torpilleId: String?

    init(userInfo: [AnyHashable: Any]) {
        func identifier(_ key: String) -> String? {
            guard let value = userInfo[key] as? String else { return nil }
            let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty, clean.utf8.count <= 1500, !clean.contains("/") else { return nil }
            return clean
        }
        communityId = identifier("communityId")
        messageId = identifier("messageId")
        torpilleId = identifier("torpilleId")
        let requested = userInfo["destination"] as? String
        // Older pushes used notificationCenter for discussion messages.
        if communityId != nil && (messageId != nil || torpilleId != nil || requested == "communityDiscussion") {
            destination = "communityDiscussion"
        } else if communityId != nil && requested == "communityInfo" {
            destination = "communityInfo"
        } else {
            destination = "notificationCenter"
        }
    }

    func messageIdentifier(in messages: [Message]) -> String? {
        messages.first { message in
            (messageId != nil && message.stableId == messageId)
                || (torpilleId != nil && (message.torpilleId == torpilleId || message.stableId == torpilleId))
        }?.stableId
    }

    var hasContentTarget: Bool { messageId != nil || torpilleId != nil }
}

struct AppNotificationItem: Codable, Identifiable, Equatable {
    var id: String
    var communityId: String
    var communityName: String
    var title: String
    var body: String
    var createdAt: Date = Date()
    var isRead: Bool = false
    var deepLink: String = "notificationCenter"
    var messageId: String? = nil
    var torpilleId: String? = nil

    var navigationPayload: [AnyHashable: Any] {
        var payload: [AnyHashable: Any] = ["destination": deepLink, "communityId": communityId]
        // Preserve links for notifications persisted by earlier app versions.
        if let messageId { payload["messageId"] = messageId }
        else if id.hasPrefix("message_") { payload["messageId"] = String(id.dropFirst("message_".count)) }
        if let torpilleId { payload["torpilleId"] = torpilleId }
        else if id.hasPrefix("torpille_") { payload["torpilleId"] = String(id.dropFirst("torpille_".count)) }
        return payload
    }
}

struct PublicFriend: Codable, Identifiable {
    @DocumentID var documentId: String?
    var uid: String = ""
    var pseudo: String = ""
    var photoUrl: String?
    var profileIcon: String?
    var createdAt: Timestamp?

    var id: String { uid.isEmpty ? (documentId ?? UUID().uuidString) : uid }
}

enum FriendRequestStatus: String, Codable {
    case pending
    case accepted
    case rejected
}

struct FriendRequest: Codable, Identifiable {
    @DocumentID var documentId: String?
    var fromUid: String = ""
    var fromPseudo: String = ""
    var fromPhotoUrl: String?
    var fromProfileIcon: String?
    var toUid: String = ""
    var toPseudo: String = ""
    var status: String = FriendRequestStatus.pending.rawValue
    var createdAt: Timestamp?
    var updatedAt: Timestamp?

    var id: String { documentId ?? "\(fromUid)_\(toUid)" }
}

struct FriendRemoval: Codable, Identifiable {
    @DocumentID var documentId: String?
    var actorUid: String = ""
    var actorPseudo: String = ""
    var toUid: String = ""
    var type: String = "friendRemoved"
    var createdAt: Timestamp?

    var id: String { documentId ?? UUID().uuidString }
}


struct HomeAnnouncement: Identifiable {
    let id: String
    let title: String
    let body: String
    let imageUrls: [URL]
    let priority: Int

    init?(id: String, data: [String: Any]) {
        guard data["published"] as? Bool == true else { return nil }
        if let audience = data["platforms"] {
            guard let platforms = audience as? [String],
                  platforms.isEmpty || platforms.contains(where: {
                      $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "ios"
                  }) else { return nil }
        }
        self.id = id
        title = String(((data["title"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(160))
        body = String(((data["body"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(6000))
        var seen = Set<String>()
        imageUrls = Array(((data["imageUrls"] as? [Any]) ?? []).compactMap { $0 as? String }
            .compactMap { value -> URL? in
                let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let url = URL(string: clean), url.scheme == "https", let host = url.host, !host.isEmpty,
                      seen.insert(clean).inserted else { return nil }
                return url
            }.prefix(5))
        priority = (data["priority"] as? NSNumber)?.intValue ?? 0
        guard !title.isEmpty || !body.isEmpty || !imageUrls.isEmpty else { return nil }
    }
}

struct WeeklyRankingWindow: Codable, Equatable {
    var day: Int = 1 // ISO weekday: Monday = 1, Sunday = 7
    var startMinute: Int = 540
    var endMinute: Int = 1320
}

// A weekly clock time is not an instant on today's date: using today's local
// midnight shifts the picker by an hour on daylight-saving transitions.
enum RankingClockTime {
    static let timeZone = TimeZone(secondsFromGMT: 0)!
    static func date(minutes: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(minutes * 60))
    }
    static func minutes(in date: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}
struct DatedRankingWindow: Codable, Equatable {
    var startMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    var endMs: Int64 = Int64(Date().addingTimeInterval(3600).timeIntervalSince1970 * 1000)
}
struct RankingSchedule: Codable, Equatable {
    var fullTime = true
    var timeZone = TimeZone.current.identifier
    var weekly: [WeeklyRankingWindow] = []
    var dates: [DatedRankingWindow] = []
    func isActive(at date: Date = Date()) -> Bool {
        if fullTime { return true }
        let ms = Int64(date.timeIntervalSince1970 * 1000)
        if dates.contains(where: { ms >= $0.startMs && ms < $0.endMs }) { return true }
        guard let zone = TimeZone(identifier: timeZone) else { return false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let day = (calendar.component(.weekday, from: date) + 5) % 7 + 1
        let minute = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        return weekly.contains { window in
            if window.startMinute < window.endMinute {
                return day == window.day && minute >= window.startMinute && minute < window.endMinute
            }
            return (day == window.day && minute >= window.startMinute) || (day == window.day % 7 + 1 && minute < window.endMinute)
        }
    }
    var payload: [String: Any] {
        ["fullTime": fullTime, "timeZone": timeZone,
         "weekly": weekly.map { ["day": $0.day, "startMinute": $0.startMinute, "endMinute": $0.endMinute] },
         "dates": dates.map { ["startMs": $0.startMs, "endMs": $0.endMs] }]
    }
}

extension Member {
    /// XP de la communauté décroissante ; à égalité, ordre alphabétique du pseudo.
    static func sortedByCommunityXP(_ members: [Member]) -> [Member] {
        members.sorted { lhs, rhs in
            if lhs.xpInCommunity != rhs.xpInCommunity { return lhs.xpInCommunity > rhs.xpInCommunity }
            return lhs.pseudo.localizedCaseInsensitiveCompare(rhs.pseudo) == .orderedAscending
        }
    }
}


/// Anniversaires (01/12/2026). Le jour J est évalué dans le fuseau horaire de
/// l'utilisateur connecté (celui qui regarde), pas de la personne fêtée.
enum BirthdayCalendar {
    /// « MM-dd » du jour choisi, dans le calendrier de la personne qui saisit sa date.
    static func monthDay(from date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.month, .day], from: date)
        return String(format: "%02d-%02d", parts.month ?? 1, parts.day ?? 1)
    }

    /// Anciennes dates sans « MM-dd » : même fuseau que la notification serveur.
    static func legacyMonthDay(from date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris") ?? .current
        return monthDay(from: date, calendar: calendar)
    }

    /// Vrai si « MM-dd » tombe aujourd'hui pour l'utilisateur connecté.
    /// Le 29 février est fêté le 28 les années non bissextiles.
    static func isToday(_ monthDay: String, now: Date = Date(), calendar: Calendar = .current) -> Bool {
        let parts = monthDay.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2 else { return false }
        let today = calendar.dateComponents([.year, .month, .day], from: now)
        if parts[0] == 2 && parts[1] == 29 {
            let year = today.year ?? 2000
            let isLeap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            if !isLeap { return today.month == 2 && today.day == 28 }
        }
        return today.month == parts[0] && today.day == parts[1]
    }
}
