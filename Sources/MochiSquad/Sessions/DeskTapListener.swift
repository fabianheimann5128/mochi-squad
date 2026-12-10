import AppKit
import AVFoundation
import Combine
import CoreAudio
import DeskTapCore
import Foundation
import os

/// Listens to the built-in microphone while desk taps are on, recognises the zone of each tap and runs its action.
/// The capture follows Holo's AudioCaptureService (MIT, see Packages/DeskTap/README.md), passive sensing only:
/// Mochi never plays a probe sound. Nothing is recorded: each tap leaves only its features, and only during the
/// calibration are they kept.
@MainActor final class DeskTapCenter: ObservableObject {
    static let shared = DeskTapCenter()
    static let log = Logger(subsystem: "dev.mochisquad.app", category: "desk-taps")

    enum State: Equatable {
        case off
        case listening
        /// The microphone is lent to dictation; listening resumes after it.
        case pausedForDictation
        /// Another microphone (AirPods, a headset) is the Mac's input; listening resumes once the built-in one is back.
        case pausedForOtherMicrophone(String)
        /// Something stops it; the text says what and how to fix it.
        case blocked(String)
    }

    @Published private(set) var config: DeskTapConfig
    @Published private(set) var state = State.off
    /// The calibration in progress, if any.
    @Published private(set) var calibration: DeskTapCalibration?
    /// The zone recognised last and when, so the desk in the settings can light it up.
    @Published private(set) var lastHit: (zone: DeskZone, at: Date)?
    /// A tap was heard but not placed in a zone (for the hint under the desk).
    @Published private(set) var lastMiss: Date?
    /// What the last action told the user ("Routine started: …"), also shown as a Mac notification.
    @Published private(set) var notice: String?
    /// Asks the chat's microphone to start or stop (the Composer of the open chat answers). Events, not state: a chat
    /// that appears later must not act on an old tap.
    let dictateRequest = PassthroughSubject<Void, Never>()
    /// A screenshot for the chat's input field.
    let attachRequest = PassthroughSubject<URL, Never>()

    private var engine: AVAudioEngine?
    private var configurationObserver: NSObjectProtocol?
    /// Watches which microphone is the Mac's input, also while not listening (AirPods connected), so desk taps come
    /// back by themselves with the built-in microphone.
    private var inputListener: AudioObjectPropertyListenerBlock?
    private let queue = DispatchQueue(label: "dev.mochisquad.desk-taps", qos: .userInteractive)
    nonisolated(unsafe) private var detector: StreamingTapDetector?
    nonisolated(unsafe) private var extractor: TapFeatureExtractor?
    private var generation: UInt64 = 0
    private var dictating = false
    /// Taps closer together than this count once (the desk rings on).
    private var quietUntil = Date.distantPast

    private init() {
        config = DeskTapStore.load()
        seedForScreenshots()
    }

    /// Test copies only (MOCHI_TEST_DESKTAP=calibrating | trained): a calibration halfway through, or a trained desk,
    /// from made-up taps, so every state can be looked at without tapping a desk.
    private func seedForScreenshots() {
        // MOCHI_TEST_DESKTAP_RUN=<kind>: runs that zone action a few seconds after launch, as a tap would.
        if TestHook.enabled, let kind = ProcessInfo.processInfo.environment["MOCHI_TEST_DESKTAP_RUN"].flatMap(DeskTapAction.Kind.init(rawValue:)) {
            Task { try? await Task.sleep(for: .seconds(4)); self.run(DeskTapAction(kind: kind)) }
        }
        guard TestHook.enabled, let seed = ProcessInfo.processInfo.environment["MOCHI_TEST_DESKTAP"], !seed.isEmpty else { return }
        func tap(_ zone: DeskZone, _ n: Int) -> LabeledTap {
            let c = Double(zone.rawValue) * 3, w = Double(n % 5) * 0.08 - 0.16
            let quality = SignalQuality(signalToNoiseDB: 24, peakAmplitude: 0.08, rmsAmplitude: 0.02, clippingFraction: 0, noiseFloorRMS: 0.001, durationMilliseconds: 90)
            return LabeledTap(zone: zone, feature: TapFeatureVector(strategy: .passive, names: ["a", "b"], values: [c + w, Double(zone.column) * 5 - w], quality: quality))
        }
        config.enabled = true
        var run = DeskTapCalibration()
        let count = seed == "calibrating" ? 23 : DeskTapCalibration.needed
        while run.total < count, let zone = run.zone { run.samples.append(tap(zone, run.count(zone))) }
        if seed == "calibrating" { calibration = run; state = .listening; return }
        if let (classifier, accuracy) = try? run.train() {
            config.classifier = classifier; config.accuracy = min(accuracy, 0.93); config.calibratedAt = Date()
        }
        state = .listening
    }

    /// At launch: listens again if desk taps were on and the microphone was allowed. Never asks for it here.
    func resume() {
        if TestHook.enabled, !(ProcessInfo.processInfo.environment["MOCHI_TEST_DESKTAP"] ?? "").isEmpty { return }
        guard config.enabled, AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
            if config.enabled { state = .blocked(Self.micMessage) }
            return
        }
        Task { await startListening() }
    }

    // MARK: Settings

    /// Switching desk taps on asks for the microphone once (macOS shows its question).
    func setEnabled(_ on: Bool) {
        config.enabled = on
        DeskTapStore.save(config)
        if on { Task { await startListening() } } else { stopListening(); unwatchInput(); state = .off; calibration = nil }
    }

    func setAction(_ action: DeskTapAction, for zone: DeskZone) {
        config.set(action, for: zone)
        DeskTapStore.save(config)
    }

    // MARK: Calibration

    func beginCalibration() {
        calibration = DeskTapCalibration()
        if state != .listening { Task { await startListening() } }
    }

    func cancelCalibration() {
        calibration = nil
        idleUnlessEnabled()
    }

    /// A calibration of switched-off desk taps used the microphone only for itself.
    private func idleUnlessEnabled() {
        guard !config.enabled else { return }
        stopListening()
        unwatchInput()
        state = .off
    }

    func undoLastTap() {
        guard var run = calibration, !run.samples.isEmpty else { return }
        run.samples.removeLast()
        run.issue = nil
        calibration = run
    }

    private func take(_ feature: TapFeatureVector) {
        guard var run = calibration, let zone = run.zone else { return }
        if let issue = GuidedCaptureQuality.issue(for: feature.quality) {
            run.issue = issue.hint
            calibration = run
            return
        }
        run.issue = nil
        run.samples.append(LabeledTap(zone: zone, feature: feature))
        lastHit = (zone, Date())
        calibration = run
        if run.done { finishCalibration(run) }
    }

    private func finishCalibration(_ run: DeskTapCalibration) {
        do {
            let (classifier, accuracy) = try run.train()
            config.classifier = classifier
            config.accuracy = accuracy
            config.calibratedAt = Date()
            DeskTapStore.save(config)
            calibration = nil
            idleUnlessEnabled()
        } catch {
            var failed = run
            failed.samples = []
            failed.issue = t("These taps could not be told apart. Start again and tap a little further apart.",
                             "Diese Tipps ließen sich nicht auseinanderhalten. Fang noch einmal an und tipp etwas weiter auseinander.")
            calibration = failed
        }
    }

    // MARK: Dictation

    /// The chat's microphone took over or let go: the two never listen at the same time, and the speech would
    /// otherwise sound like taps.
    func dictation(_ active: Bool) {
        guard dictating != active else { return }
        dictating = active
        guard config.enabled else { return }
        if active {
            stopListening()
            state = .pausedForDictation
        } else {
            // A moment for the dictation's engine to let go of the microphone.
            Task {
                try? await Task.sleep(for: .milliseconds(400))
                if !dictating, config.enabled { await startListening() }
            }
        }
    }

    // MARK: Microphone

    private static var micMessage: String {
        t("Allow Mochi Squad to use the microphone in System Settings under “Privacy & Security” › “Microphone”.",
          "Erlaube Mochi Squad in den Systemeinstellungen unter „Datenschutz & Sicherheit“ › „Mikrofon“ das Mikrofon.")
    }

    private func startListening() async {
        guard !dictating else { state = .pausedForDictation; return }
        stopListening()
        guard await Self.microphoneAllowed() else { state = .blocked(Self.micMessage); return }
        guard config.enabled || calibration != nil else { return }
        watchInput()
        // Another start may have run while this one waited for the permission: only one engine listens.
        stopListening()
        // The classifier learns how this MacBook's own microphone hears the desk; another microphone hears it
        // differently, so taps are only recognised through the built-in one.
        if let paused = Self.pause(for: BuiltInAudio.defaultInput()) {
            state = paused
            return
        }
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0, format.commonFormat == .pcmFormatFloat32 else {
            state = .blocked(t("The microphone could not be opened.", "Das Mikrofon ließ sich nicht öffnen."))
            return
        }
        let channels = Int(format.channelCount)
        queue.sync {
            detector = StreamingTapDetector(sampleRate: format.sampleRate, channelCount: channels)
            extractor = TapFeatureExtractor(sampleRate: format.sampleRate, strategy: .passive)
        }
        generation &+= 1
        let current = generation
        input.installTap(onBus: 0, bufferSize: 512, format: nil) { [weak self] buffer, _ in
            guard let self, let data = buffer.floatChannelData else { return }
            let frames = Int(buffer.frameLength), count = Int(buffer.format.channelCount)
            guard frames > 0, count > 0 else { return }
            let samples = (0..<count).map { Array(UnsafeBufferPointer(start: data[$0], count: frames)) }
            self.queue.async { [weak self] in self?.process(samples, generation: current) }
        }
        engine.prepare()
        do { try engine.start() } catch {
            input.removeTap(onBus: 0)
            state = .blocked(t("The microphone could not be opened: \(error.localizedDescription)", "Das Mikrofon ließ sich nicht öffnen: \(error.localizedDescription)"))
            return
        }
        self.engine = engine
        configurationObserver = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            // Another microphone was plugged in or chosen: start over, which checks the input again.
            Task { @MainActor [weak self] in
                guard let self, self.engine != nil else { return }
                await self.startListening()
            }
        }
        state = .listening
        Self.log.info("listening")
    }

    private func stopListening() {
        generation &+= 1
        if let configurationObserver { NotificationCenter.default.removeObserver(configurationObserver) }
        configurationObserver = nil
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            engine.reset()
        }
        engine = nil
        queue.sync { detector = nil; extractor = nil }
    }

    /// Paused while another microphone is the Mac's input; nil when the built-in one is (or none is known).
    static func pause(for input: BuiltInAudio.Device?) -> State? {
        guard let input, !input.builtIn else { return nil }
        return .pausedForOtherMicrophone(input.name)
    }

    /// Whether a change of the Mac's input starts listening again: desk taps are wanted and nothing but the microphone
    /// (or a failed start) holds them back. Not while dictating: dictation hands the microphone back itself.
    static func restartsOnInputChange(_ state: State, wanted: Bool, dictating: Bool) -> Bool {
        guard wanted, !dictating else { return false }
        switch state {
        case .listening, .pausedForOtherMicrophone, .blocked: return true
        case .off, .pausedForDictation: return false
        }
    }

    private func watchInput() {
        guard inputListener == nil else { return }
        var address = BuiltInAudio.defaultInputAddress
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in self?.inputChanged() }
        }
        guard AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, listener) == noErr else { return }
        inputListener = listener
    }

    private func unwatchInput() {
        guard let inputListener else { return }
        var address = BuiltInAudio.defaultInputAddress
        AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, inputListener)
        self.inputListener = nil
    }

    /// AirPods came or went: a moment for the new input to settle, then listening starts again, which checks the input.
    private func inputChanged() {
        guard restartWanted else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard restartWanted else { return }
            await startListening()
        }
    }

    private var restartWanted: Bool {
        Self.restartsOnInputChange(state, wanted: config.enabled || calibration != nil, dictating: dictating)
    }

    private static func microphoneAllowed() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
        default: return false
        }
    }

    nonisolated private func process(_ channels: [[Float]], generation current: UInt64) {
        guard let detector, let extractor else { return }
        for event in detector.process(channels: channels) {
            let feature = extractor.extract(from: event)
            Task { @MainActor [weak self] in
                guard let self, self.generation == current else { return }
                self.heard(feature)
            }
        }
    }

    // MARK: Taps

    private func heard(_ feature: TapFeatureVector) {
        if calibration != nil { take(feature); return }
        guard config.enabled, let classifier = config.classifier else { return }
        let decision = classifier.predict(feature)
        guard decision.wasAccepted, let zone = decision.zone else { lastMiss = Date(); return }
        let now = Date()
        guard now >= quietUntil else { return }
        quietUntil = now.addingTimeInterval(0.6)
        lastHit = (zone, now)
        Self.log.info("zone \(zone.rawValue, privacy: .public) \(Int(decision.confidence * 100), privacy: .public)%")
        run(config.action(for: zone))
    }

    /// Runs one zone's action. Also the settings' way to try an action without tapping.
    func run(_ action: DeskTapAction) {
        guard action.isSet else { return }
        let value = (action.value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        switch action.kind {
        case .none: return
        case .dictate:
            bringForward()
            // The chat's microphone stops when the app is in the background: ask it once the window is in front.
            Task { try? await Task.sleep(for: .milliseconds(250)); dictateRequest.send() }
        case .look:
            // Without Screen Recording macOS shows only the desktop picture: say how to allow it instead.
            guard Self.screenAccess() else {
                tell(Self.screenMessage)
                if Self.inApp { Self.askScreenAccess() }
                return
            }
            // What the user sees now, before Mochi's window comes forward.
            Task {
                guard let shot = await Self.screenshot() else { return }
                bringForward()
                // The chat comes back first when the settings were open.
                try? await Task.sleep(for: .milliseconds(250))
                attachRequest.send(shot)
            }
        case .whiteboard:
            bringForward()
            let nav = AppState.shared.navigation
            guard let project = nav.project ?? AppState.shared.settings.projects.first else { return }
            WhiteboardMode.toggle(in: project, nav: nav)
        case .routine:
            startRoutine(value, in: AppState.shared.routines)
        case .app:
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: value), configuration: NSWorkspace.OpenConfiguration())
        case .website:
            guard let url = Self.webAddress(value) else { return }
            NSWorkspace.shared.open(url)
        case .shortcut:
            var parts = URLComponents(string: "shortcuts://run-shortcut")
            parts?.queryItems = [URLQueryItem(name: "name", value: value)]
            if let url = parts?.url { NSWorkspace.shared.open(url) }
        }
    }

    /// Starts the zone's routine and says at once what happened: started, still running, gone or paused.
    /// A paused routine does not run: the user paused it on purpose.
    func startRoutine(_ id: String, in store: RoutineStore) {
        guard let routine = store.routines.first(where: { $0.id == id }) else {
            tell(t("This routine no longer exists. Choose another one in Settings › Desk taps.",
                   "Diese Routine gibt es nicht mehr. Wähle in den Einstellungen › Tippen auf den Tisch eine andere."))
            return
        }
        let name = routine.shortTitle
        guard routine.awake else {
            tell(t("“\(name)” is paused, so it did not start. Switch it on again to use it.",
                   "„\(name)“ ist pausiert und startet deshalb nicht. Schalte sie wieder ein, um sie zu nutzen."))
            return
        }
        switch store.start(routine) {
        case .started: tell(t("Routine started: \(name)", "Routine gestartet: \(name)"))
        case .alreadyRunning: tell(t("“\(name)” is still running.", "„\(name)“ läuft noch."))
        case .failed: tell(t("“\(name)” could not be started.", "„\(name)“ ließ sich nicht starten."))
        }
    }

    /// Instant feedback for a tap whose result is not on screen: a notice and a Mac notification.
    private func tell(_ text: String) {
        notice = text
        Notifier.post(title: t("Desk tap", "Tippen auf den Tisch"), body: text)
    }

    /// Screen Recording, which "Show the screen" needs. Tests put in their own answer.
    static var screenAccess: () -> Bool = { CGPreflightScreenCaptureAccess() }
    /// Only the app itself opens System Settings; a test run does not.
    private static var inApp: Bool { Bundle.main.bundleURL.pathExtension == "app" }

    /// Lists Mochi Squad under Screen Recording (macOS only shows apps that asked) and opens that part of System Settings.
    static func askScreenAccess() {
        _ = CGRequestScreenCaptureAccess()
        DemoPermissions.openSettings(screen: true)
    }

    static var screenMessage: String {
        t("Mochi may not see your screen yet. Switch on Mochi Squad in System Settings › Privacy & Security › Screen & System Audio Recording, then tap again.",
          "Mochi darf deinen Bildschirm noch nicht sehen. Schalte Mochi Squad in den Systemeinstellungen › Datenschutz & Sicherheit › Bildschirm- & Systemaudioaufnahme ein und tipp dann noch einmal.")
    }

    /// An http(s) address; "example.com" gets https in front.
    static func webAddress(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return nil }
        let full = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: full), ["http", "https"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else { return nil }
        return url
    }

    private func bringForward() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
        AppState.shared.navigation.showSettings = false
    }

    /// The main display, silently, as a file for the chat. Needs Screen Recording; without it macOS shows only the desktop.
    private static func screenshot() async -> URL? {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-desk-taps", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let file = folder.appendingPathComponent(t("Screen", "Bildschirm") + " \(stamp).png")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-x", "-m", file.path]
        return await withCheckedContinuation { done in
            process.terminationHandler = { _ in done.resume(returning: FileManager.default.fileExists(atPath: file.path) ? file : nil) }
            if (try? process.run()) == nil { done.resume(returning: nil) }
        }
    }
}

/// The default input as Core Audio names it, and whether it is the Mac's own (from Holo's SystemAudioRouteInspector).
enum BuiltInAudio {
    struct Device { let name: String; let builtIn: Bool }

    static var defaultInputAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
                                   mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    static func defaultInput() -> Device? {
        var address = defaultInputAddress
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr,
              device != kAudioObjectUnknown else { return nil }

        address.mSelector = kAudioDevicePropertyTransportType
        var transport = UInt32(kAudioDeviceTransportTypeUnknown)
        size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &transport) == noErr else { return nil }

        address.mSelector = kAudioObjectPropertyName
        var name: Unmanaged<CFString>?
        size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let found = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &name) == noErr
        return Device(name: found ? (name?.takeUnretainedValue() as String? ?? "?") : "?", builtIn: transport == kAudioDeviceTransportTypeBuiltIn)
    }
}
