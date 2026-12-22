import SwiftUI
import PhotosUI
import UIKit
import ImageIO
import FirebaseAuth
import FirebaseFirestore

private actor ProfileAvatarImagePipeline {
    static let shared = ProfileAvatarImagePipeline()

    private let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 160
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()
    private var requests: [String: Task<UIImage?, Never>] = [:]

    func image(for url: URL) async -> UIImage? {
        let key = url.absoluteString
        if let cached = cache.object(forKey: key as NSString) { return cached }
        if let request = requests[key] { return await request.value }

        let request = Task<UIImage?, Never> {
            var urlRequest = URLRequest(url: url)
            urlRequest.cachePolicy = .returnCacheDataElseLoad
            guard let (data, response) = try? await URLSession.shared.data(for: urlRequest),
                  ((response as? HTTPURLResponse)?.statusCode ?? 200) < 400,
                  let source = CGImageSourceCreateWithData(data as CFData, nil) else {
                return nil
            }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 320,
                kCGImageSourceShouldCacheImmediately: true
            ]
            guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                return nil
            }
            return UIImage(cgImage: thumbnail)
        }
        requests[key] = request
        let image = await request.value
        requests[key] = nil
        if let image, let cgImage = image.cgImage {
            cache.setObject(image, forKey: key as NSString, cost: cgImage.bytesPerRow * cgImage.height)
        }
        return image
    }
}

struct ProfileIconLibrary {
    static let featuredIcons = [
        "🍺", "🍻", "🎯", "🚀", "⚡️", "🔥", "🌊", "⭐️",
        "🦈", "🐬", "🦊", "🐻", "🐼", "🐯", "🦁", "🐸",
        "🐵", "🦄", "🐙", "🦉", "🍀", "🌈", "🍕", "🎮"
    ]

    static let allIcons: [String] = {
        var seen = Set<String>()
        var result: [String] = []

        func append(_ value: String) {
            guard !value.isEmpty, seen.insert(value).inserted else { return }
            result.append(value)
        }

        featuredIcons.forEach(append)

        let ranges: [ClosedRange<Int>] = [
            0x2600...0x27BF,
            0x1F300...0x1F5FF,
            0x1F600...0x1F64F,
            0x1F680...0x1F6FF,
            0x1F700...0x1F77F,
            0x1F780...0x1F7FF,
            0x1F800...0x1F8FF,
            0x1F900...0x1F9FF,
            0x1FA70...0x1FAFF
        ]

        for range in ranges {
            for value in range {
                guard let scalar = UnicodeScalar(value) else { continue }
                let properties = scalar.properties
                guard properties.isEmoji else { continue }
                guard properties.isEmojiPresentation || range.contains(value) else { continue }
                let character = String(Character(scalar))
                append(character)
            }
        }

        return result
    }()
}

struct ProfileIconPicker: View {
    @Binding var selectedIcon: String
    @State private var customEmoji = ""
    @EnvironmentObject private var languageService: AppLanguageService

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(languageService.phrase("Emoji personnalisé"), text: $customEmoji)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: customEmoji) { _, newValue in
                    guard let emoji = firstEmoji(in: newValue) else { return }
                    selectedIcon = emoji
                    customEmoji = emoji
                }

            Text(languageService.phrase("Tu peux choisir dans la liste ou saisir n'importe quel emoji avec le clavier emoji iOS."))
                .font(.caption)
                .foregroundStyle(.secondary)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ProfileIconLibrary.allIcons, id: \.self) { icon in
                        Button {
                            selectedIcon = icon
                            customEmoji = icon
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(selectedIcon == icon ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.12))
                                    .frame(width: 52, height: 52)
                                Text(icon)
                                    .font(.system(size: 28))
                            }
                            .overlay(
                                Circle()
                                    .stroke(selectedIcon == icon ? Color.accentColor : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(languageService.iconAccessibilityLabel(icon))
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(minHeight: 260, maxHeight: 420)
            .onAppear {
                if customEmoji.isEmpty {
                    customEmoji = selectedIcon
                }
            }
        }
    }

    private func firstEmoji(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for character in trimmed {
            if character.unicodeScalars.contains(where: { $0.properties.isEmoji }) {
                return String(character)
            }
        }
        return nil
    }
}

struct EmojiAvatarView: View {
    let profileIcon: String
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.secondary.opacity(0.12))
            Text(profileIcon)
                .font(.system(size: size * 0.48))
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(Color.secondary.opacity(0.22), lineWidth: 1))
    }
}


struct ProfileAvatarImageView: View {
    let imageData: Data?
    let photoURL: String?
    let fallbackSymbol: String
    let size: CGFloat
    var fallbackIcon: String? = nil
    @State private var remoteImage: UIImage?
    @State private var didFinishLoadingImage = false

    var body: some View {
        Group {
            if let imageData,
               let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else if let photoURL,
                      let url = URL(string: photoURL),
                      !photoURL.isEmpty {
                if let remoteImage {
                    Image(uiImage: remoteImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    Group {
                        if didFinishLoadingImage { placeholder }
                        else { TorpilleLoadingView() }
                    }
                    .task(id: photoURL) {
                        remoteImage = await ProfileAvatarImagePipeline.shared.image(for: url)
                        didFinishLoadingImage = true
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.secondary.opacity(0.22), lineWidth: 1))
        .onChange(of: photoURL) { _, _ in
            remoteImage = nil
            didFinishLoadingImage = false
        }
    }

    private var placeholder: some View {
        ZStack {
            Circle()
                .fill(Color.secondary.opacity(0.12))
            if let fallbackIcon, !fallbackIcon.isEmpty {
                Text(fallbackIcon)
                    .font(.system(size: size * 0.48))
            } else {
                Image(systemName: fallbackSymbol)
                    .font(.system(size: size * 0.36, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct ProfilePhotoPicker: View {
    @Binding var selectedImageData: Data?
    @State private var selectedItem: PhotosPickerItem?
    @EnvironmentObject private var languageService: AppLanguageService

    var body: some View {
        let photoPickerTitle = languageService.phrase(selectedImageData == nil ? "Choisir une photo" : "Remplacer la photo")

        VStack(alignment: .leading, spacing: 10) {
            PhotosPicker(selection: $selectedItem, matching: .images) {
                Label(photoPickerTitle, systemImage: "photo")
            }
            .buttonStyle(.borderedProminent)

            if selectedImageData != nil {
                Button(role: .destructive) {
                    selectedItem = nil
                    selectedImageData = nil
                } label: {
                    Label(languageService.phrase("Retirer la photo sélectionnée"), systemImage: "trash")
                }
            }

            Text(languageService.phrase("Formats recommandés : JPG ou PNG."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .task(id: selectedItem) {
            guard let selectedItem else { return }
            do {
                if let data = try await selectedItem.loadTransferable(type: Data.self) {
                    selectedImageData = data
                }
            } catch {
                selectedImageData = nil
            }
        }
    }
}

struct ProfileSexPicker: View {
    @Binding var selection: ProfileSex?
    @EnvironmentObject private var languageService: AppLanguageService

    var body: some View {
        Picker(languageService.phrase("Sexe"), selection: $selection) {
            Text(languageService.phrase("Non renseigné")).tag(nil as ProfileSex?)
            ForEach(ProfileSex.allCases) { value in
                Text(languageService.phrase(value.label)).tag(Optional(value))
            }
        }
        .pickerStyle(.menu)
    }
}

// MARK: - Photo de profil en grand (comme sur Instagram)

/// Charge la photo de profil en haute définition pour l'affichage plein écran.
/// Le pipeline des avatars réduit les images à 320 px : trop peu pour un zoom.
private actor ProfilePhotoFullImageLoader {
    static let shared = ProfilePhotoFullImageLoader()
    private let cache = NSCache<NSString, UIImage>()

    func image(for url: URL) async -> UIImage? {
        let key = url.absoluteString as NSString
        if let cached = cache.object(forKey: key) { return cached }
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              ((response as? HTTPURLResponse)?.statusCode ?? 200) < 400,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2048,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let image = UIImage(cgImage: cgImage)
        cache.setObject(image, forKey: key)
        return image
    }
}

/// Plein écran : la photo s'affiche en grand cercle ; pincer pour zoomer,
/// double-toucher pour zoomer ou revenir, glisser vers le bas ou toucher le fond pour fermer.
struct ProfilePhotoFullScreenView: View {
    let photoURL: String
    var title: String? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var previewImage: UIImage?
    @State private var didFinishLoading = false
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var dismissDrag: CGFloat = 0

    private let maxScale: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            let side = max(min(proxy.size.width, proxy.size.height) - 32, 120)
            ZStack {
                Color.black
                    .opacity(backgroundOpacity)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { dismiss() }

                photo
                    .frame(width: side, height: side)
                    .clipShape(Circle())
                    .scaleEffect(scale)
                    .offset(x: offset.width, y: offset.height + dismissDrag)
                    .gesture(zoomGesture.simultaneously(with: dragGesture))
                    .onTapGesture(count: 2) { toggleZoom() }
                    .accessibilityLabel(title.map { "Photo de profil de \($0)" } ?? "Photo de profil")
                    .accessibilityAddTraits(.isImage)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .overlay(alignment: .topTrailing) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Fermer")
                .padding(.top, 8)
                .padding(.trailing, 16)
            }
            .overlay(alignment: .top) {
                if let title, !title.isEmpty {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.top, 18)
                        .padding(.horizontal, 72)
                }
            }
        }
        .background(Color.clear)
        .task(id: photoURL) {
            guard let url = URL(string: photoURL) else {
                didFinishLoading = true
                return
            }
            // Affiche d'abord la miniature déjà en cache, puis la version nette.
            previewImage = await ProfileAvatarImagePipeline.shared.image(for: url)
            image = await ProfilePhotoFullImageLoader.shared.image(for: url)
            didFinishLoading = true
        }
    }

    @ViewBuilder
    private var photo: some View {
        if let shown = image ?? previewImage {
            Image(uiImage: shown)
                .resizable()
                .scaledToFill()
        } else if didFinishLoading {
            ZStack {
                Circle().fill(Color.white.opacity(0.12))
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .padding(40)
                    .foregroundStyle(.white.opacity(0.7))
            }
        } else {
            ZStack {
                Circle().fill(Color.white.opacity(0.08))
                ProgressView().tint(.white)
            }
        }
    }

    private var backgroundOpacity: Double {
        let fade = min(abs(dismissDrag) / 400, 0.6)
        return 0.92 - fade
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                scale = min(max(lastScale * value.magnification, 1), maxScale)
            }
            .onEnded { _ in
                lastScale = scale
                if scale <= 1.01 { resetZoom(animated: true) }
            }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if scale > 1.01 {
                    offset = CGSize(width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height)
                } else {
                    dismissDrag = value.translation.height
                }
            }
            .onEnded { value in
                if scale > 1.01 {
                    lastOffset = offset
                } else if abs(value.translation.height) > 120 || abs(value.predictedEndTranslation.height) > 260 {
                    dismiss()
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { dismissDrag = 0 }
                }
            }
    }

    private func toggleZoom() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            if scale > 1.01 {
                resetZoom(animated: false)
            } else {
                scale = 2.5
                lastScale = 2.5
            }
        }
    }

    private func resetZoom(animated: Bool) {
        let apply = {
            scale = 1
            lastScale = 1
            offset = .zero
            lastOffset = .zero
        }
        if animated {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { apply() }
        } else {
            apply()
        }
    }
}

private struct ProfilePhotoViewerItem: Identifiable {
    let id = UUID()
    let photoURL: String
    let title: String?
}

extension View {
    /// Rend un avatar touchable : s'il y a une vraie photo, elle s'ouvre en grand.
    /// Sans photo (emoji ou icône par défaut), l'avatar reste inchangé.
    func opensProfilePhoto(_ photoURL: String?, title: String? = nil) -> some View {
        modifier(OpensProfilePhotoModifier(photoURL: photoURL, title: title))
    }
}

private struct OpensProfilePhotoModifier: ViewModifier {
    let photoURL: String?
    let title: String?
    @State private var item: ProfilePhotoViewerItem?

    private var cleanURL: String? {
        guard let value = photoURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty, URL(string: value) != nil else { return nil }
        return value
    }

    func body(content: Content) -> some View {
        if let cleanURL {
            content
                .contentShape(Circle())
                .onTapGesture {
                    item = ProfilePhotoViewerItem(photoURL: cleanURL, title: title)
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Affiche la photo de profil en grand")
                .fullScreenCover(item: $item) { item in
                    ProfilePhotoFullScreenView(photoURL: item.photoURL, title: item.title)
                        .presentationBackground(.clear)
                }
        } else {
            content
        }
    }
}

/// Affiche la photo de profil en grand, en plein écran (fond noir, pincer
/// pour zoomer, toucher ou glisser vers le bas pour fermer).
struct ProfilePhotoDataFullScreenView: View {
    let imageData: Data?
    let photoURL: String?
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var didFail = false
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .offset(y: scale > 1 ? 0 : dragOffset.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .gesture(
                        MagnifyGesture()
                            .onChanged { value in scale = min(max(lastScale * value.magnification, 1), 4) }
                            .onEnded { _ in lastScale = scale }
                    )
                    .simultaneousGesture(
                        DragGesture()
                            .onChanged { value in if scale <= 1 { dragOffset = value.translation } }
                            .onEnded { value in
                                if scale <= 1 && value.translation.height > 120 { dismiss() }
                                else { withAnimation(.spring()) { dragOffset = .zero } }
                            }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring()) {
                            scale = scale > 1 ? 1 : 2
                            lastScale = scale
                        }
                    }
                    .accessibilityLabel(Text("Photo de profil"))
            } else if didFail {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 120))
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                ProgressView().tint(.white)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.18))
                    .clipShape(Circle())
            }
            .padding()
            .accessibilityLabel(Text("Fermer"))
        }
        .statusBarHidden()
        .task { await loadImage() }
    }

    private func loadImage() async {
        if let imageData, let local = UIImage(data: imageData) {
            image = local
            return
        }
        guard let photoURL, !photoURL.isEmpty, let url = URL(string: photoURL) else {
            didFail = true
            return
        }
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              ((response as? HTTPURLResponse)?.statusCode ?? 200) < 400,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            didFail = true
            return
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2048,
            kCGImageSourceShouldCacheImmediately: true
        ]
        if let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
            image = UIImage(cgImage: cgImage)
        } else {
            didFail = true
        }
    }
}

extension ProfilePhotoFullScreenView {
    /// Vrai si une photo (locale ou distante) peut être affichée en grand.
    static func hasPhoto(imageData: Data?, photoURL: String?) -> Bool {
        if let imageData, UIImage(data: imageData) != nil { return true }
        return photoURL?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
}

// MARK: - Photo de profil : affichage en grand, recadrage et changement (01/12/2026)
//
// Sur l'écran Profil, le bouton « Choisir une photo » est remplacé par un
// toucher sur la photo (comme sur Instagram) : elle s'affiche en grand, avec
// « Recadrer » et « Changer la photo ».

private struct CropSource: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct ProfilePhotoEditorView: View {
    let photoURL: String?
    let imageData: Data?
    let onSave: (Data) -> Void

    @EnvironmentObject private var languageService: AppLanguageService
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var isLoading = true
    @State private var pickerItem: PhotosPickerItem?
    @State private var cropSource: CropSource?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()
                Group {
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else if isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .frame(width: 300, height: 300)
                .clipShape(Circle())
                .accessibilityLabel(Text(languageService.phrase("Photo de profil")))
                Spacer()

                HStack(spacing: 12) {
                    if let image {
                        Button {
                            cropSource = CropSource(image: image)
                        } label: {
                            Label(languageService.phrase("Recadrer"), systemImage: "crop")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                        .accessibilityIdentifier("profilePhoto.crop")
                    }
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(languageService.phrase(image == nil ? "Ajouter une photo" : "Changer la photo"),
                              systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("profilePhoto.change")
                }
                .controlSize(.large)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.18))
                    .clipShape(Circle())
            }
            .padding()
            .accessibilityLabel(Text(languageService.phrase("Fermer")))
        }
        .preferredColorScheme(.dark)
        .task { await loadCurrentPhoto() }
        .task(id: pickerItem) {
            guard let pickerItem,
                  let data = try? await pickerItem.loadTransferable(type: Data.self),
                  let picked = UIImage(data: data) else { return }
            self.pickerItem = nil
            // Comme sur Instagram : une nouvelle photo passe d'abord par le recadrage.
            cropSource = CropSource(image: picked)
        }
        .fullScreenCover(item: $cropSource) { source in
            ProfilePhotoCropView(image: source.image, onCancel: { cropSource = nil }) { data in
                cropSource = nil
                image = UIImage(data: data)
                onSave(data)
                dismiss()
            }
            .environmentObject(languageService)
        }
    }

    private func loadCurrentPhoto() async {
        defer { isLoading = false }
        if let imageData, let local = UIImage(data: imageData) {
            image = local
            return
        }
        if let photoURL, !photoURL.isEmpty, let url = URL(string: photoURL) {
            image = await ProfilePhotoFullImageLoader.shared.image(for: url)
        }
    }
}

/// Recadrage carré (affiché en cercle) : glisser pour déplacer, pincer pour zoomer.
struct ProfilePhotoCropView: View {
    let image: UIImage
    let onCancel: () -> Void
    let onDone: (Data) -> Void

    @EnvironmentObject private var languageService: AppLanguageService
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let side = max(100, min(geo.size.width, geo.size.height) - 48)
            let base = baseScale(side: side)
            ZStack {
                Color.black.ignoresSafeArea()

                Image(uiImage: image)
                    .resizable()
                    .frame(width: image.size.width * base * scale, height: image.size.height * base * scale)
                    .offset(offset)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()

                // Assombrit tout sauf le cercle de recadrage.
                Rectangle()
                    .fill(Color.black.opacity(0.55))
                    .mask {
                        ZStack {
                            Rectangle()
                            Circle().frame(width: side, height: side).blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    }
                    .allowsHitTesting(false)
                Circle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: side, height: side)
                    .allowsHitTesting(false)

                VStack {
                    Text(languageService.phrase("Déplace et zoome pour recadrer"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.top, 16)
                    Spacer()
                    HStack {
                        Button(languageService.phrase("Annuler"), action: onCancel)
                            .foregroundStyle(.white)
                        Spacer()
                        Button(languageService.phrase("Valider")) {
                            if let data = croppedData(side: side, base: base) { onDone(data) }
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("profilePhoto.cropDone")
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                SimultaneousGesture(
                    DragGesture()
                        .onChanged { value in
                            offset = clamped(CGSize(width: lastOffset.width + value.translation.width,
                                                    height: lastOffset.height + value.translation.height),
                                             side: side, base: base)
                        }
                        .onEnded { _ in lastOffset = offset },
                    MagnifyGesture()
                        .onChanged { value in
                            scale = min(max(lastScale * value.magnification, 1), 5)
                            offset = clamped(offset, side: side, base: base)
                        }
                        .onEnded { _ in
                            lastScale = scale
                            lastOffset = offset
                        }
                )
            )
        }
        .preferredColorScheme(.dark)
        .statusBarHidden()
    }

    /// Échelle qui fait remplir le cercle par le plus petit côté de la photo.
    private func baseScale(side: CGFloat) -> CGFloat {
        let shortest = max(1, min(image.size.width, image.size.height))
        return side / shortest
    }

    /// Empêche de laisser un bord vide dans le cercle.
    private func clamped(_ proposed: CGSize, side: CGFloat, base: CGFloat) -> CGSize {
        let width = image.size.width * base * scale
        let height = image.size.height * base * scale
        let maxX = max(0, (width - side) / 2)
        let maxY = max(0, (height - side) / 2)
        return CGSize(width: min(max(proposed.width, -maxX), maxX),
                      height: min(max(proposed.height, -maxY), maxY))
    }

    /// Découpe la zone visible dans le cercle et l'exporte en JPEG carré (1024 px max).
    private func croppedData(side: CGFloat, base: CGFloat) -> Data? {
        let total = base * scale
        let cropSide = side / total
        let centerX = image.size.width / 2 - offset.width / total
        let centerY = image.size.height / 2 - offset.height / total
        let cropRect = CGRect(x: centerX - cropSide / 2, y: centerY - cropSide / 2, width: cropSide, height: cropSide)
        let outputSide = min(1024, max(1, cropSide * image.scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: outputSide, height: outputSide), format: format)
        let rendered = renderer.image { _ in
            let factor = outputSide / cropSide
            // draw(in:) applique l'orientation de la photo.
            image.draw(in: CGRect(x: -cropRect.minX * factor, y: -cropRect.minY * factor,
                                  width: image.size.width * factor, height: image.size.height * factor))
        }
        return rendered.jpegData(compressionQuality: 0.88)
    }
}


// MARK: - Gâteau d'anniversaire à côté du pseudo (01/12/2026)

/// Jours d'anniversaire (« MM-dd ») des membres affichés, chargés à la demande
/// par lots et gardés en mémoire pendant la session.
@MainActor
final class BirthdayDirectory: ObservableObject {
    static let shared = BirthdayDirectory()

    @Published private(set) var monthDays: [String: String] = [:]
    private var requested: Set<String> = []
    private var pending: Set<String> = []
    private var flushTask: Task<Void, Never>?

    func request(_ uid: String) {
        let clean = uid.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !requested.contains(clean) else { return }
        requested.insert(clean)
        pending.insert(clean)
        flushTask?.cancel()
        flushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 150_000_000)
            guard !Task.isCancelled else { return }
            await self?.flush()
        }
    }

    private func flush() async {
        let uids = Array(pending)
        pending.removeAll()
        let users = Firestore.firestore().collection("users")
        for start in stride(from: 0, to: uids.count, by: 30) {
            let chunk = Array(uids[start..<min(start + 30, uids.count)])
            guard let snapshot = try? await users.whereField(FieldPath.documentID(), in: chunk).getDocuments() else { continue }
            for document in snapshot.documents {
                let data = document.data()
                guard (data["showsBirthday"] as? Bool) != false else { continue }
                if let monthDay = data["birthdayMonthDay"] as? String, !monthDay.isEmpty {
                    monthDays[document.documentID] = monthDay
                } else if let birthDate = data["birthDate"] as? Timestamp {
                    monthDays[document.documentID] = BirthdayCalendar.legacyMonthDay(from: birthDate.dateValue())
                }
            }
        }
    }

    func isBirthdayToday(_ uid: String, now: Date = Date()) -> Bool {
        guard let monthDay = monthDays[uid] else { return false }
        return BirthdayCalendar.isToday(monthDay, now: now)
    }

    /// Mon choix d'afficher ou non le gâteau le jour de mon anniversaire.
    static func setShowsMyBirthday(_ shows: Bool) async throws {
        guard let uid = Auth.auth().currentUser?.uid else { throw TorpilleError.notAuthenticated }
        try await Firestore.firestore().collection("users").document(uid).updateData([
            "showsBirthday": shows,
            "updatedAt": Timestamp(date: Date())
        ])
        if shows {
            shared.requested.remove(uid)
        } else {
            shared.monthDays.removeValue(forKey: uid)
        }
    }
}

/// Ajoute « 🎂 » après le pseudo le jour de l'anniversaire du membre, selon la
/// date du jour de l'utilisateur connecté : `Text(pseudo).birthdayCake(uid:)`.
struct BirthdayCakeModifier: ViewModifier {
    let uid: String
    @ObservedObject private var directory = BirthdayDirectory.shared

    func body(content: Content) -> some View {
        HStack(spacing: 4) {
            content
            if directory.isBirthdayToday(uid) {
                Text("🎂")
                    .accessibilityLabel(Text("Anniversaire aujourd’hui"))
            }
        }
        .task(id: uid) { directory.request(uid) }
    }
}

extension View {
    func birthdayCake(uid: String) -> some View {
        modifier(BirthdayCakeModifier(uid: uid))
    }
}
