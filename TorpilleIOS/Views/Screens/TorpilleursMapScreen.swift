/**
 Fichier : TorpilleursMapScreen.swift
 Rôle :
 - Affiche la carte des torpilleurs en plein écran, avec un bandeau en haut
   (communautés, mode fantôme, filtres et explications).

 Ce que fait ce fichier :
 - Liste les communautés de l'utilisateur.
 - Montre les membres géolocalisés sur une carte MapKit.
 - Affiche uniquement les pointages manuels récents, sans publication automatique.

 Pourquoi c'est utile :
 - La version iOS reprend la fonctionnalité carte demandée par l'utilisateur.
 */

import SwiftUI
import MapKit
import UIKit
import CryptoKit
import FirebaseAuth
import FirebaseFirestore

struct TorpilleursMapScreen: View {
    @StateObject private var vm: MapViewModel
    @ObservedObject private var languageService: AppLanguageService
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 50.8503, longitude: 4.3517),
            span: MKCoordinateSpan(latitudeDelta: 0.25, longitudeDelta: 0.25)
        )
    )
    @State private var selectedMember: MapMemberAnnotation?
    @State private var selectedCommunityIdForTorpille = ""
    @State private var torpilleFileURL: URL?
    @State private var showCommunityChooser = false
    @State private var showTorpilleCamera = false
    @State private var showCheckInConsent = false
    @State private var userPendingBlock: MapMemberAnnotation?
    @State private var isBannerExpanded = false
    @StateObject private var beerFinder: BeerFinder
    @State private var showBeerResults = false

    init(env: AppEnvironment) {
        _beerFinder = StateObject(wrappedValue: BeerFinder(locationService: env.locationService))
        _languageService = ObservedObject(wrappedValue: env.languageService)
        _vm = StateObject(wrappedValue: MapViewModel(repo: env.communityRepository, userRepository: env.userRepository, locationService: env.locationService, languageService: env.languageService))
    }

    var body: some View {
        ZStack(alignment: .top) {
            // La carte occupe tout l'écran (jusque sous la barre d'état), comme Google Maps.
            Map(position: $cameraPosition) {
                ForEach(vm.annotations) { item in
                    Annotation(
                        item.pseudo,
                        coordinate: CLLocationCoordinate2D(latitude: item.latitude, longitude: item.longitude),
                        anchor: .center
                    ) {
                        MapUserAnnotationView(
                            item: item,
                            locationAgoText: item.locationUpdatedAt.map {
                                languageService.locationAgoLabel($0, now: max(vm.locationDisplayDate, $0))
                            } ?? "",
                            canTorpille: item.id != vm.currentUserId,
                            onAvatarTap: {
                                openPublicProfile(for: item)
                            },
                            onTorpilleTap: {
                                handleMemberTap(item)
                            }
                        )
                    }
                }
                // « Chercher une bière » : lieux Apple Plans (bars, brasseries, supermarchés).
                ForEach(beerFinder.results) { place in
                    Marker(place.name, systemImage: "mug.fill", coordinate: place.coordinate)
                        .tint(.orange)
                }
            }
            .mapStyle(.standard)
            .ignoresSafeArea(edges: .top)

            // Tous les réglages et textes de la carte sont regroupés dans ce bandeau.
            mapTopBanner
                .padding(.horizontal, 10)
                .padding(.top, 4)
        }
        .confirmationDialog(
            torpilleCommunityDialogTitle,
            isPresented: $showCommunityChooser,
            titleVisibility: .visible
        ) {
            if let selectedMember {
                ForEach(sharedCommunitiesForSelectedMember, id: \.stableId) { community in
                    Button(languageService.sendInCommunityLabel(community.name)) {
                        selectedCommunityIdForTorpille = community.stableId
                        showCommunityChooser = false
                        if let fileURL = torpilleFileURL {
                            vm.sendVideoTorpille(fileURL: fileURL, to: selectedMember, in: community.stableId)
                            resetTorpilleSelection()
                        } else {
                            showTorpilleCamera = true
                        }
                    }
                }
            }

            Button(languageService.phrase("Annuler"), role: .cancel) {
                resetTorpilleSelection()
            }
        }
        .sheet(isPresented: $showTorpilleCamera, onDismiss: {
            if torpilleFileURL == nil {
                resetTorpilleSelection()
            }
        }) {
            CameraMediaPicker(selectedFileURL: $torpilleFileURL, allowedTypes: .videoOnly)
        }
        .navigationDestination(isPresented: Binding(
            get: { vm.selectedPublicProfile != nil },
            set: { if !$0 { vm.selectedPublicProfile = nil } }
        )) {
            if let profile = vm.selectedPublicProfile {
                SharedPublicUserProfileView(profile: profile)
                    .toolbar {
                        if profile.id != vm.currentUserId {
                            Button(languageService.phrase("Bloquer cet utilisateur"), role: .destructive) {
                                userPendingBlock = MapMemberAnnotation(id: profile.id, pseudo: profile.pseudo,
                                    latitude: 0, longitude: 0, subtitle: "", photoUrl: profile.photoUrl,
                                    profileIcon: profile.profileIcon, lastTorpilleTimeText: "")
                            }
                        }
                    }
            }
        }
        .onChange(of: torpilleFileURL) { _, newValue in
            guard let member = selectedMember, let newValue else { return }

            let sharedCommunities = sharedCommunitiesForSelectedMember
            if !selectedCommunityIdForTorpille.isEmpty {
                vm.sendVideoTorpille(fileURL: newValue, to: member, in: selectedCommunityIdForTorpille)
                resetTorpilleSelection()
            } else if sharedCommunities.count == 1, let onlyCommunity = sharedCommunities.first {
                selectedCommunityIdForTorpille = onlyCommunity.stableId
                vm.sendVideoTorpille(fileURL: newValue, to: member, in: onlyCommunity.stableId)
                resetTorpilleSelection()
            } else if sharedCommunities.count > 1 {
                showCommunityChooser = true
            } else {
                vm.error = languageService.noSharedCommunityLabel(member.pseudo)
                resetTorpilleSelection()
            }
        }
        .overlay {
            if vm.isSendingTorpille {
                ZStack {
                    Color.black.opacity(0.15).ignoresSafeArea()
                    TorpilleLoadingView(languageService.phrase("Envoi de la torpille…"))
                        .padding()
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .confirmationDialog(languageService.phrase("Partager ta position automatiquement ?"), isPresented: $showCheckInConsent, titleVisibility: .visible) {
            Button(languageService.phrase("Activer le partage")) { vm.enableAutoSharing() }
            Button(languageService.phrase("Annuler"), role: .cancel) { }
        } message: {
            Text(languageService.phrase("Tant que le partage est activé, Torpille met à jour ta position quand l’app est ouverte (au plus toutes les 5 minutes). Les membres de tes communautés voient ta dernière position et l’heure de sa mise à jour, même après la fermeture de l’app. Tu peux arrêter le partage à tout moment : ta position est alors retirée."))
            + Text(" ") + Text(languageService.phrase("En mode fantôme, tu ne vois plus la position des autres."))
        }
        .confirmationDialog(languageService.phrase("Bloquer cet utilisateur ?"), isPresented: Binding(
            get: { userPendingBlock != nil }, set: { if !$0 { userPendingBlock = nil } }
        ), titleVisibility: .visible) {
            Button(languageService.phrase("Bloquer cet utilisateur"), role: .destructive) {
                if let userPendingBlock { vm.blockMapUser(userPendingBlock) }
                userPendingBlock = nil
            }
            Button(languageService.phrase("Annuler"), role: .cancel) { userPendingBlock = nil }
        } message: {
            Text(languageService.phrase("Cet utilisateur sera masqué dans l'application. Pour le débloquer, va dans ton profil."))
        }
        .task {
            // Réévalue toutes les 15 s l'expiration des pointages affichés (30 min).
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                vm.updateLocationDisplayDate(Date())
            }
        }
        .onAppear {
            vm.updateLocationDisplayDate(Date())
            vm.start()
        }
        .onChange(of: vm.annotations.map(\.id)) { _, _ in
            // Recadre seulement quand la liste des personnes change, pas à
            // chaque mise à jour automatique d'une position.
            fitMap(to: vm.annotations)
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showBeerResults) {
            BeerResultsSheet(finder: beerFinder, languageService: languageService) { place in
                withAnimation {
                    cameraPosition = .region(MKCoordinateRegion(center: place.coordinate,
                                                                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)))
                }
            }
            .presentationDetents([.fraction(0.42), .large])
            .presentationBackgroundInteraction(.enabled(upThrough: .fraction(0.42)))
        }
    }
}

private extension TorpilleursMapScreen {
    var mapTopBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "map.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(ActionAccent.coral.gradient)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 0) {
                    Text(languageService.phrase("Carte des torpilleurs"))
                        .font(.subheadline.weight(.bold))
                    if !vm.communities.isEmpty {
                        Text(languageService.visibleTorpilleursLabel(vm.visibleMembersCount))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 4)

                if !vm.communities.isEmpty {
                    Button {
                        withAnimation(.snappy) { isBannerExpanded.toggle() }
                    } label: {
                        Image(systemName: isBannerExpanded ? "chevron.up.circle.fill" : "slider.horizontal.3")
                            .font(.title3)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel(languageService.phrase(isBannerExpanded ? "Masquer les options" : "Afficher les options"))
                }
            }

            if vm.communities.isEmpty {
                Text(languageService.phrase("Tu n'appartiens encore à aucune communauté."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                communityChips
                ghostModeRow
                beerButton
                if !vm.isAutoSharingEnabled {
                    Text(languageService.phrase("En mode fantôme, tu ne vois plus la position des autres."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if isBannerExpanded {
                    Divider()
                    Toggle(isOn: $vm.showOnlyRecentlyConnected) {
                        Text(languageService.phrase("Connectés il y a moins de 30 min"))
                            .font(.footnote.weight(.semibold))
                    }
                    Text(languageService.phrase(vm.isAutoSharingEnabled
                        ? "Ta position se met à jour toute seule quand Torpille est ouverte. Active le mode fantôme pour la retirer de la carte."
                        : "Mode fantôme : ta position n’est pas partagée."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(languageService.phrase("La carte montre la dernière position connue des membres de tes communautés, avec l’heure de sa mise à jour."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let error = vm.error {
                Text(languageService.localizedRuntimeMessage(error))
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 4)
    }

    var communityChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                communityChip(
                    title: languageService.phrase("Toutes"),
                    systemImage: "person.3.fill",
                    isSelected: vm.selectedCommunityId.isEmpty
                ) {
                    vm.selectCommunity("")
                    if let first = vm.annotations.first {
                        centerMap(on: first)
                    }
                }

                ForEach(vm.communities, id: \.stableId) { community in
                    communityChip(
                        title: community.name,
                        systemImage: vm.selectedCommunityId == community.stableId ? "location.fill" : "location.circle",
                        isSelected: vm.selectedCommunityId == community.stableId
                    ) {
                        vm.selectCommunity(community.stableId)
                        if let first = vm.annotations.first {
                            centerMap(on: first)
                        }
                    }
                }
            }
        }
    }

    func communityChip(title: String, systemImage: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .background(isSelected ? AnyShapeStyle(ActionAccent.ocean.gradient) : AnyShapeStyle(Color(.tertiarySystemFill)))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    /// Mode fantôme : quand il est activé, la position de l'utilisateur est
    /// retirée de la carte et n'est plus partagée avec les autres utilisateurs.
    var ghostModeRow: some View {
        HStack(spacing: 8) {
            Toggle(isOn: Binding(
                get: { !vm.isAutoSharingEnabled },
                set: { ghostEnabled in
                    if ghostEnabled { vm.hideMyLocation() } else { showCheckInConsent = true }
                }
            )) {
                Label {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(languageService.phrase("Mode fantôme"))
                            .font(.footnote.weight(.semibold))
                        Text(languageService.phrase(vm.isAutoSharingEnabled
                            ? "Ta position est visible par tes communautés."
                            : "Ta position est cachée aux autres utilisateurs."))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: vm.isAutoSharingEnabled ? "eye.fill" : "eye.slash.fill")
                        .foregroundStyle(vm.isAutoSharingEnabled ? ActionAccent.ocean.tint : Color.purple)
                }
            }
            .tint(.purple)

            if vm.isAutoSharingEnabled {
                Button {
                    vm.checkIn()
                } label: {
                    Image(systemName: "location.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel(languageService.phrase("Actualiser maintenant"))
            }
        }
        .disabled(vm.isUpdatingGhostMode)
    }
}

private extension TorpilleursMapScreen {
    func centerMap(on annotation: MapMemberAnnotation) {
        cameraPosition = .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: annotation.latitude, longitude: annotation.longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
        ))
    }

    func fitMap(to annotations: [MapMemberAnnotation]) {
        guard !annotations.isEmpty else { return }

        if annotations.count == 1, let only = annotations.first {
            cameraPosition = .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: only.latitude, longitude: only.longitude),
                span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
            ))
            return
        }

        let latitudes = annotations.map(\.latitude)
        let longitudes = annotations.map(\.longitude)
        guard let minLatitude = latitudes.min(),
              let maxLatitude = latitudes.max(),
              let minLongitude = longitudes.min(),
              let maxLongitude = longitudes.max() else {
            return
        }

        let latitudeDelta = max(0.04, (maxLatitude - minLatitude) * 1.5)
        let longitudeDelta = max(0.04, (maxLongitude - minLongitude) * 1.5)
        cameraPosition = .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: (minLatitude + maxLatitude) / 2,
                longitude: (minLongitude + maxLongitude) / 2
            ),
            span: MKCoordinateSpan(latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta)
        ))
    }

    var sharedCommunitiesForSelectedMember: [Community] {
        guard let selectedMember else { return [] }
        return vm.sharedCommunities(with: selectedMember.id)
    }

    var torpilleCommunityDialogTitle: String {
        guard let selectedMember else {
            return languageService.phrase("Choisir une communauté")
        }

        let count = sharedCommunitiesForSelectedMember.count
        if count <= 1 {
            return languageService.torpilleUserLabel(selectedMember.pseudo)
        }
        return languageService.chooseWhereToTorpilleLabel(selectedMember.pseudo)
    }

    func handleMemberTap(_ member: MapMemberAnnotation) {
        guard member.id != vm.currentUserId else { return }

        selectedMember = member
        let sharedCommunities = vm.sharedCommunities(with: member.id)

        if sharedCommunities.isEmpty {
            vm.error = languageService.noSharedCommunityLabel(member.pseudo)
            resetTorpilleSelection()
            return
        }

        if sharedCommunities.count > 1 {
            selectedCommunityIdForTorpille = ""
            torpilleFileURL = nil
            showCommunityChooser = true
            return
        }

        if let selectedCommunity = sharedCommunities.first(where: { $0.stableId == vm.selectedCommunityId }) {
            selectedCommunityIdForTorpille = selectedCommunity.stableId
        } else if let onlyCommunity = sharedCommunities.first, sharedCommunities.count == 1 {
            selectedCommunityIdForTorpille = onlyCommunity.stableId
        } else {
            selectedCommunityIdForTorpille = ""
        }

        torpilleFileURL = nil
        showTorpilleCamera = true
    }

    func openPublicProfile(for member: MapMemberAnnotation) {
        guard member.id != vm.currentUserId else { return }
        vm.openPublicProfile(for: member)
    }

    func resetTorpilleSelection() {
        selectedMember = nil
        selectedCommunityIdForTorpille = ""
        torpilleFileURL = nil
        showCommunityChooser = false
        showTorpilleCamera = false
    }
}

private struct MapUserAnnotationView: View {
    let item: MapMemberAnnotation
    let locationAgoText: String
    let canTorpille: Bool
    let onAvatarTap: () -> Void
    let onTorpilleTap: () -> Void
    @State private var isTorpilleActionVisible = false

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                ZStack {
                    MapAvatarView(photoUrl: item.photoUrl, profileIcon: item.profileIcon)
                    MapAnnotationGestureSurface(
                        onTap: onAvatarTap,
                        onLongPress: canTorpille ? revealTorpilleAction : nil
                    )
                }
                .frame(width: 48, height: 48)
                    .accessibilityAction(named: "Afficher l'action Torpille") {
                        guard canTorpille else { return }
                        revealTorpilleAction()
                    }

                if isTorpilleActionVisible && canTorpille {
                    ZStack {
                        Image(systemName: "bolt.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(ActionAccent.coral.gradient)
                            .clipShape(Circle())
                        MapAnnotationGestureSurface(onTap: triggerTorpille, onLongPress: nil)
                    }
                    .frame(width: 38, height: 38)
                    .transition(.scale.combined(with: .opacity))
                }
            }

            if !item.lastTorpilleTimeText.isEmpty {
                Text(item.lastTorpilleTimeText)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
            }

            VStack(spacing: 0) {
                Text(item.pseudo)
                    .font(.caption)
                if !locationAgoText.isEmpty {
                    Text(locationAgoText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
        }
        .shadow(radius: 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(annotationAccessibilityLabel)
        .accessibilityHint("Touchez l'avatar pour ouvrir le profil public. Maintenez l'appui pour afficher l'action Torpille.")
    }

    private var annotationAccessibilityLabel: String {
        guard !item.lastTorpilleTimeText.isEmpty else {
            return "\(item.pseudo), \(locationAgoText). \(item.subtitle)"
        }
        return "\(item.pseudo), dernière torpille à \(item.lastTorpilleTimeText). \(item.subtitle)"
    }

    private func revealTorpilleAction() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
            isTorpilleActionVisible = true
        }
    }

    private func triggerTorpille() {
        isTorpilleActionVisible = false
        onTorpilleTap()
    }
}

/// UIKit owns these recognizers so MKMapView cannot swallow the annotation's touch.
private struct MapAnnotationGestureSurface: UIViewRepresentable {
    let onTap: () -> Void
    let onLongPress: (() -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(onTap: onTap, onLongPress: onLongPress)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = true

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.didTap))
        tap.cancelsTouchesInView = true
        view.addGestureRecognizer(tap)

        if onLongPress != nil {
            let longPress = UILongPressGestureRecognizer(
                target: context.coordinator,
                action: #selector(Coordinator.didLongPress(_:))
            )
            longPress.minimumPressDuration = 0.45
            longPress.allowableMovement = 24
            longPress.cancelsTouchesInView = true
            tap.require(toFail: longPress)
            view.addGestureRecognizer(longPress)
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.onLongPress = onLongPress
    }

    final class Coordinator: NSObject {
        var onTap: () -> Void
        var onLongPress: (() -> Void)?

        init(onTap: @escaping () -> Void, onLongPress: (() -> Void)?) {
            self.onTap = onTap
            self.onLongPress = onLongPress
        }

        @objc func didTap() {
            onTap()
        }

        @objc func didLongPress(_ recognizer: UILongPressGestureRecognizer) {
            guard recognizer.state == .began else { return }
            onLongPress?()
        }
    }
}

private struct MapAvatarView: View {
    let photoUrl: String?
    let profileIcon: String?

    var body: some View {
        Group {
            if let photoUrl, let url = URL(string: photoUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    avatarPlaceholder
                }
            } else {
                avatarPlaceholder
            }
        }
        .frame(width: 42, height: 42)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white, lineWidth: 2))
        .background(Circle().fill(Color.blue.opacity(0.18)))
    }

    private var avatarPlaceholder: some View {
        ZStack {
            Circle()
                .fill(Color.blue.opacity(0.18))
            Text(profileIcon ?? "🍺")
                .font(.system(size: 20))
        }
    }
}


// MARK: - Chercher une bière (01/12/2026)
//
// Bars, brasseries et supermarchés les plus proches, d'après Apple Plans
// (MapKit). Apple ne fournit pas les horaires d'ouverture à l'app : l'utilisateur
// les vérifie sur la fiche Apple Plans du lieu. La position sert seulement à
// cette recherche auprès d'Apple ; elle n'est ni enregistrée ni partagée.

struct BeerPlace: Identifiable {
    let id = UUID()
    let name: String
    let category: MKPointOfInterestCategory?
    let coordinate: CLLocationCoordinate2D
    let distance: CLLocationDistance
    let mapItem: MKMapItem
}

@MainActor
final class BeerFinder: ObservableObject {
    @Published private(set) var results: [BeerPlace] = []
    @Published private(set) var isSearching = false
    @Published var errorText: String?

    private let locationService: LocationService
    static let categories: [MKPointOfInterestCategory] = [.nightlife, .brewery, .foodMarket]

    init(locationService: LocationService) {
        self.locationService = locationService
    }

    func search() async {
        guard !isSearching else { return }
        isSearching = true
        errorText = nil
        defer { isSearching = false }
        do {
            let location = try await locationService.currentLocation()
            var found = try await places(around: location, radius: 2_000)
            if found.isEmpty { found = try await places(around: location, radius: 10_000) }
            results = found
            if found.isEmpty { errorText = "Aucun bar ni supermarché trouvé près de toi." }
        } catch {
            results = []
            errorText = userErrorMessage(error)
        }
    }

    func clear() {
        results = []
        errorText = nil
    }

    private func places(around location: CLLocation, radius: CLLocationDistance) async throws -> [BeerPlace] {
        let request = MKLocalPointsOfInterestRequest(center: location.coordinate, radius: radius)
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: Self.categories)
        let response: MKLocalSearch.Response
        do {
            response = try await MKLocalSearch(request: request).start()
        } catch let error as MKError where error.code == .placemarkNotFound {
            return []
        }
        return response.mapItems.compactMap { item -> BeerPlace? in
            let coordinate = item.placemark.coordinate
            guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
            let distance = location.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
            return BeerPlace(name: item.name ?? "", category: item.pointOfInterestCategory,
                             coordinate: coordinate, distance: distance, mapItem: item)
        }
        .filter { !$0.name.isEmpty }
        .sorted { $0.distance < $1.distance }
        .prefix(10)
        .map { $0 }
    }
}

private extension TorpilleursMapScreen {
    var beerButton: some View {
        Button {
            showBeerResults = true
            Task { await beerFinder.search() }
        } label: {
            Label(languageService.phrase("Chercher une bière"), systemImage: "mug.fill")
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(.orange)
        .controlSize(.small)
        .accessibilityIdentifier("map.findBeer")
    }
}

struct BeerResultsSheet: View {
    @ObservedObject var finder: BeerFinder
    @ObservedObject var languageService: AppLanguageService
    let onSelect: (BeerPlace) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var navigationPlace: BeerPlace?
    @State private var feedbackPlace: BeerPlace?

    var body: some View {
        NavigationStack {
            List {
                if finder.isSearching {
                    HStack { Spacer(); ProgressView(); Spacer() }
                } else if let error = finder.errorText {
                    Text(languageService.localizedRuntimeMessage(error))
                        .foregroundStyle(.secondary)
                }

                ForEach(Array(finder.results.enumerated()), id: \.element.id) { index, place in
                    HStack(spacing: 12) {
                        Image(systemName: symbol(for: place.category))
                            .font(.headline)
                            .foregroundStyle(.orange)
                            .frame(width: 34, height: 34)
                            .background(Color.orange.opacity(0.14))
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name)
                                .font(.headline)
                            Text("\(languageService.phrase(categoryLabel(place.category))) · \(distanceText(place.distance))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if index == 0 {
                                Text(languageService.phrase("Le plus proche"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.orange)
                            }
                        }
                        Spacer()
                        Button {
                            navigationPlace = place
                        } label: {
                            Label(languageService.phrase("Y aller"), systemImage: "figure.walk")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                        .controlSize(.small)
                        Button {
                            feedbackPlace = place
                        } label: {
                            Image(systemName: "star.bubble")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(languageService.phrase("Donner un avis"))
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(place) }
                }

                Section {
                    Text(languageService.phrase("Torpille ne connaît pas les horaires d’ouverture : vérifie-les sur la fiche du lieu. La vente d’alcool peut aussi être limitée selon l’heure et l’endroit."))
                    Text(languageService.phrase("L’abus d’alcool est dangereux pour la santé, à consommer avec modération."))
                        .fontWeight(.semibold)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .sheet(item: $navigationPlace) { place in
                BeerNavigationSheet(place: place, languageService: languageService)
            }
            .sheet(item: $feedbackPlace) { place in
                BeerFeedbackSheet(place: place, languageService: languageService)
            }
            .navigationTitle(languageService.phrase("Chercher une bière"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(languageService.phrase("Fermer")) {
                        finder.clear()
                        dismiss()
                    }
                }
            }
        }
    }

    private func symbol(for category: MKPointOfInterestCategory?) -> String {
        switch category {
        case .some(.foodMarket): return "cart.fill"
        case .some(.brewery): return "mug.fill"
        default: return "wineglass.fill"
        }
    }

    private func categoryLabel(_ category: MKPointOfInterestCategory?) -> String {
        switch category {
        case .some(.foodMarket): return "Supermarché"
        case .some(.brewery): return "Brasserie"
        default: return "Bar"
        }
    }

    private func distanceText(_ meters: CLLocationDistance) -> String {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .naturalScale
        formatter.numberFormatter.maximumFractionDigits = meters < 1_000 ? 0 : 1
        return formatter.string(from: Measurement(value: meters, unit: UnitLength.meters))
    }
}


private struct BeerNavigationSheet: View {
    let place: BeerPlace
    @ObservedObject var languageService: AppLanguageService
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Button("Apple Plans") {
                    place.mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
                }
                Button("Google Maps") {
                    open("https://www.google.com/maps/dir/", [
                        URLQueryItem(name: "api", value: "1"),
                        URLQueryItem(name: "destination", value: coordinates),
                        URLQueryItem(name: "travelmode", value: "walking")
                    ])
                }
                Button("Waze") {
                    open("https://www.waze.com/ul", [
                        URLQueryItem(name: "ll", value: coordinates),
                        URLQueryItem(name: "navigate", value: "yes")
                    ])
                }
                Button("OpenStreetMap") {
                    open("https://www.openstreetmap.org/", [
                        URLQueryItem(name: "mlat", value: String(place.coordinate.latitude)),
                        URLQueryItem(name: "mlon", value: String(place.coordinate.longitude)),
                        URLQueryItem(name: "zoom", value: "18")
                    ])
                }
            }
            .navigationTitle(languageService.phrase("Ouvrir avec"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    private var coordinates: String {
        "\(place.coordinate.latitude),\(place.coordinate.longitude)"
    }

    private func open(_ base: String, _ query: [URLQueryItem]) {
        var components = URLComponents(string: base)
        components?.queryItems = query
        if let url = components?.url { openURL(url) }
    }
}

private struct BeerPlaceFeedback {
    var rating = 0
    var comment = ""
    var noBeer = false
}

private struct BeerFeedbackSheet: View {
    let place: BeerPlace
    @ObservedObject var languageService: AppLanguageService
    @State private var feedback = BeerPlaceFeedback()
    @State private var reviews: [BeerPlaceFeedback] = []
    @State private var reviewCursor: DocumentSnapshot?
    @State private var loadedOwnReview = false
    @State private var loading = true
    @State private var saving = false
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(languageService.phrase("Avis de la communauté")) {
                    if loading { ProgressView() }
                    let notes = reviews.map(\.rating).filter { $0 > 0 }
                    if !notes.isEmpty {
                        let average = Double(notes.reduce(0, +)) / Double(notes.count)
                        Text("★ \(average.formatted(.number.precision(.fractionLength(1)))) / 5 (\(notes.count))")
                    }
                    let reports = reviews.filter(\.noBeer).count
                    if reports > 0 {
                        LabeledContent(languageService.phrase("Signalements « Pas de bière »"), value: String(reports))
                    }
                    ForEach(Array(reviews.enumerated()).filter { !$0.element.comment.isEmpty }, id: \.offset) { entry in
                        Text(entry.element.comment)
                    }
                    if reviewCursor != nil {
                        Button(languageService.phrase("Afficher plus d’avis")) {
                            Task { await loadPage() }
                        }
                        .disabled(loading)
                    }
                    if !loading && reviews.isEmpty && error == nil {
                        Text(languageService.phrase("Aucun avis pour le moment."))
                    }
                }
                if let error { Text(error).foregroundStyle(.red) }
                Section(languageService.phrase("Note")) {
                    HStack {
                        Button(languageService.phrase("Aucune")) { feedback.rating = 0 }
                            .buttonStyle(.borderless)
                        ForEach(1...5, id: \.self) { value in
                            Button {
                                feedback.rating = value
                            } label: {
                                Image(systemName: value <= feedback.rating ? "star.fill" : "star")
                                    .foregroundStyle(.orange)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(Text("\(value) / 5"))
                            .accessibilityAddTraits(feedback.rating == value ? .isSelected : [])
                        }
                    }
                }
                Section(languageService.phrase("Commentaire")) {
                    TextField(languageService.phrase("Écrire un commentaire"), text: $feedback.comment, axis: .vertical)
                        .lineLimit(3...6)
                        .onChange(of: feedback.comment) { _, value in
                            if value.count > 500 { feedback.comment = String(value.prefix(500)) }
                        }
                }
                Section {
                    Toggle(languageService.phrase("Cet établissement ne sert pas de bière"), isOn: $feedback.noBeer)
                } footer: {
                    Text(languageService.phrase("Ton avis est visible par les utilisateurs de Torpille."))
                }
            }
            .navigationTitle(place.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(languageService.phrase("Annuler")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(languageService.phrase("Enregistrer")) {
                        Task { await save() }
                    }
                    .disabled(!loadedOwnReview || saving || reviewRef == nil)
                }
            }
            .task { await load() }
        }
    }

    private var venueId: String {
        let coords = place.coordinate
        let normalizedName = place.name
            .decomposedStringWithCanonicalMapping.lowercased(with: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: #"\p{M}"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"[^\p{L}\p{N}]+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        let rawKey = "\(normalizedName)|\(Int(floor(coords.latitude * 1_000 + 0.5)))|\(Int(floor(coords.longitude * 1_000 + 0.5)))"
        return SHA256.hash(data: Data(rawKey.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private var collection: CollectionReference {
        Firestore.firestore().collection("beerPlaceReviews")
    }

    private var reviewRef: DocumentReference? {
        Auth.auth().currentUser.map { collection.document("\(venueId)_\($0.uid)") }
    }

    private func load() async {
        do {
            if let reviewRef, let own = try await reviewRef.getDocument().data() {
                feedback = decode(own)
            }
            loadedOwnReview = true
            await loadPage()
        } catch {
            loading = false
            if !Task.isCancelled { self.error = languageService.phrase("Impossible de charger les avis.") }
        }
    }

    private func loadPage() async {
        loading = true
        defer { loading = false }
        do {
            var query = collection.whereField("venueId", isEqualTo: venueId).limit(to: 50)
            if let reviewCursor { query = query.start(afterDocument: reviewCursor) }
            let documents = try await query.getDocuments().documents
            reviews.append(contentsOf: documents.map { decode($0.data()) })
            reviewCursor = documents.count == 50 ? documents.last : nil
            error = nil
        } catch {
            if !Task.isCancelled { self.error = languageService.phrase("Impossible de charger les avis.") }
        }
    }

    private func save() async {
        guard let uid = Auth.auth().currentUser?.uid, !saving else { return }
        saving = true
        defer { saving = false }
        let ref = collection.document("\(venueId)_\(uid)")
        let comment = feedback.comment.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try BasicContentFilter.validate(comment)
            if feedback.rating == 0 && comment.isEmpty && !feedback.noBeer {
                try await ref.delete()
            } else {
                try await ref.setData([
                    "venueId": venueId, "authorUid": uid, "rating": feedback.rating,
                    "comment": comment, "noBeer": feedback.noBeer, "updatedAt": FieldValue.serverTimestamp()
                ])
            }
            dismiss()
        } catch {
            self.error = languageService.localizedRuntimeMessage(userErrorMessage(error))
        }
    }

    private func decode(_ data: [String: Any]) -> BeerPlaceFeedback {
        BeerPlaceFeedback(rating: data["rating"] as? Int ?? 0,
                          comment: data["comment"] as? String ?? "",
                          noBeer: data["noBeer"] as? Bool ?? false)
    }
}
