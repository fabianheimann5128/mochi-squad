import AVFoundation
import Speech
import SwiftUI
import os

/// What dictation writes into the input field, kept apart in two parts so nothing is ever written twice:
/// `committed` is the text that was in the field when dictation began plus every finished segment, appended exactly
/// once; `live` is the segment still being recognised, and each new result replaces it as a whole.
struct DictationText: Equatable {
    private(set) var committed: String
    private(set) var live = ""
    /// The user changed the field while a segment of the speech analyzer was still open: what it says about that
    /// stretch is already in the field, so its remaining results are skipped up to its final one.
    private(set) var skipping = false

    init(_ field: String) { committed = field.trimmingCharacters(in: .whitespacesAndNewlines) }

    var text: String { SpeechInput.join(committed, live) }

    /// A provisional result of the current segment: it replaces the previous one.
    mutating func volatile(_ spoken: String) {
        guard !skipping else { return }
        live = spoken.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The finished text of the current segment: it takes the live part's place and is kept from now on.
    mutating func final(_ spoken: String) {
        if skipping { skipping = false; live = ""; return }
        committed = SpeechInput.join(committed, spoken.trimmingCharacters(in: .whitespacesAndNewlines))
        live = ""
    }

    /// The segment ended without a final result (an error, a restart): what it heard so far is kept.
    mutating func keepLive() {
        committed = SpeechInput.join(committed, live)
        live = ""
    }

    /// The older recogniser sometimes starts over inside a segment and from then on reports only what came after:
    /// what it had heard is kept, and the new start becomes the live part.
    mutating func legacy(_ spoken: String) {
        if SpeechInput.startedOver(previous: live, latest: spoken) { keepLive() }
        volatile(spoken)
    }

    /// The user typed in the field. `restart`: the recogniser begins a fresh segment, so nothing of the old one comes
    /// again. Otherwise (speech analyzer) the live words stay live if the user only changed what was before them.
    mutating func edited(_ field: String, restart: Bool) {
        let trimmed = field.trimmingCharacters(in: .whitespacesAndNewlines)
        if !restart, !live.isEmpty, trimmed.hasSuffix(live) {
            committed = String(trimmed.dropLast(live.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            return
        }
        skipping = !restart && !live.isEmpty
        committed = trimmed
        live = ""
    }
}

/// Which recogniser dictation uses, and in which language.
enum DictationSetup {
    enum Engine: Equatable {
        /// macOS 26 and later: SpeechAnalyzer with SpeechTranscriber, Apple's newer on-device model for long speech.
        case analyzer
        /// Older systems, or a language the analyzer does not offer: SFSpeechRecognizer.
        case legacy
    }

    static func engine(analyzerOS: Bool, analyzerAvailable: Bool, languageSupported: Bool) -> Engine {
        analyzerOS && analyzerAvailable && languageSupported ? .analyzer : .legacy
    }

    /// How the older recogniser may run: on the Mac only, with Apple's servers (only if the user allowed that), or not
    /// at all. Nothing falls back to the servers on its own, on any macOS version.
    enum Legacy: Equatable { case onDevice, server, unavailable }

    static func legacy(supportsOnDevice: Bool, serverAllowed: Bool) -> Legacy {
        if supportsOnDevice && !serverAllowed { return .onDevice }
        return serverAllowed ? .server : .unavailable
    }

    /// Said when dictation cannot run on the Mac alone and the servers are not allowed.
    static var onDeviceUnavailable: String {
        t("This Mac cannot recognise this language by itself right now, so dictation did not start. In Settings you can allow Apple's servers for dictation; the recording and the names of your Mochi, its helpers and your squads then go to Apple.",
          "Dieser Mac kann diese Sprache gerade nicht selbst erkennen, darum startet das Diktat nicht. In den Einstellungen kannst du für das Diktat Apples Server erlauben; die Aufnahme und die Namen deines Mochi, seiner Helfer und deiner Squads gehen dann an Apple.")
    }

    /// The language the user speaks: chosen in the settings ("de", "en"), or else the interface language.
    static func locale(_ choice: String?, interface: Language) -> Locale {
        switch choice {
        case "de": return Language.de.locale
        case "en": return Language.en.locale
        default: return interface.locale
        }
    }

    /// Words the recogniser should expect: the squad's agents, the squads, the coordinator and the app's own terms.
    /// Names come first; the list is short because recognisers weigh a few strong hints better than many.
    static let fixedTerms = ["Mochi", "Mochi Squad", "Squad", "Claude", "Claude Code", "Codex", "ChatGPT", "Obsidian", "Telegram", "WhatsApp"]

    static func vocabulary(agents: [Agent], project: String?, squads: [String], coordinator: String) -> [String] {
        let own = agents.filter { $0.archived != true && (project == nil || $0.project == project) }.map(\.name)
        let lead = coordinator.trimmingCharacters(in: .whitespaces)
        let folders = squads.map { URL(fileURLWithPath: $0).lastPathComponent }
        var seen = Set<String>(), result = [String]()
        for term in own + [lead] + folders + fixedTerms {
            let clean = term.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty, clean.count <= 60, seen.insert(clean.lowercased()).inserted else { continue }
            result.append(clean)
        }
        return Array(result.prefix(100))
    }
}

/// Speech input: records through the microphone, writes the recognised words into the input field as they come
/// and provides the level for the display.
@MainActor final class SpeechInput: ObservableObject {
    static let bars = 24
    @Published private(set) var listening = false {
        // Desk taps lend the microphone to dictation; speech would otherwise sound like taps.
        didSet { if listening != oldValue { DeskTapCenter.shared.dictation(listening) } }
    }
    /// Latest levels from 0 to 1, the newest last.
    @Published private(set) var levels = [CGFloat](repeating: 0, count: SpeechInput.bars)
    /// What keeps dictation from starting, shown in a small popover by the microphone button.
    @Published var issue: String? { didSet { privacyPane = nil } }
    /// The page of System Settings where the user allows what is missing, for the popover's button (set after `issue`).
    @Published var privacyPane: URL?
    static let microphonePane = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!
    static let speechPane = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_SpeechRecognition")!
    /// One line while something takes a moment before recording starts (the language model is downloaded once).
    @Published private(set) var note: String?

    /// Passes the audio on to the recognition in progress; the tap runs on an audio thread.
    private final class Feed: @unchecked Sendable {
        private let lock = NSLock()
        private var request: SFSpeechAudioBufferRecognitionRequest?
        private var sink: ((AVAudioPCMBuffer) -> Void)?
        func set(_ next: SFSpeechAudioBufferRecognitionRequest?) { lock.lock(); request = next; sink = nil; lock.unlock() }
        func set(sink next: ((AVAudioPCMBuffer) -> Void)?) { lock.lock(); sink = next; request = nil; lock.unlock() }
        func append(_ buffer: AVAudioPCMBuffer) { lock.lock(); request?.append(buffer); sink?(buffer); lock.unlock() }
        func end() { lock.lock(); request?.endAudio(); request = nil; sink = nil; lock.unlock() }
    }

    private let engine = AVAudioEngine()
    private let feed = Feed()
    private var recognizer: SFSpeechRecognizer?
    private var task: SFSpeechRecognitionTask?
    /// The speech analyzer's run (macOS 26 and later), ended by stop().
    private var modern: (any DictationRun)?
    private var hints = [String]()
    /// Counts recordings and segments: results of older segments are discarded.
    private var round = 0
    /// Recording or getting ready to: a second start meanwhile does nothing.
    private var starting = false
    private var dictation = DictationText("")
    /// What the recognition wrote into the field last; if the field differs, the user typed.
    private var written = ""
    private var peak: CGFloat = 0
    /// How the older recogniser runs in this recording.
    private var legacyMode = DictationSetup.Legacy.onDevice
    private var lastLevel = Date.distantPast

    /// The start the user asked for last. A stop clears it, so a permission answer that arrives late
    /// (after the user left the chat or the app) cannot switch the microphone on.
    private var wanted: UUID?

    /// Whether the user allowed Apple's servers for dictation (Settings).
    private var serverAllowed = false
    /// Why a recording ended, in the system log (Console, category "dictation"): no words, only the reason.
    static let log = Logger(subsystem: "dev.mochisquad.app", category: "dictation")
    /// The speech analyzer ended on its own before hearing anything: this app run uses the older recogniser instead.
    private var analyzerFailed = false
    /// What dictation itself wrote last: an empty field that dictation wrote is no "sent".
    func wroteItself(_ field: String) -> Bool { listening && field == written }

    func toggle(text: Binding<String>, locale: Locale, vocabulary: [String], serverAllowed: Bool = false) {
        if listening || starting || wanted != nil { stop() } else {
            self.serverAllowed = serverAllowed
            start(text, locale: locale, vocabulary: vocabulary)
        }
    }

    private func start(_ text: Binding<String>, locale: Locale, vocabulary: [String]) {
        issue = nil
        let request = UUID()
        wanted = request
        hints = vocabulary
        // One question after the other: the microphone is asked for only once speech recognition is allowed and the
        // dictation is still wanted.
        SFSpeechRecognizer.requestAuthorization { status in
            Task { @MainActor in
                guard self.wanted == request else { return }
                guard status == .authorized else {
                    self.wanted = nil
                    self.issue = t("Allow Mochi Squad to use speech recognition in System Settings under “Privacy & Security” › “Speech Recognition”.",
                                   "Erlaube Mochi Squad in den Systemeinstellungen unter „Datenschutz & Sicherheit“ › „Spracherkennung“ die Spracherkennung.")
                    self.privacyPane = Self.speechPane
                    return
                }
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    Task { @MainActor in
                        guard self.wanted == request else { return }
                        self.wanted = nil
                        guard granted else {
                            self.issue = t("Allow Mochi Squad to use the microphone in System Settings under “Privacy & Security” › “Microphone”.",
                                           "Erlaube Mochi Squad in den Systemeinstellungen unter „Datenschutz & Sicherheit“ › „Mikrofon“ das Mikrofon.")
                            self.privacyPane = Self.microphonePane
                            return
                        }
                        // Recording starts only in front of the user's eyes.
                        guard NSApp.isActive, !NSApp.isHidden else { return }
                        await self.begin(text, locale: locale)
                    }
                }
            }
        }
    }

    private func begin(_ text: Binding<String>, locale: Locale) async {
        guard !listening, !starting else { return }
        starting = true
        defer { starting = false }
        round += 1
        let current = round
        #if compiler(>=6.2)
        if #available(macOS 26, *), !analyzerFailed, let run = await AnalyzerRun.prepare(locale: locale, hints: hints, note: { [weak self] in self?.note = $0 }) {
            note = nil
            // Stopped while the model was prepared: the prepared analyzer is ended too.
            guard round == current else { run.cancel(); return }
            dictation = DictationText(text.wrappedValue)
            written = text.wrappedValue
            guard startEngine() else { run.cancel(); return }
            modern = run
            feed.set(sink: run.feed)
            listening = true
            Self.log.info("dictation started (analyzer)")
            var heard = false
            let began = Date()
            run.results { [weak self] spoken, final in
                guard let self, self.round == current, self.listening else { return }
                heard = true
                if text.wrappedValue != self.written { self.dictation.edited(text.wrappedValue, restart: false) }
                if final { self.dictation.final(spoken) } else { self.dictation.volatile(spoken) }
                self.write(into: text)
            } ended: { [weak self] in
                guard let self, self.round == current else { return }
                // Ended right away without a word: the analyzer does not work here (a missing or broken language
                // model, for example). Instead of switching the microphone off under the user's finger, the older
                // recogniser takes over at once, for the rest of this app run.
                if !heard, Date().timeIntervalSince(began) < 8 {
                    Self.log.error("analyzer ended without results; switching to the older recogniser")
                    self.analyzerFailed = true
                    self.halt(reason: "analyzer fallback")
                    Task { await self.begin(text, locale: locale) }
                    return
                }
                // An error or the end of the results after a while: the microphone goes off with it.
                self.halt(reason: "analyzer ended")
            }
            return
        }
        #endif
        note = nil
        guard round == current else { return }
        // The language the user speaks; if the Mac does not offer it, the system's language.
        guard let recognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer(), recognizer.isAvailable else {
            issue = t("Speech recognition is not available right now.", "Die Spracherkennung ist gerade nicht verfügbar.")
            return
        }
        // Never to Apple's servers unless the user allowed it: on the Mac, or not at all, with the reason.
        legacyMode = DictationSetup.legacy(supportsOnDevice: recognizer.supportsOnDeviceRecognition, serverAllowed: serverAllowed)
        guard legacyMode != .unavailable else { issue = DictationSetup.onDeviceUnavailable; return }
        self.recognizer = recognizer
        dictation = DictationText(text.wrappedValue)
        written = text.wrappedValue
        guard startEngine() else { return }
        listening = true
        Self.log.info("dictation started (recogniser, \(self.legacyMode == .server ? "server" : "on device", privacy: .public))")
        recognize(into: text)
    }

    /// Microphone on; its audio goes to whatever the feed is set to.
    private func startEngine() -> Bool {
        let input = engine.inputNode, format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else { issue = t("No microphone was found.", "Es wurde kein Mikrofon gefunden."); return false }
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self, feed] buffer, _ in
            feed.append(buffer)
            let level = Self.level(of: buffer)
            Task { @MainActor in self?.push(level) }
        }
        do {
            engine.prepare()
            try engine.start()
            return true
        } catch {
            issue = t("The microphone could not be started.", "Das Mikrofon ließ sich nicht starten.")
            input.removeTap(onBus: 0)
            return false
        }
    }

    private func write(into text: Binding<String>) {
        let joined = dictation.text
        if text.wrappedValue != joined { text.wrappedValue = joined }
        written = text.wrappedValue
    }

    /// Starts a segment of the older recogniser. After a pause in speech the recognition completes it; then the next
    /// begins without interrupting the recording.
    private func recognize(into text: Binding<String>) {
        guard listening, let recognizer else { return }
        round += 1
        let current = round
        task?.cancel()
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        request.contextualStrings = hints
        // On the Mac only unless the user allowed Apple's servers in the settings (see SECURITY.md, Dictation).
        request.requiresOnDeviceRecognition = legacyMode != .server
        feed.set(request)
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let spoken = result?.bestTranscription.formattedString ?? ""
            let final = result?.isFinal == true, failed = error != nil
            Task { @MainActor in
                guard let self, self.round == current else { return }
                // If the user typed in between, their text is the basis for everything that follows. The current
                // segment is then already in the field; a fresh segment delivers only what is new.
                if text.wrappedValue != self.written {
                    self.dictation.edited(text.wrappedValue, restart: true)
                    self.written = text.wrappedValue
                    self.recognize(into: text)
                    return
                }
                if final {
                    self.dictation.final(spoken)
                    self.write(into: text)
                    self.recognize(into: text)
                } else if failed {
                    // A segment ends with an error after a long time (or a short network hiccup). The text is kept;
                    // recording goes on with a new segment, unless this one never heard anything.
                    let heardNothing = self.dictation.live.isEmpty && spoken.isEmpty
                    if !spoken.isEmpty { self.dictation.legacy(spoken) }
                    self.dictation.keepLive()
                    self.write(into: text)
                    if heardNothing {
                        Self.log.error("recogniser segment failed before any word: \(String(describing: error), privacy: .public)")
                        self.halt(reason: "nothing heard")
                    } else { self.recognize(into: text) }
                } else if !spoken.isEmpty {
                    self.dictation.legacy(spoken)
                    self.write(into: text)
                }
            }
        }
    }

    /// Ends the recording, or cancels a start that still waits for permission. The text in the field stays,
    /// later results of the recognition are no longer taken over.
    func stop() { halt(reason: "user or view") }

    /// Ends the recording and notes why in the log.
    func halt(reason: String) {
        if listening { Self.log.info("dictation stopped: \(reason, privacy: .public)") }
        wanted = nil
        round += 1
        note = nil
        guard listening else { return }
        listening = false
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        feed.end()
        task?.cancel()
        task = nil
        modern?.cancel()
        modern = nil
        peak = 0
        levels = [CGFloat](repeating: 0, count: Self.bars)
    }

    /// At most about 16 new bars per second: calm enough for the eye, fast enough for the voice.
    private func push(_ level: CGFloat) {
        guard listening else { return }
        peak = max(peak, level)
        guard Date().timeIntervalSince(lastLevel) >= 0.06 else { return }
        lastLevel = Date()
        levels.removeFirst()
        levels.append(peak * 0.75 + (levels.last ?? 0) * 0.25)
        peak = 0
    }

    /// True if `latest` is not a revision of `previous` but the start of a new stretch of speech.
    ///
    /// Only the words count. The recogniser's times used to decide this too, but partial results carry no times (zero)
    /// and the final one does: every final result then looked like new speech, and the segment was written twice
    /// ("Diktat doppelt", 29 November 2026). A corrected word at the start is no sign of new speech either: only a
    /// longer stretch followed by a beginning that has nothing in common with it counts.
    nonisolated static func startedOver(previous: String, latest: String) -> Bool {
        func words(_ text: String) -> [String] {
            text.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        }
        let before = words(previous), now = words(latest)
        guard before.count >= 3, !now.isEmpty else { return false }
        return now.first != before.first && Set(now.prefix(2)).isDisjoint(with: Set(before.prefix(2)))
    }

    nonisolated static func join(_ before: String, _ spoken: String) -> String {
        before.isEmpty ? spoken : spoken.isEmpty ? before : before + " " + spoken
    }

    /// Loudness of an audio buffer from 0 to 1 (RMS, spread for speech).
    nonisolated static func level(of buffer: AVAudioPCMBuffer) -> CGFloat {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        var sum: Float = 0
        for index in 0..<Int(buffer.frameLength) { sum += samples[index] * samples[index] }
        return scaled(rms: (sum / Float(buffer.frameLength)).squareRoot())
    }

    nonisolated static func scaled(rms: Float) -> CGFloat { CGFloat(min(1, max(0, rms * 14))) }
}

/// A running recognition of the speech analyzer, kept behind a protocol so the class compiles on older systems.
@MainActor protocol DictationRun: AnyObject {
    /// Takes the microphone's audio; called on the audio thread.
    nonisolated var feed: @Sendable (AVAudioPCMBuffer) -> Void { get }
    /// `ended` runs once when the results stop, by an error or because the recogniser finished on its own.
    func results(_ update: @escaping (String, Bool) -> Void, ended: @escaping () -> Void)
    func cancel()
}

#if compiler(>=6.2)
/// macOS 26 and later: Apple's SpeechAnalyzer with a SpeechTranscriber, on the Mac itself. Provisional results show
/// at once and are replaced; finished ones are kept. The language model is downloaded once if it is missing.
@available(macOS 26, *)
@MainActor final class AnalyzerRun: DictationRun {
    private let analyzer: SpeechAnalyzer
    private let transcriber: SpeechTranscriber
    private let input: AsyncStream<AnalyzerInput>.Continuation
    private var reading: Task<Void, Never>?
    nonisolated let feed: @Sendable (AVAudioPCMBuffer) -> Void

    private init(analyzer: SpeechAnalyzer, transcriber: SpeechTranscriber, input: AsyncStream<AnalyzerInput>.Continuation,
                 feed: @escaping @Sendable (AVAudioPCMBuffer) -> Void) {
        self.analyzer = analyzer; self.transcriber = transcriber; self.input = input; self.feed = feed
    }

    /// Nil when the analyzer cannot take this language (or is not there): dictation then uses the older recogniser.
    static func prepare(locale: Locale, hints: [String], note: @escaping (String?) -> Void) async -> AnalyzerRun? {
        let available = SpeechTranscriber.isAvailable
        let supported = available ? await SpeechTranscriber.supportedLocale(equivalentTo: locale) : nil
        guard DictationSetup.engine(analyzerOS: true, analyzerAvailable: available, languageSupported: supported != nil) == .analyzer,
              let supported else { return nil }
        let transcriber = SpeechTranscriber(locale: supported, preset: .progressiveTranscription)
        let status = await AssetInventory.status(forModules: [transcriber])
        if status == .unsupported { return nil }
        if status != .installed {
            let name = supported.localizedString(forLanguageCode: supported.language.languageCode?.identifier ?? "") ?? supported.identifier
            note(t("Loading the speech model for \(name) once …", "Das Sprachmodell für \(name) wird einmalig geladen …"))
            do {
                if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) { try await request.downloadAndInstall() }
            } catch { return nil }
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else { return nil }
        // A bounded queue: if the analyzer falls behind, the oldest audio goes rather than memory filling up.
        let (stream, input) = AsyncStream.makeStream(of: AnalyzerInput.self, bufferingPolicy: .bufferingNewest(256))
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        do {
            // Names of the squad and the app's terms. Whether the transcriber weighs them is up to macOS; it may not.
            if !hints.isEmpty {
                let context = AnalysisContext()
                context.contextualStrings[.general] = hints
                try await analyzer.setContext(context)
            }
            try await analyzer.prepareToAnalyze(in: format)
            try await analyzer.start(inputSequence: stream)
        } catch { return nil }
        let convert = Converter(to: format)
        return AnalyzerRun(analyzer: analyzer, transcriber: transcriber, input: input) { buffer in
            if let converted = convert.run(buffer) { input.yield(AnalyzerInput(buffer: converted)) }
        }
    }

    func results(_ update: @escaping (String, Bool) -> Void, ended: @escaping () -> Void) {
        let transcriber = self.transcriber
        reading = Task { @MainActor in
            do {
                for try await result in transcriber.results {
                    update(String(result.text.characters), result.isFinal)
                }
            } catch {}
            if !Task.isCancelled { ended() }
        }
    }

    func cancel() {
        input.finish()
        reading?.cancel()
        let analyzer = self.analyzer
        Task { await analyzer.cancelAndFinishNow() }
    }

    /// Brings the microphone's audio into the format the analyzer wants.
    private final class Converter: @unchecked Sendable {
        private let format: AVAudioFormat
        private var converter: AVAudioConverter?
        init(to format: AVAudioFormat) { self.format = format }

        func run(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
            if buffer.format == format { return buffer }
            if converter?.inputFormat != buffer.format { converter = AVAudioConverter(from: buffer.format, to: format) }
            guard let converter else { return nil }
            let capacity = AVAudioFrameCount(Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate + 1)
            guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }
            var given = false, error: NSError?
            converter.convert(to: output, error: &error) { _, status in
                if given { status.pointee = .noDataNow; return nil }
                given = true
                status.pointee = .haveData
                return buffer
            }
            return error == nil && output.frameLength > 0 ? output : nil
        }
    }
}
#endif

/// Level display: soft bars that move with the voice.
struct Waveform: View {
    let levels: [CGFloat]
    var body: some View {
        GeometryReader { area in
            HStack(alignment: .center, spacing: 2) {
                ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                    Capsule().fill(Desk.accent).frame(width: 2, height: max(2.5, level * area.size.height))
                }
            }
            .frame(width: area.size.width, height: area.size.height)
            .animation(.linear(duration: 0.07), value: levels)
        }.accessibilityHidden(true)
    }
}

/// Microphone button with level display. The recognised words go straight into `draft`.
struct MicControl: View {
    @Binding var draft: String
    /// The squad whose names the recogniser should expect.
    var project: String? = nil
    /// Conversation (while the whiteboard is open): the microphone stays on and every sentence goes out by itself
    /// after a pause in speech.
    var conversation = false
    /// Asked right before a sentence goes out by itself: is the conversation still on (the whiteboard still open)?
    var conversing: (@MainActor () -> Bool)? = nil
    var send: (() -> Void)? = nil
    /// The chat's own microphone: a desk tap may start and stop it.
    var answersDeskTaps = false
    @StateObject private var speech = SpeechInput()
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        HStack(spacing: 8) {
            if let note = speech.note {
                Text(note).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1).transition(.opacity)
            } else if conversation, speech.listening {
                // In a narrow chat only the sign stays; the words are its help text.
                ViewThatFits(in: .horizontal) {
                    Label(t("Conversation: sends after each pause", "Gespräch: sendet nach jeder Pause"), systemImage: "bubble.left.and.bubble.right")
                        .lineLimit(1).fixedSize()
                    Image(systemName: "bubble.left.and.bubble.right")
                }
                .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.accent)
                .help(t("Conversation: sends after each pause", "Gespräch: sendet nach jeder Pause"))
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
            if speech.listening {
                Waveform(levels: speech.levels).frame(minWidth: 30, maxWidth: CGFloat(SpeechInput.bars) * 4 - 2).frame(height: 24)
                    .transition(.opacity.combined(with: .scale(scale: 0.6, anchor: .trailing)))
            }
            Button(action: toggle) {
                Image(systemName: speech.listening ? "stop.fill" : "mic").font(.system(size: speech.listening ? 11 : 14, weight: .medium))
                    .foregroundStyle(speech.listening ? Color.white : Desk.dim)
                    .frame(width: 32, height: 32).background(speech.listening ? Desk.accent : Desk.card, in: Circle())
                    .overlay { Circle().strokeBorder(speech.listening ? Color.clear : Desk.edge) }.contentShape(Circle())
            }
            .buttonStyle(.press).help(speech.listening ? t("Stop recording", "Aufnahme beenden")
                                      : conversation ? t("Talk: each sentence goes out after a pause, the microphone stays on", "Sprechen: jeder Satz geht nach einer Pause raus, das Mikrofon bleibt an")
                                      : t("Dictate a message", "Nachricht einsprechen"))
            .accessibilityLabel(speech.listening ? t("Stop recording", "Aufnahme beenden") : t("Dictate a message", "Nachricht einsprechen"))
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: speech.listening)
        .popover(isPresented: Binding(get: { speech.issue != nil }, set: { if !$0 { speech.issue = nil } }), arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 10) {
                Text(speech.issue ?? "").font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
                if let pane = speech.privacyPane {
                    Button(t("Open System Settings", "Systemeinstellungen öffnen")) { NSWorkspace.shared.open(pane); speech.issue = nil }
                        .buttonStyle(.pill)
                }
            }
            .frame(width: 280, alignment: .leading).padding(14)
        }
        // When the field is emptied (sent), the recording ends; otherwise the text would come right back. In a
        // conversation it goes on: the recogniser starts afresh from the empty field.
        // Only a field the user emptied (by sending) counts: recognition taking back a provisional word can leave
        // the field empty for a moment, and that used to end the recording under the user's finger.
        .onChange(of: draft) { _, text in if text.isEmpty && !conversation && !speech.wroteItself(text) { speech.halt(reason: "sent") } }
        // Conversation: once the words have stood still for a moment and it is quiet, the sentence goes out.
        // The wait restarts when the conversation ends (the whiteboard gave way to a file), so it never sends then;
        // the sentence stays in the field.
        .task(id: [draft, String(conversation)]) {
            guard conversation, send != nil else { return }
            try? await Task.sleep(for: .seconds(ConversationPause.settle))
            while !Task.isCancelled {
                guard speech.listening, conversation else { return }
                if ConversationPause.ready(draft, levels: speech.levels) {
                    if ConversationPause.mayStillSend(cancelled: Task.isCancelled, conversing: conversing?() ?? true) { send?() }
                    return
                }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        // A desk tap on the zone "Talk to Mochi" works like this button.
        .onReceive(DeskTapCenter.shared.dictateRequest) { _ in if answersDeskTaps { toggle() } }
        .onDisappear { speech.halt(reason: "view gone") }
        // The microphone never stays open when the app is hidden or goes to the background.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in speech.halt(reason: "app in background") }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didHideNotification)) { _ in speech.halt(reason: "app hidden") }
    }
}

extension MicControl {
    fileprivate func toggle() {
        speech.toggle(text: $draft, locale: DictationSetup.locale(settings.value.dictation, interface: settings.language),
                      vocabulary: DictationSetup.vocabulary(agents: agents.agents, project: project, squads: settings.value.projects,
                                                            coordinator: settings.value.coordinatorName),
                      serverAllowed: settings.value.serverDictation == true)
    }
}

/// When a spoken sentence is finished in a conversation: words in the field, and the last moments were quiet.
enum ConversationPause {
    /// How long the words must stand still.
    static let settle: Double = 1.5
    /// The newest bars (about half a second) under this level count as quiet.
    static let quiet: CGFloat = 0.12

    /// The last look before a sentence goes out by itself: the wait was not called off and the whiteboard is still
    /// the one open beside the chat.
    static func mayStillSend(cancelled: Bool, conversing: Bool) -> Bool { !cancelled && conversing }

    static func ready(_ draft: String, levels: [CGFloat]) -> Bool {
        let words = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard words.count >= 2 else { return false }
        return levels.suffix(8).allSatisfy { $0 < quiet }
    }
}
