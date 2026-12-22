import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit
import AVKit
@preconcurrency import AVFoundation

enum CameraPickerMode: Equatable {
    case photoOnly
    case photoAndVideo
    case videoOnly

    var mediaTypes: [String] {
        switch self {
        case .photoOnly:
            return [UTType.image.identifier]
        case .photoAndVideo:
            return [UTType.image.identifier, UTType.movie.identifier]
        case .videoOnly:
            return [UTType.movie.identifier]
        }
    }

    var allowsPhoto: Bool { self != .videoOnly }
    var allowsVideo: Bool { self != .photoOnly }
}

/// Textes de la caméra, traduits une seule fois à l’ouverture.
struct CameraTexts {
    let cancel: String
    let close: String
    let openSettings: String
    let cameraUnavailable: String
    let videoPermission: String
    let photoPermission: String
    let cameraStartFailed: String
    let videoPrepareFailed: String
    let photoFailed: String
    let startRecording: String
    let stopRecording: String
    let finishingVideo: String
    let takePhoto: String
    let retake: String
    let usePhoto: String
    let photoMode: String
    let videoMode: String
    let switchCamera: String
    let flashOff: String
    let flashAuto: String
    let flashOn: String
    let screenLightOn: String
    let brightness: String
    let aeafLock: String
    let zoom: String

    init(localize: (String) -> String) {
        cancel = localize("Annuler")
        close = localize("Fermer")
        openSettings = localize("Ouvrir les Réglages")
        cameraUnavailable = localize("Caméra indisponible")
        videoPermission = localize("Autorise la caméra et le microphone dans les Réglages pour filmer une torpille.")
        photoPermission = localize("Autorise la caméra dans les Réglages pour prendre une photo.")
        cameraStartFailed = localize("Impossible de démarrer la caméra. Réessaie dans quelques instants.")
        videoPrepareFailed = localize("Impossible de préparer l’enregistrement vidéo. Réessaie dans quelques instants.")
        photoFailed = localize("Impossible de prendre la photo. Réessaie.")
        startRecording = localize("Démarrer l’enregistrement")
        stopRecording = localize("Arrêter l’enregistrement")
        finishingVideo = localize("Finalisation de la vidéo")
        takePhoto = localize("Prendre la photo")
        retake = localize("Reprendre")
        usePhoto = localize("Utiliser la photo")
        photoMode = localize("Photo")
        videoMode = localize("Vidéo")
        switchCamera = localize("Changer de caméra")
        flashOff = localize("Flash désactivé")
        flashAuto = localize("Flash automatique")
        flashOn = localize("Flash activé")
        screenLightOn = localize("Lumière d’écran activée")
        brightness = localize("Luminosité")
        aeafLock = localize("Verrouillage AE/AF")
        zoom = localize("Zoom")
    }
}

/// Caméra Torpille pour les photos, les vidéos et les torpilles.
/// Flash / lampe, zoom (pincement + objectifs 0,5× à 5×), mise au point et
/// exposition au toucher, curseur de luminosité, verrouillage AE/AF,
/// stabilisation, boutons de volume et bouton Commande de l’appareil photo.
struct CameraMediaPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var languageService: AppLanguageService
    @Binding var selectedFileURL: URL?
    let allowedTypes: CameraPickerMode
    /// Photo envoyée dans une discussion : un son peut y être ajouté (elle devient une courte vidéo).
    var allowsSoundOnPhoto = false

    func makeUIViewController(context: Context) -> UIViewController {
        let service = languageService
        let texts = CameraTexts { service.phrase($0) }
        let editorTexts = MediaEditorTexts { service.phrase($0) }
        return TorpilleCameraViewController(
            mode: allowedTypes,
            texts: texts,
            editorTexts: editorTexts,
            allowsSoundOnPhoto: allowsSoundOnPhoto,
            onFinish: { url in
                selectedFileURL = url
                dismiss()
            },
            onCancel: {
                dismiss()
            }
        )
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

private final class CameraPaddedLabel: UILabel {
    var insets = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right, height: size.height + insets.top + insets.bottom)
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }
}

@available(iOS 18.0, *)
private final class CameraSessionControlsProxy: NSObject, AVCaptureSessionControlsDelegate {
    var onFullscreenChange: ((Bool) -> Void)?

    func sessionControlsDidBecomeActive(_ session: AVCaptureSession) {}

    func sessionControlsWillEnterFullscreenAppearance(_ session: AVCaptureSession) {
        let callback = onFullscreenChange
        DispatchQueue.main.async { callback?(true) }
    }

    func sessionControlsWillExitFullscreenAppearance(_ session: AVCaptureSession) {
        let callback = onFullscreenChange
        DispatchQueue.main.async { callback?(false) }
    }

    func sessionControlsDidBecomeInactive(_ session: AVCaptureSession) {}
}

private final class TorpilleCameraViewController: UIViewController, AVCaptureFileOutputRecordingDelegate, AVCapturePhotoCaptureDelegate, UIGestureRecognizerDelegate {
    private enum CaptureMode {
        case photo
        case video
    }

    private enum CaptureState {
        case idle
        case starting
        case recording
        case finishing
    }

    private enum FlashSetting {
        case off
        case auto
        case on
    }

    private struct ZoomPreset {
        let displayFactor: CGFloat
        let deviceFactor: CGFloat
    }

    // MARK: Configuration

    private let pickerMode: CameraPickerMode
    private let texts: CameraTexts
    private let editorTexts: MediaEditorTexts
    private let allowsSoundOnPhoto: Bool
    private let onFinish: (URL) -> Void
    private let onCancel: () -> Void

    // MARK: Capture (file sessionQueue)

    private let session = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let stillOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.torpille.camera")
    private var videoInput: AVCaptureDeviceInput?
    private var segments: [URL] = []
    private var shouldResumeAfterSwitch = false
    private var isFinishing = false
    private var captureState: CaptureState = .idle
    private var sessionCaptureMode: CaptureMode
    private var controlsProxy: AnyObject?

    // MARK: Interface (fil principal)

    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var displayedDevice: AVCaptureDevice?
    private var hasRequestedPermissions = false
    private var captureMode: CaptureMode
    private var flashSetting: FlashSetting = .off
    private var isRecordingUI = false
    private var isCapturingPhoto = false
    private var capturedPhotoURL: URL?
    private var zoomPresets: [ZoomPreset] = []
    private var wideZoomFactor: CGFloat = 1
    private var minZoomFactor: CGFloat = 1
    private var maxZoomFactor: CGFloat = 1
    private var currentZoomFactor: CGFloat = 1
    private var pinchStartZoom: CGFloat = 1
    private var exposureBias: Float = 0
    private var exposureBiasRange: ClosedRange<Float> = -2...2
    private var isAEAFLocked = false
    private var subjectAreaObserver: NSObjectProtocol?
    private var focusDimWorkItem: DispatchWorkItem?
    private var hintHideWorkItem: DispatchWorkItem?
    private var recordingTimer: Timer?
    private var recordingStartDate: Date?
    private var savedScreenBrightness: CGFloat?
    private weak var exposurePanGesture: UIPanGestureRecognizer?

    private let zoomFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 1
        return formatter
    }()

    // MARK: Vues

    private let previewView = UIView()
    private let ringLightView = UIView()
    private let shutterBlinkView = UIView()
    private let focusIndicator = UIView()
    private let focusSunView = UIImageView(image: UIImage(systemName: "sun.max.fill"))
    private let timerLabel = CameraPaddedLabel()
    private let hintLabel = CameraPaddedLabel()
    private let lockLabel = CameraPaddedLabel()
    private let topInfoStack = UIStackView()
    private let bottomStack = UIStackView()
    private let zoomStack = UIStackView()
    private let modeStack = UIStackView()
    private let exposureSlider = UISlider()
    private let reviewView = UIView()
    private let reviewImageView = UIImageView()

    private lazy var flashButton: UIButton = makeRoundIconButton("bolt.slash.fill", size: 44, action: #selector(flashButtonTapped))
    private lazy var exposureButton: UIButton = makeRoundIconButton("plusminus.circle", size: 44, action: #selector(exposureButtonTapped))
    private lazy var flipButton: UIButton = makeRoundIconButton("camera.rotate.fill", size: 48, action: #selector(switchCamera))

    private lazy var recordButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.layer.cornerRadius = 34
        button.layer.borderWidth = 5
        button.addTarget(self, action: #selector(shutterTapped), for: .touchUpInside)
        return button
    }()

    private lazy var cancelButton: UIButton = makeCapsuleButton(texts.cancel, action: #selector(cancelCapture))
    private lazy var photoModeButton: UIButton = makeModeButton(texts.photoMode, action: #selector(photoModeTapped))
    private lazy var videoModeButton: UIButton = makeModeButton(texts.videoMode, action: #selector(videoModeTapped))
    private lazy var retakeButton: UIButton = makeCapsuleButton(texts.retake, action: #selector(retakeTapped))
    private lazy var usePhotoButton: UIButton = makeCapsuleButton(texts.usePhoto, action: #selector(usePhotoTapped), highlighted: true)

    init(mode: CameraPickerMode, texts: CameraTexts, editorTexts: MediaEditorTexts, allowsSoundOnPhoto: Bool, onFinish: @escaping (URL) -> Void, onCancel: @escaping () -> Void) {
        self.pickerMode = mode
        self.texts = texts
        self.editorTexts = editorTexts
        self.allowsSoundOnPhoto = allowsSoundOnPhoto
        self.onFinish = onFinish
        self.onCancel = onCancel
        let initialMode: CaptureMode = mode == .videoOnly ? .video : .photo
        self.captureMode = initialMode
        self.sessionCaptureMode = initialMode
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) { nil }

    // MARK: Cycle de vie

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        installControls()
        installGestures()
        installHardwareButtons()
        recordButton.isEnabled = false
        flipButton.isEnabled = false
        flashButton.isEnabled = false
        exposureButton.isEnabled = false
        updateModeUI()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Les erreurs d’autorisation ne sont présentées qu’une fois la caméra à l’écran.
        guard !hasRequestedPermissions else { return }
        hasRequestedPermissions = true
        requestPermissionsAndConfigure()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = previewView.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setRingLight(false)
        stopRecordingTimer()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if let observer = subjectAreaObserver {
            NotificationCenter.default.removeObserver(observer)
            subjectAreaObserver = nil
        }
    }

    // MARK: Construction de l’interface

    private func makeRoundIconButton(_ symbol: String, size: CGFloat, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        let configuration = UIImage.SymbolConfiguration(pointSize: size > 44 ? 20 : 17, weight: .semibold)
        button.setImage(UIImage(systemName: symbol, withConfiguration: configuration), for: .normal)
        button.tintColor = .white
        button.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        button.layer.cornerRadius = size / 2
        button.widthAnchor.constraint(equalToConstant: size).isActive = true
        button.heightAnchor.constraint(equalToConstant: size).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func makeCapsuleButton(_ title: String, action: Selector, highlighted: Bool = false) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.cornerStyle = .capsule
        configuration.baseForegroundColor = highlighted ? .black : .white
        configuration.baseBackgroundColor = highlighted ? .systemYellow : UIColor.black.withAlphaComponent(0.45)
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 9, leading: 16, bottom: 9, trailing: 16)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var updated = attributes
            updated.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
            return updated
        }
        let button = UIButton(configuration: configuration)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func makeModeButton(_ title: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title.uppercased(), for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        button.setTitleColor(.white, for: .normal)
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.5
        button.layer.shadowRadius = 2
        button.layer.shadowOffset = .zero
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func installControls() {
        previewView.translatesAutoresizingMaskIntoConstraints = false
        previewView.backgroundColor = .black
        view.addSubview(previewView)

        focusIndicator.isHidden = true
        focusIndicator.isUserInteractionEnabled = false
        focusIndicator.layer.borderColor = UIColor.systemYellow.cgColor
        focusIndicator.layer.borderWidth = 1.5
        focusSunView.tintColor = .systemYellow
        focusSunView.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
        focusIndicator.addSubview(focusSunView)
        view.addSubview(focusIndicator)

        ringLightView.translatesAutoresizingMaskIntoConstraints = false
        ringLightView.isUserInteractionEnabled = false
        ringLightView.layer.borderColor = UIColor.white.cgColor
        ringLightView.layer.borderWidth = 0
        view.addSubview(ringLightView)

        timerLabel.translatesAutoresizingMaskIntoConstraints = false
        timerLabel.font = .monospacedDigitSystemFont(ofSize: 16, weight: .semibold)
        timerLabel.textColor = .white
        timerLabel.backgroundColor = .systemRed
        timerLabel.layer.cornerRadius = 6
        timerLabel.clipsToBounds = true
        timerLabel.text = "00:00"
        timerLabel.isHidden = true

        lockLabel.font = .systemFont(ofSize: 12, weight: .bold)
        lockLabel.textColor = .black
        lockLabel.backgroundColor = .systemYellow
        lockLabel.layer.cornerRadius = 4
        lockLabel.clipsToBounds = true
        lockLabel.text = texts.aeafLock.uppercased()
        lockLabel.isHidden = true

        hintLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        hintLabel.textColor = .white
        hintLabel.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        hintLabel.layer.cornerRadius = 8
        hintLabel.clipsToBounds = true
        hintLabel.isHidden = true

        topInfoStack.translatesAutoresizingMaskIntoConstraints = false
        topInfoStack.axis = .vertical
        topInfoStack.alignment = .center
        topInfoStack.spacing = 6
        topInfoStack.isUserInteractionEnabled = false
        topInfoStack.addArrangedSubview(lockLabel)
        topInfoStack.addArrangedSubview(hintLabel)

        exposureSlider.minimumValue = exposureBiasRange.lowerBound
        exposureSlider.maximumValue = exposureBiasRange.upperBound
        exposureSlider.value = 0
        exposureSlider.minimumTrackTintColor = .systemYellow
        exposureSlider.maximumTrackTintColor = UIColor.white.withAlphaComponent(0.5)
        exposureSlider.thumbTintColor = .systemYellow
        exposureSlider.minimumValueImage = UIImage(systemName: "sun.min")
        exposureSlider.maximumValueImage = UIImage(systemName: "sun.max.fill")
        exposureSlider.tintColor = .white
        exposureSlider.accessibilityLabel = texts.brightness
        exposureSlider.isHidden = true
        exposureSlider.translatesAutoresizingMaskIntoConstraints = false
        exposureSlider.widthAnchor.constraint(equalToConstant: 270).isActive = true
        exposureSlider.addTarget(self, action: #selector(exposureSliderChanged), for: .valueChanged)

        zoomStack.axis = .horizontal
        zoomStack.alignment = .center
        zoomStack.spacing = 10

        modeStack.axis = .horizontal
        modeStack.spacing = 24
        modeStack.addArrangedSubview(photoModeButton)
        modeStack.addArrangedSubview(videoModeButton)
        modeStack.isHidden = pickerMode != .photoAndVideo

        bottomStack.translatesAutoresizingMaskIntoConstraints = false
        bottomStack.axis = .vertical
        bottomStack.alignment = .center
        bottomStack.spacing = 14
        bottomStack.addArrangedSubview(exposureSlider)
        bottomStack.addArrangedSubview(zoomStack)
        bottomStack.addArrangedSubview(modeStack)

        shutterBlinkView.translatesAutoresizingMaskIntoConstraints = false
        shutterBlinkView.backgroundColor = .black
        shutterBlinkView.alpha = 0
        shutterBlinkView.isUserInteractionEnabled = false

        flipButton.accessibilityLabel = texts.switchCamera
        exposureButton.accessibilityLabel = texts.brightness

        [flashButton, exposureButton, timerLabel, topInfoStack, bottomStack, recordButton, cancelButton, flipButton, shutterBlinkView].forEach {
            view.addSubview($0)
        }

        reviewView.translatesAutoresizingMaskIntoConstraints = false
        reviewView.backgroundColor = .black
        reviewView.isHidden = true
        reviewImageView.translatesAutoresizingMaskIntoConstraints = false
        reviewImageView.contentMode = .scaleAspectFit
        reviewView.addSubview(reviewImageView)
        reviewView.addSubview(retakeButton)
        reviewView.addSubview(usePhotoButton)
        view.addSubview(reviewView)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            previewView.topAnchor.constraint(equalTo: view.topAnchor),
            previewView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            previewView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            previewView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            ringLightView.topAnchor.constraint(equalTo: view.topAnchor),
            ringLightView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ringLightView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            ringLightView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            shutterBlinkView.topAnchor.constraint(equalTo: view.topAnchor),
            shutterBlinkView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            shutterBlinkView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            shutterBlinkView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            flashButton.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 18),
            flashButton.topAnchor.constraint(equalTo: safe.topAnchor, constant: 10),
            exposureButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -18),
            exposureButton.centerYAnchor.constraint(equalTo: flashButton.centerYAnchor),
            timerLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            timerLabel.centerYAnchor.constraint(equalTo: flashButton.centerYAnchor),
            topInfoStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            topInfoStack.topAnchor.constraint(equalTo: flashButton.bottomAnchor, constant: 10),

            recordButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            recordButton.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -24),
            recordButton.widthAnchor.constraint(equalToConstant: 68),
            recordButton.heightAnchor.constraint(equalToConstant: 68),
            cancelButton.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 18),
            cancelButton.centerYAnchor.constraint(equalTo: recordButton.centerYAnchor),
            flipButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -24),
            flipButton.centerYAnchor.constraint(equalTo: recordButton.centerYAnchor),
            bottomStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            bottomStack.bottomAnchor.constraint(equalTo: recordButton.topAnchor, constant: -18),

            reviewView.topAnchor.constraint(equalTo: view.topAnchor),
            reviewView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            reviewView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            reviewView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            reviewImageView.topAnchor.constraint(equalTo: safe.topAnchor),
            reviewImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            reviewImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            reviewImageView.bottomAnchor.constraint(equalTo: retakeButton.topAnchor, constant: -16),
            retakeButton.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 20),
            retakeButton.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -24),
            usePhotoButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -20),
            usePhotoButton.centerYAnchor.constraint(equalTo: retakeButton.centerYAnchor)
        ])
    }

    private func installGestures() {
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(switchCamera))
        doubleTap.numberOfTapsRequired = 2

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleFocusTap(_:)))
        tap.require(toFail: doubleTap)

        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        longPress.minimumPressDuration = 0.6

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handleExposurePan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = self
        exposurePanGesture = pan

        [doubleTap, tap, longPress, pinch, pan].forEach { previewView.addGestureRecognizer($0) }
    }

    /// Boutons de volume et, sur iPhone 16 et plus récents, bouton Commande de l’appareil photo.
    private func installHardwareButtons() {
        if #available(iOS 17.2, *) {
            let interaction = AVCaptureEventInteraction { [weak self] event in
                guard event.phase == .ended else { return }
                self?.shutterTapped()
            }
            interaction.isEnabled = true
            view.addInteraction(interaction)
        }
    }

    // MARK: Autorisations et session

    private func requestPermissionsAndConfigure() {
        let needsMicrophone = pickerMode.allowsVideo
        let initialMode = captureMode
        Task {
            let cameraGranted = await AVCaptureDevice.requestAccess(for: .video)
            var microphoneGranted = true
            if needsMicrophone {
                microphoneGranted = await AVCaptureDevice.requestAccess(for: .audio)
            }
            guard cameraGranted, microphoneGranted else {
                await MainActor.run {
                    self.showCameraError(
                        needsMicrophone ? self.texts.videoPermission : self.texts.photoPermission,
                        offersSettings: true
                    )
                }
                return
            }
            sessionQueue.async { self.configureSession(initialMode: initialMode) }
        }
    }

    private func showCameraError(_ message: String, offersSettings: Bool = false, dismissesCamera: Bool = true) {
        let alert = UIAlertController(title: texts.cameraUnavailable, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: texts.close, style: .cancel) { [weak self] _ in
            if dismissesCamera { self?.cancelCapture() }
        })
        if offersSettings {
            alert.addAction(UIAlertAction(title: texts.openSettings, style: .default) { [weak self] _ in
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                self?.cancelCapture()
                UIApplication.shared.open(url)
            })
        }
        present(alert, animated: true)
    }

    private func failOnMain(_ message: String) {
        DispatchQueue.main.async { self.showCameraError(message) }
    }

    private static func bestCamera(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        // Les caméras « virtuelles » passent seules d’un objectif à l’autre
        // (ultra grand-angle, grand-angle, téléobjectif) quand on zoome.
        let types: [AVCaptureDevice.DeviceType] = position == .back
            ? [.builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera]
            : [.builtInTrueDepthCamera, .builtInWideAngleCamera]
        let discovery = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: position)
        for type in types {
            if let device = discovery.devices.first(where: { $0.deviceType == type }) {
                return device
            }
        }
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }

    private static func zoomLayout(for device: AVCaptureDevice) -> (wide: CGFloat, presets: [ZoomPreset]) {
        let switchOvers = device.virtualDeviceSwitchOverVideoZoomFactors.map { CGFloat(truncating: $0) }
        let hasUltraWide = device.constituentDevices.contains { $0.deviceType == .builtInUltraWideCamera }
        let wide: CGFloat = hasUltraWide ? (switchOvers.first ?? 1) : 1
        let minFactor = device.minAvailableVideoZoomFactor
        let maxFactor = device.maxAvailableVideoZoomFactor

        var presets: [ZoomPreset] = []
        if hasUltraWide {
            presets.append(ZoomPreset(displayFactor: 1 / wide, deviceFactor: 1))
        }
        presets.append(ZoomPreset(displayFactor: 1, deviceFactor: wide))

        let teleSwitch: CGFloat?
        if hasUltraWide {
            teleSwitch = switchOvers.count > 1 ? switchOvers[1] : nil
        } else {
            teleSwitch = switchOvers.first
        }
        let teleDisplay = teleSwitch.map { $0 / wide }
        if device.position == .back, (teleDisplay ?? 3) > 2.5 {
            presets.append(ZoomPreset(displayFactor: 2, deviceFactor: wide * 2))
        }
        if let teleSwitch, let teleDisplay {
            presets.append(ZoomPreset(displayFactor: (teleDisplay * 10).rounded() / 10, deviceFactor: teleSwitch))
        }

        let valid = presets.filter { $0.deviceFactor >= minFactor - 0.001 && $0.deviceFactor <= maxFactor + 0.001 }
        return (wide, valid.isEmpty ? [ZoomPreset(displayFactor: 1, deviceFactor: max(minFactor, 1))] : valid)
    }

    private func configureSession(initialMode: CaptureMode) {
        guard !isFinishing else { return }
        session.beginConfiguration()
        let preset: AVCaptureSession.Preset = initialMode == .photo ? .photo : .high
        if session.canSetSessionPreset(preset) {
            session.sessionPreset = preset
        }

        guard let camera = Self.bestCamera(for: .back) ?? Self.bestCamera(for: .front),
              let cameraInput = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(cameraInput) else {
            session.commitConfiguration()
            failOnMain(texts.cameraStartFailed)
            return
        }
        session.addInput(cameraInput)
        videoInput = cameraInput

        if pickerMode.allowsVideo {
            if let microphone = AVCaptureDevice.default(for: .audio),
               let microphoneInput = try? AVCaptureDeviceInput(device: microphone),
               session.canAddInput(microphoneInput) {
                session.addInput(microphoneInput)
            }
            guard session.canAddOutput(movieOutput) else {
                session.commitConfiguration()
                failOnMain(texts.videoPrepareFailed)
                return
            }
            session.addOutput(movieOutput)
        }

        if pickerMode.allowsPhoto {
            guard session.canAddOutput(stillOutput) else {
                session.commitConfiguration()
                failOnMain(texts.cameraStartFailed)
                return
            }
            session.addOutput(stillOutput)
            // Smart HDR / Deep Fusion automatiques selon l’iPhone.
            stillOutput.maxPhotoQualityPrioritization = .quality
        }

        // AVFoundation lève une exception Objective-C si startRunning() est
        // appelé entre beginConfiguration() et commitConfiguration().
        session.commitConfiguration()

        configureOutputs(for: camera)
        prepareDevice(camera, mode: initialMode)
        if #available(iOS 18.0, *) {
            installSystemControls(for: camera)
        }

        let hasFrontCamera = Self.bestCamera(for: .front) != nil && camera.position == .back
        DispatchQueue.main.async {
            let layer = AVCaptureVideoPreviewLayer(session: self.session)
            layer.videoGravity = self.captureMode == .photo ? .resizeAspect : .resizeAspectFill
            layer.frame = self.previewView.bounds
            self.previewView.layer.insertSublayer(layer, at: 0)
            self.previewLayer = layer
            self.refreshDeviceUI(camera)
            self.applyFlashForCurrentMode()
        }
        session.startRunning()
        let isRunning = session.isRunning
        DispatchQueue.main.async {
            self.recordButton.isEnabled = isRunning
            self.flipButton.isEnabled = isRunning && hasFrontCamera
            self.exposureButton.isEnabled = isRunning
            if !isRunning {
                self.showCameraError(self.texts.cameraStartFailed)
            }
        }
    }

    /// À appeler sur sessionQueue après chaque changement d’objectif ou de mode.
    private func configureOutputs(for device: AVCaptureDevice) {
        if let connection = movieOutput.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            if connection.isVideoStabilizationSupported {
                connection.preferredVideoStabilizationMode = .auto
            }
        }
        if pickerMode.allowsPhoto {
            // Jusqu’à 12 Mpx : la qualité de l’appareil photo, sans fichiers de 48 Mpx à téléverser.
            let dimensions = device.activeFormat.supportedMaxPhotoDimensions
            let limit: Int64 = 12_600_000
            let pixels: (CMVideoDimensions) -> Int64 = { Int64($0.width) * Int64($0.height) }
            let fitting = dimensions.filter { pixels($0) <= limit }
            if let best = (fitting.isEmpty ? dimensions : fitting).max(by: { pixels($0) < pixels($1) }) {
                stillOutput.maxPhotoDimensions = best
            }
        }
    }

    /// À appeler sur sessionQueue : zoom 1×, mise au point et exposition automatiques.
    private func prepareDevice(_ device: AVCaptureDevice, mode: CaptureMode) {
        let wide = Self.zoomLayout(for: device).wide
        do {
            try device.lockForConfiguration()
        } catch {
            return
        }
        device.videoZoomFactor = min(max(wide, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)
        let center = CGPoint(x: 0.5, y: 0.5)
        if device.isFocusPointOfInterestSupported {
            device.focusPointOfInterest = center
        }
        if device.isFocusModeSupported(.continuousAutoFocus) {
            device.focusMode = .continuousAutoFocus
        }
        if device.isExposurePointOfInterestSupported {
            device.exposurePointOfInterest = center
        }
        if device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }
        device.setExposureTargetBias(0, completionHandler: nil)
        device.isSubjectAreaChangeMonitoringEnabled = true
        if device.isSmoothAutoFocusSupported {
            device.isSmoothAutoFocusEnabled = mode == .video
        }
        if device.isLowLightBoostSupported {
            device.automaticallyEnablesLowLightBoostWhenAvailable = true
        }
        device.unlockForConfiguration()
    }

    @available(iOS 18.0, *)
    private func installSystemControls(for device: AVCaptureDevice) {
        guard session.supportsControls else { return }
        if controlsProxy == nil {
            let proxy = CameraSessionControlsProxy()
            proxy.onFullscreenChange = { [weak self] isFullscreen in
                self?.setSystemControlsFullscreen(isFullscreen)
            }
            controlsProxy = proxy
            session.setControlsDelegate(proxy, queue: sessionQueue)
        }
        session.beginConfiguration()
        for control in session.controls {
            session.removeControl(control)
        }
        let zoomSlider = AVCaptureSystemZoomSlider(device: device) { [weak self] factor in
            DispatchQueue.main.async { self?.systemZoomChanged(factor) }
        }
        let biasSlider = AVCaptureSystemExposureBiasSlider(device: device) { [weak self] bias in
            DispatchQueue.main.async { self?.systemBiasChanged(bias) }
        }
        if session.canAddControl(zoomSlider) {
            session.addControl(zoomSlider)
        }
        if session.canAddControl(biasSlider) {
            session.addControl(biasSlider)
        }
        session.commitConfiguration()
    }

    private func setSystemControlsFullscreen(_ isFullscreen: Bool) {
        UIView.animate(withDuration: 0.2) {
            self.bottomStack.alpha = isFullscreen ? 0 : 1
        }
    }

    private func systemZoomChanged(_ factor: CGFloat) {
        currentZoomFactor = factor
        updateZoomUI()
    }

    private func systemBiasChanged(_ bias: Float) {
        exposureBias = bias
        exposureSlider.value = bias
        updateExposureButton()
        updateFocusSunPosition()
    }

    /// Met à jour l’interface pour l’objectif actif (fil principal).
    private func refreshDeviceUI(_ device: AVCaptureDevice) {
        displayedDevice = device
        let layout = Self.zoomLayout(for: device)
        wideZoomFactor = layout.wide
        zoomPresets = layout.presets
        minZoomFactor = device.minAvailableVideoZoomFactor
        maxZoomFactor = max(minZoomFactor, min(device.maxAvailableVideoZoomFactor, layout.wide * 15))
        currentZoomFactor = device.videoZoomFactor

        let lower = max(device.minExposureTargetBias, -2)
        let upper = min(device.maxExposureTargetBias, 2)
        exposureBiasRange = lower < upper ? lower...upper : -2...2
        exposureSlider.minimumValue = exposureBiasRange.lowerBound
        exposureSlider.maximumValue = exposureBiasRange.upperBound
        exposureBias = device.exposureTargetBias
        exposureSlider.value = exposureBias

        isAEAFLocked = false
        lockLabel.isHidden = true
        focusIndicator.isHidden = true

        if let previewLayer {
            rotationCoordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: previewLayer)
        }

        if let observer = subjectAreaObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        subjectAreaObserver = NotificationCenter.default.addObserver(
            forName: AVCaptureDevice.subjectAreaDidChangeNotification,
            object: device,
            queue: .main
        ) { [weak self] _ in
            self?.subjectAreaDidChange()
        }

        rebuildZoomButtons()
        updateExposureButton()
    }

    // MARK: Modes photo / vidéo

    @objc private func photoModeTapped() { setCaptureMode(.photo) }
    @objc private func videoModeTapped() { setCaptureMode(.video) }

    private func setCaptureMode(_ mode: CaptureMode) {
        guard mode != captureMode, !isRecordingUI, !isCapturingPhoto else { return }
        captureMode = mode
        updateModeUI()
        let preset: AVCaptureSession.Preset = mode == .photo ? .photo : .high
        sessionQueue.async {
            self.sessionCaptureMode = mode
            self.session.beginConfiguration()
            if self.session.canSetSessionPreset(preset) {
                self.session.sessionPreset = preset
            }
            self.session.commitConfiguration()
            guard let device = self.videoInput?.device else { return }
            self.configureOutputs(for: device)
            do {
                try device.lockForConfiguration()
                if device.isSmoothAutoFocusSupported {
                    device.isSmoothAutoFocusEnabled = mode == .video
                }
                device.unlockForConfiguration()
            } catch {}
            DispatchQueue.main.async {
                self.refreshDeviceUI(device)
                self.applyFlashForCurrentMode()
            }
        }
    }

    private func updateModeUI() {
        previewLayer?.videoGravity = captureMode == .photo ? .resizeAspect : .resizeAspectFill
        timerLabel.isHidden = captureMode == .photo || !isRecordingUI
        photoModeButton.setTitleColor(captureMode == .photo ? .systemYellow : .white, for: .normal)
        videoModeButton.setTitleColor(captureMode == .video ? .systemYellow : .white, for: .normal)
        photoModeButton.isEnabled = !isRecordingUI
        videoModeButton.isEnabled = !isRecordingUI
        if !isRecordingUI {
            applyShutterIdleStyle()
        }
    }

    private func applyShutterIdleStyle() {
        recordButton.alpha = 1
        recordButton.layer.cornerRadius = 34
        if captureMode == .photo {
            recordButton.backgroundColor = .white
            recordButton.layer.borderColor = UIColor.white.withAlphaComponent(0.45).cgColor
            recordButton.accessibilityLabel = texts.takePhoto
        } else {
            recordButton.backgroundColor = .systemRed
            recordButton.layer.borderColor = UIColor.white.cgColor
            recordButton.accessibilityLabel = texts.startRecording
        }
    }

    // MARK: Flash, lampe et lumière d’écran

    private func availableFlashSettings() -> [FlashSetting] {
        guard let device = displayedDevice else { return [.off] }
        switch captureMode {
        case .photo:
            let modes = stillOutput.supportedFlashModes
            var settings: [FlashSetting] = [.off]
            if modes.contains(.auto) { settings.append(.auto) }
            if modes.contains(.on) { settings.append(.on) }
            return settings
        case .video:
            if device.hasTorch {
                var settings: [FlashSetting] = [.off]
                if device.isTorchModeSupported(.auto) { settings.append(.auto) }
                if device.isTorchModeSupported(.on) { settings.append(.on) }
                return settings
            }
            // Caméra frontale : lumière d’écran (cadre blanc + luminosité maximale).
            return device.position == .front ? [.off, .on] : [.off]
        }
    }

    @objc private func flashButtonTapped() {
        let available = availableFlashSettings()
        guard available.count > 1 else { return }
        let order: [FlashSetting] = [.off, .auto, .on]
        let currentIndex = order.firstIndex(of: flashSetting) ?? 0
        var next = flashSetting
        for step in 1...order.count {
            let candidate = order[(currentIndex + step) % order.count]
            if available.contains(candidate) {
                next = candidate
                break
            }
        }
        flashSetting = next
        applyFlashForCurrentMode()
        let usesScreenLight = captureMode == .video && displayedDevice?.hasTorch == false
        switch next {
        case .off: showHint(texts.flashOff)
        case .auto: showHint(texts.flashAuto)
        case .on: showHint(usesScreenLight ? texts.screenLightOn : texts.flashOn)
        }
    }

    private func applyFlashForCurrentMode() {
        let available = availableFlashSettings()
        if !available.contains(flashSetting) {
            flashSetting = .off
        }
        updateFlashButton(available)
        let torchSetting: FlashSetting = captureMode == .video ? flashSetting : .off
        let hasTorch = displayedDevice?.hasTorch ?? false
        setRingLight(captureMode == .video && flashSetting == .on && !hasTorch)
        sessionQueue.async { self.applyTorch(torchSetting) }
    }

    private func updateFlashButton(_ available: [FlashSetting]) {
        let symbol: String
        let label: String
        switch flashSetting {
        case .off:
            symbol = "bolt.slash.fill"
            label = texts.flashOff
        case .auto:
            symbol = "bolt.badge.automatic.fill"
            label = texts.flashAuto
        case .on:
            symbol = "bolt.fill"
            label = texts.flashOn
        }
        let configuration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        flashButton.setImage(UIImage(systemName: symbol, withConfiguration: configuration), for: .normal)
        flashButton.tintColor = flashSetting == .off ? .white : .systemYellow
        flashButton.accessibilityLabel = label
        flashButton.isEnabled = available.count > 1
        flashButton.alpha = available.count > 1 ? 1 : 0.4
    }

    /// À appeler sur sessionQueue.
    private func applyTorch(_ setting: FlashSetting) {
        guard let device = videoInput?.device, device.hasTorch else { return }
        let mode: AVCaptureDevice.TorchMode
        switch setting {
        case .off: mode = .off
        case .auto: mode = .auto
        case .on: mode = .on
        }
        guard device.isTorchModeSupported(mode), device.torchMode != mode else { return }
        guard mode == .off || device.isTorchAvailable else { return }
        do {
            try device.lockForConfiguration()
        } catch {
            return
        }
        device.torchMode = mode
        device.unlockForConfiguration()
    }

    private func setRingLight(_ isOn: Bool) {
        let screen = view.window?.windowScene?.screen
        if isOn {
            ringLightView.layer.borderWidth = 46
            if savedScreenBrightness == nil, let screen {
                savedScreenBrightness = screen.brightness
                screen.brightness = 1
            }
        } else {
            ringLightView.layer.borderWidth = 0
            if let saved = savedScreenBrightness {
                screen?.brightness = saved
                savedScreenBrightness = nil
            }
        }
    }

    // MARK: Zoom

    private func formatZoom(_ value: CGFloat, withSuffix: Bool) -> String {
        let rounded = (Double(value) * 10).rounded() / 10
        let text = zoomFormatter.string(from: NSNumber(value: rounded)) ?? String(format: "%.1f", rounded)
        return withSuffix ? "\(text)×" : text
    }

    private func rebuildZoomButtons() {
        zoomStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for index in zoomPresets.indices {
            let button = UIButton(type: .custom)
            button.tag = index
            button.backgroundColor = UIColor.black.withAlphaComponent(0.45)
            button.layer.cornerRadius = 19
            button.translatesAutoresizingMaskIntoConstraints = false
            button.widthAnchor.constraint(equalToConstant: 38).isActive = true
            button.heightAnchor.constraint(equalToConstant: 38).isActive = true
            button.addTarget(self, action: #selector(zoomPresetTapped(_:)), for: .touchUpInside)
            zoomStack.addArrangedSubview(button)
        }
        zoomStack.isHidden = zoomPresets.count < 2
        updateZoomUI()
    }

    private func updateZoomUI() {
        let selected = zoomPresets.lastIndex { $0.deviceFactor <= currentZoomFactor + 0.01 } ?? 0
        for case let button as UIButton in zoomStack.arrangedSubviews where zoomPresets.indices.contains(button.tag) {
            let preset = zoomPresets[button.tag]
            let isSelected = button.tag == selected
            let value = isSelected ? currentZoomFactor / wideZoomFactor : preset.displayFactor
            button.setTitle(formatZoom(value, withSuffix: isSelected), for: .normal)
            button.setTitleColor(isSelected ? .systemYellow : .white, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: isSelected ? 13 : 12, weight: .bold)
            button.accessibilityLabel = "\(texts.zoom) \(formatZoom(preset.displayFactor, withSuffix: true))"
        }
    }

    @objc private func zoomPresetTapped(_ sender: UIButton) {
        guard zoomPresets.indices.contains(sender.tag) else { return }
        setZoom(zoomPresets[sender.tag].deviceFactor, animated: true)
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            pinchStartZoom = currentZoomFactor
        case .changed:
            setZoom(pinchStartZoom * gesture.scale, animated: false)
            if zoomStack.isHidden {
                showHint(formatZoom(currentZoomFactor / wideZoomFactor, withSuffix: true))
            }
        default:
            break
        }
    }

    private func setZoom(_ factor: CGFloat, animated: Bool) {
        let clamped = min(max(factor, minZoomFactor), maxZoomFactor)
        currentZoomFactor = clamped
        updateZoomUI()
        sessionQueue.async {
            guard let device = self.videoInput?.device else { return }
            let safeFactor = min(max(clamped, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)
            do {
                try device.lockForConfiguration()
            } catch {
                return
            }
            if animated {
                device.ramp(toVideoZoomFactor: safeFactor, withRate: 8)
            } else {
                device.cancelVideoZoomRamp()
                device.videoZoomFactor = safeFactor
            }
            device.unlockForConfiguration()
        }
    }

    // MARK: Mise au point, exposition et luminosité

    @objc private func handleFocusTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: previewView)
        guard let devicePoint = devicePoint(for: point) else { return }
        isAEAFLocked = false
        lockLabel.isHidden = true
        showFocusIndicator(at: point)
        focus(at: devicePoint, lock: false)
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let point = gesture.location(in: previewView)
        guard let devicePoint = devicePoint(for: point) else { return }
        isAEAFLocked = true
        lockLabel.isHidden = false
        showFocusIndicator(at: point)
        focus(at: devicePoint, lock: true)
    }

    private func devicePoint(for layerPoint: CGPoint) -> CGPoint? {
        guard let previewLayer else { return nil }
        let point = previewLayer.captureDevicePointConverted(fromLayerPoint: layerPoint)
        // En mode photo, l’aperçu 4:3 laisse des bandes noires : on ignore les touchers dessus.
        guard (0...1).contains(point.x), (0...1).contains(point.y) else { return nil }
        return point
    }

    private func focus(at point: CGPoint, lock: Bool) {
        sessionQueue.async {
            guard let device = self.videoInput?.device else { return }
            do {
                try device.lockForConfiguration()
            } catch {
                return
            }
            // .autoFocus et .autoExpose font le réglage une fois puis le verrouillent.
            let focusMode: AVCaptureDevice.FocusMode = lock ? .autoFocus : .continuousAutoFocus
            if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(focusMode) {
                device.focusPointOfInterest = point
                device.focusMode = focusMode
            }
            let exposureMode: AVCaptureDevice.ExposureMode = lock ? .autoExpose : .continuousAutoExposure
            if device.isExposurePointOfInterestSupported, device.isExposureModeSupported(exposureMode) {
                device.exposurePointOfInterest = point
                device.exposureMode = exposureMode
            }
            device.isSubjectAreaChangeMonitoringEnabled = !lock
            device.unlockForConfiguration()
        }
    }

    private func subjectAreaDidChange() {
        guard !isAEAFLocked else { return }
        focusDimWorkItem?.cancel()
        focusIndicator.isHidden = true
        focus(at: CGPoint(x: 0.5, y: 0.5), lock: false)
    }

    private func showFocusIndicator(at point: CGPoint) {
        let size: CGFloat = 76
        focusIndicator.frame = CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size)
        focusIndicator.isHidden = false
        focusIndicator.alpha = 1
        focusIndicator.transform = CGAffineTransform(scaleX: 1.35, y: 1.35)
        UIView.animate(withDuration: 0.25) {
            self.focusIndicator.transform = .identity
        }
        updateFocusSunPosition()
        scheduleFocusDim()
    }

    private func scheduleFocusDim() {
        focusDimWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            UIView.animate(withDuration: 0.3) {
                self?.focusIndicator.alpha = 0.45
            }
        }
        focusDimWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }

    private func updateFocusSunPosition() {
        let size = focusIndicator.bounds.height > 0 ? focusIndicator.bounds.height : 76
        let span = exposureBiasRange.upperBound - exposureBiasRange.lowerBound
        let ratio = span > 0 ? CGFloat((exposureBias - exposureBiasRange.lowerBound) / span) : 0.5
        let y = size - ratio * size - 10
        focusSunView.frame = CGRect(x: size + 8, y: y, width: 20, height: 20)
    }

    /// Glisser verticalement après avoir touché l’écran règle la luminosité, comme dans Appareil photo.
    @objc private func handleExposurePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began, .changed:
            let translation = gesture.translation(in: previewView)
            gesture.setTranslation(.zero, in: previewView)
            focusDimWorkItem?.cancel()
            focusIndicator.alpha = 1
            setExposureBias(exposureBias - Float(translation.y / 120))
        default:
            scheduleFocusDim()
        }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === exposurePanGesture,
              let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        guard !focusIndicator.isHidden else { return false }
        let velocity = pan.velocity(in: previewView)
        return abs(velocity.y) > abs(velocity.x)
    }

    @objc private func exposureButtonTapped() {
        UIView.animate(withDuration: 0.2) {
            self.exposureSlider.isHidden.toggle()
            self.bottomStack.layoutIfNeeded()
        }
    }

    @objc private func exposureSliderChanged() {
        var value = exposureSlider.value
        if abs(value) < 0.1 { value = 0 }
        setExposureBias(value)
    }

    private func setExposureBias(_ value: Float) {
        let clamped = min(max(value, exposureBiasRange.lowerBound), exposureBiasRange.upperBound)
        exposureBias = clamped
        exposureSlider.value = clamped
        updateExposureButton()
        updateFocusSunPosition()
        sessionQueue.async {
            guard let device = self.videoInput?.device else { return }
            let safeValue = min(max(clamped, device.minExposureTargetBias), device.maxExposureTargetBias)
            do {
                try device.lockForConfiguration()
            } catch {
                return
            }
            device.setExposureTargetBias(safeValue, completionHandler: nil)
            device.unlockForConfiguration()
        }
    }

    private func updateExposureButton() {
        let isAdjusted = abs(exposureBias) >= 0.05
        let configuration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        exposureButton.setImage(UIImage(systemName: isAdjusted ? "plusminus.circle.fill" : "plusminus.circle", withConfiguration: configuration), for: .normal)
        exposureButton.tintColor = isAdjusted ? .systemYellow : .white
        exposureButton.accessibilityValue = String(format: "%+.1f", exposureBias)
    }

    private func showHint(_ text: String) {
        hintLabel.text = text
        hintLabel.isHidden = false
        hintLabel.alpha = 1
        hintHideWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            UIView.animate(withDuration: 0.25, animations: {
                self?.hintLabel.alpha = 0
            }, completion: { _ in
                self?.hintLabel.isHidden = true
            })
        }
        hintHideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    // MARK: Déclencheur

    @objc private func shutterTapped() {
        guard capturedPhotoURL == nil, recordButton.isEnabled else { return }
        switch captureMode {
        case .photo:
            capturePhoto()
        case .video:
            toggleRecording()
        }
    }

    // MARK: Photo

    private func capturePhoto() {
        guard !isCapturingPhoto else { return }
        isCapturingPhoto = true
        recordButton.isEnabled = false
        photoModeButton.isEnabled = false
        videoModeButton.isEnabled = false
        let flash = flashSetting
        let angle = rotationCoordinator?.videoRotationAngleForHorizonLevelCapture
        sessionQueue.async {
            let settings: AVCapturePhotoSettings
            if self.stillOutput.availablePhotoCodecTypes.contains(.jpeg) {
                settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            } else {
                settings = AVCapturePhotoSettings()
            }
            let flashMode: AVCaptureDevice.FlashMode
            switch flash {
            case .off: flashMode = .off
            case .auto: flashMode = .auto
            case .on: flashMode = .on
            }
            if self.stillOutput.supportedFlashModes.contains(flashMode) {
                settings.flashMode = flashMode
            }
            settings.maxPhotoDimensions = self.stillOutput.maxPhotoDimensions
            settings.photoQualityPrioritization = .balanced
            if let connection = self.stillOutput.connection(with: .video),
               let angle,
               connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
            self.stillOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        DispatchQueue.main.async {
            self.shutterBlinkView.alpha = 1
            UIView.animate(withDuration: 0.25) {
                self.shutterBlinkView.alpha = 0
            }
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = error == nil ? photo.fileDataRepresentation() : nil
        DispatchQueue.main.async {
            self.handleCapturedPhoto(data)
        }
    }

    private func handleCapturedPhoto(_ data: Data?) {
        isCapturingPhoto = false
        recordButton.isEnabled = true
        updateModeUI()
        guard let data, let image = UIImage(data: data) else {
            showCameraError(texts.photoFailed, dismissesCamera: false)
            return
        }
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("jpg")
        let isJPEG = data.starts(with: [0xFF, 0xD8])
        let payload = isJPEG ? data : (image.jpegData(compressionQuality: 0.85) ?? data)
        do {
            try payload.write(to: destination, options: .atomic)
        } catch {
            showCameraError(texts.photoFailed, dismissesCamera: false)
            return
        }
        capturedPhotoURL = destination
        reviewImageView.image = image
        reviewView.isHidden = false
    }

    @objc private func retakeTapped() {
        if let url = capturedPhotoURL {
            try? FileManager.default.removeItem(at: url)
        }
        capturedPhotoURL = nil
        reviewImageView.image = nil
        reviewView.isHidden = true
    }

    @objc private func usePhotoTapped() {
        guard let url = capturedPhotoURL else { return }
        usePhotoButton.isEnabled = false
        setRingLight(false)
        sessionQueue.async {
            self.isFinishing = true
            self.session.stopRunning()
            DispatchQueue.main.async { self.finishWithEditor(url, isPhoto: true) }
        }
    }

    /// Après la capture : découpe et son. Une photo de profil (mode photo seul)
    /// n’est pas modifiable ici, car un son la transformerait en vidéo.
    private func finishWithEditor(_ url: URL, isPhoto: Bool) {
        if isPhoto && !pickerMode.allowsVideo && !allowsSoundOnPhoto {
            onFinish(url)
            return
        }
        let editor = UIHostingController(rootView: MediaEditorView(
            sourceURL: url,
            isPhoto: isPhoto,
            texts: editorTexts,
            onDone: { [weak self] edited in
                self?.dismiss(animated: false) { self?.onFinish(edited) }
            },
            onDiscard: { [weak self] in
                try? FileManager.default.removeItem(at: url)
                self?.dismiss(animated: false) { self?.onCancel() }
            }
        ))
        editor.modalPresentationStyle = .fullScreen
        editor.isModalInPresentation = true
        present(editor, animated: true)
    }

    // MARK: Vidéo

    @objc private func toggleRecording() {
        sessionQueue.async {
            switch self.captureState {
            case .idle:
                self.captureState = .starting
                self.startSegment()
                DispatchQueue.main.async {
                    self.isRecordingUI = true
                    self.showRecordingButtonState()
                    self.startRecordingTimer()
                    self.updateModeUI()
                }
            case .starting:
                // startRecording(to:) devient actif de façon asynchrone. On mémorise
                // la demande d’arrêt et on l’exécute depuis didStartRecordingTo.
                self.captureState = .finishing
                self.isFinishing = true
                DispatchQueue.main.async { self.showFinishingButtonState() }
            case .recording:
                self.captureState = .finishing
                self.isFinishing = true
                self.movieOutput.stopRecording()
                DispatchQueue.main.async { self.showFinishingButtonState() }
            case .finishing:
                break
            }
        }
    }

    private func showRecordingButtonState() {
        recordButton.backgroundColor = .white
        recordButton.layer.borderColor = UIColor.systemRed.cgColor
        recordButton.layer.cornerRadius = 12
        recordButton.accessibilityLabel = texts.stopRecording
    }

    private func showFinishingButtonState() {
        stopRecordingTimer()
        recordButton.isEnabled = false
        recordButton.alpha = 0.65
        recordButton.accessibilityLabel = texts.finishingVideo
    }

    private func resetRecordingUI() {
        isRecordingUI = false
        stopRecordingTimer()
        recordButton.isEnabled = true
        updateModeUI()
    }

    private func startRecordingTimer() {
        guard recordingTimer == nil else { return }
        recordingStartDate = Date()
        timerLabel.text = "00:00"
        timerLabel.isHidden = false
        recordingTimer = Timer.scheduledTimer(timeInterval: 0.5, target: self, selector: #selector(recordingTimerTick), userInfo: nil, repeats: true)
    }

    private func stopRecordingTimer() {
        recordingTimer?.invalidate()
        recordingTimer = nil
    }

    @objc private func recordingTimerTick() {
        guard let start = recordingStartDate else { return }
        let elapsed = Int(Date().timeIntervalSince(start))
        timerLabel.text = String(format: "%02d:%02d", elapsed / 60, elapsed % 60)
    }

    private func startSegment() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")
        movieOutput.startRecording(to: url, recordingDelegate: self)
    }

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        sessionQueue.async {
            if self.captureState == .finishing {
                self.movieOutput.stopRecording()
            } else {
                self.captureState = .recording
            }
        }
    }

    @objc private func switchCamera() {
        guard capturedPhotoURL == nil, !isCapturingPhoto else { return }
        sessionQueue.async {
            guard !self.isFinishing else { return }
            if self.movieOutput.isRecording {
                self.shouldResumeAfterSwitch = true
                self.movieOutput.stopRecording()
            } else {
                self.replaceVideoInput()
            }
        }
    }

    /// À appeler sur sessionQueue.
    private func replaceVideoInput() {
        guard let currentInput = videoInput else { return }
        let newPosition: AVCaptureDevice.Position = currentInput.device.position == .back ? .front : .back
        guard let device = Self.bestCamera(for: newPosition),
              let newInput = try? AVCaptureDeviceInput(device: device) else { return }

        session.beginConfiguration()
        session.removeInput(currentInput)
        if session.canAddInput(newInput) {
            session.addInput(newInput)
            videoInput = newInput
        } else {
            session.addInput(currentInput)
        }
        session.commitConfiguration()

        guard let activeDevice = videoInput?.device else { return }
        configureOutputs(for: activeDevice)
        prepareDevice(activeDevice, mode: sessionCaptureMode)
        if #available(iOS 18.0, *) {
            installSystemControls(for: activeDevice)
        }
        DispatchQueue.main.async {
            self.refreshDeviceUI(activeDevice)
            self.applyFlashForCurrentMode()
        }
    }

    @objc private func cancelCapture() {
        if let url = capturedPhotoURL {
            try? FileManager.default.removeItem(at: url)
            capturedPhotoURL = nil
        }
        setRingLight(false)
        stopRecordingTimer()
        sessionQueue.async {
            self.captureState = .finishing
            self.isFinishing = true
            if self.movieOutput.isRecording { self.movieOutput.stopRecording() }
            self.session.stopRunning()
            self.segments.forEach { try? FileManager.default.removeItem(at: $0) }
            DispatchQueue.main.async { self.onCancel() }
        }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        sessionQueue.async {
            let nsError = error as NSError?
            let finishedSuccessfully = error == nil
                || (nsError?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool == true)
            guard finishedSuccessfully,
                  FileManager.default.fileExists(atPath: outputFileURL.path) else {
                self.captureState = .idle
                if self.isFinishing {
                    DispatchQueue.main.async { self.onCancel() }
                } else {
                    DispatchQueue.main.async { self.resetRecordingUI() }
                }
                return
            }
            self.segments.append(outputFileURL)

            if self.shouldResumeAfterSwitch {
                self.shouldResumeAfterSwitch = false
                self.replaceVideoInput()
                self.captureState = .starting
                self.startSegment()
                return
            }
            guard self.isFinishing else {
                self.captureState = .idle
                DispatchQueue.main.async { self.resetRecordingUI() }
                return
            }
            self.session.stopRunning()
            self.mergeSegmentsAndFinish()
        }
    }

    private func mergeSegmentsAndFinish() {
        guard !segments.isEmpty else {
            DispatchQueue.main.async { self.onCancel() }
            return
        }
        if segments.count == 1, let url = segments.first {
            DispatchQueue.main.async { self.finishWithEditor(url, isPhoto: false) }
            return
        }

        let segmentURLs = segments
        Task { @MainActor [weak self] in
            guard let self else { return }
            let composition = AVMutableComposition()
            guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
                  let audioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
                self.onCancel()
                return
            }

            var cursor = CMTime.zero
            for url in segmentURLs {
                let asset = AVURLAsset(url: url)
                guard let duration = try? await asset.load(.duration) else { continue }
                let range = CMTimeRange(start: .zero, duration: duration)
                if let sourceVideo = try? await asset.loadTracks(withMediaType: .video).first {
                    try? videoTrack.insertTimeRange(range, of: sourceVideo, at: cursor)
                    if let transform = try? await sourceVideo.load(.preferredTransform) {
                        videoTrack.preferredTransform = transform
                    }
                }
                if let sourceAudio = try? await asset.loadTracks(withMediaType: .audio).first {
                    try? audioTrack.insertTimeRange(range, of: sourceAudio, at: cursor)
                }
                cursor = CMTimeAdd(cursor, duration)
            }

            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("mov")
            // Passthrough : les segments sont déjà encodés par la caméra. Pas de second
            // encodage ici ; la compression pour l'envoi est faite une seule fois au téléversement.
            guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough) else {
                self.onCancel()
                return
            }
            exporter.outputURL = destination
            exporter.outputFileType = .mov
            let exportBox = UncheckedSendableBox(exporter)
            exporter.exportAsynchronously {
                let completed = exportBox.value.status == .completed
                DispatchQueue.main.async {
                    self.segments.forEach { try? FileManager.default.removeItem(at: $0) }
                    if completed {
                        self.finishWithEditor(destination, isPhoto: false)
                    } else {
                        self.onCancel()
                    }
                }
            }
        }
    }
}

struct VideoPicker: View {
    @Binding var selectedFileURL: URL?
    @EnvironmentObject private var languageService: AppLanguageService

    @State private var item: PhotosPickerItem?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PhotosPicker(selection: $item, matching: .videos) {
                Label(selectedFileURL == nil ? "Choisir une vidéo" : "Changer la vidéo", systemImage: "video.badge.plus")
            }
            .onChange(of: item) { _, newValue in
                guard let newValue else { return }
                Task { await loadFile(from: newValue) }
            }

            if let selectedFileURL {
                Text(selectedFileURL.lastPathComponent)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let error {
                Text(languageService.localizedRuntimeMessage(error))
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    @MainActor
    private func loadFile(from item: PhotosPickerItem) async {
        do {
            guard let temporaryURL = try await item.loadTransferable(type: TemporaryVideoFile.self)?.url else {
                throw TorpilleError.videoNotAvailable
            }
            let ext = temporaryURL.pathExtension.isEmpty ? "mov" : temporaryURL.pathExtension
            let destination = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: temporaryURL, to: destination)
            selectedFileURL = destination
            error = nil
        } catch {
            self.error = userErrorMessage(error)
        }
    }
}

struct LibraryMediaPicker: View {
    @Binding var selectedItems: [PhotosPickerItem]
    @EnvironmentObject private var languageService: AppLanguageService

    var body: some View {
        let galleryTitle = languageService.phrase("Galerie")
        return VStack(alignment: .leading, spacing: 12) {
            Label(languageService.phrase("Tu choisis ce que tu partages"), systemImage: "lock.shield")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal)
            Text(languageService.phrase("La galerie est affichée par iOS. Torpille accède uniquement aux photos et vidéos que tu sélectionnes. Rien n’est envoyé avant d’appuyer sur Envoyer. Les médias envoyés seront visibles par les membres de cette communauté."))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            PhotosPicker(
                selection: $selectedItems,
                maxSelectionCount: 10,
                selectionBehavior: .continuousAndOrdered,
                matching: .any(of: [.images, .videos])
            ) {
                Label(galleryTitle, systemImage: "photo.stack.fill")
            }
            .photosPickerStyle(.inline)
            .photosPickerDisabledCapabilities(.selectionActions)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text(selectedItems.isEmpty
                 ? languageService.phrase("Sélectionne jusqu’à 10 photos ou vidéos.")
                 : "\(selectedItems.count)/10 · \(languageService.phrase("média(s) sélectionné(s)"))")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal)
                .padding(.bottom, 8)
        }
        .padding(.top, 12)
    }

}

enum LibraryMediaLoader {
    static func loadFiles(from items: [PhotosPickerItem]) async throws -> [URL] {
        var loadedURLs: [URL] = []
        do {
            for item in items {
                try Task.checkCancellation()
                let contentTypes = item.supportedContentTypes
                if contentTypes.contains(where: { $0.conforms(to: .movie) }) {
                    guard let url = try await item.loadTransferable(type: TemporaryVideoFile.self)?.url else {
                        throw TorpilleError.videoNotAvailable
                    }
                    loadedURLs.append(url)
                } else if contentTypes.contains(where: { $0.conforms(to: .image) }) {
                    guard let url = try await item.loadTransferable(type: TemporaryImageFile.self)?.url else {
                        throw TorpilleError.videoNotAvailable
                    }
                    loadedURLs.append(url)
                }
            }
            return loadedURLs
        } catch {
            loadedURLs.forEach { try? FileManager.default.removeItem(at: $0) }
            throw error
        }
    }
}

private struct TemporaryVideoFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { file in
            SentTransferredFile(file.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
            if FileManager.default.fileExists(atPath: copy.path) {
                try FileManager.default.removeItem(at: copy)
            }
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

private struct TemporaryImageFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .image) { file in
            SentTransferredFile(file.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "jpg" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(ext)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

// MARK: - Éditeur après la capture : découpe et son (22/11/2026)
//
// Après avoir filmé une vidéo ou une torpille, on peut la couper (début / fin)
// et ajouter un son en arrière-plan. Une photo peut aussi recevoir un son : elle
// est alors envoyée comme une courte vidéo.
//
// Légalité : aucun morceau commercial. Les sons proposés sont composés et
// synthétisés par l’app elle-même (code Torpille, aucune œuvre de tiers), et
// l’utilisateur peut enregistrer son propre son au micro.
//
// Sons des Memories (01/12/2026) : l’éditeur propose aussi le son des Memories
// dont l’auteur a explicitement autorisé la réutilisation (champ
// `soundReusable` du document reels/{id}). Sans cet accord, aucun son n’est
// proposé. Le son est extrait de la vidéo sur l’appareil (15 s au maximum).

/// Textes de l’éditeur, traduits une fois à l’ouverture.
struct MediaEditorTexts {
    let title: String
    let trim: String
    let sounds: String
    let noSound: String
    let recordSound: String
    let stopRecording: String
    let mySound: String
    let originalAudio: String
    let musicVolume: String
    let send: String
    let discard: String
    let exporting: String
    let exportFailed: String
    let micPermission: String
    let start: String
    let end: String
    let memorySounds: String
    let soundBy: String
    let memorySoundFailed: String
    let soundNames: [SynthSound.ID: String]

    init(localize: (String) -> String) {
        title = localize("Modifier")
        trim = localize("Couper")
        sounds = localize("Sons")
        noSound = localize("Aucun son")
        recordSound = localize("Enregistrer mon son")
        stopRecording = localize("Arrêter")
        mySound = localize("Mon son")
        originalAudio = localize("Son d’origine")
        musicVolume = localize("Volume du son")
        send = localize("Valider")
        discard = localize("Supprimer")
        exporting = localize("Préparation…")
        exportFailed = localize("Impossible de préparer le média. Réessaie.")
        micPermission = localize("Autorise le microphone dans les Réglages pour enregistrer un son.")
        start = localize("Début")
        end = localize("Fin")
        memorySounds = localize("Sons des Memories")
        soundBy = localize("Son de")
        memorySoundFailed = localize("Impossible de charger ce son. Réessaie.")
        var names: [SynthSound.ID: String] = [:]
        for sound in SynthSound.all { names[sound.id] = localize(sound.frenchName) }
        soundNames = names
    }
}

/// Sons originaux de Torpille, générés par synthèse dans l’app.
struct SynthSound: Identifiable, Equatable {
    enum ID: String, CaseIterable { case suspense, chiptune, lofi, fanfare, tictac, boom }
    let id: ID
    let frenchName: String
    let symbol: String

    static let all: [SynthSound] = [
        SynthSound(id: .suspense, frenchName: "Suspense", symbol: "exclamationmark.triangle.fill"),
        SynthSound(id: .chiptune, frenchName: "Rétro", symbol: "gamecontroller.fill"),
        SynthSound(id: .lofi, frenchName: "Chill", symbol: "cloud.fill"),
        SynthSound(id: .fanfare, frenchName: "Victoire", symbol: "trophy.fill"),
        SynthSound(id: .tictac, frenchName: "Tic-tac", symbol: "timer"),
        SynthSound(id: .boom, frenchName: "Boum", symbol: "speaker.wave.3.fill"),
    ]
}

/// Synthétiseur minimal : oscillateurs, enveloppes et batterie générée.
enum SoundSynth {
    static let sampleRate = 44_100.0
    static let length = 16.0
    private static let version = 1

    /// Fichier WAV du son (généré puis gardé en cache).
    static func fileURL(for id: SynthSound.ID) async throws -> URL {
        let cache = try FileManager.default.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("torpille-sounds", isDirectory: true)
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        let url = cache.appendingPathComponent("\(id.rawValue)-v\(version).wav")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        let samples = await Task.detached(priority: .userInitiated) { render(id) }.value
        try writeWAV(samples, to: url)
        return url
    }

    private struct Rand {
        var state: UInt64 = 0x9E3779B97F4A7C15
        mutating func next() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double((state >> 33) & 0xFFFFFF) / Double(0xFFFFFF) * 2 - 1
        }
    }

    private static func freq(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }

    private static func render(_ id: SynthSound.ID) -> [Float] {
        let count = Int(sampleRate * length)
        var out = [Double](repeating: 0, count: count)
        var rng = Rand()

        func add(_ start: Double, _ duration: Double, _ gain: Double, _ voice: (Double, Double) -> Double) {
            let s = max(0, Int(start * sampleRate)), n = Int(duration * sampleRate)
            guard s < count else { return }
            for i in 0..<min(n, count - s) {
                let t = Double(i) / sampleRate
                out[s + i] += gain * voice(t, duration)
            }
        }
        func env(_ t: Double, _ d: Double, attack: Double = 0.005, release: Double = 0.08) -> Double {
            if t < attack { return t / attack }
            if t > d - release { return max(0, (d - t) / release) }
            return 1
        }
        func kick(_ at: Double, gain: Double = 0.9) {
            add(at, 0.35, gain) { t, _ in sin(2 * .pi * (45 * t + 90 * (1 - exp(-t * 25)) / 25)) * exp(-t * 9) }
        }
        func snare(_ at: Double, gain: Double = 0.35, decay: Double = 18) {
            add(at, 0.2, gain) { t, _ in (rng.next() * 0.8 + sin(2 * .pi * 190 * t) * 0.3) * exp(-t * decay) }
        }
        func hat(_ at: Double, gain: Double = 0.12) {
            var last = 0.0
            add(at, 0.05, gain) { t, _ in let n = rng.next(); let v = n - last; last = n; return v * exp(-t * 80) }
        }
        func tone(_ at: Double, _ d: Double, _ midi: Int, gain: Double, shape: Int = 0) {
            let f = freq(midi)
            add(at, d, gain) { t, dd in
                let p = (f * t).truncatingRemainder(dividingBy: 1)
                let w: Double
                switch shape {
                case 1: w = p < 0.5 ? 1 : -1                        // carré
                case 2: w = 2 * p - 1                               // dent de scie
                default: w = sin(2 * .pi * p)                       // sinus
                }
                return w * env(t, dd)
            }
        }

        switch id {
        case .suspense:
            add(0, length, 0.18) { t, d in (sin(2 * .pi * 55 * t) + 0.5 * sin(2 * .pi * 82.4 * t)) * min(1, t / 2) * env(t, d, release: 0.5) }
            var t = 0.0
            while t < length - 0.6 {
                let progress = t / length
                snare(t, gain: 0.12 + 0.3 * progress, decay: 30)
                t += 0.16 - 0.1 * progress
            }
            kick(length - 0.6, gain: 1)
        case .chiptune:
            let beat = 60.0 / 140
            let chords = [[60, 64, 67, 72], [57, 60, 64, 69], [53, 57, 60, 65], [55, 59, 62, 67]]
            var t = 0.0, step = 0
            while t < length - 0.1 {
                let chord = chords[(step / 16) % chords.count]
                tone(t, beat / 4 * 0.9, chord[step % 4] + 12, gain: 0.12, shape: 1)
                if step % 4 == 0 { kick(t, gain: 0.6); tone(t, beat * 0.9, chord[0] - 12, gain: 0.15, shape: 1) }
                if step % 8 == 4 { snare(t, gain: 0.25) }
                t += beat / 4; step += 1
            }
        case .lofi:
            let beat = 60.0 / 85
            let chords = [[57, 60, 64, 67], [53, 57, 60, 64], [48, 52, 55, 59], [55, 59, 62, 65]]
            var bar = 0, t = 0.0
            while t < length - 0.1 {
                for note in chords[bar % chords.count] { tone(t, beat * 4, note, gain: 0.06) }
                for b in 0..<4 {
                    let bt = t + Double(b) * beat
                    if b == 0 || b == 2 { kick(bt, gain: 0.55) } else { snare(bt, gain: 0.18, decay: 14) }
                    hat(bt); hat(bt + beat / 2 + 0.03)
                }
                t += beat * 4; bar += 1
            }
        case .fanfare:
            let motif: [(Double, Int, Double)] = [(0, 67, 0.25), (0.25, 67, 0.25), (0.5, 67, 0.25), (0.75, 72, 1.0), (2.0, 71, 0.25), (2.25, 72, 0.25), (2.5, 74, 0.25), (2.75, 76, 1.2)]
            var t = 0.0
            while t < length - 4 {
                for (offset, note, d) in motif {
                    tone(t + offset, d, note, gain: 0.12, shape: 2)
                    tone(t + offset, d, note - 12, gain: 0.08, shape: 2)
                }
                kick(t, gain: 0.7); kick(t + 2, gain: 0.7); snare(t + 0.75, gain: 0.3); snare(t + 2.75, gain: 0.3)
                t += 4
            }
        case .tictac:
            var t = 0.0, i = 0
            while t < length {
                add(t, 0.03, 0.35) { tt, _ in sin(2 * .pi * (i % 2 == 0 ? 2200 : 1700) * tt) * exp(-tt * 140) }
                t += 0.5; i += 1
            }
            add(0, length, 0.07) { t, d in sin(2 * .pi * (110 + 110 * t / d) * t) * min(1, t / 3) * env(t, d, release: 0.3) }
        case .boom:
            let beat = 60.0 / 70
            var t = 0.0, b = 0
            while t < length - 0.1 {
                if b % 2 == 0 {
                    add(t, beat * 1.6, 0.8) { tt, _ in sin(2 * .pi * (40 * tt + 80 * (1 - exp(-tt * 6)) / 6)) * exp(-tt * 1.4) }
                } else {
                    snare(t, gain: 0.45, decay: 10)
                }
                hat(t + beat / 2, gain: 0.1)
                t += beat; b += 1
            }
        }

        // Normalisation douce et fondu de sortie.
        let peak = max(out.map { abs($0) }.max() ?? 1, 0.0001)
        let fade = Int(0.4 * sampleRate)
        return out.enumerated().map { index, value in
            var v = value / peak * 0.85
            if index > count - fade { v *= Double(count - index) / Double(fade) }
            return Float(tanh(v * 1.1))
        }
    }

    private static func writeWAV(_ samples: [Float], to url: URL) throws {
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) { var v = value.littleEndian; withUnsafeBytes(of: &v) { data.append(contentsOf: $0) } }
        let byteCount = UInt32(samples.count * 2)
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36) + byteCount)
        data.append(contentsOf: Array("WAVEfmt ".utf8)); append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(sampleRate)); append(UInt32(sampleRate * 2)); append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: Array("data".utf8)); append(byteCount)
        for sample in samples { append(Int16(max(-1, min(1, sample)) * Float(Int16.max))) }
        try data.write(to: url, options: .atomic)
    }
}

/// Montage final : découpe, son d’origine, son ajouté, photo animée.
enum MediaComposer {
    struct Options {
        var trimStart: Double
        var trimEnd: Double
        var keepOriginalAudio: Bool
        var soundURL: URL?
        var soundVolume: Float
    }

    static let photoWithSoundDuration = 10.0

    static func export(sourceURL: URL, isPhoto: Bool, options: Options, sourceDuration: Double) async throws -> URL {
        if isPhoto {
            guard let soundURL = options.soundURL else { return sourceURL }
            let soundAsset = AVURLAsset(url: soundURL)
            let soundDuration = (try? await soundAsset.load(.duration).seconds) ?? photoWithSoundDuration
            let duration = min(max(soundDuration, 1), photoWithSoundDuration)
            let stillVideo = try await stillVideo(from: sourceURL, duration: duration)
            defer { try? FileManager.default.removeItem(at: stillVideo) }
            return try await compose(videoURL: stillVideo, range: 0...duration, keepOriginalAudio: false, soundURL: soundURL, soundVolume: options.soundVolume)
        }
        let isFullLength = options.trimStart <= 0.05 && options.trimEnd >= sourceDuration - 0.05
        if isFullLength && options.soundURL == nil && options.keepOriginalAudio { return sourceURL }
        return try await compose(videoURL: sourceURL, range: options.trimStart...options.trimEnd,
                                 keepOriginalAudio: options.keepOriginalAudio, soundURL: options.soundURL, soundVolume: options.soundVolume)
    }

    private static func compose(videoURL: URL, range: ClosedRange<Double>, keepOriginalAudio: Bool, soundURL: URL?, soundVolume: Float) async throws -> URL {
        let asset = AVURLAsset(url: videoURL)
        let composition = AVMutableComposition()
        let timeRange = CMTimeRange(start: CMTime(seconds: range.lowerBound, preferredTimescale: 600),
                                    end: CMTime(seconds: range.upperBound, preferredTimescale: 600))
        let duration = timeRange.duration
        guard let sourceVideo = try await asset.loadTracks(withMediaType: .video).first,
              let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            throw TorpilleError.missingData("Vidéo introuvable.")
        }
        try videoTrack.insertTimeRange(timeRange, of: sourceVideo, at: .zero)
        videoTrack.preferredTransform = try await sourceVideo.load(.preferredTransform)

        var mixParameters: [AVMutableAudioMixInputParameters] = []
        if keepOriginalAudio, let sourceAudio = try await asset.loadTracks(withMediaType: .audio).first,
           let audioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
            try audioTrack.insertTimeRange(timeRange, of: sourceAudio, at: .zero)
            let parameters = AVMutableAudioMixInputParameters(track: audioTrack)
            parameters.setVolume(1, at: .zero)
            mixParameters.append(parameters)
        }
        if let soundURL {
            let soundAsset = AVURLAsset(url: soundURL)
            if let sourceSound = try await soundAsset.loadTracks(withMediaType: .audio).first,
               let soundTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
                let soundDuration = try await soundAsset.load(.duration)
                var cursor = CMTime.zero
                // Le son boucle jusqu’à la fin de la vidéo.
                while cursor < duration, soundDuration.seconds > 0.1 {
                    let remaining = CMTimeSubtract(duration, cursor)
                    let piece = CMTimeMinimum(remaining, soundDuration)
                    try soundTrack.insertTimeRange(CMTimeRange(start: .zero, duration: piece), of: sourceSound, at: cursor)
                    cursor = CMTimeAdd(cursor, piece)
                }
                let parameters = AVMutableAudioMixInputParameters(track: soundTrack)
                let fade = CMTime(seconds: min(0.6, duration.seconds / 4), preferredTimescale: 600)
                parameters.setVolume(soundVolume, at: .zero)
                parameters.setVolumeRamp(fromStartVolume: soundVolume, toEndVolume: 0,
                                         timeRange: CMTimeRange(start: CMTimeSubtract(duration, fade), duration: fade))
                mixParameters.append(parameters)
            }
        }

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            throw TorpilleError.missingData("Export impossible.")
        }
        let audioMix = AVMutableAudioMix()
        audioMix.inputParameters = mixParameters
        exporter.audioMix = audioMix
        exporter.outputURL = destination
        exporter.outputFileType = .mov
        exporter.shouldOptimizeForNetworkUse = true
        let box = UncheckedSendableBox(exporter)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            box.value.exportAsynchronously {
                if box.value.status == .completed {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: box.value.error ?? TorpilleError.missingData("Export impossible."))
                }
            }
        }
        return destination
    }

    /// Transforme une photo en vidéo fixe de la durée voulue.
    private static func stillVideo(from imageURL: URL, duration: Double) async throws -> URL {
        guard let image = UIImage(contentsOfFile: imageURL.path), let cgImage = image.normalizedCGImage() else {
            throw TorpilleError.missingData("Photo illisible.")
        }
        let maxSide = 1920.0
        let scale = min(1, maxSide / Double(max(cgImage.width, cgImage.height)))
        let width = Int(Double(cgImage.width) * scale) / 2 * 2
        let height = Int(Double(cgImage.height) * scale) / 2 * 2
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")
        let writer = try AVAssetWriter(outputURL: destination, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
            kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? TorpilleError.missingData("Photo illisible.") }
        writer.startSession(atSourceTime: .zero)
        var buffer: CVPixelBuffer?
        CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32ARGB,
                            [kCVPixelBufferCGImageCompatibilityKey: true, kCVPixelBufferCGBitmapContextCompatibilityKey: true] as CFDictionary, &buffer)
        guard let pixelBuffer = buffer else { throw TorpilleError.missingData("Photo illisible.") }
        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        if let context = CGContext(data: CVPixelBufferGetBaseAddress(pixelBuffer), width: width, height: height, bitsPerComponent: 8,
                                   bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer), space: CGColorSpaceCreateDeviceRGB(),
                                   bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) {
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        CVPixelBufferUnlockBaseAddress(pixelBuffer, [])
        let frames = [CMTime.zero, CMTime(seconds: duration / 2, preferredTimescale: 600), CMTime(seconds: duration, preferredTimescale: 600)]
        for time in frames {
            while !input.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 10_000_000) }
            adaptor.append(pixelBuffer, withPresentationTime: time)
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(seconds: duration, preferredTimescale: 600))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? TorpilleError.missingData("Photo illisible.") }
        return destination
    }
}

private extension UIImage {
    /// Applique l’orientation EXIF pour obtenir une image droite.
    func normalizedCGImage() -> CGImage? {
        if imageOrientation == .up, let cgImage { return cgImage }
        let renderer = UIGraphicsImageRenderer(size: size, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }())
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: size)) }.cgImage
    }
}

/// Écran d’édition affiché juste après la capture.
@MainActor
final class MediaEditorModel: ObservableObject {
    enum SoundChoice: Equatable { case none, synth(SynthSound.ID), recorded, memory(String) }

    let sourceURL: URL
    let isPhoto: Bool
    @Published var duration: Double = 0
    @Published var trimStart: Double = 0
    @Published var trimEnd: Double = 0
    @Published var thumbnails: [UIImage] = []
    @Published var sound: SoundChoice = .none
    @Published var keepOriginalAudio = true
    @Published var soundVolume: Float = 0.8
    @Published var isRecording = false
    @Published var recordedURL: URL?
    @Published var isExporting = false
    @Published var errorText: String?
    @Published var photo: UIImage?
    @Published var memorySounds: [MemorySound] = []
    @Published var loadingMemorySoundId: String?
    private var memorySoundURLs: [String: URL] = [:]
    var startLabel = "Début"
    var endLabel = "Fin"

    let player = AVPlayer()
    private var soundPlayer: AVAudioPlayer?
    private var recorder: AVAudioRecorder?
    private var timeObserver: Any?
    static let maxRecordingDuration = 15.0

    init(sourceURL: URL, isPhoto: Bool) {
        self.sourceURL = sourceURL
        self.isPhoto = isPhoto
    }

    func load() async {
        configureAudioSession(recording: false)
        if let loader = MemorySoundLibrary.loadSounds {
            Task { [weak self] in
                let sounds = await loader()
                self?.memorySounds = sounds
            }
        }
        if isPhoto {
            photo = UIImage(contentsOfFile: sourceURL.path)
            return
        }
        let asset = AVURLAsset(url: sourceURL)
        duration = (try? await asset.load(.duration).seconds) ?? 0
        trimEnd = duration
        player.replaceCurrentItem(with: AVPlayerItem(asset: asset))
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 20), queue: .main) { [weak self] time in
            Task { @MainActor [weak self] in self?.loopIfNeeded(time.seconds) }
        }
        player.play()
        await makeThumbnails(asset: asset)
    }

    func stop() {
        player.pause()
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        soundPlayer?.stop()
        recorder?.stop()
    }

    private func loopIfNeeded(_ seconds: Double) {
        guard !isPhoto, duration > 0 else { return }
        if seconds >= trimEnd - 0.03 || seconds < trimStart - 0.1 { restartPreview() }
    }

    func restartPreview() {
        if !isPhoto {
            player.seek(to: CMTime(seconds: trimStart, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
            player.isMuted = !keepOriginalAudio
            player.play()
        }
        soundPlayer?.currentTime = 0
        soundPlayer?.play()
    }

    private func makeThumbnails(asset: AVURLAsset) async {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 160, height: 160)
        var images: [UIImage] = []
        let count = 8
        for index in 0..<count {
            let time = CMTime(seconds: duration * (Double(index) + 0.5) / Double(count), preferredTimescale: 600)
            if let result = try? await generator.image(at: time) { images.append(UIImage(cgImage: result.image)) }
        }
        thumbnails = images
    }

    func select(_ choice: SoundChoice) async {
        sound = choice
        soundPlayer?.stop()
        soundPlayer = nil
        var url: URL?
        switch choice {
        case .none: url = nil
        case .synth(let id): url = try? await SoundSynth.fileURL(for: id)
        case .recorded: url = recordedURL
        case .memory(let id): url = memorySoundURLs[id]
        }
        guard sound == choice, let url, let newPlayer = try? AVAudioPlayer(contentsOf: url) else { restartPreview(); return }
        newPlayer.numberOfLoops = -1
        newPlayer.volume = soundVolume
        soundPlayer = newPlayer
        restartPreview()
    }

    /// Télécharge la Memory, en extrait le son puis le sélectionne.
    func selectMemorySound(_ memorySound: MemorySound, failed: @escaping () -> Void) async {
        if memorySoundURLs[memorySound.id] != nil {
            await select(.memory(memorySound.id))
            return
        }
        guard loadingMemorySoundId == nil, let resolve = MemorySoundLibrary.resolveURL else { return }
        loadingMemorySoundId = memorySound.id
        defer { loadingMemorySoundId = nil }
        do {
            let remote = try await resolve(memorySound)
            let audio = try await MemorySoundExtractor.extractAudio(from: remote, id: memorySound.id,
                                                                     maxDuration: Self.maxRecordingDuration)
            memorySoundURLs[memorySound.id] = audio
            await select(.memory(memorySound.id))
        } catch {
            failed()
        }
    }

    var selectedMemorySound: MemorySound? {
        guard case .memory(let id) = sound else { return nil }
        return memorySounds.first { $0.id == id }
    }

    func volumeChanged() { soundPlayer?.volume = soundVolume }
    func originalAudioChanged() { player.isMuted = !keepOriginalAudio }

    func toggleRecording(permissionDenied: @escaping () -> Void) async {
        if isRecording {
            recorder?.stop()
            isRecording = false
            configureAudioSession(recording: false)
            if recordedURL != nil { await select(.recorded) }
            return
        }
        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else { permissionDenied(); return }
        player.pause()
        soundPlayer?.stop()
        configureAudioSession(recording: true)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("m4a")
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1]
        guard let newRecorder = try? AVAudioRecorder(url: url, settings: settings) else { return }
        let limit = isPhoto ? Self.maxRecordingDuration : min(Self.maxRecordingDuration, max(1, trimEnd - trimStart))
        recorder = newRecorder
        recordedURL = url
        isRecording = newRecorder.record(forDuration: limit)
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64((limit + 0.2) * 1_000_000_000))
            guard let self, self.isRecording, self.recorder === newRecorder else { return }
            await self.toggleRecording(permissionDenied: {})
        }
    }

    private func configureAudioSession(recording: Bool) {
        let session = AVAudioSession.sharedInstance()
        if recording {
            try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        } else {
            try? session.setCategory(.playback, mode: .moviePlayback)
        }
        try? session.setActive(true)
    }

    func export() async throws -> URL {
        isExporting = true
        defer { isExporting = false }
        stop()
        var soundURL: URL?
        switch sound {
        case .none: soundURL = nil
        case .synth(let id): soundURL = try await SoundSynth.fileURL(for: id)
        case .recorded: soundURL = recordedURL
        case .memory(let id): soundURL = memorySoundURLs[id]
        }
        let options = MediaComposer.Options(trimStart: trimStart, trimEnd: trimEnd, keepOriginalAudio: keepOriginalAudio,
                                            soundURL: soundURL, soundVolume: soundVolume)
        let result = try await MediaComposer.export(sourceURL: sourceURL, isPhoto: isPhoto, options: options, sourceDuration: duration)
        if result != sourceURL { try? FileManager.default.removeItem(at: sourceURL) }
        return result
    }
}

struct MediaEditorView: View {
    @StateObject private var model: MediaEditorModel
    let texts: MediaEditorTexts
    let onDone: (URL) -> Void
    let onDiscard: () -> Void

    init(sourceURL: URL, isPhoto: Bool, texts: MediaEditorTexts, onDone: @escaping (URL) -> Void, onDiscard: @escaping () -> Void) {
        let model = MediaEditorModel(sourceURL: sourceURL, isPhoto: isPhoto)
        model.startLabel = texts.start
        model.endLabel = texts.end
        _model = StateObject(wrappedValue: model)
        self.texts = texts
        self.onDone = onDone
        self.onDiscard = onDiscard
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                HStack {
                    Button(role: .destructive) {
                        model.stop()
                        onDiscard()
                    } label: {
                        Label(texts.discard, systemImage: "trash")
                            .labelStyle(.iconOnly)
                            .font(.title3.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel(texts.discard)
                    Spacer()
                    Text(texts.title).font(.headline).foregroundStyle(.white)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal)

                preview
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.horizontal)

                if !model.isPhoto && model.duration > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(texts.trim, systemImage: "scissors").font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(String(format: "%.1f s", max(0, model.trimEnd - model.trimStart)))
                                .font(.subheadline.monospacedDigit())
                        }
                        .foregroundStyle(.white)
                        TrimBar(model: model)
                            .frame(height: 54)
                    }
                    .padding(.horizontal)
                }

                soundPicker

                Button {
                    Task {
                        do { onDone(try await model.export()) }
                        catch { model.errorText = texts.exportFailed }
                    }
                } label: {
                    HStack {
                        if model.isExporting { ProgressView().tint(.black) }
                        Text(model.isExporting ? texts.exporting : texts.send).font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white, in: Capsule())
                    .foregroundStyle(.black)
                }
                .disabled(model.isExporting || model.isRecording)
                .padding(.horizontal)
                .accessibilityIdentifier("mediaEditor.send")

                if let error = model.errorText {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
            }
            .padding(.vertical, 8)
        }
        .preferredColorScheme(.dark)
        .task { await model.load() }
        .onDisappear { model.stop() }
    }

    @ViewBuilder private var preview: some View {
        if model.isPhoto {
            if let photo = model.photo {
                Image(uiImage: photo).resizable().scaledToFit()
            } else {
                ProgressView()
            }
        } else {
            EditorPlayerView(player: model.player)
        }
    }

    private var soundPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(texts.sounds, systemImage: "music.note").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    chip(texts.noSound, symbol: "speaker.slash.fill", selected: model.sound == .none) {
                        Task { await model.select(.none) }
                    }
                    ForEach(SynthSound.all) { sound in
                        chip(texts.soundNames[sound.id] ?? sound.frenchName, symbol: sound.symbol, selected: model.sound == .synth(sound.id)) {
                            Task { await model.select(.synth(sound.id)) }
                        }
                    }
                    chip(model.isRecording ? texts.stopRecording : (model.recordedURL == nil ? texts.recordSound : texts.mySound),
                         symbol: model.isRecording ? "stop.circle.fill" : "mic.fill",
                         selected: model.sound == .recorded || model.isRecording) {
                        Task {
                            if model.recordedURL != nil && !model.isRecording && model.sound != .recorded {
                                await model.select(.recorded)
                            } else {
                                await model.toggleRecording { model.errorText = texts.micPermission }
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
            if !model.memorySounds.isEmpty {
                Label(texts.memorySounds, systemImage: "play.rectangle.fill")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(model.memorySounds) { memorySound in
                            let isLoading = model.loadingMemorySoundId == memorySound.id
                            chip("@\(memorySound.authorPseudo)",
                                 symbol: isLoading ? "arrow.down.circle" : "person.wave.2.fill",
                                 selected: model.sound == .memory(memorySound.id)) {
                                Task {
                                    model.errorText = nil
                                    await model.selectMemorySound(memorySound) { model.errorText = texts.memorySoundFailed }
                                }
                            }
                            .disabled(model.loadingMemorySoundId != nil || model.isRecording)
                            .overlay(alignment: .trailing) {
                                if isLoading { ProgressView().tint(.white).padding(.trailing, 6) }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            if let credit = model.selectedMemorySound {
                Text("\(texts.soundBy) @\(credit.authorPseudo)")
                    .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal)
            }
            if model.sound != .none {
                HStack {
                    Image(systemName: "speaker.wave.1.fill")
                    Slider(value: Binding(get: { Double(model.soundVolume) }, set: { model.soundVolume = Float($0); model.volumeChanged() }), in: 0...1)
                        .accessibilityLabel(texts.musicVolume)
                    Image(systemName: "speaker.wave.3.fill")
                }
                .foregroundStyle(.white)
                .padding(.horizontal)
            }
            if !model.isPhoto {
                Toggle(texts.originalAudio, isOn: Binding(get: { model.keepOriginalAudio }, set: { model.keepOriginalAudio = $0; model.originalAudioChanged() }))
                    .foregroundStyle(.white)
                    .padding(.horizontal)
            }
        }
    }

    private func chip(_ title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(selected ? Color.white : Color.white.opacity(0.14), in: Capsule())
                .foregroundStyle(selected ? Color.black : Color.white)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Barre de découpe : vignettes de la vidéo et deux poignées (début / fin).
private struct TrimBar: View {
    @ObservedObject var model: MediaEditorModel
    private let handleWidth: CGFloat = 16
    private let minimumLength = 1.0

    var body: some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width - handleWidth * 2, 1)
            let duration = max(model.duration, 0.01)
            let startX = CGFloat(model.trimStart / duration) * width
            let endX = CGFloat(model.trimEnd / duration) * width
            ZStack(alignment: .leading) {
                HStack(spacing: 0) {
                    ForEach(Array(model.thumbnails.enumerated()), id: \.offset) { _, image in
                        Image(uiImage: image).resizable().scaledToFill()
                            .frame(width: width / CGFloat(max(model.thumbnails.count, 1)), height: geometry.size.height)
                            .clipped()
                    }
                }
                .frame(width: width, height: geometry.size.height)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .offset(x: handleWidth)

                Color.black.opacity(0.55).frame(width: startX, height: geometry.size.height).offset(x: handleWidth)
                Color.black.opacity(0.55).frame(width: max(0, width - endX), height: geometry.size.height).offset(x: handleWidth + endX)

                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.yellow, lineWidth: 3)
                    .frame(width: max(endX - startX + handleWidth * 2, handleWidth * 2), height: geometry.size.height)
                    .offset(x: startX)
                    .allowsHitTesting(false)

                handle(systemImage: "chevron.compact.left")
                    .offset(x: startX)
                    .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                        let seconds = Double((value.location.x - handleWidth / 2) / width) * duration
                        model.trimStart = min(max(0, seconds), model.trimEnd - min(minimumLength, duration))
                        model.restartPreview()
                    })
                    .accessibilityLabel(Text(verbatim: model.startLabel))
                    .accessibilityValue(String(format: "%.1f s", model.trimStart))
                    .accessibilityAdjustableAction { direction in
                        model.trimStart = min(max(0, model.trimStart + (direction == .increment ? 0.5 : -0.5)), model.trimEnd - minimumLength)
                    }

                handle(systemImage: "chevron.compact.right")
                    .offset(x: endX + handleWidth)
                    .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                        let seconds = Double((value.location.x - handleWidth * 1.5) / width) * duration
                        model.trimEnd = max(min(duration, seconds), model.trimStart + min(minimumLength, duration))
                        model.player.seek(to: CMTime(seconds: model.trimEnd - 0.05, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
                    })
                    .accessibilityLabel(Text(verbatim: model.endLabel))
                    .accessibilityValue(String(format: "%.1f s", model.trimEnd))
                    .accessibilityAdjustableAction { direction in
                        model.trimEnd = max(min(duration, model.trimEnd + (direction == .increment ? 0.5 : -0.5)), model.trimStart + minimumLength)
                    }
            }
        }
    }

    private func handle(systemImage: String) -> some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(Color.yellow)
            .frame(width: handleWidth)
            .overlay(Image(systemName: systemImage).font(.caption.weight(.bold)).foregroundStyle(.black))
            .contentShape(Rectangle().inset(by: -12))
    }
}

private struct EditorPlayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerContainerView {
        let view = PlayerContainerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {}

    final class PlayerContainerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}


/// Extrait le son d’une Memory (vidéo distante) dans un fichier .m4a local.
enum MemorySoundExtractor {
    static func extractAudio(from remoteURL: URL, id: String, maxDuration: Double) async throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("torpille-memory-sounds", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let safeId = id.components(separatedBy: CharacterSet.alphanumerics.inverted).joined()
        let output = directory.appendingPathComponent(safeId.isEmpty ? UUID().uuidString : safeId).appendingPathExtension("m4a")
        if FileManager.default.fileExists(atPath: output.path) { return output }

        let (downloaded, _) = try await URLSession.shared.download(from: remoteURL)
        let video = directory.appendingPathComponent(UUID().uuidString).appendingPathExtension("mp4")
        try FileManager.default.moveItem(at: downloaded, to: video)
        defer { try? FileManager.default.removeItem(at: video) }

        let asset = AVURLAsset(url: video)
        guard try await !asset.loadTracks(withMediaType: .audio).isEmpty else {
            throw TorpilleError.missingData("Cette Memory n’a pas de son.")
        }
        let duration = try await asset.load(.duration)
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw TorpilleError.missingData("Export impossible.")
        }
        exporter.outputURL = output
        exporter.outputFileType = .m4a
        exporter.timeRange = CMTimeRange(start: .zero,
                                         duration: CMTimeMinimum(duration, CMTime(seconds: maxDuration, preferredTimescale: 600)))
        let box = UncheckedSendableBox(exporter)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            box.value.exportAsynchronously {
                if box.value.status == .completed {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: box.value.error ?? TorpilleError.missingData("Export impossible."))
                }
            }
        }
        return output
    }
}
