import AVFoundation
import Foundation
import MochiLink
import Speech

/// Talking with the coordinator: what the user says becomes text (on the phone, when it can), and the coordinator's
/// answers are read aloud. A message that was spoken gets its answer spoken too; the switch in the chat reads every answer.
@MainActor final class Voice: NSObject, ObservableObject {
    static let shared = Voice()

    @Published private(set) var listening = false
    /// What has been understood so far, shown live in the input field.
    @Published private(set) var heard = ""
    @Published private(set) var problem: String?
    /// Read every answer aloud, not only those to a spoken message.
    @Published var readAloud = UserDefaults.standard.bool(forKey: "readAloud") {
        didSet { UserDefaults.standard.set(readAloud, forKey: "readAloud"); if !readAloud { speaker.stopSpeaking(at: .immediate) } }
    }
    /// True after a spoken message, until its answer has been read.
    private(set) var awaitingSpokenAnswer = false

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let speaker = AVSpeechSynthesizer()
    private var silence: Task<Void, Never>?
    private var finished: ((String) -> Void)?
    /// Gets what was understood when listening broke off: it goes back into the input field instead of out.
    private var interrupted: ((String) -> Void)?

    private var locale: Locale { Locale(identifier: (Locale.preferredLanguages.first ?? "en").hasPrefix("de") ? "de-DE" : "en-US") }

    /// Starts listening; `done` gets the text once the user stops talking (or taps again).
    func start(_ done: @escaping (String) -> Void, interrupted keep: @escaping (String) -> Void = { _ in }) {
        guard !listening else { return }
        problem = nil
        speaker.stopSpeaking(at: .immediate)
        finished = done
        interrupted = keep
        Task {
            guard await Self.allowed() else {
                problem = t("Allow the microphone and speech recognition for Mochi in Settings.",
                            "Erlaube Mikrofon und Spracherkennung für Mochi in den Einstellungen.")
                return
            }
            begin()
        }
    }

    /// Stops listening and hands on what was said.
    func stop() {
        guard listening else { return }
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        end()
        if !text.isEmpty {
            awaitingSpokenAnswer = true
            finished?(text)
        }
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
        // 201: recognition on the device needs the iPhone's own dictation to be switched on.
        if code == 201 {
            problem = t("Turn on dictation: Settings › General › Keyboard › Enable Dictation. Then try again.",
                        "Schalte die Diktierfunktion ein: Einstellungen › Allgemein › Tastatur › Diktierfunktion aktivieren. Dann noch einmal versuchen.")
            return
        }
        problem = t("Listening stopped (error \(code)). Please try again.", "Zuhören abgebrochen (Fehler \(code)). Bitte versuch es noch mal.")
    }

    /// Closes the message too: otherwise it would come straight back.
    func cancel() { end(); finished = nil; interrupted = nil; problem = nil }

    private static func allowed() async -> Bool {
        let speech = await withCheckedContinuation { done in SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0 == .authorized) } }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    private func begin() {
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
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            // On the phone, when it can: what is said does not leave the device.
            request.requiresOnDeviceRecognition = true
            request.addsPunctuation = true
            let input = engine.inputNode
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buffer, _ in request.append(buffer) }
            engine.prepare()
            try engine.start()
            self.request = request
            heard = ""
            listening = true
            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self, self.listening else { return }
                    if let result {
                        self.heard = result.bestTranscription.formattedString
                        self.waitForSilence()
                        if result.isFinal { self.stop() }
                    } else if let error {
                        self.breakOff(error)
                    }
                }
            }
            waitForSilence(after: 6)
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
        silence?.cancel(); silence = nil
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio(); request = nil
        task?.cancel(); task = nil
        listening = false
        heard = ""
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: Speaking

    /// Reads an answer of the coordinator, if it answers a spoken message or every answer is to be read.
    func answered(_ text: String) {
        guard readAloud || awaitingSpokenAnswer else { return }
        awaitingSpokenAnswer = false
        speak(text)
    }

    func speak(_ text: String) {
        let plain = Self.plain(text)
        guard !plain.isEmpty else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: plain)
        utterance.voice = Self.bestVoice(for: locale)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.04
        speaker.speak(utterance)
    }

    func stopSpeaking() { speaker.stopSpeaking(at: .immediate) }

    /// The best installed voice of the language: premium, then enhanced, then the default.
    static func bestVoice(for locale: Locale) -> AVSpeechSynthesisVoice? {
        let code = locale.identifier.replacingOccurrences(of: "_", with: "-")
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == code }
        return voices.first { $0.quality == .premium } ?? voices.first { $0.quality == .enhanced } ?? AVSpeechSynthesisVoice(language: code)
    }

    static func plain(_ text: String) -> String { SpokenText.plain(text) }
}
