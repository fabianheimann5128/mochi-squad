import AVFoundation
import Foundation
import MochiLink
import Speech

/// Talking to the coordinator: what the user says becomes text, recognised on the phone itself. Mochi answers in writing.
@MainActor final class Voice: NSObject, ObservableObject {
    static let shared = Voice()

    @Published private(set) var listening = false
    /// What has been understood so far, shown live in the input field.
    @Published private(set) var heard = ""
    /// The microphone's loudness, newest last (0…1), for the waveform while recording.
    @Published private(set) var levels = [Double]()
    /// When the current recording began, for its timer.
    @Published private(set) var startedAt: Date?
    static let levelCount = 36
    @Published private(set) var problem: String?
    /// The problem is fixed in the iPhone's Settings: the message then offers to open them.
    @Published private(set) var problemInSettings = false
    /// Counts recordings that a call (or another app taking the audio) broke off: the chat then resets its
    /// microphone button, whose finger iOS may have taken away without a word.
    @Published private(set) var interruptions = 0

    private override init() {
        super.init()
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { note in
            let type = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init)
            guard type == .began else { return }
            MainActor.assumeIsolated { Voice.shared.interrupt() }
        }
    }

    /// iOS took the microphone (a call came in): the recording stops cleanly, nothing is sent, and what was understood
    /// stays in the input field, as when the app goes to the background.
    func interrupt() {
        let recording = listening || finished != nil
        suspend()
        if recording { interruptions += 1 }
    }

    /// Made on first use: creating it touches the audio hardware, which would hold up the app's start for nothing.
    private lazy var engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var silence: Task<Void, Never>?
    /// Held like a voice message: listening lasts while the finger is down, a pause does not end it.
    private var held = false
    /// The finger left before the microphone was ready: nothing is recorded.
    private var released = false
    /// Waiting for the last words after the finger let go.
    private var finishing = false
    private var finished: ((String) -> Void)?
    /// Gets what was understood when listening broke off: it goes back into the input field instead of out.
    private var interrupted: ((String) -> Void)?
    /// Numbers the recordings: a late permission answer, recognition result or timer of an earlier one does nothing.
    private var recording = 0

    /// Words the recogniser should expect: the squad's names (from the Mac's snapshot) and the app's terms.
    private var hints = [String]()

    nonisolated static let fixedTerms = ["Mochi", "Mochi Squad", "Squad", "Claude", "Claude Code", "Codex", "ChatGPT", "Obsidian", "Telegram", "WhatsApp"]

    /// The squad's members and coordinator first, then its name and the fixed terms; each once.
    nonisolated static func vocabulary(_ team: TeamSnapshot?) -> [String] {
        let names = (team?.members.map(\.name) ?? []) + [team?.coordinator ?? "", team?.project ?? ""]
        var seen = Set<String>()
        return (names + fixedTerms).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.count <= 60 && seen.insert($0.lowercased()).inserted }
            .prefix(100).map { $0 }
    }

    private var locale: Locale { Locale(identifier: (Locale.preferredLanguages.first ?? "en").hasPrefix("de") ? "de-DE" : "en-US") }

    /// Starts listening; `done` gets the text once the user stops talking (or taps again).
    func start(_ done: @escaping (String) -> Void, interrupted keep: @escaping (String) -> Void = { _ in }, held hold: Bool = false,
               team: TeamSnapshot? = nil) {
        guard !listening else { return }
        hints = Self.vocabulary(team)
        problem = nil
        finished = done
        interrupted = keep
        held = hold
        released = false
        finishing = false
        recording += 1
        let id = recording
        Task {
            let allowed = await Self.allowed()
            // Meanwhile the finger may have let go, or a newer recording begun: then this one never starts.
            guard id == recording, !released else { return }
            guard allowed else {
                problemInSettings = true
                problem = t("Allow the microphone and speech recognition for Mochi in Settings.",
                            "Erlaube Mikrofon und Spracherkennung für Mochi in den Einstellungen.")
                return
            }
            begin(id)
        }
    }

    /// The chat is left or the app goes to the background: the recording stops, nothing is sent, and what was
    /// understood stays in the input field.
    func suspend() {
        released = true
        guard listening else { finished = nil; interrupted = nil; return }
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        let keep = interrupted
        end()
        finished = nil
        interrupted = nil
        if !text.isEmpty { keep?(text) }
    }

    /// Stops listening and hands on what was said.
    func stop() {
        guard listening else { return }
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        end()
        if !text.isEmpty { finished?(text) }
        finished = nil
        interrupted = nil
    }

    /// Recognition failed midway: half a sentence is no task. It stays in the input field for the user to check
    /// and send; only when nothing was understood at all does a message say so.
    private func breakOff(_ error: Error) {
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        let keep = interrupted
        end()
        finished = nil
        interrupted = nil
        if !text.isEmpty { return keep?(text) ?? () }
        let code = (error as NSError).code
        // Nothing said, or the recognition was ended on purpose: no message needed.
        if [1110, 216, 301].contains(code) { return }
        // 201: recognition on the device needs the iPhone's own dictation to be switched on. iOS lets no app open that
        // page, so the message names the way and has only OK.
        if code == 201 {
            problemInSettings = false
            problem = t("Turn on dictation: Settings › General › Keyboard › Enable Dictation. Then try again.",
                        "Schalte die Diktierfunktion ein: Einstellungen › Allgemein › Tastatur › Diktierfunktion aktivieren. Dann noch einmal versuchen.")
            return
        }
        problem = t("Listening did not work this time. Hold the microphone and try once more.",
                    "Das Zuhören hat diesmal nicht geklappt. Halt das Mikrofon und versuch es noch einmal.")
    }

    /// Closes the message too: otherwise it would come straight back.
    func cancel() { released = true; end(); finished = nil; interrupted = nil; problem = nil; problemInSettings = false }

    /// The finger let go: the recording ends, and once the last words are recognised (at most a moment later)
    /// the message goes out.
    func release() {
        guard listening else { released = true; return }
        guard !finishing else { return }
        finishing = true
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        silence?.cancel()
        silence = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    private static func allowed() async -> Bool {
        let speech = await withCheckedContinuation { done in SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0 == .authorized) } }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    private func begin(_ id: Int) {
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            problem = t("Speech recognition is not available right now.", "Spracherkennung ist gerade nicht verfügbar.")
            return
        }
        // What is said stays on the phone, as the permission text promises; without that, there is no dictation.
        guard recognizer.supportsOnDeviceRecognition else {
            problem = t("This iPhone cannot recognise speech on the device itself, so dictation is off.",
                        "Dieses iPhone kann Sprache nicht auf dem Gerät erkennen, darum ist Diktieren aus.")
            return
        }
        // Checked once more right before the microphone switches on.
        guard id == recording, !released else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            // On the phone, when it can: what is said does not leave the device.
            request.requiresOnDeviceRecognition = true
            request.addsPunctuation = true
            request.contextualStrings = hints
            let input = engine.inputNode
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buffer, _ in
                request.append(buffer)
                let level = Self.level(of: buffer)
                Task { @MainActor in Voice.shared.add(level: level) }
            }
            engine.prepare()
            try engine.start()
            self.request = request
            heard = ""
            levels = Array(repeating: 0, count: Self.levelCount)
            startedAt = Date()
            listening = true
            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self, self.listening, self.recording == id else { return }
                    if let result {
                        self.heard = result.bestTranscription.formattedString
                        if !self.held { self.waitForSilence() }
                        // Sending is the finger's decision: while it is still down (or the recording is locked) a final
                        // result only ends the recording and leaves the text in the input field.
                        if result.isFinal { if !self.held || self.finishing { self.stop() } else { self.suspend() } }
                    } else if let error {
                        // After letting go, the end of the audio can come back as an error: what was heard goes out.
                        if self.finishing { self.stop() } else { self.breakOff(error) }
                    }
                }
            }
            if released { return cancel() }
            if !held { waitForSilence(after: 6) }
        } catch {
            end()
            problem = t("The microphone could not be started.", "Das Mikrofon ließ sich nicht starten.")
        }
    }

    /// A pause ends the message: 1.6 s after the last word, or a few seconds if nothing was said at all.
    private func waitForSilence(after seconds: Double = 1.6) {
        silence?.cancel()
        silence = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    private func end() {
        finishing = false
        silence?.cancel(); silence = nil
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio(); request = nil
        task?.cancel(); task = nil
        listening = false
        heard = ""
        startedAt = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func add(level: Double) {
        guard listening, !finishing else { return }
        levels.append(level)
        if levels.count > Self.levelCount { levels.removeFirst(levels.count - Self.levelCount) }
    }

    /// Loudness of one buffer from 0 to 1 (RMS on a decibel scale, so quiet speech still shows).
    nonisolated static func level(of buffer: AVAudioPCMBuffer) -> Double {
        guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        var sum: Float = 0
        for index in 0..<Int(buffer.frameLength) { sum += channel[index] * channel[index] }
        let rms = sqrt(sum / Float(buffer.frameLength))
        let decibels = 20 * log10(max(rms, 0.000_01))
        return Double(min(1, max(0, (decibels + 55) / 45)))
    }
}
