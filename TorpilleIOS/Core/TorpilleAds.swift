/**
 Fichier : TorpilleAds.swift
 Rôle :
 - Monétisation par publicité (Google AdMob), sans avoir à démarcher d'annonceurs :
   Google remplit les emplacements avec ses annonceurs et paie au nombre d'affichages et de clics.

 Ce que fait ce fichier :
 - Recueille le consentement RGPD via Google UMP (bandeau certifié) au premier affichage de l'accueil.
 - Demande ensuite l'autorisation de suivi Apple (ATT) si elle n'a jamais été demandée.
 - Démarre le SDK Google Mobile Ads uniquement si le consentement le permet.
 - Fournit `TorpilleBannerAd`, une bannière adaptative SwiftUI à placer dans le contenu d'un écran.

 À configurer avant la mise en production (voir PUBLICITE_ADMOB.md) :
 - `GADApplicationIdentifier` dans Info.plist : remplacer l'ID de test Google
   par l'ID d'application AdMob de Torpille.
 - `TorpilleAdUnits.productionBanner` : coller l'ID du bloc d'annonces bannière.
   Tant qu'il est vide, aucune publicité n'est affichée dans les builds Release
   (et ni le bandeau de consentement ni la demande de suivi ne sont présentés).
 */

import SwiftUI
import UIKit
import AppTrackingTransparency
import GoogleMobileAds
import UserMessagingPlatform

enum TorpilleAdUnits {
    /// ID du bloc d'annonces bannière AdMob de production (format ca-app-pub-XXXX/YYYY).
    static let productionBanner = ""

    /// Bloc de test officiel Google pour les bannières adaptatives iOS.
    static let testBanner = "ca-app-pub-3940256099942544/2435281174"

    static var banner: String? {
        #if DEBUG
        return testBanner
        #else
        return productionBanner.isEmpty ? nil : productionBanner
        #endif
    }
}

@MainActor
final class TorpilleAdsManager: ObservableObject {
    static let shared = TorpilleAdsManager()

    /// Vrai quand le SDK est démarré et que le consentement permet d'afficher des annonces.
    @Published private(set) var canShowAds = false
    /// Vrai quand l'utilisateur doit pouvoir rouvrir ses choix de confidentialité (UE, Royaume-Uni, Suisse).
    @Published private(set) var isPrivacyOptionsRequired = false

    private var didStartConsentFlow = false
    private var didStartSDK = false

    private init() {}

    /// À appeler une fois l'interface affichée (le formulaire de consentement a besoin d'un écran).
    func startIfNeeded() async {
        guard !didStartConsentFlow, TorpilleAdUnits.banner != nil else { return }
        didStartConsentFlow = true

        let parameters = RequestParameters()
        #if DEBUG
        // Simule un utilisateur européen pour tester le bandeau RGPD.
        // Sur un iPhone réel, ajoute l'identifiant affiché dans la console Xcode par le SDK UMP.
        let debugSettings = DebugSettings()
        debugSettings.geography = .EEA
        parameters.debugSettings = debugSettings
        #endif

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { _ in
                continuation.resume()
            }
        }
        // Un consentement donné lors d'une session précédente peut suffire.
        startSDKIfAllowed()

        do {
            try await ConsentForm.loadAndPresentIfRequired(from: nil)
        } catch {
            // En cas d'erreur, le SDK réutilise le dernier consentement connu.
        }
        refreshPrivacyOptionsStatus()

        await requestTrackingAuthorizationIfNeeded()
        startSDKIfAllowed()
    }

    /// Rouvre le formulaire de choix publicitaires (bouton du profil).
    func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            // Rien à faire : le formulaire n'est pas disponible.
        }
        refreshPrivacyOptionsStatus()
        startSDKIfAllowed()
    }

    private func refreshPrivacyOptionsStatus() {
        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    private func requestTrackingAuthorizationIfNeeded() async {
        // La clé NSUserTrackingUsageDescription est retirée tant que les pubs de
        // production ne sont pas activées (exigence App Store). Sans elle, iOS
        // interdit la demande de suivi : on ne la fait pas.
        guard Bundle.main.object(forInfoDictionaryKey: "NSUserTrackingUsageDescription") != nil else { return }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        // La demande n'est affichée que lorsque l'app est active : on attend que
        // d'éventuelles autres alertes système (notifications) soient fermées.
        for _ in 0..<60 where UIApplication.shared.applicationState != .active {
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        guard UIApplication.shared.applicationState == .active else { return }
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    private func startSDKIfAllowed() {
        guard ConsentInformation.shared.canRequestAds else {
            canShowAds = false
            return
        }
        if !didStartSDK {
            didStartSDK = true
            MobileAds.shared.start(completionHandler: nil)
        }
        canShowAds = true
    }
}

/// Bannière adaptative à placer dans le contenu d'un écran (pas par-dessus la barre d'onglets).
/// Elle n'occupe aucune place tant qu'aucune annonce n'est chargée.
struct TorpilleBannerAd: View {
    /// Mention « Publicité » déjà traduite, affichée au-dessus de l'annonce.
    let label: String
    @ObservedObject private var ads = TorpilleAdsManager.shared
    @State private var adHeight: CGFloat = 0

    var body: some View {
        if ads.canShowAds, let unitID = TorpilleAdUnits.banner {
            VStack(alignment: .leading, spacing: 4) {
                if adHeight > 0 {
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                GeometryReader { proxy in
                    TorpilleBannerRepresentable(adUnitID: unitID, width: proxy.size.width, adHeight: $adHeight)
                }
                .frame(height: adHeight)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

private struct TorpilleBannerRepresentable: UIViewRepresentable {
    let adUnitID: String
    let width: CGFloat
    @Binding var adHeight: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator(adHeight: $adHeight) }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView()
        banner.adUnitID = adUnitID
        banner.delegate = context.coordinator
        return banner
    }

    func updateUIView(_ banner: BannerView, context: Context) {
        let width = width > 0 ? width : UIScreen.main.bounds.width
        guard context.coordinator.loadedWidth != width else { return }
        context.coordinator.loadedWidth = width
        banner.adSize = largeAnchoredAdaptiveBanner(width: width)
        banner.load(Request())
    }

    @MainActor
    final class Coordinator: NSObject, BannerViewDelegate {
        var adHeight: Binding<CGFloat>
        var loadedWidth: CGFloat = 0

        init(adHeight: Binding<CGFloat>) { self.adHeight = adHeight }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            adHeight.wrappedValue = bannerView.adSize.size.height
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            adHeight.wrappedValue = 0
        }
    }
}
