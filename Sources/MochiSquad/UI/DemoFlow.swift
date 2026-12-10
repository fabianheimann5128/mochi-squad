import AppKit
import SwiftUI

/// "Show me": the user shows an agent a task once, the agent writes it down as a skill. This drives the steps:
/// ready (the start card), recording (the watching Mochi at the screen edge), preview (every picture before anything
/// leaves), waiting (the agent reads), and the card with the skill in the chat.
@MainActor final class DemoCenter: ObservableObject {
    static let shared = DemoCenter()

    enum Phase: Equatable { case idle, ready(UUID), recording(UUID), preview(UUID) }
    @Published private(set) var phase = Phase.idle
    @Published var recorder: DemoRecorder?
    /// Why the start did not work (a permission missing), shown on the start card.
    @Published var problem: String?
    /// Talk while showing: dictation runs along and its sentences go with the steps.
    @Published var narrate = UserDefaults.standard.bool(forKey: "demoNarrate") { didSet { UserDefaults.standard.set(narrate, forKey: "demoNarrate") } }
    /// Keep the raw pictures after the skill is written (off: they are deleted).
    @Published var keepPictures = UserDefaults.standard.bool(forKey: "demoKeepPictures") { didSet { UserDefaults.standard.set(keepPictures, forKey: "demoKeepPictures") } }
    /// The first "Show me" explains what is recorded; afterwards the card is short.
    @Published var explained = UserDefaults.standard.bool(forKey: "demoExplained") { didSet { UserDefaults.standard.set(explained, forKey: "demoExplained") } }

    /// A recording handed to an agent, until its skill comes back. On disk, so a quit or a crash in between neither
    /// leaves the copies in the squad behind nor loses the answer.
    struct Pending: Codable, Equatable {
        let agent: UUID
        let project: URL
        let staged: [String]
        let recording: URL
        let since: Date
        let steps: Int
        let pictures: Int
        /// The message as it went to the agent, to send it again if the agent did not get going.
        var message: String = ""
        /// The agent answered, but without a skill the app could read.
        var unreadable = false
    }
    @Published var pending = [UUID: Pending]() { didSet { if pending != oldValue { storePending() } } }

    /// The skill an agent wrote, as a card in its chat.
    struct Proposal: Equatable, Identifiable {
        var id: String { skill.id }
        let agent: UUID
        var skill: Skill
        var text: String
        var trialAsked = false
        /// When the trial run was asked for; its answer comes after.
        var trialSent: Date?
        var trial: DemoBrief.Trial?
        /// The user asked for a corrected skill ("Not quite", a point to change) at this moment: the first skill the
        /// agent writes after it comes back as a draft. Without such a request no answer changes the skill.
        var revision: Date?
        /// A changed version the agent sent on request: the learned skill stays as it is until the user takes it.
        var draft: Draft?
        /// The session the trial run started (with approvals the client enforces); it ends once the run is over.
        var trialSession: UUID?
    }

    /// A changed skill waiting for the user's yes.
    struct Draft: Equatable {
        let text: String
        let name: String
        let description: String
    }
    @Published var proposals = [UUID: Proposal]()

    let speech = SpeechInput()
    /// What dictation heard so far in this recording; kept across a pause, so "Go on" continues it.
    var heard = ""
    /// How dictation was started for this recording, to start it again after a pause; nil when it is off.
    struct Dictation { let locale: Locale; let vocabulary: [String]; let serverAllowed: Bool }
    var dictation: Dictation?
    /// Starts dictation into the text (the microphone; replaced in tests).
    var dictate: ((Binding<String>, Dictation) -> Void)?
    private var owner: Agent?
    private var project: URL?
    /// Answers already used (by time and text), so an answer read again later never counts twice.
    private var used = Set<String>()
    private let store: URL
    private let demos: URL
    /// Hand-overs on their way into a squad, written down before anything is created there (DemoHandOff.Entry).
    private let journal: URL
    /// Private scratch folder in the app data (0700) where a hand-over's text is written before it is copied.
    let staging: URL
    /// Whether the last write of `pending` reached the disk.
    private var pendingStored = true

    /// `journal` and `staging` lie next to `store` and `demos` unless given: a test's own folders stay its own.
    init(store: URL = AppPaths.file("demo-pending.json"), demos: URL = AppPaths.folder("demos"), journal: URL? = nil, staging: URL? = nil) {
        self.store = store
        self.demos = demos
        self.journal = journal ?? store.deletingLastPathComponent().appendingPathComponent("demo-handoffs.json")
        self.staging = staging ?? demos.deletingLastPathComponent().appendingPathComponent("demo-staging", isDirectory: true)
        pending = Dictionary((JSONFile.load([Pending].self, from: store) ?? []).map { ($0.agent, $0) }, uniquingKeysWith: { a, _ in a })
        tidy()
    }

    /// At launch: a recording that was neither sent nor kept (the app quit or crashed while recording or before the
    /// preview was answered) is deleted; a hand-off older than a day is given up, with its copies in the squad; a
    /// hand-over that was interrupted before it was stored leaves nothing in the squad; old scratch folders go.
    private func tidy(now: Date = Date()) {
        for (agent, waiting) in pending where now.timeIntervalSince(waiting.since) > 86_400 {
            DemoHandOff.clear(staged: waiting.staged, project: waiting.project, recording: waiting.recording, keep: keepPictures)
            pending[agent] = nil
        }
        let kept = Set(pending.values.map { $0.recording.standardizedFileURL.path })
        for folder in (try? FileManager.default.contentsOfDirectory(at: demos, includingPropertiesForKeys: nil)) ?? []
        where !kept.contains(folder.standardizedFileURL.path) && !keepPictures {
            try? FileManager.default.removeItem(at: folder)
        }
        // Nothing hands over while the app starts: every hand-over in the journal that no stored one holds was cut off.
        for entry in registered() where !pending.values.contains(where: { held($0, entry) }) {
            DemoHandOff.removeFolder(entry.folder, in: entry.project)
        }
        try? FileManager.default.removeItem(at: journal)
        for folder in (try? FileManager.default.contentsOfDirectory(at: staging, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [] {
            let changed = (try? folder.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            if now.timeIntervalSince(changed) > 60 { try? FileManager.default.removeItem(at: folder) }
        }
    }

    private func held(_ waiting: Pending, _ entry: DemoHandOff.Entry) -> Bool {
        waiting.project.standardizedFileURL == entry.project.standardizedFileURL && waiting.staged.contains { $0.hasPrefix(entry.folder + "/") }
    }

    private func registered() -> [DemoHandOff.Entry] { JSONFile.load([DemoHandOff.Entry].self, from: journal) ?? [] }

    /// Written down before the hand-over creates anything in the squad; if this fails, nothing is created.
    private func register(_ entry: DemoHandOff.Entry) throws {
        try JSONFile.save(registered().filter { $0.id != entry.id } + [entry], to: journal)
    }

    private func unregister(_ id: UUID) {
        let rest = registered().filter { $0.id != id }
        if rest.isEmpty { try? FileManager.default.removeItem(at: journal) } else { try? JSONFile.save(rest, to: journal) }
    }

    private func storePending() {
        let list = Array(pending.values)
        if list.isEmpty { try? FileManager.default.removeItem(at: store); pendingStored = true; return }
        do { try JSONFile.save(list, to: store); pendingStored = true } catch { pendingStored = false }
    }

    // MARK: Recording

    func request(_ agent: Agent) {
        guard phase == .idle else { return }
        problem = nil
        phase = .ready(agent.id)
    }

    /// Whether "Show me" can start for this agent now: not while a recording is open or the agent still reads one.
    func canStart(_ agent: UUID) -> Bool { phase == .idle && pending[agent] == nil }

    func dismissStart() { if case .ready = phase { phase = .idle } }

    /// The eye or the spoken cue: with the permissions there, no window first, the watching starts at once (the capsule
    /// says the rest). The start card appears only while macOS still has to ask for them.
    func begin(_ agent: Agent, settings: SettingsStore, agents: AgentStore) {
        request(agent)
        guard DemoPermissions.ready else { return }
        start(agent, locale: DictationSetup.locale(settings.value.dictation, interface: settings.language),
              vocabulary: DictationSetup.vocabulary(agents: agents.agents, project: agent.project, squads: settings.value.projects,
                                                    coordinator: settings.value.coordinatorName),
              serverAllowed: settings.value.serverDictation == true)
    }

    /// From the start card: permissions first (macOS asks once), then the recording begins.
    func start(_ agent: Agent, locale: Locale, vocabulary: [String], serverAllowed: Bool) {
        guard case .ready(let id) = phase, id == agent.id else { return }
        guard DemoPermissions.ready else {
            DemoPermissions.ask()
            problem = DemoPermissions.screen
                ? t("Mochi Squad needs “Accessibility” to see what you click. Allow it in System Settings, then press Start again.",
                    "Mochi Squad braucht „Bedienungshilfen“, um zu sehen, was du anklickst. Erlaube es in den Systemeinstellungen und drück dann nochmal auf Start.")
                : t("Mochi Squad needs “Screen Recording” to take pictures of the window you work in. Allow it in System Settings; macOS may ask you to reopen the app.",
                    "Mochi Squad braucht „Bildschirmaufnahme“, um Bilder vom Fenster zu machen, in dem du arbeitest. Erlaube es in den Systemeinstellungen; macOS bittet dich eventuell, die App neu zu öffnen.")
            return
        }
        do {
            let session = try DemoSession(agent: agent.id, root: demos)
            let folder = URL(fileURLWithPath: agent.project, isDirectory: true)
            let recorder = DemoRecorder(session: session, project: folder)
            self.recorder = recorder
            owner = agent
            project = folder
            explained = true
            phase = .recording(agent.id)
            DemoOverlay.shared.show(center: self, agent: agent)
            heard = ""
            dictation = nil
            if narrate {
                dictation = Dictation(locale: locale, vocabulary: vocabulary, serverAllowed: serverAllowed)
                listen()
            }
            recorder.start()
            // The task happens in other apps: Mochi Squad steps aside, the watching Mochi stays. Dictation starts only
            // while the app is in front, so it steps aside once the microphone is on (or could not start).
            Task { @MainActor in
                for _ in 0..<40 where self.narrate && !self.speech.listening && self.speech.issue == nil { try? await Task.sleep(for: .milliseconds(100)) }
                guard case .recording = self.phase else { return }
                // The app's own windows go to the Dock (the main window is not "main" any more once another app is in
                // front); the watching Mochi is a panel and stays.
                self.stepAside()
                NSApp.deactivate()
            }
        } catch {
            problem = error.localizedDescription
        }
    }

    /// Pause stops the clock and the pictures, and the microphone too: nothing said in a pause is heard. "Go on"
    /// starts dictation again where it was: what was heard before the pause stays, the new words follow it.
    func togglePause() {
        guard let session = recorder?.session else { return }
        if session.state == .paused {
            session.resume()
            if dictation != nil, session.state == .recording { listen() }
        } else {
            session.pause()
            speech.stop()
        }
        objectWillChange.send()
    }

    /// Dictation into this recording's text: what is heard goes to the watcher with the time it was said.
    private func listen() {
        guard let dictation else { return }
        let text = Binding(get: { [weak self] in self?.heard ?? "" }, set: { [weak self] text in
            self?.heard = text
            self?.recorder?.heard(text)
        })
        if let dictate { dictate(text, dictation); return }
        guard !speech.listening else { return }
        // Dictation starts only while the app is in front: after a pause it comes forward for a moment (its windows
        // stay in the Dock) and steps aside again once the microphone is on, as at the start.
        let away = !NSApp.isActive
        if away { NSApp.activate(ignoringOtherApps: true) }
        speech.toggle(text: text, locale: dictation.locale, vocabulary: dictation.vocabulary, serverAllowed: dictation.serverAllowed)
        guard away else { return }
        Task { @MainActor in
            for _ in 0..<40 where !self.speech.listening && self.speech.issue == nil { try? await Task.sleep(for: .milliseconds(100)) }
            guard case .recording = self.phase else { return }
            NSApp.deactivate()
        }
    }

    /// "Done": the watching ends and the pictures are shown before anything leaves the Mac.
    func finish() {
        guard case .recording(let id) = phase, let recorder, !finishing else { return }
        finishing = true
        Task { @MainActor in
            await recorder.closing()
            self.finishing = false
            self.wrapUp(id, recorder)
        }
    }

    private var finishing = false

    private func wrapUp(_ id: UUID, _ recorder: DemoRecorder) {
        guard case .recording = phase else { return }
        dictation = nil
        speech.stop()
        recorder.stop()
        recorder.session.finish()
        DemoOverlay.shared.hide()
        phase = .preview(id)
        // The review is part of the agent's chat (no window of its own): that chat comes to the front.
        AppState.shared.navigation.selection = .agent(id)
        comeBack()
    }

    /// Ends without keeping anything.
    func cancel() {
        dictation = nil
        speech.stop()
        recorder?.stop()
        recorder?.session.cancel()
        recorder = nil
        DemoOverlay.shared.hide()
        phase = .idle
        comeBack()
    }

    private var aside = [NSWindow]()

    private func stepAside() {
        aside = NSApp.windows.filter { $0.isVisible && !($0 is NSPanel) && $0.styleMask.contains(.titled) && !$0.isMiniaturized }
        aside.forEach { $0.miniaturize(nil) }
    }

    private func comeBack() {
        NSApp.activate(ignoringOtherApps: true)
        aside.forEach { $0.deminiaturize(nil) }
        aside = []
    }

    // MARK: To the agent and back

    /// Sends the recording to the agent, which answers with its summary and the skill.
    /// The pictures go into the squad only now, into a folder of the hand-over's own that is written down first: a
    /// failure clears it at once, a quit or a crash before the hand-over is stored clears it at the next launch.
    func send(manager: SessionManager, owner name: String) {
        guard case .preview(let id) = phase, let recorder, let agent = owner, agent.id == id, let project else { return }
        let hand = { (message: String) -> String? in
            if case .failed(let reason) = manager.hand(message, to: agent) { return reason }
            return nil
        }
        handOver(recorder.session, agent: agent.id, project: project, owner: name, hand: hand)
    }

    /// The hand-over itself, with the sending passed in (tests pass their own).
    func handOver(_ session: DemoSession, agent: UUID, project: URL, owner name: String, hand: (String) -> String?) {
        let id = UUID()
        var entry: DemoHandOff.Entry?
        do {
            let staged = try DemoHandOff.stage(session, project: project, owner: name, id: id, scratch: staging) { made in
                try register(made)
                entry = made
            }
            let message = DemoBrief.message(session.log, owner: name, files: staged, language: L10n.language)
            if let reason = hand(message) {
                DemoHandOff.clear(staged: staged, project: project, recording: nil, keep: true)
                unregister(id)
                problem = reason
                return
            }
            pending[agent] = Pending(agent: agent, project: project, staged: staged, recording: session.folder, since: Date(),
                                     steps: session.log.steps, pictures: session.log.shots.count, message: message)
            // Only once the hand-over is on disk does the journal let go of it (otherwise the next launch clears it).
            if pendingStored { unregister(id) }
            self.recorder = nil
            phase = .idle
        } catch {
            if let entry {
                DemoHandOff.removeFolder(entry.folder, in: project)
                unregister(entry.id)
            }
            problem = error.localizedDescription
        }
    }

    /// The agent did not get going (its program waited at a screen, the session ended): the same recording once more.
    func resend(_ agent: Agent, manager: SessionManager) {
        guard var waiting = pending[agent.id], !waiting.message.isEmpty else { return }
        if case .failed(let reason) = manager.hand(waiting.message, to: agent) { problem = reason; return }
        waiting = Pending(agent: waiting.agent, project: waiting.project, staged: waiting.staged, recording: waiting.recording, since: Date(),
                          steps: waiting.steps, pictures: waiting.pictures, message: waiting.message)
        pending[agent.id] = waiting
    }

    /// Answers of the agent, each bound to the request it answers and counted once:
    /// - a skill written after the hand-over of a recording becomes the card and a new skill of this agent;
    /// - a skill written after the user asked for a correction becomes a draft on the card: the learned skill changes
    ///   only when the user takes it;
    /// - the end of a trial run becomes its result.
    /// A skill in any other answer (a later chat, a trial run) changes nothing. Each request takes one skill only.
    func consider(_ answer: String, written: Date?, agent: UUID, skills: SkillStore) {
        let key = "\(written?.timeIntervalSince1970 ?? 0)|\(answer.hashValue)"
        guard !used.contains(key) else { return }
        // The end of a trial run: worked, or where it got stuck.
        if var proposal = proposals[agent], let sent = proposal.trialSent, let result = DemoBrief.trial(in: answer),
           let written, written >= sent.addingTimeInterval(-5) {
            used.insert(key)
            proposal.trial = result
            proposals[agent] = proposal
        }
        guard answer.contains("```" + DemoBrief.fence) else { return }
        if let waiting = pending[agent] {
            // The hand-over: one skill, written after it.
            guard written.map({ $0 >= waiting.since.addingTimeInterval(-5) }) ?? true else { return }
            used.insert(key)
            guard let found = DemoBrief.skill(in: answer) else {
                // A block the app cannot read: said on the card, with the way to ask again.
                var unreadable = waiting
                unreadable.unreadable = true
                pending[agent] = unreadable
                return
            }
            do {
                // Always a skill of its own: a new "Show me" never replaces what an earlier one taught.
                let skill = try skills.adoptDemonstrated(found.text, agent: agent)
                proposals[agent] = Proposal(agent: agent, skill: skill, text: found.text)
                DemoHandOff.clear(staged: waiting.staged, project: waiting.project, recording: waiting.recording, keep: keepPictures)
                pending[agent] = nil
            } catch {
                problem = error.localizedDescription
            }
            return
        }
        // A correction the user asked for: one draft, written after the request.
        guard var proposal = proposals[agent], let asked = proposal.revision, let written, written >= asked.addingTimeInterval(-5) else { return }
        used.insert(key)
        guard let found = DemoBrief.skill(in: answer) else { return }
        proposal.revision = nil
        proposal.draft = Draft(text: found.text, name: found.name, description: found.description)
        proposals[agent] = proposal
    }

    /// "Use the new version": the draft becomes the learned skill (the same skill, changed); an earlier trial run tried
    /// the old way and counts no more.
    func acceptDraft(_ agent: UUID, skills: SkillStore) {
        guard var proposal = proposals[agent], let draft = proposal.draft else { return }
        do {
            let skill = try skills.adoptDemonstrated(draft.text, agent: agent, replacing: proposal.skill)
            proposal.skill = skill
            proposal.text = draft.text
            proposal.draft = nil
            proposal.trial = nil
            proposal.trialSent = nil
            proposal.trialAsked = false
            proposals[agent] = proposal
        } catch {
            problem = error.localizedDescription
        }
    }

    /// "Keep the current one": the draft goes, the learned skill stays as it was.
    func declineDraft(_ agent: UUID) { proposals[agent]?.draft = nil }

    /// Stops waiting for the agent's skill; the copies in the squad and (unless kept) the recording go.
    func abandon(_ agent: UUID) {
        guard let waiting = pending[agent] else { return }
        DemoHandOff.clear(staged: waiting.staged, project: waiting.project, recording: waiting.recording, keep: keepPictures)
        pending[agent] = nil
    }

    func dismiss(_ agent: UUID) { proposals[agent] = nil }

    /// "Discard": the learned skill is removed and the card goes.
    func discard(_ agent: UUID, skills: SkillStore) {
        if let proposal = proposals[agent], let skill = skills.skills.first(where: { $0.id == proposal.skill.id }) { skills.remove(skill) }
        proposals[agent] = nil
    }

    /// "Do it once, I'll watch": the trial run starts in a session of its own whose approvals the client enforces
    /// (scripts/launcher.py, TRIAL_MARK): it asks before every change, command and sending action, whatever rights the
    /// agent has otherwise. A running session of the agent hands over to it; once the run is over, it ends, and the
    /// next message starts the agent with its usual rights again.
    func tryOnce(_ agent: Agent, manager: SessionManager) {
        guard var proposal = proposals[agent.id] else { return }
        let owner = AppState.shared.settings.value.owner
        let cue = DemoBrief.trialCue(skill: proposal.skill.name, owner: owner)
        let session: AgentSession
        if let live = manager.liveSession(for: agent.id), live.task.contains(DemoBrief.trialGuard) {
            // Already a trial session: it takes the next run as it is.
            guard live.send(cue) else { problem = t("The trial run could not be started.", "Der Probelauf ließ sich nicht starten."); return }
            session = live
        } else {
            if let live = manager.liveSession(for: agent.id) { manager.close(live, keepWaiting: true) }
            do { session = try manager.launch(agent, task: cue, parentChat: manager.resumableChat(for: agent)) } catch {
                problem = error.localizedDescription
                return
            }
        }
        proposal.trialAsked = true
        proposal.trialSent = Date()
        proposal.trial = nil
        proposal.trialSession = session.id
        proposals[agent.id] = proposal
    }

    /// The trial run is over: its session (with the trial's approvals) ends.
    func endTrial(_ agent: UUID, manager: SessionManager) {
        guard let id = proposals[agent]?.trialSession else { return }
        proposals[agent]?.trialSession = nil
        if let session = manager.sessions.first(where: { $0.id == id }), session.isRunning { manager.close(session, keepWaiting: true) }
    }

    /// "From now on, regularly": the routine form of this agent opens with the task filled in; only after a trial
    /// run that worked.
    func makeRoutine(_ agent: Agent, nav: Navigation) {
        guard let proposal = proposals[agent.id], proposal.trial == .passed else { return }
        let routine = DemoBrief.routine(skill: proposal.skill.name, text: proposal.text)
        nav.routineDraft = RoutineDraft(agent: agent.id, task: routine.task, note: routine.note)
    }

    /// One step changed or taken out: written into the skill at once (from the skill as it is on disk now, so a
    /// rename meanwhile stays). An earlier trial run tried the old way and counts no more.
    func editStep(_ agent: UUID, index: Int, to text: String?, skills: SkillStore) {
        guard var proposal = proposals[agent] else { return }
        let base = skills.text(of: proposal.skill) ?? proposal.text
        let changed = DemoBrief.replacingStep(index, with: text, in: base)
        guard changed != base, let skill = skills.rewrite(proposal.skill, text: changed) else { return }
        proposal.text = changed
        proposal.skill = skill
        proposal.trial = nil
        proposal.trialSent = nil
        proposals[agent] = proposal
    }

    /// "Not quite", or a point to change: the user says it in the chat; the agent's corrected skill replaces this one.
    func correct(_ agent: Agent, nav: Navigation, about point: String? = nil) {
        guard var proposal = proposals[agent.id] else { return }
        proposal.revision = Date()
        proposals[agent.id] = proposal
        let text = point.map { t("Please change “\($0)” in the skill like this, then send me the corrected skill again: ",
                                 "Ändere im Skill bitte „\($0)“ so, und schick mir dann den korrigierten Skill nochmal: ") }
            ?? t("Not quite. Please change this, then send me the corrected skill again: ",
                 "Stimmt nicht ganz. Bitte änder Folgendes und schick mir den korrigierten Skill nochmal: ")
        nav.forwardDraft = ForwardDraft(agent: agent.id, text: text)
    }

    /// A message in the chat that only asks to show something ("I'll show you", "watch me"): the start card instead.
    /// Longer messages that merely contain such words go to the agent as written.
    nonisolated static func isCue(_ text: String) -> Bool {
        let bare = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .trimmingCharacters(in: CharacterSet(charactersIn: ".!?:… "))
        guard !bare.isEmpty, bare.count <= 40 else { return false }
        let patterns = [#"^(ok(ay)?,? )?ich zeig(e)? (es )?dir( das| es)?( mal| einmal)?( wie)?$"#, #"^(dann )?zeig(e)? ich (es )?dir( das)?( mal)?$"#,
                        #"^schau mir (mal )?zu$"#, #"^(ok(ay)?,? )?watch me$"#, #"^(ok(ay)?,? )?let me show you( how)?$"#,
                        #"^(ok(ay)?,? )?i('ll| will) show you( how)?$"#]
        return patterns.contains { bare.range(of: $0, options: .regularExpression) != nil }
    }
}

// MARK: - The watching Mochi

/// A slim glass capsule at the top of the screen while recording, like a live activity: the agent's Mochi with a
/// recording ring, the steps counted, the latest step, and Pause, Cancel and Done. It floats above other apps without
/// taking the keyboard, on every Space, and can be dragged aside.
@MainActor final class DemoOverlay {
    static let shared = DemoOverlay()
    private var panel: NSPanel?
    static let size = CGSize(width: 480, height: 64)

    func show(center: DemoCenter, agent: Agent) {
        hide()
        let size = Self.size
        let panel = NSPanel(contentRect: CGRect(origin: .zero, size: size), styleMask: [.nonactivatingPanel, .borderless],
                            backing: .buffered, defer: false)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.becomesKeyOnlyIfNeeded = true
        // Real glass behind the capsule: what is under it shows through, blurred, as in the system's own overlays.
        let glass = NSVisualEffectView(frame: CGRect(origin: .zero, size: size))
        glass.material = .hudWindow
        glass.blendingMode = .behindWindow
        glass.state = .active
        glass.appearance = NSAppearance(named: .darkAqua)
        glass.wantsLayer = true
        glass.layer?.cornerRadius = size.height / 2
        glass.layer?.masksToBounds = true
        let host = NSHostingView(rootView: DemoWatcher(center: center, agent: agent).preferredColorScheme(.dark))
        host.frame = glass.bounds
        host.autoresizingMask = [.width, .height]
        glass.addSubview(host)
        panel.contentView = glass
        // At the bottom of the screen the user works on (where the pointer is), above the Dock: at the top it covered
        // the toolbars of the windows the task happens in.
        let pointer = NSEvent.mouseLocation
        if let screen = (NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main)?.visibleFrame {
            panel.setFrameOrigin(CGPoint(x: screen.midX - size.width / 2, y: screen.minY + 18))
        }
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.25
            panel.animator().alphaValue = 1
        }
        self.panel = panel
    }

    func hide() {
        guard let panel else { return }
        self.panel = nil
        panel.orderOut(nil)
    }
}

struct DemoWatcher: View {
    @ObservedObject var center: DemoCenter
    let agent: Agent
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        if let recorder = center.recorder { Content(center: center, recorder: recorder, session: recorder.session, agent: agent, still: still) }
    }

    private struct Content: View {
        @ObservedObject var center: DemoCenter
        @ObservedObject var recorder: DemoRecorder
        @ObservedObject var session: DemoSession
        let agent: Agent
        let still: Bool
        @State private var hop = false
        @State private var pulse = false

        private var paused: Bool { session.state == .paused }

        var body: some View {
            HStack(spacing: 12) {
                mochi
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(paused ? t("Paused", "Pausiert") : t("\(agent.name) is watching", "\(agent.name) schaut zu"))
                            .font(.system(size: 13, weight: .semibold)).lineLimit(1).fixedSize()
                        Text("·").foregroundStyle(Desk.faint)
                        Text(DemoWords.steps(session.log.steps))
                            .font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim).monospacedDigit()
                            .contentTransition(still ? .identity : .numericText())
                        if center.speech.listening {
                            Image(systemName: "waveform").font(.system(size: 11, weight: .semibold)).foregroundStyle(Desk.accent)
                                .accessibilityLabel(t("listening", "hört zu"))
                        }
                    }
                    Text(note).font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(1)
                        .id(note).transition(still ? .opacity : .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                }
                .animation(still ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: note)
                .animation(still ? nil : .snappy, value: session.log.steps)
                Spacer(minLength: 6)
                round(paused ? "play.fill" : "pause.fill", paused ? t("Go on", "Weiter") : t("Pause", "Pause")) { center.togglePause() }
                round("xmark", t("Cancel and delete", "Abbrechen und löschen")) { center.cancel() }
                Button { center.finish() } label: {
                    Text(t("Done", "Fertig")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.onPrimary)
                        .padding(.horizontal, 16).frame(height: 34).background(Desk.primary, in: Capsule())
                }
                .buttonStyle(.press).keyboardShortcut(.defaultAction)
            }
            .padding(.leading, 12).padding(.trailing, 14)
            .frame(width: DemoOverlay.size.width, height: DemoOverlay.size.height)
            .overlay { Capsule().strokeBorder(Color.white.opacity(0.12)) }
            .onChange(of: recorder.beat) { _, _ in
                guard !still else { return }
                withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { hop = true }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.18)) { hop = false }
            }
            .onAppear { if !still { withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { pulse = true } } }
            .onChange(of: session.state) { _, state in if case .full = state { center.finish() } }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(t("Recording for \(agent.name)", "Aufnahme für \(agent.name)"))
        }

        /// The latest step, or a warning shortly before the time is up.
        private var note: String {
            if session.remaining < DemoLimits.warning { return t("About a minute left", "Noch etwa eine Minute") }
            if paused { return t("Nothing is recorded while paused.", "Solange pausiert ist, wird nichts aufgenommen.") }
            // Before the first step: what happens and what never does, instead of a window before the start.
            return recorder.latest ?? t("Do it as always; passwords stay private.", "Mach es wie immer; Passwörter bleiben privat.")
        }

        /// The Mochi in a recording ring that breathes; it leans towards the pointer and hops at each step.
        private var mochi: some View {
            TimelineView(.periodic(from: .now, by: still ? 3600 : 1.0 / 8)) { _ in
                let lean = still ? .zero : Self.lean()
                ZStack {
                    Circle().strokeBorder(paused ? Desk.faint.opacity(0.5) : Color.red.opacity(pulse ? 0.95 : 0.45), lineWidth: 2)
                    MochiAvatar(key: agent.avatar, size: 34, round: true)
                        .rotationEffect(.degrees(lean.width * 6))
                        .offset(x: lean.width * 2, y: lean.height * 1.5 + (hop ? -3 : 0))
                        .scaleEffect(hop ? 1.08 : 1)
                }
                .frame(width: 42, height: 42)
            }
            .accessibilityHidden(true)
        }

        private func round(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
            Button(action: action) {
                Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundStyle(Desk.text)
                    .frame(width: 34, height: 34).background(Color.white.opacity(0.10), in: Circle())
                    .overlay { Circle().strokeBorder(Color.white.opacity(0.08)) }.contentShape(Circle())
            }
            .buttonStyle(.press).help(label).accessibilityLabel(label)
        }

        /// Where the pointer is, from the capsule's point of view, as -1…1 in each direction.
        static func lean() -> CGSize {
            let mouse = NSEvent.mouseLocation
            guard let screen = NSScreen.main?.frame else { return .zero }
            let anchor = CGPoint(x: screen.midX - 200, y: screen.minY + 50)
            let dx = (mouse.x - anchor.x) / max(screen.width, 1), dy = (anchor.y - mouse.y) / max(screen.height, 1)
            return CGSize(width: max(-1, min(1, dx * 2)), height: max(-1, min(1, dy * 2)))
        }
    }
}

// MARK: - Shared look

/// The surface of the "Show me" dialogs and cards: the dialog colour with a soft glow of the agent's own colour at the
/// top, a hairline edge and a deep, quiet shadow.
private struct DemoSurface: ViewModifier {
    let tint: Color
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Desk.dialog)
                    RadialGradient(colors: [tint.opacity(0.16), .clear], center: .top, startRadius: 0, endRadius: 320)
                        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                }
            }
            .overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.white.opacity(0.08)) }
    }
}

private extension View {
    func demoSurface(_ tint: Color, radius: CGFloat = 22) -> some View { modifier(DemoSurface(tint: tint, radius: radius)) }
}

/// The colour a "Show me" surface glows in: the Mochi's own, or the app's blue for a white or grey Mochi (a grey glow
/// would only look dull).
enum DemoTint {
    static func of(_ key: String) -> Color {
        let color = MochiLook(key: key).color
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return Desk.accent }
        return rgb.saturationComponent < 0.2 ? Desk.accent : color
    }
}

/// A Mochi with a soft glow in its own colour: the glow follows the tile's own shape, so there is no second frame
/// around it.
private struct HaloMochi: View {
    let key: String
    var size: CGFloat = 64
    var body: some View {
        MochiAvatar(key: key, size: size)
            .shadow(color: DemoTint.of(key).opacity(0.55), radius: size * 0.32)
            .shadow(color: .black.opacity(0.35), radius: size * 0.08, y: size * 0.04)
            .frame(width: size * 1.2, height: size * 1.2)
            .accessibilityHidden(true)
    }
}

/// A small fact in a capsule ("13 steps").
private struct FactChip: View {
    let icon: String
    let text: String
    var tint = Desk.dim
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 10.5, weight: .semibold))
            Text(text).font(.system(size: 12, weight: .medium)).monospacedDigit()
        }
        .foregroundStyle(tint).padding(.horizontal, 10).frame(height: 26)
        .background(Color.white.opacity(0.06), in: Capsule())
    }
}

// MARK: - Cards and sheets

/// Before recording: what is recorded, where it goes, what never is; the permissions; talk along or not.
struct DemoStartSheet: View {
    @ObservedObject var center: DemoCenter
    let agent: Agent
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore

    private var tint: Color { DemoTint.of(agent.avatar) }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                HaloMochi(key: agent.avatar, size: 64)
                Text(t("Show \(agent.name) how you do it", "Zeig \(agent.name), wie du es machst")).font(.system(size: 21, weight: .semibold))
                    .multilineTextAlignment(.center)
                Text(t("Do the task once, as you always do. \(agent.name) watches and can do it alone afterwards.",
                       "Mach die Aufgabe einmal so wie immer. \(agent.name) schaut zu und kann sie danach allein."))
                    .font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 28).padding(.horizontal, 32)
            VStack(alignment: .leading, spacing: 12) {
                if !center.explained || !DemoPermissions.ready {
                    VStack(alignment: .leading, spacing: 14) {
                        promise("camera.viewfinder", t("Pictures of your steps", "Bilder deiner Schritte"),
                                t("At each step a picture of the window you work in, what you click and type, and new files. No video, no key strokes.",
                                  "Bei jedem Schritt ein Bild vom Fenster, in dem du arbeitest, was du anklickst und einträgst, und neue Dateien. Kein Video, keine Tastenanschläge."))
                        promise("lock.fill", t("Never your passwords", "Nie deine Passwörter"),
                                t("Password fields, password apps, the keychain and Mochi Squad itself stay out. So does anything that looks like a key.",
                                  "Passwortfelder, Passwort-Apps, der Schlüsselbund und Mochi Squad selbst bleiben draußen. Ebenso alles, was wie ein Schlüssel aussieht."))
                        promise("eye", t("You decide what goes", "Du entscheidest, was mitgeht"),
                                t("You see every picture before it goes to \(agent.name)'s AI (\(agent.provider == .codex ? "OpenAI" : "Anthropic")), like an attachment. Afterwards the pictures are deleted.",
                                  "Du siehst jedes Bild, bevor es an die KI von \(agent.name) geht (\(agent.provider == .codex ? "OpenAI" : "Anthropic")), wie ein Anhang. Danach werden die Bilder gelöscht."))
                    }
                }
                if !DemoPermissions.ready {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(t("macOS asks once for two permissions", "macOS fragt einmal nach zwei Erlaubnissen")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.dim)
                        permission(t("Screen Recording", "Bildschirmaufnahme"), granted: DemoPermissions.screen, screen: true)
                        permission(t("Accessibility", "Bedienungshilfen"), granted: DemoPermissions.accessibility, screen: false)
                    }
                    .padding(12).background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                HStack(spacing: 12) {
                    Image(systemName: "mic.fill").font(.system(size: 13)).foregroundStyle(center.narrate ? tint : Desk.faint)
                        .frame(width: 32, height: 32).background(Color.white.opacity(0.06), in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(t("Explain while you do it", "Dabei erklären")).font(.system(size: 13, weight: .medium))
                        Text(t("Say why, not just what. It makes the skill better.", "Sag, warum, nicht nur was. Das macht den Skill besser."))
                            .font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                    }
                    Spacer()
                    Toggle("", isOn: $center.narrate).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(t("Explain while you do it (microphone)", "Dabei erklären (Mikrofon)"))
                }
                .padding(12).background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if let problem = center.problem {
                    Label(problem, systemImage: "exclamationmark.circle").font(.system(size: 12.5)).foregroundStyle(Desk.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 28).padding(.top, 22)
            VStack(spacing: 8) {
                Button {
                    center.start(agent, locale: DictationSetup.locale(settings.value.dictation, interface: settings.language),
                                 vocabulary: DictationSetup.vocabulary(agents: agents.agents, project: agent.project, squads: settings.value.projects,
                                                                       coordinator: settings.value.coordinatorName),
                                 serverAllowed: settings.value.serverDictation == true)
                } label: {
                    Text(DemoPermissions.ready ? t("Start showing", "Vormachen starten") : t("Allow and start", "Erlauben und starten"))
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.onPrimary)
                        .frame(maxWidth: .infinity).frame(height: 42).background(Desk.primary, in: Capsule())
                }.buttonStyle(.press).keyboardShortcut(.defaultAction)
                Button(t("Not now", "Jetzt nicht")) { center.dismissStart() }.buttonStyle(.plain)
                    .font(.system(size: 13)).foregroundStyle(Desk.dim).keyboardShortcut(.cancelAction).padding(.vertical, 6)
            }
            .padding(.horizontal, 28).padding(.top, 22).padding(.bottom, 18)
        }
        .frame(width: 460).demoSurface(tint).preferredColorScheme(.dark).foregroundStyle(Desk.text)
    }

    private func promise(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 13, weight: .medium)).foregroundStyle(tint)
                .frame(width: 32, height: 32).background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(text).font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func permission(_ name: String, granted: Bool, screen: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle").foregroundStyle(granted ? Desk.success : Desk.faint)
            Text(name).font(.system(size: 12.5))
            Spacer()
            if !granted { Button(t("Open Settings", "Einstellungen öffnen")) { DemoPermissions.openSettings(screen: screen) }.buttonStyle(.pill) }
        }
    }
}

/// After "Done": every picture, each removable, before the recording goes to the agent.
struct DemoPreviewSheet: View {
    @ObservedObject var center: DemoCenter
    @ObservedObject var session: DemoSession
    let agent: Agent
    /// In the agent's chat instead of a window: as wide as the chat, without a surface of its own.
    var inline = false
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var settings: SettingsStore

    private var tint: Color { DemoTint.of(agent.avatar) }
    @State private var showSteps = false
    @State private var thumbs = [String: NSImage]()
    @Environment(\.accessibilityReduceMotion) private var still

    /// A step as the user reads it, with what goes along of it.
    static func describe(_ event: DemoEvent) -> String {
        var text = DemoRecorder.short(event)
        if let value = event.value, event.kind == .field { text += ": „" + value + "“" }
        if let path = event.path, event.kind == .file { text = t("New file: ", "Neue Datei: ") + path }
        if let url = event.url { text += " · " + url }
        if let skipped = event.skipped { text += " · " + skipped.label }
        return text
    }

    private func thumb(_ shot: String) -> NSImage? {
        if let image = thumbs[shot] { return image }
        // Read once, off the screen's way: later redraws use the copy.
        guard let image = NSImage(contentsOf: session.folder.appendingPathComponent(shot)) else { return nil }
        DispatchQueue.main.async { thumbs[shot] = image }
        return image
    }
    private var shots: [(index: Int, event: DemoEvent)] {
        session.log.events.enumerated().filter { $0.element.shot != nil }.map { ($0.offset + 1, $0.element) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                MochiAvatar(key: agent.avatar, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(t("This is what \(agent.name) saw", "Das hat \(agent.name) gesehen")).font(.system(size: 19, weight: .semibold))
                    Text(t("Take out any picture that should not go along.", "Nimm jedes Bild heraus, das nicht mitgehen soll."))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                }
            }
            .padding(.horizontal, 26).padding(.top, 24)
            HStack(spacing: 6) {
                FactChip(icon: "list.number", text: DemoWords.steps(session.log.steps))
                FactChip(icon: "photo.on.rectangle", text: DemoWords.pictures(session.log.shots.count))
                if !session.log.narration.isEmpty { FactChip(icon: "waveform", text: t("with your words", "mit deinen Worten")) }
                if session.log.hiddenMoments > 0 {
                    FactChip(icon: "lock.fill", text: session.log.hiddenMoments == 1 ? t("1 private moment left out", "1 privater Moment ausgelassen")
                             : t("\(session.log.hiddenMoments) private moments left out", "\(session.log.hiddenMoments) private Momente ausgelassen"), tint: Desk.success)
                }
                if session.log.skippedShots > 0 {
                    FactChip(icon: "eye.slash", text: DemoWords.skipped(session.log.skippedShots), tint: Desk.success)
                }
            }
            .padding(.horizontal, 26).padding(.top, 14)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 172), spacing: 14)], spacing: 16) {
                    ForEach(shots, id: \.event.id) { item in tile(item.index, item.event) }
                }
                .padding(.horizontal, 26).padding(.top, 18).padding(.bottom, 10)
                // What goes along besides the pictures: every step as text (what was clicked, typed, which file, which
                // page, what you said), each one removable too.
                DisclosureGroup(isExpanded: $showSteps) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(session.log.events.enumerated()), id: \.element.id) { index, event in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(index + 1)").font(.system(size: 11, weight: .semibold)).monospacedDigit().foregroundStyle(Desk.faint).frame(width: 20, alignment: .trailing)
                                Text(DemoPreviewSheet.describe(event)).font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 6)
                                Button { withAnimation(still ? nil : .snappy) { session.removeEvent(event.id) } } label: {
                                    Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(Desk.faint)
                                        .frame(width: 20, height: 20).background(Color.white.opacity(0.06), in: Circle())
                                }
                                .buttonStyle(.plain).help(t("Take this step out", "Diesen Schritt herausnehmen"))
                                .accessibilityLabel(t("Take step \(index + 1) out", "Schritt \(index + 1) herausnehmen"))
                            }
                            .padding(.vertical, 5)
                        }
                    }.padding(.top, 6)
                } label: {
                    Text(t("Every step as text", "Alle Schritte als Text")).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim)
                }
                .padding(.horizontal, 26).padding(.bottom, 18)
            }
            .frame(height: 360)
            .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1) }
            .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1) }
            HStack(spacing: 10) {
                Toggle(t("Keep pictures on this Mac", "Bilder auf diesem Mac behalten"), isOn: $center.keepPictures)
                    .toggleStyle(.switch).controlSize(.small).font(.system(size: 12)).foregroundStyle(Desk.dim)
                Spacer()
                if let problem = center.problem { Text(problem).font(.system(size: 12)).foregroundStyle(Desk.warning).lineLimit(2) }
                Button(t("Discard", "Verwerfen")) { center.cancel() }.buttonStyle(.pill)
                Button { center.send(manager: manager, owner: settings.value.owner) } label: {
                    Label(t("Give to \(agent.name)", "An \(agent.name) geben"), systemImage: "arrow.up").font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(.primaryPill).keyboardShortcut(.defaultAction).disabled(session.log.steps == 0)
            }
            .padding(.horizontal, 26).padding(.vertical, 16)
        }
        .modifier(PreviewFrame(inline: inline, tint: tint))
    }

    private struct PreviewFrame: ViewModifier {
        let inline: Bool
        let tint: Color
        func body(content: Content) -> some View {
            if inline {
                content.frame(maxWidth: 760, alignment: .leading).padding(.horizontal, -26).foregroundStyle(Desk.text)
            } else {
                content.frame(width: 660).demoSurface(tint).preferredColorScheme(.dark).foregroundStyle(Desk.text)
            }
        }
    }

    private func tile(_ number: Int, _ event: DemoEvent) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                if let shot = event.shot, let image = thumb(shot) {
                    Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
                        .accessibilityLabel(t("Picture \(number): ", "Bild \(number): ") + DemoRecorder.short(event))
                        .frame(maxWidth: .infinity).frame(height: 112)
                        .background(Color.black.opacity(0.35))
                }
                Text("\(number)").font(.system(size: 11, weight: .bold)).monospacedDigit().foregroundStyle(Desk.text)
                    .frame(minWidth: 22, minHeight: 22).background(.black.opacity(0.55), in: Circle()).padding(7)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.white.opacity(0.08)) }
            .overlay(alignment: .topTrailing) {
                if let shot = event.shot {
                    // A real button of its own, on top of the picture: reachable by click, keyboard and VoiceOver.
                    Button { withAnimation(.snappy) { session.removeShot(shot) } } label: {
                        Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 24, height: 24).background(.black.opacity(0.7), in: Circle())
                            .overlay { Circle().strokeBorder(Color.white.opacity(0.2)) }
                    }
                    .buttonStyle(.plain).padding(7).help(t("Take this picture out", "Dieses Bild herausnehmen"))
                    .accessibilityLabel(t("Take picture \(number) out", "Bild \(number) herausnehmen"))
                }
            }
            Text(DemoRecorder.short(event)).font(.system(size: 11.5)).foregroundStyle(Desk.dim).lineLimit(1)
        }
        .transition(still ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
    }
}

/// In the agent's chat: while it reads the recording, and the skill it wrote with the three ways on.
struct DemoCards: View {
    let agent: Agent
    @ObservedObject var center = DemoCenter.shared
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation
    @EnvironmentObject private var skills: SkillStore
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var editing: Int?
    @State private var edited = ""
    @State private var showDetails = false
    @State private var reading: Skill?

    private var tint: Color { DemoTint.of(agent.avatar) }

    var body: some View {
        // Right after "Done": the pictures to look through, here in the chat instead of a window over it.
        if case .preview(let id) = center.phase, id == agent.id, let session = center.recorder?.session {
            DemoPreviewSheet(center: center, session: session, agent: agent, inline: true).rise(0, distance: 10)
        }
        if let waiting = center.pending[agent.id] { reading(waiting) }
        if let proposal = center.proposals[agent.id] { card(proposal).rise(0, distance: 10) }
    }

    private func reading(_ waiting: DemoCenter.Pending) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = max(0, context.date.timeIntervalSince(waiting.since))
            let session = manager.latestSession(for: agent.id)
            let started = session?.usage.historyPath != nil
            let estimate = DemoProgress(elapsed: elapsed, pictures: waiting.pictures, started: started, working: session?.working == true,
                                        running: session?.isRunning == true, unreadable: waiting.unreadable)
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.08), lineWidth: 3)
                    Circle().trim(from: 0, to: estimate.fraction).stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(still ? nil : .easeOut(duration: 0.8), value: estimate.fraction)
                    Text("\(Int(estimate.fraction * 100))%").font(.system(size: 11, weight: .semibold)).monospacedDigit()
                }
                .frame(width: 44, height: 44)
                .accessibilityElement().accessibilityLabel(t("\(Int(estimate.fraction * 100)) percent", "\(Int(estimate.fraction * 100)) Prozent"))
                VStack(alignment: .leading, spacing: 4) {
                    Text(estimate.title(agent.name)).font(.system(size: 13.5, weight: .semibold))
                    Text(estimate.detail(agent.name, steps: waiting.steps, pictures: waiting.pictures))
                        .font(.system(size: 12)).foregroundStyle(estimate.stuck ? Desk.warning : Desk.faint).monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                if estimate.stuck || waiting.unreadable {
                    Button(t("Send again", "Nochmal senden")) { center.resend(agent, manager: manager) }.buttonStyle(.primaryPill)
                }
                Button(t("Stop waiting", "Nicht mehr warten")) { center.abandon(agent.id) }.buttonStyle(.pill)
            }
        }
        .padding(16).demoSurface(tint, radius: 18)
        .frame(maxWidth: 720, alignment: .leading)
    }

    private func card(_ proposal: DemoCenter.Proposal) -> some View {
        let points = DemoBrief.shortPoints(proposal.text)
        let steps = DemoBrief.skillSteps(proposal.text)
        let needsScreen = points.contains { $0.mark == "screen" } || steps.contains { $0.mark == "screen" }
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                HaloMochi(key: agent.avatar, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("LEARNED", "GELERNT")).font(.system(size: 10.5, weight: .bold)).tracking(1.2).foregroundStyle(tint)
                    Text(proposal.skill.name).font(.system(size: 17, weight: .semibold))
                }
                Spacer()
                Menu {
                    Button { reading = proposal.skill } label: { Label(t("Read the whole skill", "Ganzen Skill ansehen"), systemImage: "doc.text") }
                    Button { showDetails.toggle() } label: {
                        Label(showDetails ? t("Hide the detailed steps", "Genaue Schritte ausblenden") : t("Change the detailed steps", "Genaue Schritte ändern"),
                              systemImage: "list.number")
                    }
                    Divider()
                    Button(role: .destructive) { center.discard(agent.id, skills: skills) } label: { Label(t("Discard skill", "Skill verwerfen"), systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.dim)
                        .frame(width: 30, height: 30).background(Color.white.opacity(0.06), in: Circle()).contentShape(Circle())
                }
                .menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel(t("More for this skill", "Mehr zu diesem Skill"))
            }
            if !proposal.skill.description.isEmpty {
                Text(DemoBrief.plain(proposal.skill.description)).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            if showDetails, !steps.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        stepRow(index, (DemoBrief.plain(step.text), step.mark), last: index == steps.count - 1, proposal: proposal)
                    }
                }
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else if !points.isEmpty {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(tint.opacity(0.8)).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                            Text(point.text).font(.system(size: 13.5)).fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 6)
                            if let mark = point.mark { badge(mark) }
                        }
                        .contextMenu {
                            Button(t("Ask \(agent.name) to change this", "\(agent.name) bitten, das zu ändern")) { center.correct(agent, nav: nav, about: point.text) }
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
            if needsScreen, agent.computerUse != true {
                Label(t("One part needs the screen. \(agent.name) leaves it to you, or you let \(agent.name) operate the computer.",
                        "Ein Teil braucht den Bildschirm. \(agent.name) überlässt ihn dir, oder du lässt \(agent.name) den Computer bedienen."),
                      systemImage: "hand.raised").font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            if let draft = proposal.draft { draftBox(draft) }
            trialLine(proposal)
            if proposal.trial != .passed {
                Label(DemoBrief.trialGuardNote(agent: agent.name, provider: agent.provider), systemImage: "checkmark.shield")
                    .font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            if case .stuck? = proposal.trial, agent.access == .read {
                Label(t("\(agent.name) may only look in this squad. To file things away, let \(agent.name) change files (Edit agent › Rights).",
                        "\(agent.name) darf in diesem Squad nur anschauen. Damit \(agent.name) Dateien ablegen kann, erlaube Bearbeiten (Agent bearbeiten › Rechte)."),
                      systemImage: "lock").font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Button(t("Not quite", "Stimmt nicht ganz")) { center.correct(agent, nav: nav) }.buttonStyle(.pill)
                    .help(t("Tell \(agent.name) in the chat what to change.", "Sag \(agent.name) im Chat, was anders sein soll."))
                Spacer(minLength: 8)
                if proposal.trial == .passed {
                    Button(t("Try again", "Erneut versuchen")) { center.tryOnce(agent, manager: manager) }.buttonStyle(.pill)
                    Button { center.makeRoutine(agent, nav: nav) } label: {
                        Label(t("From now on, regularly", "Ab jetzt regelmäßig"), systemImage: "repeat").font(.system(size: 13, weight: .semibold))
                    }.buttonStyle(.primaryPill)
                } else {
                    Button { center.tryOnce(agent, manager: manager) } label: {
                        Label(proposal.trialAsked ? t("Try again", "Erneut versuchen") : t("Do it once, I'll watch", "Mach's einmal, ich schaue zu"),
                              systemImage: "play.fill").font(.system(size: 13, weight: .semibold))
                    }.buttonStyle(.primaryPill)
                }
            }
        }
        .padding(18).demoSurface(tint, radius: 20)
        .frame(maxWidth: 680, alignment: .leading)
        .sheet(item: $reading) { SkillReader(skill: $0).environmentObject(skills) }
        // The trial run is over: its session with the trial's approvals ends.
        .onChange(of: proposal.trial) { _, result in if result != nil { center.endTrial(agent.id, manager: manager) } }
    }

    /// A changed version the agent sent after "Not quite": shown, and taken only on the user's yes.
    private func draftBox(_ draft: DemoCenter.Draft) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("\(agent.name) suggests a changed version", "\(agent.name) schlägt eine geänderte Fassung vor"))
                .font(.system(size: 13, weight: .semibold))
            if draft.name != center.proposals[agent.id]?.skill.name {
                Text(DemoBrief.plain(draft.name)).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim)
            }
            ForEach(Array(DemoBrief.shortPoints(draft.text).enumerated()), id: \.offset) { _, point in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle().fill(tint.opacity(0.8)).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                    Text(point.text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    if let mark = point.mark { badge(mark) }
                }
            }
            Text(t("Your skill stays as it is until you take the new version.", "Dein Skill bleibt, wie er ist, bis du die neue Fassung übernimmst."))
                .font(.system(size: 12)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Spacer(minLength: 8)
                Button(t("Keep the current one", "Aktuelle behalten")) { center.declineDraft(agent.id) }.buttonStyle(.pill)
                Button(t("Use the new version", "Neue Fassung übernehmen")) { center.acceptDraft(agent.id, skills: skills) }.buttonStyle(.primaryPill)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// One step: its number, its text, what it needs; changed or taken out right here.
    private func stepRow(_ index: Int, _ step: (text: String, mark: String?), last: Bool, proposal: DemoCenter.Proposal) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                Text("\(index + 1)").font(.system(size: 11, weight: .bold)).monospacedDigit().foregroundStyle(Desk.dim)
                    .frame(width: 22, height: 22).background(Color.white.opacity(0.07), in: Circle())
                if editing == index {
                    TextField("", text: $edited, axis: .vertical).textFieldStyle(.plain).font(.system(size: 13))
                        .padding(.horizontal, 8).padding(.vertical, 5)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .onSubmit { save(index) }
                        .accessibilityLabel(t("Step \(index + 1)", "Schritt \(index + 1)"))
                    Button(t("Save", "Speichern")) { save(index) }.buttonStyle(.primaryPill)
                    Button(t("Cancel", "Abbrechen")) { editing = nil }.buttonStyle(.pill)
                } else {
                    Text(step.text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    if let mark = step.mark { badge(mark) }
                    Menu {
                        Button { edited = step.text; editing = index } label: { Label(t("Change step", "Schritt ändern"), systemImage: "pencil") }
                        Button(role: .destructive) { center.editStep(agent.id, index: index, to: nil, skills: skills) } label: {
                            Label(t("Take step out", "Schritt herausnehmen"), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis").font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                            .frame(width: 24, height: 24).contentShape(Rectangle())
                    }
                    .menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel(t("Change step \(index + 1)", "Schritt \(index + 1) ändern"))
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            if !last { Rectangle().fill(Color.white.opacity(0.05)).frame(height: 1).padding(.leading, 44) }
        }
    }

    private func save(_ index: Int) {
        center.editStep(agent.id, index: index, to: edited, skills: skills)
        editing = nil
    }

    /// Where the trial run stands: not yet, running, worked, or where it got stuck.
    @ViewBuilder private func trialLine(_ proposal: DemoCenter.Proposal) -> some View {
        switch proposal.trial {
        case .passed?:
            Label(t("The trial run worked. Now it can run regularly.", "Der Probelauf hat geklappt. Jetzt kann es regelmäßig laufen."), systemImage: "checkmark.seal.fill")
                .font(.system(size: 13, weight: .medium)).foregroundStyle(Desk.success)
        case .stuck(let why)?:
            Label(t("The trial run got stuck", "Der Probelauf hing") + (why.isEmpty ? "." : ": " + why), systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 12.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
        case nil where proposal.trialAsked:
            Label(t("Trial run: \(agent.name) is on it, you see every step above.", "Probelauf: \(agent.name) ist dran, jeden Schritt siehst du oben."), systemImage: "play.circle")
                .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
        case nil:
            Label(t("Next: one trial run while you watch. Then it can run regularly.", "Als Nächstes: ein Probelauf, während du zuschaust. Danach kann es regelmäßig laufen."),
                  systemImage: "sparkles").font(.system(size: 12.5)).foregroundStyle(Desk.dim)
        }
    }

    private func badge(_ mark: String) -> some View {
        let (text, icon, color): (String, String, Color) = switch mark {
        case "alone": (t("alone", "allein"), "checkmark", Desk.success)
        case "screen": (t("needs the screen", "braucht den Bildschirm"), "display", Desk.warning)
        default: (t("asks you", "fragt dich"), "questionmark", Desk.accent)
        }
        return HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold))
            Text(text).font(.system(size: 11, weight: .medium))
        }
        .foregroundStyle(color).padding(.horizontal, 8).frame(height: 22).background(color.opacity(0.13), in: Capsule())
    }
}

/// "Show me" in the chat's header: an eye, round like the buttons beside it (whiteboard, under the hood).
struct ShowMeButton: View {
    let agent: Agent
    @ObservedObject private var center = DemoCenter.shared
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore

    var body: some View {
        Button { center.begin(agent, settings: settings, agents: agents) } label: {
            Image(systemName: "eye").font(.system(size: 14)).foregroundStyle(center.canStart(agent.id) ? Desk.dim : Desk.faint)
                .frame(width: 36, height: 36).background(Desk.glass, in: Circle())
                .overlay { Circle().strokeBorder(Desk.glassStroke) }.contentShape(Circle())
        }
        .buttonStyle(.press).disabled(!center.canStart(agent.id))
        .help(t("Show me: do a task once while \(agent.name) watches; afterwards \(agent.name) can do it alone",
                "Zeig's mir: Mach eine Aufgabe einmal vor, während \(agent.name) zuschaut; danach kann \(agent.name) sie allein"))
        .accessibilityLabel(t("Show me", "Zeig's mir"))
    }
}

/// At the top of the window while an agent of another chat waits for the user's answer or OK: who, and one click to
/// that chat. The chat list marks such an agent too; this is for when its row is out of sight.
struct WaitingBanner: View {
    @Binding var selection: Selection?
    @Binding var showProcesses: Bool
    /// Something covers the chat (a page, the drawer): a question shown only in that chat is then not in sight.
    var chatCovered = false
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var agents: AgentStore
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        // Read every second: the prompts live on the sessions, each its own observable object.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let waiting = manager.sessions.filter { $0.prompt != nil && $0.isRunning }
                .compactMap { agents.agent($0.agentID) }
                .filter { selection != .agent($0.id) || showProcesses }
                // A helper's question stands in its coordinator's chat already (HelperStrip): no banner while that chat is shown.
                .filter { waiting in
                    guard waiting.helper == true, !showProcesses, !chatCovered,
                          let lead = agents.coordinator(in: URL(fileURLWithPath: waiting.project, isDirectory: true)) else { return true }
                    return selection != .agent(lead.id)
                }
            let unique = waiting.reduce(into: [Agent]()) { list, agent in if !list.contains(where: { $0.id == agent.id }) { list.append(agent) } }
            if let first = unique.first {
                Button {
                    showProcesses = false
                    selection = .agent(first.id)
                } label: {
                    HStack(spacing: 10) {
                        MochiAvatar(key: first.avatar, size: 24, round: true)
                        Text(unique.count == 1
                             ? t("\(first.name) is waiting for your OK", "\(first.name) wartet auf deine Freigabe")
                             : t("\(first.name) and \(unique.count - 1) more are waiting for you", "\(first.name) und \(unique.count - 1) weitere warten auf dich"))
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.onDanger)
                        Text(t("Show", "Ansehen")).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.onDanger.opacity(0.75))
                        Image(systemName: "arrow.right").font(.system(size: 11, weight: .bold)).foregroundStyle(Desk.onDanger.opacity(0.75))
                    }
                    .padding(.leading, 6).padding(.trailing, 14).frame(height: 36)
                    .background(Desk.warning, in: Capsule())
                    .shadow(color: Desk.warning.opacity(0.45), radius: 14, y: 4)
                }
                .buttonStyle(.press)
                .transition(still ? .opacity : .move(edge: .top).combined(with: .opacity))
                .accessibilityLabel(t("\(first.name) is waiting for your OK. Show", "\(first.name) wartet auf deine Freigabe. Ansehen"))
            }
        }
        .animation(still ? nil : .spring(response: 0.4, dampingFraction: 0.8), value: manager.sessions.map(\.id))
    }
}

/// How far the agent is with a recording, as an honest estimate: reading takes about 20 seconds plus 4 per picture once
/// its program is going. Until the answer is there the ring stops at 95 %; a program that does not get going, or an
/// answer without a readable skill, is said as such instead of a ring that never fills.
struct DemoProgress: Equatable {
    let elapsed: Double
    let pictures: Int
    let started: Bool
    let working: Bool
    let running: Bool
    let unreadable: Bool

    var expected: Double { 20 + 4 * Double(pictures) }
    /// The program has not begun after 45 seconds, or has stopped without an answer.
    var stuck: Bool { unreadable || (!started && elapsed > 45) || (started && !working && !running && elapsed > 20) }
    var fraction: Double { stuck ? min(0.95, elapsed / expected) : min(0.95, max(0.03, elapsed / expected)) }
    var remaining: Int { max(0, Int((expected - elapsed).rounded())) }

    func title(_ name: String) -> String {
        if unreadable { return t("\(name) answered, but not in a form Mochi Squad can save as a skill", "\(name) hat geantwortet, aber nicht so, dass Mochi Squad daraus einen Skill speichern kann") }
        if stuck { return t("\(name) is not getting going", "\(name) kommt nicht los") }
        if !started { return t("\(name) is starting …", "\(name) startet …") }
        return t("\(name) is going through what you showed", "\(name) geht durch, was du gezeigt hast")
    }

    func detail(_ name: String, steps: Int, pictures: Int) -> String {
        if unreadable { return t("Send it again, then \(name) writes the skill once more.", "Schick es nochmal, dann schreibt \(name) den Skill neu.") }
        if stuck { return t("Its program may be waiting at a screen of its own. Send it again, or restart \(name) in its chat.",
                            "Sein Programm wartet vielleicht an einem eigenen Bildschirm. Schick es nochmal oder starte \(name) im Chat neu.") }
        let facts = DemoWords.steps(steps) + " · " + DemoWords.pictures(pictures)
        if remaining > 0 { return facts + " · " + t("about \(remaining) s left", "noch etwa \(remaining) s") }
        return facts + " · " + t("taking a little longer", "dauert etwas länger")
    }
}

/// Counted words in the user's language: "1 step", "2 steps".
enum DemoWords {
    static func steps(_ count: Int) -> String { count == 1 ? t("1 step", "1 Schritt") : t("\(count) steps", "\(count) Schritte") }
    static func pictures(_ count: Int) -> String { count == 1 ? t("1 picture", "1 Bild") : t("\(count) pictures", "\(count) Bilder") }
    static func skipped(_ count: Int) -> String { count == 1 ? t("1 picture left out", "1 Bild ausgelassen") : t("\(count) pictures left out", "\(count) Bilder ausgelassen") }
}
