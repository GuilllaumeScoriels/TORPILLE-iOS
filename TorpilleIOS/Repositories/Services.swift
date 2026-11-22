import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import AVFoundation
import UserNotifications
@preconcurrency import CoreLocation
import FirebaseAuth
import FirebaseCore
import FirebaseFunctions
import FirebaseFirestore
import FirebaseMessaging
import FirebaseStorage
import ImageIO

extension Notification.Name {
    static let torpilleDidReceiveFCMToken = Notification.Name("torpilleDidReceiveFCMToken")
    /// Publiées par l’écran d’une communauté (userInfo["communityId"]) pour le badge de l’icône.
    static let torpilleCommunityDidOpen = Notification.Name("torpilleCommunityDidOpen")
    static let torpilleCommunityDidClose = Notification.Name("torpilleCommunityDidClose")
}

enum PushRegistrationDiagnostics {
    static func log(_ message: String) {
        #if DEBUG
        // Never log device tokens or account identifiers.
        print("[Push]", message)
        #endif
    }
}

enum MediaAudioSession {
    static func activatePlayback() throws {
        let session = AVAudioSession.sharedInstance()
        // A2DP is already supported by the playback category. Passing the
        // allowBluetoothA2DP option here can make AVAudioSession reject the
        // category/mode combination with OSStatus -50 on physical devices,
        // especially just after a playAndRecord voice-recording session.
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true)
    }
}

private func debugDescribeStorageError(_ error: Error) -> String {
    let nsError = error as NSError
    return "domain=\(nsError.domain) code=\(nsError.code) userInfo=\(nsError.userInfo)"
}

@MainActor
final class LocationService: NSObject, ObservableObject {
    private let manager = CLLocationManager()
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?
    private var authorizationContinuation: CheckedContinuation<Void, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    /// Autorisation déjà accordée : permet une mise à jour automatique sans
    /// jamais afficher la demande système en dehors d'une action de l'utilisateur.
    var isAuthorized: Bool {
        let status = manager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }

    func requestPermissionIfNeeded() async throws {
        let status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            return
        }
        guard status == .notDetermined else {
            throw TorpilleError.locationUnavailable
        }
        if authorizationContinuation != nil {
            throw TorpilleError.locationUnavailable
        }

        try await withCheckedThrowingContinuation { continuation in
            authorizationContinuation = continuation
            manager.requestWhenInUseAuthorization()
        }
    }

    func currentLocation() async throws -> CLLocation {
        try await requestPermissionIfNeeded()

        let status = manager.authorizationStatus
        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            throw TorpilleError.locationUnavailable
        }
        if locationContinuation != nil {
            throw TorpilleError.locationUnavailable
        }

        return try await withCheckedThrowingContinuation { continuation in
            locationContinuation = continuation
            manager.requestLocation()
        }
    }
}

extension LocationService: @preconcurrency CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            authorizationContinuation?.resume()
            authorizationContinuation = nil
        case .denied, .restricted:
            authorizationContinuation?.resume(throwing: TorpilleError.locationUnavailable)
            authorizationContinuation = nil
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        locationContinuation?.resume(returning: location)
        locationContinuation = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationContinuation?.resume(throwing: error)
        locationContinuation = nil
    }
}

@MainActor
final class AudioRecorderService: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published private(set) var isRecording = false
    @Published private(set) var recordedFileURL: URL?
    @Published private(set) var recordedDurationSeconds: Double = 0

    private var recorder: AVAudioRecorder?

    func startRecording() async throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker, AVAudioSession.CategoryOptions(rawValue: 0x4) /* Bluetooth HFP */])
        try session.setActive(true)

        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            break
        case .denied:
            throw TorpilleError.missingData("L'accès au microphone est refusé.")
        case .undetermined:
            let granted = await withCheckedContinuation { continuation in
                AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
            }
            guard granted else {
                throw TorpilleError.missingData("L'accès au microphone est nécessaire pour envoyer un vocal.")
            }
        @unknown default:
            throw TorpilleError.missingData("Impossible de vérifier l'autorisation du microphone.")
        }

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: destination, settings: settings)
        recorder.delegate = self
        recorder.isMeteringEnabled = true
        guard recorder.record() else {
            throw TorpilleError.uploadFailed("Le démarrage de l'enregistrement vocal a échoué.")
        }

        self.recorder = recorder
        self.recordedFileURL = nil
        self.recordedDurationSeconds = 0
        self.isRecording = true
    }

    func stopRecording() throws -> URL {
        guard let recorder else {
            throw TorpilleError.missingData("Aucun enregistrement vocal en cours.")
        }

        recorder.stop()
        recordedDurationSeconds = recorder.currentTime
        recordedFileURL = recorder.url
        isRecording = false
        self.recorder = nil
        return recorder.url
    }

    func clear() {
        if let recorder, recorder.isRecording {
            recorder.stop()
        }
        recorder = nil
        isRecording = false
        recordedFileURL = nil
        recordedDurationSeconds = 0
    }

    func discardRecording() {
        let fileURL = recordedFileURL ?? recorder?.url
        clear()
        guard let fileURL else { return }
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch where (error as NSError).code == NSFileNoSuchFileError {
            // The temporary recording was already removed.
        } catch {
            print("⚠️ Unable to delete discarded voice recording:", error.localizedDescription)
        }
    }
}

final class VideoTransferService {
    private let configuredBucket: String
    private let candidateBuckets: [String]
    private let functions = Functions.functions(region: "europe-west1")

    init() {
        let rawBucket = Self.readConfiguredBucket()
        configuredBucket = Self.normalizedBucketName(from: rawBucket)
        candidateBuckets = configuredBucket.isEmpty ? [] : [configuredBucket]
    }

    func uploadCommunityVideo(communityId: String, localFileURL: URL, filename: String) async throws -> UploadedVideo {
        let preparedURL = try await prepareVideoForUpload(from: localFileURL)
        defer { try? FileManager.default.removeItem(at: preparedURL) }
        let optimizedFilename = (filename as NSString).deletingPathExtension + "." + preparedURL.pathExtension
        let path = "communities/\(communityId)/videos/\(optimizedFilename)"
        let bucket = try await uploadFile(localFileURL: preparedURL, storagePath: path)
        let url = try await resolveStoragePlaybackURL(path: path, bucket: bucket)
        return UploadedVideo(bucket: bucket, storagePath: path, downloadURL: url.absoluteString)
    }

    func uploadCommunityAudio(communityId: String, localFileURL: URL, filename: String, durationSeconds: Double) async throws -> UploadedAudio {
        let path = "communities/\(communityId)/audios/\(filename)"
        let bucket = try await uploadFile(localFileURL: localFileURL, storagePath: path)
        let url = try await resolveStoragePlaybackURL(path: path, bucket: bucket)
        return UploadedAudio(bucket: bucket, storagePath: path, downloadURL: url.absoluteString, durationSeconds: durationSeconds)
    }

    func uploadCommunityImage(communityId: String, localFileURL: URL, filename: String) async throws -> UploadedImage {
        let preparedURL = try prepareImageForUpload(from: localFileURL)
        defer { try? FileManager.default.removeItem(at: preparedURL) }
        let optimizedFilename = (filename as NSString).deletingPathExtension + ".jpg"
        let path = "communities/\(communityId)/images/\(optimizedFilename)"
        let bucket = try await uploadFile(localFileURL: preparedURL, storagePath: path)
        let url = try await resolveStoragePlaybackURL(path: path, bucket: bucket)
        return UploadedImage(bucket: bucket, storagePath: path, downloadURL: url.absoluteString)
    }

    func uploadProfileImage(uid: String, imageData: Data) async throws -> UploadedImage {
        try await ensureAuthenticatedSession()
        print("✅ ensureAuthenticatedSession ok")

        // One stable object per account prevents profile-picture versions from
        // accumulating every time the user updates their profile.
        let path = "users/\(uid)/profile/avatar.jpg"
        var lastError: Error?
        var attemptedBuckets: [String] = []

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        metadata.cacheControl = "public,max-age=3600"

        for bucket in candidateBuckets {
            attemptedBuckets.append(bucket)
            var uploadCompleted = false
            do {
                let storage = Self.storage(for: bucket)
                let ref = storage.reference(withPath: path)
                _ = try await ref.putDataAsync(imageData, metadata: metadata)
                uploadCompleted = true
                let downloadURL = try await ref.downloadURL()
                return UploadedImage(bucket: bucket, storagePath: path, downloadURL: downloadURL.absoluteString)
            } catch {
                lastError = error
                // Once the bytes were written, never retry in another bucket:
                // doing so would create a second unreferenced profile image.
                if uploadCompleted { break }
            }
        }

        throw mapStorageUploadError(lastError ?? TorpilleError.uploadFailed("Échec d'envoi image Firebase Storage."), buckets: attemptedBuckets)
    }

    func resolvePlaybackURL(videoPath: String, videoBucket: String?) async throws -> URL {
        guard let user = Auth.auth().currentUser else {
            throw TorpilleError.notAuthenticated
        }

        _ = try await user.getIDTokenResult(forcingRefresh: false)

        var payload: [String: Any] = [
            "path": videoPath,
            "expiresIn": 3600
        ]
        if let videoBucket, !videoBucket.isEmpty {
            payload["bucket"] = videoBucket
        }

        do {
            let result = try await functions.httpsCallable("videoSignedUrl").call(payload)
            if let data = result.data as? [String: Any],
               let signedURLString = data["signedUrl"] as? String,
               let url = URL(string: signedURLString) {
                return url
            }
        } catch {
            print("⚠️ videoSignedUrl failed, fallback to Storage downloadURL:", error)
        }

        return try await resolveStoragePlaybackURL(path: videoPath, bucket: videoBucket)
    }

    func resolveStoragePlaybackURL(path: String, bucket: String?) async throws -> URL {
        guard Auth.auth().currentUser != nil else {
            throw TorpilleError.notAuthenticated
        }

        let storage: Storage
        if let bucket, !bucket.isEmpty {
            storage = Storage.storage(url: "gs://\(bucket)")
        } else {
            storage = Storage.storage()
        }

        let ref = storage.reference(withPath: path)
        return try await ref.downloadURL()
    }


    @discardableResult
    private func uploadFile(localFileURL: URL, storagePath: String) async throws -> String {
        let metadata = makeMetadata(for: localFileURL)

        print("📍 VideoTransferService.uploadFile")
        print("🪣 configuredBucket =", configuredBucket)
        print("🪣 candidateBuckets =", candidateBuckets)
        print("🪣 storagePath =", storagePath)
        print("📁 localFileURL =", localFileURL.path)
        print("📁 file exists =", FileManager.default.fileExists(atPath: localFileURL.path))
        print("📁 metadata.contentType =", metadata.contentType ?? "nil")

        let fileSize = try localFileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        print("📁 file size =", fileSize)
        guard fileSize > 0 else {
            throw TorpilleError.uploadFailed("Le fichier sélectionné est vide ou inaccessible.")
        }

        try await ensureAuthenticatedSession()
        print("✅ ensureAuthenticatedSession ok")

        var lastError: Error?
        var attemptedBuckets: [String] = []

        for bucket in candidateBuckets {
            attemptedBuckets.append(bucket)
            do {
                let storage = Self.storage(for: bucket)
                print("🪣 bucket =", storage.reference().bucket)
                print("🪣 full path =", storagePath)
                let ref = storage.reference(withPath: storagePath)
                _ = try await ref.putFileAsync(from: localFileURL, metadata: metadata)
                print("✅ putFileAsync ok on bucket =", bucket)
                return bucket
            } catch {
                print("🔥 putDataAsync failed on bucket \(bucket):", debugDescribeStorageError(error))
                lastError = error
            }
        }

        throw mapStorageUploadError(lastError ?? TorpilleError.uploadFailed("Échec d'envoi Firebase Storage."), buckets: attemptedBuckets)
    }

    private static func readConfiguredBucket() -> String {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let dict = NSDictionary(contentsOfFile: path) as? [String: Any],
              let bucket = dict["STORAGE_BUCKET"] as? String,
              !bucket.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return ""
        }
        return bucket.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func normalizedBucketName(from rawBucket: String) -> String {
        let clean = rawBucket
            .replacingOccurrences(of: "gs://", with: "")
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "/", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if !clean.isEmpty {
            return clean
        }

        if let app = FirebaseApp.app(),
           let fallbackBucket = app.options.storageBucket,
           !fallbackBucket.isEmpty {
            return normalizedBucketName(from: fallbackBucket)
        }

        if let projectID = FirebaseApp.app()?.options.projectID,
           !projectID.isEmpty {
            return "\(projectID).firebasestorage.app"
        }

        return ""
    }

    private static func makeCandidateBuckets(configuredBucket: String) -> [String] {
        var buckets: [String] = []

        func append(_ raw: String?) {
            guard let raw else { return }
            let normalized = normalizedBucketName(from: raw)
            guard !normalized.isEmpty, !buckets.contains(normalized) else { return }
            buckets.append(normalized)
        }

        append(configuredBucket)
        append(readConfiguredBucket())
        append(FirebaseApp.app()?.options.storageBucket)

        if buckets.isEmpty,
           let projectID = FirebaseApp.app()?.options.projectID,
           !projectID.isEmpty {
            append("\(projectID).firebasestorage.app")
        }

        return buckets
    }

    private func ensureAuthenticatedSession() async throws {
        guard let user = Auth.auth().currentUser else {
            throw TorpilleError.notAuthenticated
        }

        print("🔐 ensureAuthenticatedSession uid =", user.uid)
        do {
            let result = try await user.getIDTokenResult(forcingRefresh: false)
            print("✅ ensureAuthenticatedSession token refresh ok")
            print("🔐 authTime =", result.authDate)
            print("🔐 expiration =", result.expirationDate)
        } catch {
            print("🔥 ensureAuthenticatedSession failed:", debugDescribeStorageError(error))
            throw error
        }
    }

    private static func storage(for bucket: String) -> Storage {
        if let defaultBucket = FirebaseApp.app()?.options.storageBucket,
           normalizedBucketName(from: defaultBucket) == normalizedBucketName(from: bucket) {
            return Storage.storage()
        }
        return Storage.storage(url: "gs://\(bucket)")
    }

    private func makeMetadata(for localFileURL: URL) -> StorageMetadata {
        let metadata = StorageMetadata()
        metadata.cacheControl = "public,max-age=31536000,immutable"

        let ext = localFileURL.pathExtension.lowercased()
        if let utType = UTType(filenameExtension: ext),
           let mime = utType.preferredMIMEType {
            metadata.contentType = mime
        } else if ext == "mov" {
            metadata.contentType = "video/quicktime"
        } else if ext == "mp4" {
            metadata.contentType = "video/mp4"
        } else if ext == "m4a" {
            metadata.contentType = "audio/mp4"
        } else {
            metadata.contentType = "application/octet-stream"
        }

        return metadata
    }

    private func prepareVideoForUpload(from sourceURL: URL) async throws -> URL {
        let asset = AVURLAsset(url: sourceURL)
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetMediumQuality) else {
            throw TorpilleError.uploadFailed("Cette vidéo ne peut pas être préparée pour l’envoi.")
        }

        let outputType: AVFileType = exporter.supportedFileTypes.contains(.mp4) ? .mp4 : .mov
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(outputType == .mp4 ? "mp4" : "mov")
        exporter.outputURL = destination
        exporter.outputFileType = outputType
        exporter.shouldOptimizeForNetworkUse = true

        let exportBox = UncheckedSendableBox(exporter)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            exportBox.value.exportAsynchronously {
                let exporter = exportBox.value
                switch exporter.status {
                case .completed:
                    continuation.resume()
                case .failed, .cancelled:
                    continuation.resume(throwing: exporter.error ?? TorpilleError.uploadFailed("La préparation de la vidéo a échoué."))
                default:
                    continuation.resume(throwing: TorpilleError.uploadFailed("La préparation de la vidéo a été interrompue."))
                }
            }
        }

        let fileSize = try destination.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard fileSize > 0, fileSize < 200 * 1024 * 1024 else {
            try? FileManager.default.removeItem(at: destination)
            throw TorpilleError.uploadFailed("La vidéo est trop volumineuse. Choisis une vidéo plus courte.")
        }
        return destination
    }

    private func prepareImageForUpload(from sourceURL: URL) throws -> URL {
        guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil) else {
            throw TorpilleError.uploadFailed("Cette image ne peut pas être préparée pour l’envoi.")
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2_048,
            kCGImageSourceShouldCacheImmediately: false
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw TorpilleError.uploadFailed("La réduction de l’image a échoué.")
        }

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("jpg")
        guard let output = CGImageDestinationCreateWithURL(destination as CFURL, "public.jpeg" as CFString, 1, nil) else {
            throw TorpilleError.uploadFailed("Impossible de créer l’image optimisée.")
        }
        CGImageDestinationAddImage(output, image, [kCGImageDestinationLossyCompressionQuality: 0.78] as CFDictionary)
        guard CGImageDestinationFinalize(output) else {
            try? FileManager.default.removeItem(at: destination)
            throw TorpilleError.uploadFailed("Impossible d’enregistrer l’image optimisée.")
        }
        return destination
    }

    private func mapStorageUploadError(_ error: Error, buckets: [String]) -> Error {
        logDiagnostic(error)
        return TorpilleError.uploadFailed(UserFacingError.message(for: error))
    }
}


@MainActor
final class NotificationCenterService: NSObject, ObservableObject {
    @Published private(set) var items: [AppNotificationItem] = []
    @Published private(set) var friendRequests: [FriendRequest] = []
    @Published private(set) var communityJoinRequests: [CommunityJoinRequest] = []
    @Published private(set) var communities: [Community] = []
    @Published private(set) var preferencesByCommunityId: [String: CommunityNotificationPreference] = [:]
    @Published var pendingNavigation: NotificationNavigation?
    @Published private(set) var notificationAuthorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var notificationSoundEnabled = false
    @Published private(set) var notificationLockScreenEnabled = false
    @Published private(set) var pushRegistrationError: String?
    @Published private(set) var isPushRegistered = false

    private let communityRepository: CommunityRepository
    private let userRepository: UserRepository
    private let languageService: AppLanguageService
    private let auth = Auth.auth()
    private let db = Firestore.firestore()
    private let notificationCenter = UNUserNotificationCenter.current()

    private var communitiesRegistration: ListenerRegistration?
    private var messageRegistrations: [String: ListenerRegistration] = [:]
    private var torpilleRegistrations: [String: ListenerRegistration] = [:]
    private var preferenceRegistrations: [String: ListenerRegistration] = [:]
    private var friendRequestsRegistration: ListenerRegistration?
    private var outgoingFriendRequestsRegistration: ListenerRegistration?
    private var friendRemovalsRegistration: ListenerRegistration?
    private var incomingCommunityJoinRequestsRegistration: ListenerRegistration?
    private var outgoingCommunityJoinRequestsRegistration: ListenerRegistration?
    // Badge de l’icône : communautés avec du nouveau non ouvertes (état tenu par le
    // serveur dans users/{uid}/badge/state) + torpilles auxquelles répondre.
    private var badgeStateRegistration: ListenerRegistration?
    private var memberRegistrations: [String: ListenerRegistration] = [:]
    private var unreadBadgeCommunityIds: Set<String> = []
    private var pendingTorpilleCommunityIds: Set<String> = []
    private var hasLoadedCommunitiesForBadge = false
    private var activeCommunityId: String?
    private var communityVisibilityObservers: [NSObjectProtocol] = []
    private var initialMessageIdsByCommunity: [String: Set<String>] = [:]
    private var initialTorpilleIdsByCommunity: [String: Set<String>] = [:]
    private var latestMessagesByCommunity: [String: [Message]] = [:]
    private var initialIncomingFriendRequestIds: Set<String>?
    private var knownOutgoingFriendRequestStatuses: [String: String] = [:]
    private var knownOutgoingCommunityJoinRequestStatuses: [String: String] = [:]
    private var startedUID: String?

    private let itemsStorageKey = "torpille.localNotificationItems"
    private let maxStoredItems = 200
    private let activityRetentionInterval: TimeInterval = 14 * 24 * 60 * 60
    private var tokenObserver: NSObjectProtocol?
    private var isRequestingAuthorization = false

    init(communityRepository: CommunityRepository, userRepository: UserRepository, languageService: AppLanguageService) {
        self.communityRepository = communityRepository
        self.userRepository = userRepository
        self.languageService = languageService
        super.init()
        loadPersistedItems()
        notificationCenter.delegate = self
        tokenObserver = NotificationCenter.default.addObserver(
            forName: .torpilleDidReceiveFCMToken,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let token = notification.userInfo?["token"] as? String else { return }
            Task {
                await self.savePushToken(token)
            }
        }
        communityVisibilityObservers = [
            NotificationCenter.default.addObserver(forName: .torpilleCommunityDidOpen, object: nil, queue: .main) { [weak self] notification in
                guard let communityId = notification.userInfo?["communityId"] as? String else { return }
                Task { @MainActor in self?.communityDidOpen(communityId) }
            },
            NotificationCenter.default.addObserver(forName: .torpilleCommunityDidClose, object: nil, queue: .main) { [weak self] notification in
                guard let communityId = notification.userInfo?["communityId"] as? String else { return }
                Task { @MainActor in self?.communityDidClose(communityId) }
            }
        ]
    }

    var unreadCount: Int {
        items.filter { !$0.isRead }.count + communityJoinRequests.count
    }

    func start() {
        let uid = auth.currentUser?.uid ?? ""
        guard !uid.isEmpty else {
            stop()
            return
        }

        guard startedUID != uid else { return }
        stopListenersOnly()
        startedUID = uid
        isPushRegistered = false
        pushRegistrationError = nil
        Task {
            await requestAuthorizationIfNeeded()
        }

        communitiesRegistration = communityRepository.observeCommunitiesForMe { [weak self] values in
            guard let self else { return }
            DispatchQueue.main.async {
                self.communities = values
                self.hasLoadedCommunitiesForBadge = true
                self.attachListeners(to: values)
                self.applyBadgeCount()
            }
        }

        badgeStateRegistration = db.collection("users").document(uid)
            .collection("badge").document("state")
            .addSnapshotListener { [weak self] snapshot, _ in
                let unread = (snapshot?.data()?["unreadCommunities"] as? [String: Any]) ?? [:]
                let ids = Set(unread.keys)
                DispatchQueue.main.async {
                    self?.handleBadgeState(ids)
                }
            }

        friendRequestsRegistration = db.collection("friendRequests")
            .whereField("toUid", isEqualTo: uid)
            .whereField("status", isEqualTo: FriendRequestStatus.pending.rawValue)
            .addSnapshotListener { [weak self] snapshot, _ in
                let values = snapshot?.documents.compactMap { try? $0.data(as: FriendRequest.self) } ?? []
                DispatchQueue.main.async {
                    self?.handleIncomingFriendRequests(values)
                }
            }

        outgoingFriendRequestsRegistration = db.collection("friendRequests")
            .whereField("fromUid", isEqualTo: uid)
            .addSnapshotListener { [weak self] snapshot, _ in
                let values = snapshot?.documents.compactMap { try? $0.data(as: FriendRequest.self) } ?? []
                DispatchQueue.main.async {
                    self?.handleOutgoingFriendRequests(values)
                }
            }

        friendRemovalsRegistration = db.collection("friendRemovals")
            .whereField("toUid", isEqualTo: uid)
            .addSnapshotListener { [weak self] snapshot, _ in
                let values = snapshot?.documents.compactMap { try? $0.data(as: FriendRemoval.self) } ?? []
                DispatchQueue.main.async {
                    self?.handleFriendRemovals(values)
                }
            }

        incomingCommunityJoinRequestsRegistration = db.collection("communityJoinRequests")
            .whereField("adminUid", isEqualTo: uid)
            .addSnapshotListener { [weak self] snapshot, _ in
                let values = snapshot?.documents.compactMap { try? $0.data(as: CommunityJoinRequest.self) } ?? []
                DispatchQueue.main.async { self?.handleIncomingCommunityJoinRequests(values) }
            }

        outgoingCommunityJoinRequestsRegistration = db.collection("communityJoinRequests")
            .whereField("requesterUid", isEqualTo: uid)
            .addSnapshotListener { [weak self] snapshot, _ in
                let values = snapshot?.documents.compactMap { try? $0.data(as: CommunityJoinRequest.self) } ?? []
                DispatchQueue.main.async { self?.handleOutgoingCommunityJoinRequests(values) }
            }
    }

    func stop() {
        let currentStartedUID = startedUID
        let currentToken = Messaging.messaging().fcmToken
        if let currentStartedUID, let currentToken, !currentToken.isEmpty {
            Task {
                try? await userRepository.unregisterFCMToken(currentToken, for: currentStartedUID)
            }
        }
        stopListenersOnly()
        startedUID = nil
        isPushRegistered = false
        pushRegistrationError = nil
        communities = []
        preferencesByCommunityId = [:]
    }

    private func stopListenersOnly() {
        communitiesRegistration?.remove()
        communitiesRegistration = nil
        messageRegistrations.values.forEach { $0.remove() }
        torpilleRegistrations.values.forEach { $0.remove() }
        preferenceRegistrations.values.forEach { $0.remove() }
        friendRequestsRegistration?.remove()
        outgoingFriendRequestsRegistration?.remove()
        friendRemovalsRegistration?.remove()
        incomingCommunityJoinRequestsRegistration?.remove()
        outgoingCommunityJoinRequestsRegistration?.remove()
        badgeStateRegistration?.remove()
        badgeStateRegistration = nil
        memberRegistrations.values.forEach { $0.remove() }
        memberRegistrations.removeAll()
        unreadBadgeCommunityIds.removeAll()
        pendingTorpilleCommunityIds.removeAll()
        hasLoadedCommunitiesForBadge = false
        messageRegistrations.removeAll()
        torpilleRegistrations.removeAll()
        preferenceRegistrations.removeAll()
        friendRequestsRegistration = nil
        outgoingFriendRequestsRegistration = nil
        friendRemovalsRegistration = nil
        incomingCommunityJoinRequestsRegistration = nil
        outgoingCommunityJoinRequestsRegistration = nil
        friendRequests = []
        communityJoinRequests = []
        initialMessageIdsByCommunity.removeAll()
        initialTorpilleIdsByCommunity.removeAll()
        latestMessagesByCommunity.removeAll()
        initialIncomingFriendRequestIds = nil
        knownOutgoingFriendRequestStatuses.removeAll()
        knownOutgoingCommunityJoinRequestStatuses.removeAll()
    }

    func requestAuthorizationIfNeeded() async {
        guard !isRequestingAuthorization else { return }
        isRequestingAuthorization = true
        defer { isRequestingAuthorization = false }

        let settings = await notificationCenter.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            do {
                _ = try await notificationCenter.requestAuthorization(options: [.alert, .badge, .sound])
            } catch {
                pushRegistrationError = userErrorMessage(error)
            }
        }
        await refreshPushRegistration()
    }

    func refreshPushRegistration() async {
        let settings = await notificationCenter.notificationSettings()
        notificationAuthorizationStatus = settings.authorizationStatus
        notificationSoundEnabled = settings.soundSetting == .enabled
        notificationLockScreenEnabled = settings.lockScreenSetting == .enabled
        PushRegistrationDiagnostics.log("authorization=\(settings.authorizationStatus.rawValue) sound=\(notificationSoundEnabled) lockScreen=\(notificationLockScreenEnabled)")
        guard auth.currentUser != nil else { return }
        if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
            PushRegistrationDiagnostics.log("Requesting APNs registration")
            UIApplication.shared.registerForRemoteNotifications()
            await syncCurrentFCMTokenIfNeeded()
        }
    }

    private func syncCurrentFCMTokenIfNeeded() async {
        // The APNs callback fetches and publishes the token once Apple has
        // registered this device. A cached FCM token alone is not sufficient.
        guard auth.currentUser != nil, Messaging.messaging().apnsToken != nil else { return }
        if let existingToken = Messaging.messaging().fcmToken, !existingToken.isEmpty {
            await savePushToken(existingToken)
            return
        }

        do {
            let token: String = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
                Messaging.messaging().token { token, error in
                    if let error {
                        continuation.resume(throwing: error)
                        return
                    }
                    continuation.resume(returning: token ?? "")
                }
            }
            guard !token.isEmpty else { return }
            await savePushToken(token)
        } catch {
            reportPushRegistrationFailure(error)
        }
    }

    private func savePushToken(_ token: String) async {
        guard let uid = auth.currentUser?.uid, Messaging.messaging().apnsToken != nil else { return }
        do {
            try await userRepository.registerFCMToken(token, for: uid)
            guard auth.currentUser?.uid == uid else { return }
            isPushRegistered = true
            pushRegistrationError = nil
            PushRegistrationDiagnostics.log("FCM registration saved successfully")
        } catch {
            guard auth.currentUser?.uid == uid else { return }
            reportPushRegistrationFailure(error)
        }
    }

    func reportPushRegistrationFailure(_ error: Error) {
        let nsError = error as NSError
        PushRegistrationDiagnostics.log("Registration failed: \(nsError.domain) (\(nsError.code))")
        isPushRegistered = false
        pushRegistrationError = userErrorMessage(error)
    }

    private func attachListeners(to communities: [Community]) {
        let desiredIds = Set(communities.map(\.stableId))
        let currentMessageIds = Set(messageRegistrations.keys)
        let currentTorpilleIds = Set(torpilleRegistrations.keys)

        for communityId in currentMessageIds.subtracting(desiredIds) {
            messageRegistrations[communityId]?.remove()
            messageRegistrations.removeValue(forKey: communityId)
            initialMessageIdsByCommunity.removeValue(forKey: communityId)
            latestMessagesByCommunity.removeValue(forKey: communityId)
        }

        for communityId in Set(memberRegistrations.keys).subtracting(desiredIds) {
            memberRegistrations[communityId]?.remove()
            memberRegistrations.removeValue(forKey: communityId)
            pendingTorpilleCommunityIds.remove(communityId)
        }
        for communityId in currentTorpilleIds.subtracting(desiredIds) {
            torpilleRegistrations[communityId]?.remove()
            torpilleRegistrations.removeValue(forKey: communityId)
            initialTorpilleIdsByCommunity.removeValue(forKey: communityId)
        }

        for community in communities {
            let communityId = community.stableId
            if preferencesByCommunityId[communityId] == nil {
                preferencesByCommunityId[communityId] = CommunityNotificationPreference(
                    communityId: communityId,
                    communityName: community.name,
                    mode: .all,
                    updatedAt: nil
                )
            }
            if preferenceRegistrations[communityId] == nil {
                startPreferenceListenerIfNeeded(for: community)
            }
            if messageRegistrations[communityId] == nil {
                observeMessages(for: community)
            }
            if torpilleRegistrations[communityId] == nil {
                observeTorpilles(for: community)
            }
            if memberRegistrations[communityId] == nil {
                observeMyMembership(communityId: communityId)
            }
        }
    }

    private func observeMessages(for community: Community) {
        let communityId = community.stableId
        messageRegistrations[communityId] = communityRepository.observeMessages(communityId) { [weak self] values in
            guard let self else { return }
            DispatchQueue.main.async {
                self.latestMessagesByCommunity[communityId] = values
                let knownIds = self.initialMessageIdsByCommunity[communityId] ?? []
                let currentIds = Set(values.map(\.stableId))
                if self.initialMessageIdsByCommunity[communityId] == nil {
                    self.initialMessageIdsByCommunity[communityId] = currentIds
                    for message in values.sorted(by: {
                        ($0.createdAt?.dateValue() ?? .distantPast) < ($1.createdAt?.dateValue() ?? .distantPast)
                    }) {
                        self.handleIncomingMessage(message, community: community)
                    }
                    return
                }

                let newMessages = values
                    .filter { !knownIds.contains($0.stableId) }
                    .sorted { ($0.createdAt?.dateValue() ?? .distantPast) < ($1.createdAt?.dateValue() ?? .distantPast) }

                self.initialMessageIdsByCommunity[communityId] = currentIds

                for message in newMessages {
                    self.handleIncomingMessage(message, community: community)
                }
            }
        }
    }

    private func observeTorpilles(for community: Community) {
        let communityId = community.stableId
        torpilleRegistrations[communityId] = communityRepository.observeRecentTorpilles(communityId) { [weak self] values in
            guard let self else { return }
            DispatchQueue.main.async {
                let knownIds = self.initialTorpilleIdsByCommunity[communityId] ?? []
                let currentIds = Set(values.map(\.stableId))
                if self.initialTorpilleIdsByCommunity[communityId] == nil {
                    self.initialTorpilleIdsByCommunity[communityId] = currentIds

                    // A torpille can have arrived while the application was suspended or
                    // terminated. Replaying the initial (limited) snapshot makes sure the
                    // corresponding entry is restored in Activity when the app starts.
                    // insert(_:) deduplicates persisted entries by their stable identifier.
                    for torpille in values.sorted(by: {
                        ($0.createdAt?.dateValue() ?? .distantPast) < ($1.createdAt?.dateValue() ?? .distantPast)
                    }) {
                        self.handleIncomingTorpille(torpille, community: community)
                    }
                    return
                }

                let newTorpilles = values
                    .filter { !knownIds.contains($0.stableId) }
                    .sorted { ($0.createdAt?.dateValue() ?? .distantPast) < ($1.createdAt?.dateValue() ?? .distantPast) }

                self.initialTorpilleIdsByCommunity[communityId] = currentIds

                for torpille in newTorpilles {
                    self.handleIncomingTorpille(torpille, community: community)
                }
            }
        }
    }

    private func handleIncomingMessage(_ message: Message, community: Community) {
        let myUID = auth.currentUser?.uid ?? ""
        let settingsChanged = message.systemEvent == "settingsChanged"
        guard (message.type != "system" || settingsChanged), !myUID.isEmpty, message.senderUid != myUID else { return }

        let preference = preference(for: community)
        let isTorpilleMessage = message.torpilleId?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        let taggedUid = message.taggedUid?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if isTorpilleMessage, taggedUid == myUID { return }
        guard preference.mode == .all || settingsChanged else { return }

        let item = AppNotificationItem(
            id: "message_\(message.stableId)",
            communityId: community.stableId,
            communityName: community.name,
            title: community.name,
            body: settingsChanged ? (message.text ?? "Paramètres de la communauté modifiés.") : messageNotificationBody(for: message),
            createdAt: message.createdAt?.dateValue() ?? Date(),
            isRead: false,
            deepLink: "communityDiscussion",
            messageId: message.stableId,
            torpilleId: message.torpilleId
        )
        insert(item)
    }

    private func handleIncomingTorpille(_ torpille: Torpille, community: Community) {
        let myUID = auth.currentUser?.uid ?? ""
        guard !myUID.isEmpty, torpille.fromUid != myUID, torpille.toUid == myUID else { return }

        // Direct torpilles always appear, independently of discussion preferences.
        let senderPseudo = torpille.fromPseudo?.trimmingCharacters(in: .whitespacesAndNewlines)
        let sender = (senderPseudo?.isEmpty == false) ? senderPseudo! : ""
        let senderLabel = sender.isEmpty ? languageService.phrase("Un utilisateur") : "@\(sender)"
        let remainingTime = torpilleRemainingTimeText(torpille)
        let body = torpille.responseRequired == false ? "\(senderLabel) a répondu hors horaires. Aucune réponse ni pénalité pour toi." : "\(senderLabel) \(languageService.phrase("t'a torpillé.")) \(languageService.phrase("Il te reste")) \(remainingTime) \(languageService.phrase("pour répondre."))"

        let item = AppNotificationItem(
            id: "torpille_\(torpille.stableId)",
            communityId: community.stableId,
            communityName: community.name,
            title: languageService.phrase("Torpille reçue"),
            body: body,
            createdAt: torpille.createdAt?.dateValue() ?? Date(),
            isRead: false,
            deepLink: "communityDiscussion",
            torpilleId: torpille.stableId
        )
        insert(item)
    }

    private func torpilleRemainingTimeText(_ torpille: Torpille) -> String {
        guard let deadline = torpille.deadlineAt?.dateValue() else {
            return languageService.phrase("le délai prévu")
        }

        let remainingSeconds = max(0, Int(deadline.timeIntervalSinceNow.rounded(.up)))
        let hours = remainingSeconds / 3_600
        let minutes = (remainingSeconds % 3_600) / 60

        if hours > 0 {
            return minutes > 0 ? "\(hours) h \(minutes) min" : "\(hours) h"
        }
        if minutes > 0 {
            return "\(minutes) min"
        }
        return languageService.phrase("moins d'une minute")
    }

    private func handleIncomingFriendRequests(_ values: [FriendRequest]) {
        friendRequests = values.sorted { ($0.createdAt?.dateValue() ?? .distantPast) > ($1.createdAt?.dateValue() ?? .distantPast) }

        let currentIds = Set(values.map(\.id))
        guard let knownIds = initialIncomingFriendRequestIds else {
            initialIncomingFriendRequestIds = currentIds
            return
        }

        let newRequests = values
            .filter { !knownIds.contains($0.id) }
            .sorted { ($0.createdAt?.dateValue() ?? .distantPast) < ($1.createdAt?.dateValue() ?? .distantPast) }

        initialIncomingFriendRequestIds = currentIds

        for request in newRequests {
            let sender = request.fromPseudo.trimmingCharacters(in: .whitespacesAndNewlines)
            let pseudo = sender.isEmpty ? languageService.phrase("Utilisateur") : "@\(sender)"
            insert(AppNotificationItem(
                id: "friend_request_\(request.id)",
                communityId: "",
                communityName: languageService.phrase("Activité"),
                title: languageService.phrase("Demande d'ami"),
                body: "\(pseudo) \(languageService.phrase("veut devenir ami avec toi."))",
                createdAt: request.createdAt?.dateValue() ?? Date(),
                isRead: false,
                deepLink: "notificationCenter"
            ))
        }
    }

    private func handleOutgoingFriendRequests(_ values: [FriendRequest]) {
        let previousStatuses = knownOutgoingFriendRequestStatuses
        let currentStatuses = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0.status) })
        guard !previousStatuses.isEmpty else {
            knownOutgoingFriendRequestStatuses = currentStatuses
            return
        }

        knownOutgoingFriendRequestStatuses = currentStatuses

        for request in values {
            let previousStatus = previousStatuses[request.id]
            guard previousStatus == FriendRequestStatus.pending.rawValue else { continue }
            guard request.status == FriendRequestStatus.accepted.rawValue || request.status == FriendRequestStatus.rejected.rawValue else { continue }

            let target = request.toPseudo.trimmingCharacters(in: .whitespacesAndNewlines)
            let pseudo = target.isEmpty ? languageService.phrase("Utilisateur") : "@\(target)"
            let accepted = request.status == FriendRequestStatus.accepted.rawValue
            let body = accepted
                ? "\(pseudo) \(languageService.phrase("a accepté ta demande d'ami."))"
                : "\(pseudo) \(languageService.phrase("a refusé ta demande d'ami."))"

            insert(AppNotificationItem(
                id: "friend_request_\(request.status)_\(request.id)",
                communityId: "",
                communityName: languageService.phrase("Activité"),
                title: languageService.phrase("Demande d'ami"),
                body: body,
                createdAt: request.updatedAt?.dateValue() ?? Date(),
                isRead: false,
                deepLink: "notificationCenter"
            ))
        }
    }

    private func handleFriendRemovals(_ values: [FriendRemoval]) {
        for removal in values {
            let actor = removal.actorPseudo.trimmingCharacters(in: .whitespacesAndNewlines)
            let pseudo = actor.isEmpty ? languageService.phrase("Un utilisateur") : "@\(actor)"
            insert(AppNotificationItem(
                id: "friend_removed_\(removal.id)",
                communityId: "",
                communityName: languageService.phrase("Activité"),
                title: languageService.phrase("Amitié terminée"),
                body: "\(pseudo) \(languageService.phrase("a mis fin à votre amitié."))",
                createdAt: removal.createdAt?.dateValue() ?? Date(),
                isRead: false,
                deepLink: "notificationCenter"
            ))
        }
    }

    private func handleIncomingCommunityJoinRequests(_ values: [CommunityJoinRequest]) {
        communityJoinRequests = values
            .filter { $0.status == CommunityJoinRequestStatus.pending.rawValue }
            .sorted { ($0.createdAt?.dateValue() ?? .distantPast) > ($1.createdAt?.dateValue() ?? .distantPast) }
        applyBadgeCount()
    }

    private func handleOutgoingCommunityJoinRequests(_ values: [CommunityJoinRequest]) {
        let previousStatuses = knownOutgoingCommunityJoinRequestStatuses
        knownOutgoingCommunityJoinRequestStatuses = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0.status) })

        for request in values {
            let isResolved = request.status == CommunityJoinRequestStatus.accepted.rawValue
                || request.status == CommunityJoinRequestStatus.rejected.rawValue
            guard isResolved else { continue }
            if !previousStatuses.isEmpty {
                guard previousStatuses[request.id] == CommunityJoinRequestStatus.pending.rawValue else { continue }
            }

            let accepted = request.status == CommunityJoinRequestStatus.accepted.rawValue
            insert(AppNotificationItem(
                id: "community_join_\(request.status)_\(request.id)",
                communityId: request.communityId,
                communityName: request.communityName,
                title: languageService.communityJoinDecisionTitle(accepted: accepted),
                body: languageService.communityJoinDecisionBody(communityName: request.communityName, accepted: accepted),
                createdAt: request.resolvedAt?.dateValue() ?? request.updatedAt?.dateValue() ?? Date(),
                isRead: false,
                deepLink: accepted ? "communityDiscussion" : "notificationCenter"
            ))
        }
    }

    private func shouldNotify(preference: CommunityNotificationPreference, isExplicitlyIdentified: Bool) -> Bool {
        switch preference.mode {
        case .all:
            return true
        case .mentionsOnly:
            return isExplicitlyIdentified
        }
    }

    private func messageNotificationBody(for message: Message) -> String {
        let sender = message.senderPseudo.trimmingCharacters(in: .whitespacesAndNewlines)
        let snippet = (message.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let taggedPseudo = message.taggedPseudo?.trimmingCharacters(in: .whitespacesAndNewlines)
        let kind: NotificationMessageKind
        switch message.type {
        case "text": kind = .text
        case "audio": kind = .audio
        case "image": kind = .image
        case "video": kind = .video
        default: kind = .other
        }

        return languageService.localizedNotificationBody(
            for: NotificationMessageDescriptor(
                sender: sender,
                type: kind,
                snippet: snippet,
                taggedPseudo: taggedPseudo
            )
        )
    }

    private func scheduleLocalNotification(for item: AppNotificationItem) {
        let content = UNMutableNotificationContent()
        content.title = item.title
        content.body = item.body
        content.sound = .default
        content.userInfo = item.navigationPayload

        let request = UNNotificationRequest(
            identifier: item.id,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        notificationCenter.add(request)
    }

    private func insert(_ item: AppNotificationItem) {
        removeExpiredActivityItems()
        if items.contains(where: { $0.id == item.id }) {
            persistItems()
            applyBadgeCount()
            return
        }
        items.append(item)
        sortActivityItems()
        if items.count > maxStoredItems {
            items = Array(items.prefix(maxStoredItems))
        }
        persistItems()
        applyBadgeCount()
    }

    func markAllAsRead() {
        items = items.map {
            var updated = $0
            updated.isRead = true
            return updated
        }
        persistItems()
        applyBadgeCount()
    }

    func clearAllNotifications() {
        let notificationIds = items.map(\.id)
        items.removeAll()
        persistItems()
        applyBadgeCount()
        notificationCenter.removePendingNotificationRequests(withIdentifiers: notificationIds)
        notificationCenter.removeDeliveredNotifications(withIdentifiers: notificationIds)
    }

    func resetForSignedOutUser() {
        pendingNavigation = nil
        stop()
        clearAllNotifications()
        UNUserNotificationCenter.current().setBadgeCount(0) { _ in }
        UserDefaults.standard.removeObject(forKey: itemsStorageKey)
    }

    func openNotification(_ item: AppNotificationItem) {
        markAsRead(item.id)
        pendingNavigation = NotificationNavigation(userInfo: item.navigationPayload)
    }

    func markAsRead(_ itemId: String) {
        guard let index = items.firstIndex(where: { $0.id == itemId }) else { return }
        items[index].isRead = true
        persistItems()
        applyBadgeCount()
    }

    func deleteNotification(_ itemId: String) {
        items.removeAll { $0.id == itemId }
        persistItems()
        applyBadgeCount()
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [itemId])
        notificationCenter.removeDeliveredNotifications(withIdentifiers: [itemId])
    }

    func acceptFriendRequest(_ request: FriendRequest) {
        Task {
            do {
                try await userRepository.acceptFriendRequest(request)
                friendRequests.removeAll { $0.id == request.id }
            } catch {
                print("⚠️ acceptFriendRequest failed:", error)
            }
        }
    }

    func rejectFriendRequest(_ request: FriendRequest) {
        Task {
            do {
                try await userRepository.rejectFriendRequest(request)
                friendRequests.removeAll { $0.id == request.id }
            } catch {
                print("⚠️ rejectFriendRequest failed:", error)
            }
        }
    }

    func resolveCommunityJoinRequest(_ request: CommunityJoinRequest, accept: Bool) {
        Task {
            do {
                try await communityRepository.resolveJoinRequest(request, accept: accept)
            } catch {
                print("⚠️ resolveCommunityJoinRequest failed:", error)
            }
        }
    }

    func updatePreference(for community: Community, mode: CommunityNotificationMode) {
        let uid = auth.currentUser?.uid ?? ""
        guard !uid.isEmpty else { return }

        let preference = CommunityNotificationPreference(
            communityId: community.stableId,
            communityName: community.name,
            mode: mode,
            updatedAt: Timestamp(date: Date())
        )
        preferencesByCommunityId[community.stableId] = preference
        if mode == .all {
            for message in latestMessagesByCommunity[community.stableId] ?? [] {
                handleIncomingMessage(message, community: community)
            }
        }

        Task {
            do {
                try db.collection("users")
                    .document(uid)
                    .collection("notificationPreferences")
                    .document(community.stableId)
                    .setData(from: preference)
            } catch {
                print("🔔 save preference failed =", error)
            }
        }
    }

    func preference(for community: Community) -> CommunityNotificationPreference {
        if let value = preferencesByCommunityId[community.stableId] {
            return value
        }
        return CommunityNotificationPreference(
            communityId: community.stableId,
            communityName: community.name,
            mode: .all,
            updatedAt: nil
        )
    }

    private func startPreferenceListenerIfNeeded(for community: Community) {
        let uid = auth.currentUser?.uid ?? ""
        guard !uid.isEmpty else { return }
        let ref = db.collection("users").document(uid).collection("notificationPreferences").document(community.stableId)
        preferenceRegistrations[community.stableId] = ref.addSnapshotListener { [weak self] snapshot, _ in
            guard let self else { return }
            DispatchQueue.main.async {
                if let snapshot, snapshot.exists, let value = try? snapshot.data(as: CommunityNotificationPreference.self) {
                    self.preferencesByCommunityId[community.stableId] = value
                    if value.mode == .all {
                        for message in self.latestMessagesByCommunity[community.stableId] ?? [] {
                            self.handleIncomingMessage(message, community: community)
                        }
                    }
                } else if self.preferencesByCommunityId[community.stableId] == nil {
                    self.preferencesByCommunityId[community.stableId] = CommunityNotificationPreference(
                        communityId: community.stableId,
                        communityName: community.name,
                        mode: .all,
                        updatedAt: nil
                    )
                }
            }
        }
    }

    private func persistItems() {
        do {
            let data = try JSONEncoder().encode(items)
            UserDefaults.standard.set(data, forKey: itemsStorageKey)
        } catch {
            print("🔔 persist items failed =", error)
        }
    }

    private func loadPersistedItems() {
        guard let data = UserDefaults.standard.data(forKey: itemsStorageKey) else { return }
        do {
            items = try JSONDecoder().decode([AppNotificationItem].self, from: data)
            removeExpiredActivityItems()
            sortActivityItems()
            persistItems()
            applyBadgeCount()
        } catch {
            print("🔔 load items failed =", error)
        }
    }

    private func sortActivityItems() {
        items.sort { lhs, rhs in
            let lhsIsTorpille = lhs.id.hasPrefix("torpille_")
            let rhsIsTorpille = rhs.id.hasPrefix("torpille_")
            if lhsIsTorpille != rhsIsTorpille {
                return lhsIsTorpille
            }
            return lhs.createdAt > rhs.createdAt
        }
    }

    private func removeExpiredActivityItems(referenceDate: Date = Date()) {
        let cutoffDate = referenceDate.addingTimeInterval(-activityRetentionInterval)
        let expiredIds = items
            .filter { $0.createdAt < cutoffDate }
            .map(\.id)
        guard !expiredIds.isEmpty else { return }

        items.removeAll { $0.createdAt < cutoffDate }
        notificationCenter.removePendingNotificationRequests(withIdentifiers: expiredIds)
        notificationCenter.removeDeliveredNotifications(withIdentifiers: expiredIds)
    }

    /// Badge de l’icône = communautés avec du nouveau pas encore ouvertes depuis la
    /// notification + torpilles auxquelles répondre. Les autres notifications
    /// (amis, demandes d’adhésion…) restent dans l’onglet Activité sans compter ici.
    private func applyBadgeCount() {
        // Tant que les communautés ne sont pas chargées, on garde le chiffre posé par
        // la dernière notification (calculé par le serveur de la même façon).
        guard startedUID != nil, hasLoadedCommunitiesForBadge else { return }
        let communityIds = Set(communities.map(\.stableId))
        let count = unreadBadgeCommunityIds.intersection(communityIds).count
            + pendingTorpilleCommunityIds.intersection(communityIds).count
        UNUserNotificationCenter.current().setBadgeCount(count) { _ in }
    }

    private func handleBadgeState(_ ids: Set<String>) {
        unreadBadgeCommunityIds = ids
        if let activeCommunityId, ids.contains(activeCommunityId) {
            // Du nouveau est arrivé dans la communauté affichée : il est déjà vu.
            markCommunitySeen(activeCommunityId)
        } else {
            applyBadgeCount()
        }
    }

    private func observeMyMembership(communityId: String) {
        guard let uid = auth.currentUser?.uid, !uid.isEmpty else { return }
        memberRegistrations[communityId] = db.collection("communities").document(communityId)
            .collection("members").document(uid)
            .addSnapshotListener { [weak self] snapshot, _ in
                let pendingId = (snapshot?.data()?["pendingTorpilleId"] as? String)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let hasPendingTorpille = !pendingId.isEmpty
                DispatchQueue.main.async {
                    guard let self else { return }
                    if hasPendingTorpille {
                        self.pendingTorpilleCommunityIds.insert(communityId)
                    } else {
                        self.pendingTorpilleCommunityIds.remove(communityId)
                    }
                    self.applyBadgeCount()
                }
            }
    }

    private func communityDidOpen(_ communityId: String) {
        activeCommunityId = communityId
        markCommunitySeen(communityId)
    }

    private func communityDidClose(_ communityId: String) {
        if activeCommunityId == communityId {
            activeCommunityId = nil
        }
    }

    private func markCommunitySeen(_ communityId: String) {
        // Les notifications déjà vues de cette communauté quittent le Centre de notifications.
        UNUserNotificationCenter.current().getDeliveredNotifications { delivered in
            let identifiers = delivered
                .filter { ($0.request.content.userInfo["communityId"] as? String) == communityId }
                .map(\.request.identifier)
            guard !identifiers.isEmpty else { return }
            UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: identifiers)
        }
        guard unreadBadgeCommunityIds.contains(communityId),
              let uid = auth.currentUser?.uid, !uid.isEmpty else {
            applyBadgeCount()
            return
        }
        unreadBadgeCommunityIds.remove(communityId)
        applyBadgeCount()
        db.collection("users").document(uid).collection("badge").document("state")
            .updateData([FieldPath(["unreadCommunities", communityId]): FieldValue.delete()]) { error in
                if let error {
                    print("🔔 badge update failed =", error)
                }
            }
    }

    deinit {
        if let tokenObserver {
            NotificationCenter.default.removeObserver(tokenObserver)
        }
    }
}

extension NotificationCenterService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        PushRegistrationDiagnostics.log("Foreground notification received source=\(notification.request.trigger is UNPushNotificationTrigger ? "remote" : "local")")
        completionHandler([.banner, .list, .sound, .badge])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        Task { @MainActor [weak self] in
            let userInfo = response.notification.request.content.userInfo
            self?.pendingNavigation = NotificationNavigation(userInfo: userInfo)
        }
        completionHandler()
    }
}


/// Transporte une référence non Sendable (ex. AVAssetExportSession) dans un callback
/// d'AVFoundation. L'objet n'est utilisé que depuis ce callback, donc sans accès concurrent.
struct UncheckedSendableBox<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
}
