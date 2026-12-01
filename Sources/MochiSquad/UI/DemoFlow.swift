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

    /// One step changed or taken out on the card: written into the skill at once.
    func editStep(_ agent: UUID, index: Int, to text: String?, skills: SkillStore) {
        guard var proposal = proposals[agent] else { return }
        let changed = DemoBrief.replacingStep(index, with: text, in: proposal.text)
        guard changed != proposal.text, let skill = skills.rewrite(proposal.skill, text: changed) else { return }
        proposal.text = changed
        proposal.skill = skill
        // What was tried before was the old way.
        proposal.trial = nil
        proposals[agent] = proposal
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
        if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(CGPoint(x: screen.midX - size.width / 2, y: screen.maxY - size.height - 10))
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
                        Text(t("\(session.log.steps) steps", "\(session.log.steps) Schritte"))
                            .font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim).monospacedDigit()
                            .contentTransition(.numericText())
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
            return recorder.latest ?? t("Do the task as you always do.", "Mach die Aufgabe wie immer.")
        }

        /// The Mochi in a recording ring that breathes; it leans towards the pointer and hops at each step.
        private var mochi: some View {
            TimelineView(.periodic(from: .now, by: still ? 3600 : 1.0 / 12)) { _ in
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
            let anchor = CGPoint(x: screen.midX - 180, y: screen.maxY - 40)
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

/// A Mochi with a soft halo in its own colour.
private struct HaloMochi: View {
    let key: String
    var size: CGFloat = 64
    var body: some View {
        ZStack {
            Circle().fill(DemoTint.of(key).opacity(0.22)).frame(width: size * 1.3, height: size * 1.3).blur(radius: size * 0.45)
            MochiAvatar(key: key, size: size)
        }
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
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var settings: SettingsStore

    private var tint: Color { DemoTint.of(agent.avatar) }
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
                FactChip(icon: "list.number", text: t("\(session.log.steps) steps", "\(session.log.steps) Schritte"))
                FactChip(icon: "photo.on.rectangle", text: t("\(session.log.shots.count) pictures", "\(session.log.shots.count) Bilder"))
                if !session.log.narration.isEmpty { FactChip(icon: "waveform", text: t("with your words", "mit deinen Worten")) }
                if session.log.hiddenMoments > 0 {
                    FactChip(icon: "lock.fill", text: session.log.hiddenMoments == 1 ? t("1 private moment left out", "1 privater Moment ausgelassen")
                             : t("\(session.log.hiddenMoments) private moments left out", "\(session.log.hiddenMoments) private Momente ausgelassen"), tint: Desk.success)
                }
            }
            .padding(.horizontal, 26).padding(.top, 14)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 172), spacing: 14)], spacing: 16) {
                    ForEach(shots, id: \.event.id) { item in tile(item.index, item.event) }
                }
                .padding(.horizontal, 26).padding(.vertical, 18)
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
        .frame(width: 660).demoSurface(tint).preferredColorScheme(.dark).foregroundStyle(Desk.text)
    }

    private func tile(_ number: Int, _ event: DemoEvent) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                if let shot = event.shot, let image = NSImage(contentsOf: session.folder.appendingPathComponent(shot)) {
                    Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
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
        .transition(.scale(scale: 0.9).combined(with: .opacity))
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
    @State private var shimmer = false

    private var tint: Color { DemoTint.of(agent.avatar) }

    var body: some View {
        if let waiting = center.pending[agent.id] { reading(waiting) }
        if let proposal = center.proposals[agent.id] { card(proposal).rise(0, distance: 10) }
    }

    private func reading(_ waiting: DemoCenter.Pending) -> some View {
        HStack(spacing: 14) {
            MochiAvatar(key: agent.avatar, size: 38, working: true)
            VStack(alignment: .leading, spacing: 6) {
                Text(t("\(agent.name) is going through what you showed", "\(agent.name) geht durch, was du gezeigt hast"))
                    .font(.system(size: 13.5, weight: .semibold))
                Text(t("\(waiting.steps) steps · \(waiting.pictures) pictures", "\(waiting.steps) Schritte · \(waiting.pictures) Bilder"))
                    .font(.system(size: 12)).foregroundStyle(Desk.faint).monospacedDigit()
                GeometryReader { geometry in
                    Capsule().fill(Color.white.opacity(0.06))
                        .overlay(alignment: .leading) {
                            Capsule().fill(LinearGradient(colors: [tint.opacity(0), tint, tint.opacity(0)], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geometry.size.width * 0.35)
                                .offset(x: still ? geometry.size.width * 0.32 : (shimmer ? geometry.size.width : -geometry.size.width * 0.35))
                        }
                        .clipShape(Capsule())
                }
                .frame(height: 3)
            }
            Spacer(minLength: 12)
            Button(t("Stop waiting", "Nicht mehr warten")) { center.abandon(agent.id) }.buttonStyle(.pill)
        }
        .padding(16).demoSurface(tint, radius: 18)
        .frame(maxWidth: 720, alignment: .leading)
        .onAppear { if !still { withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) { shimmer = true } } }
    }

    private func card(_ proposal: DemoCenter.Proposal) -> some View {
        let steps = DemoBrief.skillSteps(proposal.text)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                HaloMochi(key: agent.avatar, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("LEARNED", "GELERNT")).font(.system(size: 10.5, weight: .bold)).tracking(1.2).foregroundStyle(tint)
                    Text(proposal.skill.name).font(.system(size: 17, weight: .semibold))
                }
                Spacer()
                FactChip(icon: "graduationcap.fill", text: t("Skill of \(agent.name)", "Skill von \(agent.name)"))
            }
            if !proposal.skill.description.isEmpty {
                Text(proposal.skill.description).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            if !steps.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        stepRow(index, step, last: index == steps.count - 1, proposal: proposal)
                    }
                }
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if steps.contains(where: { $0.mark == "screen" }), agent.computerUse != true {
                Label(t("A step needs the screen, and \(agent.name) may not operate it. In the trial run \(agent.name) asks you to do that step, or you switch on “Operate the computer” for \(agent.name).",
                        "Ein Schritt braucht den Bildschirm, und \(agent.name) darf ihn nicht bedienen. Im Probelauf bittet \(agent.name) dich um diesen Schritt, oder du schaltest „Computer bedienen“ für \(agent.name) ein."),
                      systemImage: "hand.raised").font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            trialLine(proposal)
            HStack(spacing: 8) {
                Button(t("Not quite", "Stimmt nicht ganz")) { center.correct(agent, nav: nav) }.buttonStyle(.pill)
                    .help(t("Tell \(agent.name) in the chat what to change, or change a step right here.", "Sag \(agent.name) im Chat, was anders sein soll, oder änder einen Schritt direkt hier."))
                Spacer(minLength: 8)
                if proposal.trial == .passed {
                    Button(t("Try again", "Nochmal probieren")) { center.tryOnce(agent, manager: manager) }.buttonStyle(.pill)
                    Button { center.makeRoutine(agent, nav: nav) } label: {
                        Label(t("From now on, regularly", "Ab jetzt regelmäßig"), systemImage: "repeat").font(.system(size: 13, weight: .semibold))
                    }.buttonStyle(.primaryPill)
                } else {
                    Button { center.tryOnce(agent, manager: manager) } label: {
                        Label(proposal.trialAsked ? t("Try again", "Nochmal probieren") : t("Do it once, I'll watch", "Mach's einmal, ich schaue zu"),
                              systemImage: "play.fill").font(.system(size: 13, weight: .semibold))
                    }.buttonStyle(.primaryPill)
                }
            }
        }
        .padding(18).demoSurface(tint, radius: 20)
        .frame(maxWidth: 720, alignment: .leading)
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
                    Button(t("Save", "Sichern")) { save(index) }.buttonStyle(.primaryPill)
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
