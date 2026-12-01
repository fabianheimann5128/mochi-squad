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

    /// A recording handed to an agent, until its skill comes back.
    struct Pending: Equatable {
        let agent: UUID
        let project: URL
        let staged: [String]
        let recording: URL
        let since: Date
        let steps: Int
        let pictures: Int
    }
    @Published var pending = [UUID: Pending]()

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
        /// The user said "not quite": the next skill in this agent's answers replaces this one.
        var correcting = false
    }
    @Published var proposals = [UUID: Proposal]()

    let speech = SpeechInput()
    private var heard = ""
    private var owner: Agent?
    private var project: URL?

    // MARK: Recording

    func request(_ agent: Agent) {
        guard phase == .idle else { return }
        problem = nil
        phase = .ready(agent.id)
    }

    func dismissStart() { if case .ready = phase { phase = .idle } }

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
            let session = try DemoSession(agent: agent.id)
            let folder = URL(fileURLWithPath: agent.project, isDirectory: true)
            let recorder = DemoRecorder(session: session, project: folder)
            self.recorder = recorder
            owner = agent
            project = folder
            explained = true
            phase = .recording(agent.id)
            DemoOverlay.shared.show(center: self, agent: agent)
            if narrate {
                heard = ""
                speech.toggle(text: Binding(get: { [weak self] in self?.heard ?? "" }, set: { [weak self] text in
                    self?.heard = text
                    self?.recorder?.heard(text)
                }), locale: locale, vocabulary: vocabulary, serverAllowed: serverAllowed)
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

    func togglePause() {
        guard let session = recorder?.session else { return }
        if session.state == .paused { session.resume() } else { session.pause() }
        objectWillChange.send()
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
        speech.stop()
        recorder.stop()
        recorder.session.finish()
        DemoOverlay.shared.hide()
        phase = .preview(id)
        comeBack()
    }

    /// Ends without keeping anything.
    func cancel() {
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
    func send(manager: SessionManager, owner name: String) {
        guard case .preview(let id) = phase, let recorder, let agent = owner, agent.id == id, let project else { return }
        let session = recorder.session
        do {
            let staged = try DemoHandOff.stage(session, project: project, owner: name)
            let message = DemoBrief.message(session.log, owner: name, files: staged, language: L10n.language)
            if case .failed(let reason) = manager.hand(message, to: agent) {
                DemoHandOff.clear(staged: staged, project: project, recording: nil, keep: true)
                problem = reason
                return
            }
            pending[agent.id] = Pending(agent: agent.id, project: project, staged: staged, recording: session.folder, since: Date(),
                                        steps: session.log.steps, pictures: session.log.shots.count)
            self.recorder = nil
            phase = .idle
        } catch {
            problem = error.localizedDescription
        }
    }

    /// An answer of the agent: a skill in it becomes the card (and a skill in the library, for this agent).
    func consider(_ answer: String, written: Date?, agent: UUID, skills: SkillStore) {
        // The end of a trial run: worked, or where it got stuck.
        if var proposal = proposals[agent], let sent = proposal.trialSent, let result = DemoBrief.trial(in: answer),
           written.map({ $0 >= sent.addingTimeInterval(-5) }) ?? true {
            proposal.trial = result
            proposals[agent] = proposal
        }
        let waiting = pending[agent]
        let correcting = proposals[agent]?.correcting == true
        guard waiting != nil || correcting, let found = DemoBrief.skill(in: answer) else { return }
        // Only answers written after the hand-off (an older answer of the chat is not the reply).
        if let waiting, let written, written < waiting.since.addingTimeInterval(-5) { return }
        do {
            let skill = try skills.adoptDemonstrated(found.text, agent: agent)
            proposals[agent] = Proposal(agent: agent, skill: skill, text: found.text)
            if let waiting {
                DemoHandOff.clear(staged: waiting.staged, project: waiting.project, recording: waiting.recording, keep: keepPictures)
                pending[agent] = nil
            }
        } catch {
            problem = error.localizedDescription
        }
    }

    /// Stops waiting for the agent's skill; the copies in the squad and (unless kept) the recording go.
    func abandon(_ agent: UUID) {
        guard let waiting = pending[agent] else { return }
        DemoHandOff.clear(staged: waiting.staged, project: waiting.project, recording: waiting.recording, keep: keepPictures)
        pending[agent] = nil
    }

    func dismiss(_ agent: UUID) { proposals[agent] = nil }

    /// "Do it once, I'll watch": a message of the user, so it shows in the chat like one.
    func tryOnce(_ agent: Agent, manager: SessionManager) {
        guard var proposal = proposals[agent.id] else { return }
        if case .failed(let reason) = manager.hand(RelayedMessage.neutral(DemoBrief.trialRequest(skill: proposal.skill.name)), to: agent) { problem = reason; return }
        proposal.trialAsked = true
        proposal.trialSent = Date()
        proposal.trial = nil
        proposals[agent.id] = proposal
    }

    /// "From now on, regularly": the routine form of this agent opens with the task filled in; only after a trial
    /// run that worked.
    func makeRoutine(_ agent: Agent, nav: Navigation) {
        guard let proposal = proposals[agent.id], proposal.trial == .passed else { return }
        let routine = DemoBrief.routine(skill: proposal.skill.name, text: proposal.text)
        nav.routineDraft = RoutineDraft(agent: agent.id, task: routine.task, note: routine.note)
    }

    /// "Not quite": the user says what to change; the agent's corrected skill replaces this one.
    func correct(_ agent: Agent, nav: Navigation) {
        guard var proposal = proposals[agent.id] else { return }
        proposal.correcting = true
        proposals[agent.id] = proposal
        nav.forwardDraft = ForwardDraft(agent: agent.id, text: t("Not quite. Please change this, then send me the corrected skill again: ",
                                                               "Stimmt nicht ganz. Bitte änder Folgendes und schick mir den korrigierten Skill nochmal: "))
    }

    /// A sentence in the chat that asks to show something ("I'll show you", "watch me").
    nonisolated static func isCue(_ text: String) -> Bool {
        let bare = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !bare.isEmpty, bare.count <= 60 else { return false }
        let patterns = [#"\bich zeig(e)?\s+(dir|es dir|dir das|dir mal|dir das mal|dir wie)\b"#, #"\bzeig(e)? ich dir\b"#, #"\bschau mir (mal )?zu\b"#,
                        #"\bwatch me\b"#, #"\blet me show you\b"#, #"\bi('ll| will) show you\b"#]
        return patterns.contains { bare.range(of: $0, options: .regularExpression) != nil }
    }
}

// MARK: - The watching Mochi

/// A small window at the edge of the screen while recording: the agent's Mochi watching, the steps counted, and
/// Done, Pause and Cancel. It floats above other apps without taking the keyboard, on every Space.
@MainActor final class DemoOverlay {
    static let shared = DemoOverlay()
    private var panel: NSPanel?

    func show(center: DemoCenter, agent: Agent) {
        hide()
        let size = CGSize(width: 268, height: 150)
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
        panel.contentView = NSHostingView(rootView: DemoWatcher(center: center, agent: agent).preferredColorScheme(.dark))
        if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(CGPoint(x: screen.maxX - size.width - 18, y: screen.maxY - size.height - 18))
        }
        panel.orderFrontRegardless()
        self.panel = panel
    }

    func hide() {
        panel?.orderOut(nil)
        panel = nil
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

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    eyes
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Circle().fill(session.state == .paused ? Desk.faint : Color.red).frame(width: 8, height: 8)
                            Text(session.state == .paused ? t("Paused", "Pausiert") : t("\(agent.name) is watching", "\(agent.name) schaut zu"))
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        Text(t("\(session.log.steps) steps", "\(session.log.steps) Schritte") + (center.speech.listening ? " · " + t("listening", "hört zu") : ""))
                            .font(.system(size: 11.5)).foregroundStyle(Desk.dim).monospacedDigit()
                        Text(note).font(.system(size: 11)).foregroundStyle(Desk.faint).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 6) {
                    Button(t("Cancel", "Abbrechen")) { center.cancel() }.buttonStyle(.pill)
                    Button(session.state == .paused ? t("Go on", "Weiter") : t("Pause", "Pause")) { center.togglePause() }.buttonStyle(.pill)
                    Spacer(minLength: 0)
                    Button(t("Done", "Fertig")) { center.finish() }.buttonStyle(.primaryPill)
                }
            }
            .padding(14)
            .frame(width: 268)
            .background(Desk.dialog.opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.red.opacity(session.state == .paused ? 0.15 : 0.45), lineWidth: 1.5) }
            .onChange(of: recorder.beat) { _, _ in
                guard !still else { return }
                withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { hop = true }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.18)) { hop = false }
            }
            .onChange(of: session.state) { _, state in if case .full = state { center.finish() } }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(t("Recording for \(agent.name)", "Aufnahme für \(agent.name)"))
        }

        /// The latest step, or a warning shortly before the time is up.
        private var note: String {
            if session.remaining < DemoLimits.warning { return t("About a minute left", "Noch etwa eine Minute") }
            return recorder.latest ?? t("Do the task as usual.", "Mach die Aufgabe wie immer.")
        }

        /// The Mochi leans towards the pointer, as if its eyes followed it; with Reduce Motion it stays still.
        private var eyes: some View {
            TimelineView(.periodic(from: .now, by: still ? 3600 : 1.0 / 12)) { _ in
                let lean = still ? .zero : Self.lean()
                MochiAvatar(key: agent.avatar, size: 52)
                    .rotationEffect(.degrees(lean.width * 7))
                    .offset(x: lean.width * 3, y: lean.height * 2 + (hop ? -5 : 0))
                    .scaleEffect(hop ? 1.06 : 1)
            }
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
        }

        /// Where the pointer is, from the panel's point of view, as -1…1 in each direction.
        static func lean() -> CGSize {
            let mouse = NSEvent.mouseLocation
            guard let screen = NSScreen.main?.frame else { return .zero }
            let corner = CGPoint(x: screen.maxX - 230, y: screen.maxY - 80)
            let dx = (mouse.x - corner.x) / max(screen.width, 1), dy = (corner.y - mouse.y) / max(screen.height, 1)
            return CGSize(width: max(-1, min(1, dx * 2)), height: max(-1, min(1, dy * 2)))
        }
    }
}

// MARK: - Cards and sheets

/// Before recording: what is recorded, where it goes, what never is; the permissions; talk along or not.
struct DemoStartSheet: View {
    @ObservedObject var center: DemoCenter
    let agent: Agent
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                MochiAvatar(key: agent.avatar, size: 54)
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Show \(agent.name) how you do it", "Zeig \(agent.name), wie du es machst")).font(.system(size: 18, weight: .semibold))
                    Text(t("Do the task once, as you always do. \(agent.name) watches and can do it alone afterwards.",
                           "Mach die Aufgabe einmal so wie immer. \(agent.name) schaut zu und kann sie danach allein."))
                        .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
            }
            if !center.explained || !DemoPermissions.ready {
                VStack(alignment: .leading, spacing: 9) {
                    point("camera.viewfinder", t("A picture of the window you work in at each step, what you click and type, and files that appear. No video, no key strokes.",
                                                 "Bei jedem Schritt ein Bild vom Fenster, in dem du arbeitest, was du anklickst und einträgst, und neue Dateien. Kein Video, keine Tastenanschläge."))
                    point("eye.slash", t("Never: password fields, password apps, the keychain, Mochi Squad itself. Anything that looks like a password or key is left out.",
                                         "Nie: Passwortfelder, Passwort-Apps, der Schlüsselbund, Mochi Squad selbst. Was wie ein Passwort oder Schlüssel aussieht, bleibt draußen."))
                    point("paperplane", t("You see every picture before anything goes to \(agent.name)'s AI (\(agent.provider == .codex ? "OpenAI" : "Anthropic")), like an attachment in the chat. Afterwards the pictures are deleted.",
                                          "Du siehst jedes Bild, bevor etwas an die KI von \(agent.name) geht (\(agent.provider == .codex ? "OpenAI" : "Anthropic")), wie ein Anhang im Chat. Danach werden die Bilder gelöscht."))
                }
                .padding(12).background(Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            if !DemoPermissions.ready {
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("macOS asks once for two permissions:", "macOS fragt einmal nach zwei Erlaubnissen:")).font(.system(size: 12.5, weight: .semibold))
                    permission(t("Screen Recording", "Bildschirmaufnahme"), granted: DemoPermissions.screen, screen: true)
                    permission(t("Accessibility", "Bedienungshilfen"), granted: DemoPermissions.accessibility, screen: false)
                }
            }
            Toggle(t("I'll explain while I do it (microphone)", "Ich erkläre dabei (Mikrofon)"), isOn: $center.narrate).toggleStyle(.switch).font(.system(size: 13))
            if let problem = center.problem {
                Text(problem).font(.system(size: 12.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button(t("Not now", "Jetzt nicht")) { center.dismissStart() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(DemoPermissions.ready ? t("Start", "Los geht's") : t("Allow and start", "Erlauben und starten")) {
                    center.start(agent, locale: DictationSetup.locale(settings.value.dictation, interface: settings.language),
                                 vocabulary: DictationSetup.vocabulary(agents: agents.agents, project: agent.project, squads: settings.value.projects,
                                                                       coordinator: settings.value.coordinatorName),
                                 serverAllowed: settings.value.serverDictation == true)
                }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
            }
        }
        .padding(24).frame(width: 470).dialogStyle()
    }

    private func point(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.system(size: 13)).foregroundStyle(Desk.accent).frame(width: 18)
            Text(text).font(.system(size: 12.5)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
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
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(t("This is what \(agent.name) saw", "Das hat \(agent.name) gesehen")).font(.system(size: 18, weight: .semibold))
            Text(t("\(session.log.steps) steps and \(session.log.shots.count) pictures\(session.log.narration.isEmpty ? "" : ", with what you said"). Remove any picture you don't want to send.",
                   "\(session.log.steps) Schritte und \(session.log.shots.count) Bilder\(session.log.narration.isEmpty ? "" : ", mit dem, was du gesagt hast"). Nimm jedes Bild heraus, das nicht mitgehen soll."))
                .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            if session.log.hiddenMoments > 0 {
                Label(session.log.hiddenMoments == 1
                      ? t("One private moment was left out (a password field or password app).", "Ein privater Moment wurde ausgelassen (Passwortfeld oder Passwort-App).")
                      : t("\(session.log.hiddenMoments) private moments were left out (password fields or password apps).",
                          "\(session.log.hiddenMoments) private Momente wurden ausgelassen (Passwortfelder oder Passwort-Apps)."), systemImage: "eye.slash")
                    .font(.system(size: 12)).foregroundStyle(Desk.dim)
            }
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                    ForEach(session.log.events.filter { $0.shot != nil }) { event in tile(event) }
                }.padding(.vertical, 2)
            }.frame(height: 330)
            Toggle(t("Keep the pictures on this Mac afterwards", "Bilder danach auf diesem Mac behalten"), isOn: $center.keepPictures)
                .toggleStyle(.switch).font(.system(size: 12.5))
            if let problem = center.problem { Text(problem).font(.system(size: 12.5)).foregroundStyle(Desk.warning) }
            HStack {
                Button(t("Discard", "Verwerfen")) { center.cancel() }
                Spacer()
                Button(t("Send to \(agent.name)", "An \(agent.name) geben")) { center.send(manager: manager, owner: settings.value.owner) }
                    .buttonStyle(.primaryPill).keyboardShortcut(.defaultAction).disabled(session.log.steps == 0)
            }
        }
        .padding(24).frame(width: 620).dialogStyle()
    }

    private func tile(_ event: DemoEvent) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let shot = event.shot, let image = NSImage(contentsOf: session.folder.appendingPathComponent(shot)) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fit).frame(height: 96).frame(maxWidth: .infinity)
                    .background(Desk.canvas)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        Button { session.removeShot(shot) } label: {
                            Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 20, height: 20).background(Color.black.opacity(0.7), in: Circle())
                        }.buttonStyle(.press).padding(5).help(t("Remove this picture", "Dieses Bild herausnehmen"))
                            .accessibilityLabel(t("Remove picture", "Bild herausnehmen"))
                    }
            }
            Text(DemoRecorder.short(event)).font(.system(size: 11)).foregroundStyle(Desk.dim).lineLimit(1)
        }
    }
}

/// In the agent's chat: while it reads the recording, and the skill it wrote with the three ways on.
struct DemoCards: View {
    let agent: Agent
    @ObservedObject var center = DemoCenter.shared
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation

    var body: some View {
        if let waiting = center.pending[agent.id] {
            HStack(spacing: 12) {
                ProgressView().controlSize(.small)
                Text(t("\(agent.name) is going through your \(waiting.steps) steps and \(waiting.pictures) pictures …",
                       "\(agent.name) geht deine \(waiting.steps) Schritte und \(waiting.pictures) Bilder durch …"))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim)
                Spacer(minLength: 8)
                Button(t("Stop waiting", "Nicht mehr warten")) { center.abandon(agent.id) }.buttonStyle(.pill)
            }
            .padding(14).background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .frame(maxWidth: 720, alignment: .leading)
        }
        if let proposal = center.proposals[agent.id] { card(proposal) }
    }

    private func card(_ proposal: DemoCenter.Proposal) -> some View {
        let steps = DemoBrief.skillSteps(proposal.text)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "graduationcap.fill").font(.system(size: 16)).foregroundStyle(Desk.accent)
                    .frame(width: 34, height: 34).background(Desk.accent.opacity(0.15), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(t("Learned: \(proposal.skill.name)", "Gelernt: \(proposal.skill.name)")).font(.system(size: 15, weight: .semibold))
                    Text(proposal.skill.description).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
            }
            if !steps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(index + 1).").font(.system(size: 12.5)).foregroundStyle(Desk.faint).monospacedDigit().frame(width: 18, alignment: .trailing)
                            Text(step.text).font(.system(size: 12.5)).fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 6)
                            if let mark = step.mark { badge(mark) }
                        }
                    }
                }
                .padding(10).background(Desk.canvas.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            if steps.contains(where: { $0.mark == "screen" }), agent.computerUse != true {
                Label(t("A step needs the screen, and \(agent.name) may not operate it. In the trial run \(agent.name) asks you to do that step, or you switch on “Operate the computer” for \(agent.name).",
                        "Ein Schritt braucht den Bildschirm, und \(agent.name) darf ihn nicht bedienen. Im Probelauf bittet \(agent.name) dich um diesen Schritt, oder du schaltest „Computer bedienen“ für \(agent.name) ein."),
                      systemImage: "hand.raised").font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            trialLine(proposal)
            HStack(spacing: 8) {
                Button(t("Not quite", "Stimmt nicht ganz")) { center.correct(agent, nav: nav) }.buttonStyle(.pill)
                Button(t("From now on, regularly", "Ab jetzt regelmäßig")) { center.makeRoutine(agent, nav: nav) }
                    .buttonStyle(proposal.trial == .passed ? .primaryPill : .pill).disabled(proposal.trial != .passed)
                    .opacity(proposal.trial == .passed ? 1 : 0.45)
                    .help(proposal.trial == .passed ? t("Choose when it should run", "Wähl, wann es laufen soll")
                          : t("First a trial run that works", "Erst ein Probelauf, der klappt"))
                Spacer(minLength: 8)
                Button(proposal.trialAsked ? t("Try again", "Nochmal probieren") : t("Do it once, I'll watch", "Mach's einmal, ich schaue zu")) {
                    center.tryOnce(agent, manager: manager)
                }.buttonStyle(proposal.trial == .passed ? .pill : .primaryPill)
            }
        }
        .padding(16)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.accent.opacity(0.3)) }
        .frame(maxWidth: 720, alignment: .leading)
    }

    /// Where the trial run stands: not yet, running, worked, or where it got stuck.
    @ViewBuilder private func trialLine(_ proposal: DemoCenter.Proposal) -> some View {
        switch proposal.trial {
        case .passed?:
            Label(t("The trial run worked. Now it can run regularly.", "Der Probelauf hat geklappt. Jetzt kann es regelmäßig laufen."), systemImage: "checkmark.circle.fill")
                .font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.success)
        case .stuck(let why)?:
            Label(t("The trial run got stuck", "Der Probelauf hing") + (why.isEmpty ? "." : ": " + why), systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 12.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
        case nil where proposal.trialAsked:
            Label(t("Trial run: \(agent.name) is on it, you see every step above.", "Probelauf: \(agent.name) ist dran, jeden Schritt siehst du oben."), systemImage: "play.circle")
                .font(.system(size: 12)).foregroundStyle(Desk.dim)
        case nil:
            Text(t("Saved as a skill of \(agent.name) (under Skills). Next: one trial run while you watch.",
                   "Als Skill von \(agent.name) gespeichert (unter Skills). Als Nächstes: ein Probelauf, während du zuschaust."))
                .font(.system(size: 11.5)).foregroundStyle(Desk.faint)
        }
    }

    private func badge(_ mark: String) -> some View {
        let (text, color): (String, Color) = switch mark {
        case "alone": (t("alone", "allein"), Desk.success)
        case "screen": (t("needs the screen", "braucht den Bildschirm"), Desk.warning)
        default: (t("asks you", "fragt dich"), Desk.accent)
        }
        return Text(text).font(.system(size: 10.5, weight: .medium)).foregroundStyle(color)
            .padding(.horizontal, 7).padding(.vertical, 2).background(color.opacity(0.14), in: Capsule())
    }
}

/// "Show me" in the chat's header.
struct ShowMeButton: View {
    let agent: Agent
    @ObservedObject private var center = DemoCenter.shared

    var body: some View {
        Button { center.request(agent) } label: {
            HStack(spacing: 6) {
                Image(systemName: "eye").font(.system(size: 13, weight: .medium))
                Text(t("Show me", "Zeig's mir")).font(.system(size: 13, weight: .medium))
            }
            .foregroundStyle(Desk.text).padding(.horizontal, 13).frame(height: 36)
            .background(Desk.glass, in: Capsule()).overlay { Capsule().strokeBorder(Desk.glassStroke) }.contentShape(Capsule())
        }
        .buttonStyle(.press).disabled(center.phase != .idle)
        .help(t("Do a task once while \(agent.name) watches; afterwards \(agent.name) can do it alone",
                "Mach eine Aufgabe einmal vor, während \(agent.name) zuschaut; danach kann \(agent.name) sie allein"))
    }
}
