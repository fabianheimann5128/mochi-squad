import AppKit
import SwiftTerm
import SwiftUI

/// State of the agent programs (from launcher.py status).
struct ClientStatus: Decodable {
    struct Entry: Decodable {
        let installed, loggedIn: Bool
        let path, detail: String
        /// "2.1.131"; empty when the client did not say (older helpers leave it out).
        var version: String? = nil
        /// How the client is updated (launcher.update_plan).
        var update: UpdateRoute? = nil
        /// How it is signed in: "subscription", "api" (an API key, billed per use) or empty when unknown.
        var method: String? = nil
        /// What went wrong while looking for this program (the other one is looked at all the same).
        var problem: String? = nil
        var clientVersion: ClientVersion? { version.flatMap(ClientVersion.init) }
    }
    struct UpdateRoute: Decodable, Equatable {
        let how: String
        /// The app can run the update itself; otherwise `instruction` is the one line to follow.
        let automatic: Bool
        let instruction: String
    }
    let claude: Entry
    let codex: Entry
    /// Sign-in state of extra plans by id alone (older helpers); two programs' plans with the same id share one entry.
    let accounts: [String: Bool]?
    /// Sign-in state of extra plans by program and id ("codex:work", like the usage numbers).
    let plans: [String: Bool]?
    func entry(_ provider: Provider) -> Entry { provider == .claude ? claude : codex }
    /// Whether an extra plan is signed in, told apart by its program.
    func signedIn(_ provider: Provider, _ account: String) -> Bool {
        if let plans { return plans[Agent.planID(provider, account)] == true }
        return accounts?[account] == true
    }
    var allReady: Bool { claude.loggedIn && codex.loggedIn }
    /// What the setup shows of the state, to tell whether a look changed anything.
    var fingerprint: String {
        [claude, codex].map { "\($0.installed)\($0.loggedIn)\($0.version ?? "")\($0.problem ?? "")" }.joined(separator: "|")
    }
    static func load() async -> ClientStatus? {
        let status = try? await PythonTool.run("launcher", ["status"], as: ClientStatus.self)
        // Every look also tells the update card which versions are installed now.
        if let status { await MainActor.run { ClientUpdater.shared.absorb(status) } }
        return status
    }
}

/// Row for an agent program: status, sign-in with the own subscription, or install guide.
struct ClientRow: View {
    let provider: Provider
    let entry: ClientStatus.Entry?
    /// Models the program has to run (the user's agents, or the default for a first agent): an update is offered
    /// here when the installed version is too old for one of them.
    var models: [String] = []
    /// After a good update.
    var updated: () -> Void = {}
    /// Installs the missing program in the app; without it the row only links to the guide.
    var install: (() -> Void)? = nil
    /// Inside a settings group the row has no frame of its own.
    var framed = true
    let login: () -> Void
    @ObservedObject private var updater = ClientUpdater.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            row
            if let entry, entry.installed, let outdated = ClientCheck.needed(provider, models: models, installed: updater.versions[provider] ?? entry.clientVersion) {
                ClientUpdateCard(outdated: outdated, restart: updated, compact: true)
            }
        }
    }

    private var row: some View {
        HStack(spacing: 12) {
            BrandMark(kind: provider == .claude ? .claude : .codex, ready: entry?.loggedIn == true, size: 30)
                .opacity(entry?.installed == false ? 0.55 : 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(provider.title).font(.system(size: 14, weight: .medium))
                Text(text).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
            }
            Spacer()
            if let entry {
                if !entry.installed {
                    if let install {
                        Button(t("Install", "Installieren"), action: install).buttonStyle(.primaryPill)
                            .help(t("Installs \(provider.title) with its official installer. No admin password needed.",
                                    "Installiert \(provider.title) mit dem offiziellen Installer. Kein Admin-Passwort nötig."))
                    } else {
                        Button(t("Guide", "Anleitung")) { NSWorkspace.shared.open(provider.guide) }.buttonStyle(.pill)
                    }
                } else if !entry.loggedIn {
                    Button(t("Sign in", "Anmelden"), action: login).buttonStyle(.primaryPill)
                }
            }
        }
        .padding(.horizontal, framed ? 14 : 0).frame(height: 54)
        .background { if framed { RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Desk.card) } }
    }

    private var text: String {
        guard let entry else { return t("checking …", "wird geprüft …") }
        if let problem = entry.problem, !problem.isEmpty { return problem }
        if !entry.installed { return install == nil ? t("not installed", "nicht installiert") : t("not installed yet · one click", "noch nicht installiert · ein Klick") }
        let plan = provider == .claude ? "Claude" : "ChatGPT"
        let version = (updater.versions[provider] ?? entry.clientVersion).map { " · \($0)" } ?? ""
        return (entry.loggedIn ? Self.signedIn(entry.method, plan: plan)
                : t("installed · sign in with your \(plan) plan", "installiert · mit deinem \(plan)-Abo anmelden")) + version
    }

    /// The sign-in a program reports, so a user who wants their plan sees an API key before the first task.
    static func signedIn(_ method: String?, plan: String) -> String {
        switch method {
        case "subscription": return t("signed in with your \(plan) plan", "mit deinem \(plan)-Abo angemeldet")
        case "api": return t("signed in with an API key (billed per use, not your plan)", "mit API-Schlüssel angemeldet (Abrechnung nach Verbrauch, nicht über dein Abo)")
        default: return t("signed in", "angemeldet")
        }
    }
}

/// Sign-in in the real client: the browser opens, afterwards the window closes by itself.
struct LoginSheet: View {
    let provider: Provider
    /// Extra ChatGPT subscription being signed in; empty for the regular sign-in.
    var account = ""
    let done: () -> Void
    @Environment(\.dismiss) private var dismiss

    @StateObject private var handle = TerminalHandle()
    @State private var code = ""
    @State private var showCode = false
    @State private var showOutput = false

    var body: some View {
        // Only the browser matters: the program runs out of sight (one click shows it), a code goes in through a field.
        VStack(spacing: 16) {
            MochiAvatar(key: MochiLook.coordinator.key, size: 72, working: true)
            VStack(spacing: 6) {
                Text(t("Sign in in your browser", "Melde dich im Browser an")).font(.system(size: 20, weight: .bold))
                Text(t("Your browser opens in a moment. Sign in there with your \(provider == .claude ? "Claude" : "ChatGPT") subscription and confirm. This window closes by itself.",
                       "Gleich öffnet sich dein Browser. Melde dich dort mit deinem \(provider == .claude ? "Claude" : "ChatGPT")-Abo an und bestätige. Dieses Fenster schließt sich von selbst."))
                    .font(.system(size: 13.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(t("Waiting for your sign-in …", "Warte auf deine Anmeldung …")).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
            }
            HStack(spacing: 10) {
                if let link = handle.link {
                    Button(t("Open the browser again", "Browser erneut öffnen")) { NSWorkspace.shared.open(link) }.buttonStyle(.pill)
                }
                Button(showCode ? t("Hide code field", "Codefeld ausblenden") : t("The browser shows a code", "Der Browser zeigt einen Code")) {
                    withAnimation(.easeOut(duration: 0.15)) { showCode.toggle() }
                }.buttonStyle(.pill)
            }
            if showCode {
                HStack(spacing: 8) {
                    TextField(t("Paste the code here", "Code hier einfügen"), text: $code).textFieldStyle(.plain).font(.system(size: 13, design: .monospaced))
                        .padding(.horizontal, 12).frame(height: 36).field(10).onSubmit(sendCode)
                    Button(t("Send", "Senden"), action: sendCode).buttonStyle(.primaryPill).disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            // The program keeps running here even while hidden.
            LoginTerminal(provider: provider, account: account, handle: handle) { dismiss(); done() }
                .frame(width: 472, height: showOutput ? 220 : 1).opacity(showOutput ? 1 : 0)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack {
                Button(showOutput ? t("Hide program output", "Programmausgabe ausblenden") : t("Show program output", "Programmausgabe zeigen")) {
                    withAnimation(.easeOut(duration: 0.15)) { showOutput.toggle() }
                }
                .buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
                Spacer()
                Button(t("Close", "Schließen")) { dismiss(); done() }.buttonStyle(.pill).keyboardShortcut(.cancelAction)
            }
        }
        .padding(24).frame(width: 520).dialogStyle()
    }

    private func sendCode() {
        handle.enterCode(code)
        code = ""
    }
}

/// Reaches the program running in a hidden launcher terminal: the sign-in address it printed, and a code to type in.
@MainActor final class TerminalHandle: ObservableObject {
    weak var view: LocalProcessTerminalView?
    @Published var link: URL?

    func enterCode(_ code: String) {
        let clean = String(code.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || "-_#.".unicodeScalars.contains($0) }.map(Character.init))
        guard let view, view.process.running, !clean.isEmpty, clean.count <= 512 else { return }
        view.send(txt: clean + "\r")
    }

    /// Reads the screen for the provider's sign-in address (AgentSession.signInLink).
    func look() {
        guard link == nil, let view else { return }
        let screen = view.getTerminal()
        let text = (0..<screen.rows).compactMap { screen.getLine(row: $0)?.translateToString(trimRight: true) }.joined(separator: "\n")
        link = AgentSession.signInLink(text)
    }
}

/// Installs a missing agent program: the official installer runs visibly in a small terminal, then sign-in follows.
struct InstallSheet: View {
    let provider: Provider
    /// After the window closed; `installed` when the program is there now.
    let done: (_ installed: Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var outcome: Int32?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(t("Install \(provider.title)", "\(provider.title) installieren")).font(.system(size: 17, weight: .semibold))
                Spacer()
                Button(outcome == 0 ? t("Continue to sign-in", "Weiter zur Anmeldung") : t("Close", "Schließen")) { dismiss(); done(outcome == 0) }
                    .buttonStyle(outcome == 0 ? .primaryPill : .pill).keyboardShortcut(outcome == 0 ? .defaultAction : .cancelAction)
            }
            Text(outcome == 0
                 ? t("Done. Next you sign in with your \(provider == .claude ? "Claude" : "ChatGPT") subscription.",
                     "Fertig. Als Nächstes meldest du dich mit deinem \(provider == .claude ? "Claude" : "ChatGPT")-Abo an.")
                 : outcome == nil
                 ? t("The official installer is running. This takes a minute or two; you can watch it below. No admin password is needed.",
                     "Der offizielle Installer läuft. Das dauert ein, zwei Minuten; unten siehst du, was passiert. Ein Admin-Passwort ist nicht nötig.")
                 : t("That didn't work. The lines below say why. You can close this and try again, or use the guide.",
                     "Das hat nicht geklappt. Die Zeilen unten sagen, warum. Du kannst schließen und es erneut versuchen oder die Anleitung nutzen."))
                .explanation()
            LauncherTerminal(arguments: ["install", provider.rawValue]) { code in
                withAnimation(.easeOut(duration: 0.2)) { outcome = code ?? 1 }
            }
            .frame(width: 640, height: 260).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            if let code = outcome, code != 0 {
                Button(t("Open the guide", "Anleitung öffnen")) { NSWorkspace.shared.open(provider.guide) }.buttonStyle(.pill)
            }
        }.padding(20).dialogStyle()
    }
}

extension Provider {
    /// The program's own installation guide.
    var guide: URL { URL(string: self == .claude ? "https://docs.claude.com/claude-code" : "https://developers.openai.com/codex/cli")! }
}

private struct LoginTerminal: View {
    let provider: Provider
    let account: String
    var handle: TerminalHandle? = nil
    let finished: () -> Void
    var body: some View {
        LauncherTerminal(arguments: ["login", provider.rawValue] + (account.isEmpty ? [] : [account]), handle: handle) { code in
            guard code == 0 else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { finished() }
        }
    }
}

/// A launcher command in a small terminal of its own, so that the user sees and can answer what it asks.
private struct LauncherTerminal: NSViewRepresentable {
    let arguments: [String]
    var handle: TerminalHandle? = nil
    let finished: (Int32?) -> Void

    final class Coordinator: NSObject, LocalProcessTerminalViewDelegate {
        let finished: (Int32?) -> Void
        init(finished: @escaping (Int32?) -> Void) { self.finished = finished }
        func processTerminated(source: TerminalView, exitCode: Int32?) {
            DispatchQueue.main.async { self.finished(exitCode) }
        }
        func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
        func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
        func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    }

    func makeCoordinator() -> Coordinator { Coordinator(finished: finished) }

    func makeNSView(context: Context) -> LocalProcessTerminalView {
        let view = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 640, height: 300))
        view.processDelegate = context.coordinator
        view.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        view.nativeBackgroundColor = NSColor(srgbRed: 0.08, green: 0.08, blue: 0.08, alpha: 1)
        view.nativeForegroundColor = NSColor(white: 0.93, alpha: 1)
        if let launcher = AppPaths.script("launcher") {
            var env = AppPaths.helperEnvironment()
            env["TERM"] = "xterm-256color"
            env["PATH"] = (env["PATH"] ?? "/usr/bin:/bin") + ":" + NSHomeDirectory() + "/.local/bin:/opt/homebrew/bin:/usr/local/bin"
            view.startProcess(executable: AppPaths.python.path, args: ["-B", launcher.path] + arguments,
                              environment: env.map { $0.key + "=" + $0.value })
        }
        DispatchQueue.main.async { view.window?.makeFirstResponder(view) }
        if let handle {
            handle.view = view
            // The address appears within a few seconds; look a few times, then stop.
            for delay in [1.5, 3, 5, 8] { DispatchQueue.main.asyncAfter(deadline: .now() + delay) { handle.look() } }
        }
        return view
    }
    func updateNSView(_ nsView: LocalProcessTerminalView, context: Context) {}
    /// Closing the window also cancels what runs in it.
    static func dismantleNSView(_ nsView: LocalProcessTerminalView, coordinator: Coordinator) {
        if nsView.process.running { nsView.terminate() }
    }
}

/// Shown under the coordinator's name when it cannot be used.
var coordinatorNameRule: String {
    t("Pick another name: at most 40 characters, without @ or colons, not a word like “all”, and not the name or the start of the name of an agent or group in one of your squads.",
      "Wähle einen anderen Namen: höchstens 40 Zeichen, ohne @ und Doppelpunkt, kein Wort wie „alle“ und nicht der Name oder Namensanfang eines Agenten oder einer Gruppe in einem deiner Squads.")
}

/// First setup in four steps: language and name, project, agent programs, and the phone.
struct Onboarding: View {
    /// The pause before the next look at the programs: 5 s after a change, then twice as long each time, at most 30 s.
    static func nextPause(after pause: Double, changed: Bool) -> Double { changed ? 5 : min(30, pause * 2) }
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @State private var step = 0
    @State private var name = ""
    @State private var coordinator = "Mochi"
    @State private var folder: URL?
    @State private var status: ClientStatus?
    @State private var login: Provider?
    @State private var installing: Provider?
    /// The Dock is changed (and reloaded) only when the user ticks the box.
    @State private var keepInDock = false
    /// Checked in the background when the window appears: never while SwiftUI lays out the form (see pythonAvailable).
    @State private var toolsMissing = false
    /// True once the first look at the programs has ended, found or not: a look that fails never locks the setup.
    @State private var looked = false
    @State private var folderProblem: String?
    @State private var toolsInstalling = false
    /// Suggestion for the first project so nobody has to look for a folder first. It is created only at the end.
    static let starterFolder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Mochi Squad", isDirectory: true)

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(spacing: 22) {
                // Mochi breathes and blinks while it walks the user through setup.
                MochiAvatar(key: MochiLook.coordinator.key, size: 96, working: true)
                // In a ZStack the old and the new step cross over in one place instead of stacking.
                ZStack { Group {
                    // Two screens (01.12.2026): who you are with the squad's folder, then the subscription. The coordinator
                    // keeps its name "Mochi" (Settings can change it), the phone comes later in the settings.
                    switch step {
                    case 0: welcome
                    default: clients
                    }
                }
                .frame(width: 460)
                .id(step)
                .transition(.asymmetric(insertion: .opacity.combined(with: .offset(x: 24)), removal: .opacity.combined(with: .offset(x: -24))))
                }
            }
            .animation(.spring(response: 0.42, dampingFraction: 0.86), value: step)
            Spacer()
            HStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { index in
                    Capsule().fill(index == step ? Desk.text : Desk.edge).frame(width: index == step ? 18 : 6, height: 6)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: step)
            .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Desk.canvas)
        .onAppear {
            // Suggest the first name from the macOS account so that one click on "Continue" is usually enough.
            name = settings.value.ownerName.isEmpty ? String(NSFullUserName().split(separator: " ").first ?? "") : settings.value.ownerName
            coordinator = settings.value.coordinatorName
            folder = settings.projects.first ?? Self.starterFolder
        }
        .task {
            toolsMissing = !(await Task.detached(priority: .userInitiated) { AppPaths.pythonAvailable }.value)
            status = await ClientStatus.load()
            looked = true
        }
        .sheet(item: $login) { provider in
            LoginSheet(provider: provider) { Task { status = await ClientStatus.load() } }
        }
        .sheet(item: $installing) { provider in
            InstallSheet(provider: provider) { installed in afterInstall(provider, installed) }
        }
    }

    private var welcome: some View {
        VStack(spacing: 14) {
            // The language comes first; switching rebuilds the window, so what was typed is kept in the settings.
            PillPicker(selection: Binding(get: { settings.language }, set: { chosen in
                settings.value.ownerName = name.trimmingCharacters(in: .whitespaces)
                settings.value.language = chosen
            }), options: Language.allCases.map { ($0, $0.title) })
            title(t("Welcome to Mochi Squad", "Willkommen bei Mochi Squad"), t("One assistant for everything, on your Mac.", "Ein Assistent für alles, auf deinem Mac."))
            if toolsMissing { toolsCard }
            field(t("What is your name?", "Wie heißt du?"), t("Your first name", "Dein Vorname"), $name)
            // The squad's folder as one quiet line: the suggestion fits almost everyone.
            Button(action: pickFolder) {
                HStack(spacing: 6) {
                    Image(systemName: "folder").font(.system(size: 11.5))
                    Text(folder?.path.replacingOccurrences(of: NSHomeDirectory(), with: "~") ?? t("Choose folder …", "Ordner wählen …"))
                        .lineLimit(1).truncationMode(.head)
                    Text("·")
                    Text(t("Change", "Ändern")).underline()
                }.font(.system(size: 12.5)).foregroundStyle(Desk.dim).contentShape(Rectangle())
            }.buttonStyle(.press).help(t("The folder your first squad works in", "Der Ordner, in dem dein erster Squad arbeitet"))
            if let folderProblem { note(folderProblem, Desk.warning) }
            else if !folderAllowed { note(SettingsStore.refusedProject, Desk.warning) }
            Button(t("Continue", "Weiter")) {
                folderProblem = folder.flatMap(Self.folderProblem)
                if folderProblem == nil { step = 1 }
            }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || toolsMissing || !folderAllowed)
        }
    }

    private var clients: some View {
        VStack(spacing: 14) {
            title(t("Sign in with your subscription", "Mit deinem Abo anmelden"),
                  t("Your Claude or ChatGPT subscription; one is enough.", "Dein Claude- oder ChatGPT-Abo; eines genügt."))
            // Who has no plan yet learns here which one works and where to get it, not only at the sign-in.
            Text(LocalizedStringKey(Self.planHint)).font(.system(size: 12.5)).foregroundStyle(Desk.dim).tint(Desk.accent)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .padding(.top, -10)
            ForEach(Provider.allCases) { provider in
                // The first agent gets the default model: offer the update before it starts.
                ClientRow(provider: provider, entry: status?.entry(provider), models: provider == .claude ? [ClaudeModels.standard] : [],
                          install: { installing = provider }) { login = provider }
            }
            if let status, status.claude.installed || status.codex.installed {
                // The program the coordinator will really get (Workspace.coordinatorProvider), said before it starts.
                let program = Workspace.coordinatorProvider(status).title
                note(t("\(coordinatorName) will run with \(program).", "\(coordinatorName) läuft mit \(program)."), Desk.dim)
            }
            // Only a copy in the Applications folder may go into the Dock, and only when the user ticks it.
            if Dock.canKeep, !Dock.containsApp {
                Toggle(t("Keep Mochi Squad in the Dock", "Mochi Squad im Dock behalten"), isOn: $keepInDock)
                    .toggleStyle(.checkbox).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                    .help(t("The Dock reloads once to show the icon.", "Das Dock lädt einmal neu, um das Symbol zu zeigen."))
            }
            let missing = Self.notReady(status)
            if let missing { note(missing, Desk.dim) }
            HStack(spacing: 10) {
                Button(t("Back", "Zurück")) { step = 0 }.buttonStyle(.pill)
                Button(t("Let's go", "Los geht's"), action: complete).buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
                    .disabled(missing != nil)
            }
            if missing != nil, looked {
                // A way out for whoever wants to look around first; it says plainly that Mochi cannot work yet.
                Button(t("Set up later; Mochi cannot work until then", "Später einrichten; bis dahin kann Mochi nicht arbeiten"), action: complete)
                    .buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.faint)
            }
        }
        .task {
            // While this step is open, detect newly installed or signed-in programs by itself: every 5 seconds while
            // something changes, then less often (up to 30 s), and not at all while the app is in the background.
            var pause = 5.0
            while !Task.isCancelled, status?.allReady != true {
                try? await Task.sleep(for: .seconds(pause))
                guard login == nil, NSApplication.shared.isActive else { continue }
                let fresh = await ClientStatus.load()
                pause = Self.nextPause(after: pause, changed: fresh.map(\.fingerprint) != status.map(\.fingerprint))
                if let fresh { status = fresh }
            }
        }
        // Back in front: look at once (something may have been installed meanwhile).
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            guard login == nil, status?.allReady != true else { return }
            Task { if let fresh = await ClientStatus.load() { status = fresh } }
        }
    }

    /// After an install the sign-in follows right away, once the install window is gone.
    private func afterInstall(_ provider: Provider, _ installed: Bool) {
        Task {
            status = await ClientStatus.load()
            guard installed, status?.entry(provider).loggedIn == false else { return }
            try? await Task.sleep(for: .milliseconds(450))
            login = provider
        }
    }

    /// Why “Let's go” cannot be pressed yet, in one line, or nil once Claude Code or Codex is installed and signed in.
    static func notReady(_ status: ClientStatus?) -> String? {
        guard let status else { return t("Looking for Claude Code and Codex on this Mac …", "Suche Claude Code und Codex auf diesem Mac …") }
        if status.claude.loggedIn || status.codex.loggedIn { return nil }
        if !status.claude.installed && !status.codex.installed {
            return t("Click “Install” next to one of the two. If you're unsure, take Claude Code.",
                     "Klick bei einem der beiden auf „Installieren“. Wenn du unsicher bist, nimm Claude Code.")
        }
        return t("Sign in to one of the two; then Mochi can start.", "Melde dich bei einem der beiden an; dann kann Mochi loslegen.")
    }

    /// Which paid plan works and where to get one (Markdown links).
    static var planHint: String {
        t("You need Claude Pro, Max or Ultra – or ChatGPT Plus or Pro. A Team, Enterprise or Business seat works too. No plan yet? [Claude plans](https://claude.com/pricing) · [ChatGPT plans](https://chatgpt.com/pricing)",
          "Du brauchst Claude Pro, Max oder Ultra – oder ChatGPT Plus oder Pro. Ein Team-, Enterprise- oder Business-Platz geht auch. Noch kein Abo? [Claude-Abos](https://claude.com/pricing) · [ChatGPT-Abos](https://chatgpt.com/pricing)")
    }

    private var folderAllowed: Bool { folder.map { SettingsStore.projectAllowed($0) } ?? false }

    private var coordinatorName: String {
        let trimmed = coordinator.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "Mochi" : trimmed
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false; panel.canChooseDirectories = true; panel.canCreateDirectories = true
        panel.prompt = t("Choose folder", "Ordner wählen")
        if panel.runModal() == .OK { folder = panel.url?.standardizedFileURL.resolvingSymlinksInPath(); folderProblem = nil }
    }

    /// Why the folder cannot become the squad's folder, or nil: a file of that name is in the way, or it cannot be
    /// created or written.
    static func folderProblem(_ folder: URL) -> String? {
        let fm = FileManager.default
        var directory: ObjCBool = false
        if fm.fileExists(atPath: folder.path, isDirectory: &directory) {
            if !directory.boolValue {
                return t("There is a file named “\(folder.lastPathComponent)” at this place, so the folder cannot be created. Choose another folder.",
                         "An dieser Stelle liegt eine Datei „\(folder.lastPathComponent)“, darum lässt sich der Ordner nicht anlegen. Wähle einen anderen Ordner.")
            }
            return fm.isWritableFile(atPath: folder.path) ? nil
                : t("Mochi Squad may not write in this folder. Choose another folder.", "Mochi Squad darf in diesen Ordner nicht schreiben. Wähle einen anderen Ordner.")
        }
        var parent = folder.deletingLastPathComponent()
        while !fm.fileExists(atPath: parent.path), parent.path != "/" { parent = parent.deletingLastPathComponent() }
        return fm.isWritableFile(atPath: parent.path) ? nil
            : t("The folder cannot be created here. Choose another folder.", "Der Ordner lässt sich hier nicht anlegen. Wähle einen anderen Ordner.")
    }

    private func complete() {
        guard let folder, folderAllowed else { step = 0; return }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            // Back to the folder, with the reason, instead of a button that seems to do nothing.
            folderProblem = Self.folderProblem(folder) ?? error.localizedDescription
            step = 0
            return
        }
        settings.value.ownerName = name.trimmingCharacters(in: .whitespaces)
        settings.value.coordinatorName = coordinatorName
        settings.addProject(folder)
        if keepInDock { Dock.keepApp() }
        // The workspace creates the coordinator when it opens the project, with the program that is really installed.
        agents.renameCoordinators(to: coordinatorName)
        settings.value.onboarded = true
    }

    private func title(_ head: String, _ text: String) -> some View {
        VStack(spacing: 8) {
            Text(head).font(.system(size: 24, weight: .semibold)).multilineTextAlignment(.center)
            Text(text).font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }.padding(.bottom, 6)
    }

    /// Mochi Squad's helpers run on the Python of Apple's command line tools. A Mac without them gets the tools from
    /// Apple's own installer with one click, and setup continues by itself as soon as they are there.
    private var toolsCard: some View {
        VStack(spacing: 10) {
            note(toolsInstalling
                 ? t("Follow the installer macOS opened. Mochi Squad continues by itself once it is done, usually after a few minutes.",
                     "Folge dem Installationsfenster von macOS. Mochi Squad macht danach von selbst weiter, meist nach ein paar Minuten.")
                 : t("Mochi Squad needs Apple's free command line tools. They are installed by macOS itself.",
                     "Mochi Squad braucht die kostenlosen Befehlszeilenwerkzeuge von Apple. macOS installiert sie selbst."), toolsInstalling ? Desk.dim : Desk.warning)
            if toolsInstalling {
                ProgressView().controlSize(.small)
                // Whoever closed Apple's window by mistake gets it back here.
                Button(t("Open the installer again", "Installationsfenster erneut öffnen"), action: installTools)
                    .buttonStyle(.press).font(.system(size: 12)).foregroundStyle(Desk.dim)
            } else {
                Button(t("Install command line tools", "Befehlszeilenwerkzeuge installieren"), action: installTools).buttonStyle(.pill)
            }
        }
    }

    private func installTools() {
        let installer = Process()
        installer.executableURL = URL(fileURLWithPath: "/usr/bin/xcode-select")
        installer.arguments = ["--install"]
        installer.standardOutput = FileHandle.nullDevice
        installer.standardError = FileHandle.nullDevice
        try? installer.run()
        guard !toolsInstalling else { return }
        toolsInstalling = true
        Task {
            // The check is cheap; asking every few seconds is enough for an installation that takes minutes.
            while toolsMissing {
                try? await Task.sleep(for: .seconds(3))
                let ready = await Task.detached { AppPaths.pythonAvailable }.value
                if ready { toolsMissing = false; toolsInstalling = false }
            }
        }
    }

    private func note(_ text: String, _ color: SwiftUI.Color) -> some View {
        Text(text).font(.system(size: 12.5)).foregroundStyle(color).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
    }

    private func field(_ label: String, _ placeholder: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
            TextField(placeholder, text: text).textFieldStyle(.plain).font(.system(size: 14)).padding(.horizontal, 14).frame(height: 40).field(12)
        }
    }
}

/// Settings: names, language, agent programs, subscriptions, messengers, Dock.
struct SettingsView: View {
    /// Leaves the page (what was typed is kept first).
    var close: () -> Void = {}
    @State private var section = Section.general
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var coordinator = ""
    @State private var status: ClientStatus?
    @State private var login: Provider?
    @State private var installing: Provider?
    @State private var accountLogin: Account?
    @State private var removing: Account?
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var nav: Navigation
    @State private var newAccount = ""
    @State private var newClaudeAccount = ""
    @State private var wakeOn = MacWake.enabled
    @State private var wakeIssue = false
    @ObservedObject private var pulse = Pulse.shared

    /// The parts of the settings, as in macOS System Settings: one at a time, chosen on the left.
    enum Section: String, CaseIterable, Identifiable {
        case general, plans, phone, mac, desk, data
        var id: String { rawValue }
        var title: String {
            switch self {
            case .general: return t("General", "Allgemein")
            case .plans: return t("Plans & programs", "Abos & Programme")
            case .phone: return t("Phone & messengers", "Handy & Messenger")
            case .mac: return t("This Mac", "Dieser Mac")
            case .desk: return t("Desk taps", "Tippen auf den Tisch")
            case .data: return t("Data", "Daten")
            }
        }
        var symbol: String {
            switch self {
            case .general: return "person.crop.circle"
            case .plans: return "creditcard"
            case .phone: return "iphone"
            case .mac: return "desktopcomputer"
            case .desk: return "hand.tap"
            case .data: return "externaldrive"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: "gearshape.fill", title: t("Settings", "Einstellungen"), close: { apply(); close() },
                       closeHelp: t("Close the settings", "Einstellungen schließen")) { EmptyView() }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                sidebar.frame(width: 230)
                Rectangle().fill(Desk.rule).frame(width: 1)
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        Text(section.title).font(.system(size: 24, weight: .bold))
                        content
                    }
                    .frame(maxWidth: 640, alignment: .leading)
                    .padding(.horizontal, 40).padding(.top, 30).padding(.bottom, 48)
                    .frame(maxWidth: .infinity, alignment: .top)
                }
                .id(section)
            }
        }
        .background(Desk.canvas)
        .onAppear {
            name = settings.value.ownerName; coordinator = settings.value.coordinatorName
            // Test copies only: MOCHI_OPEN=settings/<section> opens that section, for screenshots.
            if let open = TestHook.open, open.hasPrefix("settings/"), let picked = Section(rawValue: String(open.dropFirst(9))) { section = picked }
        }
        .onDisappear { apply() }
        .task { status = await ClientStatus.load() }
        .sheet(item: $login) { provider in
            LoginSheet(provider: provider) { Task { status = await ClientStatus.load() } }
        }
        .sheet(item: $installing) { provider in
            InstallSheet(provider: provider) { installed in afterInstall(provider, installed) }
        }
        .sheet(item: $accountLogin) { account in
            LoginSheet(provider: account.program, account: account.id) { Task { status = await ClientStatus.load() } }
        }
        .confirmationDialog(t("Remove plan “\(removing?.name ?? "")”?", "Abo „\(removing?.name ?? "")“ entfernen?"),
                            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button(t("Remove plan and its chat histories", "Abo und seine Verläufe entfernen"), role: .destructive) {
                guard let account = removing else { return }
                // First close the sessions that were started with this plan, whatever their agent is set to now.
                manager.closeSessions(using: account.id, provider: account.program)
                manager.planRemoved(account.id, provider: account.program)
                settings.removeAccount(account)
                agents.releaseAccount(account.id, provider: account.program)
                removing = nil
            }
            Button(t("Cancel", "Abbrechen"), role: .cancel) { removing = nil }
        } message: {
            Text(t("The sign-in and all chat histories of this plan are deleted from this Mac. Agents that use it then work with the main plan.",
                   "Die Anmeldung und alle Chat-Verläufe dieses Abos werden von diesem Mac gelöscht. Agenten, die es nutzen, arbeiten danach mit dem Haupt-Abo."))
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Section.allCases) { item in
                Button { apply(); section = item } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.symbol).font(.system(size: 13, weight: .medium))
                            .foregroundStyle(section == item ? Desk.accent : Desk.dim).frame(width: 20)
                        Text(item.title).font(.system(size: 13.5, weight: section == item ? .semibold : .regular))
                            .foregroundStyle(section == item ? Desk.text : Desk.dim)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12).frame(height: 34)
                    .background(section == item ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .contentShape(Rectangle())
                }.buttonStyle(.press)
            }
            Spacer()
        }.padding(.horizontal, 12).padding(.top, 16)
    }

    @ViewBuilder private var content: some View {
        switch section {
        case .general: general
        case .plans:
            SettingsGroup(title: t("Agent programs", "Agent-Programme"),
                          footer: t("You sign in inside the program with your plan. Mochi Squad stores no passwords.",
                                    "Angemeldet wird im Programm mit deinem Abo. Mochi Squad speichert keine Passwörter.")) {
                ForEach(Array(Provider.allCases.enumerated()), id: \.element) { index, provider in
                    ClientRow(provider: provider, entry: status?.entry(provider), models: agentModels(provider),
                              updated: { manager.restartAfterUpdate(provider) }, install: { installing = provider }, framed: false) { login = provider }
                        .padding(.vertical, 4)
                    if index < Provider.allCases.count - 1 { Rectangle().fill(Desk.rule).frame(height: 1) }
                }
            }
            accountsSection
        case .phone: MessengerSection()
        case .mac: awakeSection
        case .desk: DeskTapSection()
        case .data:
            SettingsGroup {
                SettingsRow(title: t("Keep in the Dock", "Im Dock behalten"),
                            detail: Dock.containsApp ? t("Mochi Squad is in the Dock.", "Mochi Squad ist im Dock.")
                                : Dock.canKeep ? nil : t("Move Mochi Squad into the Applications folder first.", "Leg Mochi Squad zuerst in den Ordner „Programme“.")) {
                    Button(t("Keep", "Behalten")) { Dock.keepApp() }.buttonStyle(.pill).disabled(Dock.containsApp || !Dock.canKeep)
                }
                SettingsRow(title: t("Your data", "Deine Daten"), detail: AppPaths.support.path.replacingOccurrences(of: NSHomeDirectory(), with: "~"), divider: false) {
                    Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.open(AppPaths.support) }.buttonStyle(.pill)
                }
            }
        }
    }

    private var general: some View {
        VStack(alignment: .leading, spacing: 28) {
            SettingsGroup(title: t("You", "Du"),
                          footer: coordinatorRefused ? coordinatorNameRule + " " + t("Until then the name stays “\(settings.value.coordinatorName)”.", "Bis dahin bleibt der Name „\(settings.value.coordinatorName)“.") : nil) {
                SettingsRow(title: t("Your name", "Dein Name")) { textField(t("First name", "Vorname"), $name) }
                SettingsRow(title: t("Your Mochi", "Dein Mochi"), detail: t("The one you talk to about everything. Call it what you like.", "Mit ihm besprichst du alles. Nenn ihn, wie du magst."), divider: false) {
                    textField("Mochi", $coordinator)
                }
            }
            SettingsGroup(title: t("Language", "Sprache")) {
                SettingsRow(title: t("App", "App")) {
                    PillPicker(selection: Binding(get: { settings.language }, set: { chosen in apply(); settings.value.language = chosen }),
                               options: Language.allCases.map { ($0, $0.title) }).fixedSize()
                }
                // The language spoken into the microphone, independent of the interface (dictating German with an English interface, say).
                SettingsRow(title: t("Dictation", "Diktat")) {
                    PillPicker(selection: Binding(get: { settings.value.dictation ?? "" }, set: { chosen in apply(); settings.value.dictation = chosen.isEmpty ? nil : chosen }),
                               options: [("", t("Like the app", "Wie die App")), ("de", "Deutsch"), ("en", "English")]).fixedSize()
                }
                // Off by default: dictation stays on the Mac. On, Apple's servers may help where the Mac cannot recognise alone.
                SettingsRow(title: t("Allow Apple's servers", "Apples Server erlauben"), detail: t("Only when this Mac cannot recognise the language itself.", "Nur wenn dieser Mac die Sprache nicht selbst erkennt."),
                            more: t("Then the recording and the names of your Mochi, its helpers and your squads go to Apple's speech recognition. Off, dictation stays on the Mac or tells you why it cannot start.",
                                 "Dann gehen die Aufnahme und die Namen deines Mochi, seiner Helfer und deiner Squads an Apples Spracherkennung. Aus bleibt das Diktat auf dem Mac oder sagt dir, warum es nicht startet."), divider: false) {
                    Toggle("", isOn: Binding(get: { settings.value.serverDictation == true }, set: { settings.value.serverDictation = $0 ? true : nil }))
                        .toggleStyle(.switch).controlSize(.small).labelsHidden()
                        .accessibilityLabel(t("Allow Apple's servers", "Apples Server erlauben"))
                }
            }
            SettingsGroup(title: t("Help", "Hilfe")) {
                SettingsRow(title: t("Tour", "Tour"), detail: t("Shows you the most important places in the app.", "Zeigt dir die wichtigsten Stellen der App."), divider: false) {
                    Button(t("Show again", "Noch einmal zeigen")) { apply(); close(); nav.tour = .coordinator }.buttonStyle(.pill)
                }
            }
        }
    }

    private func textField(_ placeholder: String, _ text: Binding<String>) -> some View {
        TextField(placeholder, text: text).textFieldStyle(.plain).font(.system(size: 13.5))
            .padding(.horizontal, 10).frame(width: 240, height: 30).field(8)
            .onSubmit(apply)
    }

    /// The models the program runs for the user's agents (stand-ins included), or the default when it has none yet.
    private func agentModels(_ provider: Provider) -> [String] {
        let models = agents.agents.filter { $0.archived != true }.map(\.running).filter { $0.provider == provider }.map(\.model)
        return models.isEmpty && provider == .claude ? [ClaudeModels.standard] : models
    }

    /// Extra ChatGPT subscriptions: each with its own sign-in, selectable per agent.
    /// While an agent works the Mac stays awake anyway; this keeps it awake all the time the app is open.
    private var awakeSection: some View {
        SettingsGroup {
            SettingsRow(title: t("Keep this Mac awake while Mochi Squad is open", "Diesen Mac wach halten, solange Mochi Squad offen ist"),
                        detail: t("For a Mac that runs your Mochi and its helpers around the clock.", "Für einen Mac, der rund um die Uhr für dich arbeitet."),
                        more: t("While an agent works, the Mac stays awake anyway; the screen may turn off.\n\nSwitched on, routines and messages from your phone always find the Mac awake.\n\nA MacBook still sleeps when its lid is closed on battery; plug it in with an external display or use a Mac mini.",
                                "Solange ein Agent arbeitet, bleibt der Mac ohnehin wach; der Bildschirm darf ausgehen.\n\nEingeschaltet treffen Routinen und Nachrichten vom Handy den Mac immer wach an.\n\nEin zugeklapptes MacBook im Akkubetrieb schläft trotzdem; dafür Netzteil und externen Bildschirm nutzen oder einen Mac mini.")) {
                Toggle("", isOn: Binding(get: { settings.value.alwaysAwake == true }, set: { on in
                    settings.value.alwaysAwake = on ? true : nil
                    AppState.shared.manager.keepAwake()
                })).toggleStyle(.switch).controlSize(.small).labelsHidden()
                .accessibilityLabel(t("Keep this Mac awake while Mochi Squad is open", "Diesen Mac wach halten, solange Mochi Squad offen ist"))
            }
            SettingsRow(title: t("Wake this Mac for routines", "Diesen Mac für Routinen aufwecken"),
                        detail: t("Wakes a minute before each routine, then sleeps again.", "Wacht kurz vor jeder Routine auf und schläft danach weiter."),
                        more: t("A sleeping Mac wakes a minute before each routine at a fixed time and goes back to sleep afterwards.\n\nThe first time, macOS asks for your admin password: only the system may wake the Mac.\n\nWith the lid of a MacBook closed this works only on power with an external display.",
                                "Ein schlafender Mac wacht eine Minute vor jeder Routine mit fester Uhrzeit auf und schläft danach wieder ein.\n\nBeim ersten Mal fragt macOS nach deinem Admin-Passwort: Nur das System darf den Mac wecken.\n\nBei zugeklapptem MacBook klappt das nur mit Netzteil und externem Bildschirm."),
                        divider: !(wakeOn && MacWake.outdated)) {
                Toggle("", isOn: Binding(get: { wakeOn }, set: { on in
                    Task {
                        let routines = AppState.shared.routines.routines
                        if await MacWake.set(on, routines: routines) { wakeOn = on } else { wakeIssue = true }
                    }
                })).toggleStyle(.switch).controlSize(.small).labelsHidden()
                .accessibilityLabel(t("Wake this Mac for routines", "Diesen Mac für Routinen aufwecken"))
            }
            if wakeOn, MacWake.outdated {
                HStack(spacing: 10) {
                    Label(t("The wake helper is from an earlier version.", "Der Weck-Helfer stammt aus einer früheren Version."), systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 12)).foregroundStyle(Desk.warning)
                    Spacer(minLength: 0)
                    Button(t("Update", "Aktualisieren")) {
                        Task { if await !MacWake.set(true, routines: AppState.shared.routines.routines) { wakeIssue = true } }
                    }.buttonStyle(.pill)
                }.padding(.vertical, 10)
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
            SettingsRow(title: t("Mochi looks after the squad on its own", "Mochi schaut von selbst nach dem Squad"),
                        detail: t("Checks every 15 minutes and only suggests; nothing happens without you.", "Prüft alle 15 Minuten und schlägt nur vor; ohne dich passiert nichts."),
                        more: t("Every 15 minutes Mochi checks without AI whether something happened: a routine failed, an agent seems stuck, a question has been waiting for an hour, the squad's folder changed.\n\nOnly then does Mochi take a look, and it only suggests: nothing happens until you tap “Do it” here or on your iPhone.\n\nQuiet from 10 pm to 7 am, at most 3 suggestions a day, paused from 80 % usage of your plan.",
                                "Alle 15 Minuten prüft Mochi ohne KI, ob etwas passiert ist: eine Routine ist fehlgeschlagen, ein Agent hängt, eine Frage wartet seit einer Stunde, im Squad-Ordner hat sich etwas geändert.\n\nNur dann schaut Mochi hin, und Mochi schlägt nur vor: Es passiert nichts, bis du hier oder auf dem iPhone auf „Mach“ tippst.\n\nRuhe von 22 bis 7 Uhr, höchstens 3 Vorschläge am Tag, Pause ab 80 % Abo-Verbrauch."),
                        divider: false) {
                Toggle("", isOn: Binding(get: { pulse.enabled }, set: { pulse.setEnabled($0) })).toggleStyle(.switch).controlSize(.small).labelsHidden()
                    .accessibilityLabel(t("Mochi looks after the squad on its own", "Mochi schaut von selbst nach dem Squad"))
            }
            if pulse.enabled, pulse.running == false {
                HStack(spacing: 10) {
                    Label(t("macOS has not started the automatic check yet.", "macOS hat die automatische Prüfung noch nicht gestartet."), systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 12)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button(t("Start again", "Neu starten")) { pulse.setEnabled(false); pulse.setEnabled(true) }.buttonStyle(.pill)
                }.padding(.vertical, 10)
            }
        }
        .alert(t("Waking was not switched on", "Aufwecken wurde nicht eingeschaltet"), isPresented: $wakeIssue) {
            Button("OK") {}
        } message: {
            Text(t("Without the admin password macOS does not let Mochi Squad wake the Mac. Your routines still run, as soon as the Mac is awake.",
                   "Ohne Admin-Passwort lässt macOS Mochi Squad den Mac nicht wecken. Deine Routinen laufen trotzdem, sobald der Mac wach ist."))
        }
    }

    /// Further plans per program: Claude first, then ChatGPT. Each one signs in on its own.
    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 28) {
            SettingsGroup(title: t("More plans", "Weitere Abos"),
                          footer: t("Choose per agent which plan it works with, to spread the usage.",
                                    "Beim Agenten wählst du, mit welchem Abo er arbeitet; so verteilt sich die Nutzung.")) {
                plans(.claude)
                Rectangle().fill(Desk.rule).frame(height: 1)
                plans(.codex)
            }
            SettingsGroup(title: t("When a plan reaches its limit", "Wenn ein Abo am Limit ist")) {
                SettingsRow(title: t("Then", "Dann"), detail: t("The agent goes on with another plan of yours and comes back later.", "Der Agent macht mit einem anderen Abo von dir weiter und kommt später zurück."),
                            more: t("An agent whose plan is used up can go on with another plan of yours: first another plan of the same program, then the other program. For that, its latest chat goes in its original wording to the plan that takes over, which writes a summary, and the chat continues there. Once its own plan starts over, the agent comes back the same way.\n\n“Switch on its own” applies to all squads, and only to another plan of the same program, once the usage numbers confirm the limit. A switch to the other program, and thus to another company, is always asked first.",
                                 "Ein Agent, dessen Abo aufgebraucht ist, kann mit einem anderen Abo von dir weitermachen: zuerst mit einem weiteren Abo desselben Programms, dann mit dem anderen Programm. Dazu geht sein letzter Chat im Wortlaut an das Abo, das übernimmt; es schreibt eine Zusammenfassung, und der Chat geht dort weiter. Sobald sein eigenes Abo neu beginnt, wechselt der Agent auf dieselbe Weise zurück.\n\n„Selbst wechseln“ gilt für alle Squads und nur für ein anderes Abo desselben Programms, sobald die Verbrauchszahlen das Limit bestätigen. Ein Wechsel zum anderen Programm und damit zu einer anderen Firma wird immer vorher gefragt."), divider: false) {
                    PillPicker(selection: Binding(get: { settings.value.fallbackMode },
                                                  set: { settings.value.fallback = $0 == .ask ? nil : $0.rawValue }),
                               options: Fallback.allCases.map { ($0, $0.title) }).fixedSize()
                }
            }
        }
    }

    /// The extra plans of one program inside the group: each with its sign-in state, then a field to add one.
    private func plans(_ provider: Provider) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(provider == .claude ? "Claude" : "ChatGPT").font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                .padding(.top, 10).padding(.bottom, 2)
            ForEach(settings.accounts(for: provider)) { account in
                let ready = status?.signedIn(account.program, account.id) == true
                HStack(spacing: 10) {
                    Image(systemName: ready ? "checkmark.circle.fill" : "person.crop.circle.badge.exclamationmark")
                        .font(.system(size: 15)).foregroundStyle(ready ? Desk.success : Desk.faint)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(account.name).font(.system(size: 13.5, weight: .medium))
                        Text(ready ? t("signed in", "angemeldet") : t("not signed in yet", "noch nicht angemeldet")).font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                    Spacer()
                    if !ready { Button(t("Sign in", "Anmelden")) { accountLogin = account }.buttonStyle(.primaryPill) }
                    Button { removing = account } label: { Image(systemName: "trash") }.buttonStyle(.pill).help(t("Remove plan", "Abo entfernen"))
                        .accessibilityLabel(t("Remove plan", "Abo entfernen"))
                }.frame(minHeight: 44)
            }
            HStack(spacing: 8) {
                TextField(t("Name, e.g. Work", "Name, z. B. Arbeit"), text: provider == .claude ? $newClaudeAccount : $newAccount)
                    .textFieldStyle(.plain).font(.system(size: 13.5)).padding(.horizontal, 10).frame(height: 30).field(8)
                    .onSubmit { addAccount(provider) }
                Button(t("Add plan", "Abo hinzufügen")) { addAccount(provider) }.buttonStyle(.pill)
                    .disabled((provider == .claude ? newClaudeAccount : newAccount).trimmingCharacters(in: .whitespaces).isEmpty)
            }.padding(.vertical, 10)
        }
    }

    private func addAccount(_ provider: Provider) {
        let name = (provider == .claude ? newClaudeAccount : newAccount).trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        if provider == .claude { newClaudeAccount = "" } else { newAccount = "" }
        accountLogin = settings.addAccount(named: name, provider: provider)
    }

    /// After an install the sign-in follows right away, once the install window is gone.
    private func afterInstall(_ provider: Provider, _ installed: Bool) {
        Task {
            status = await ClientStatus.load()
            guard installed, status?.entry(provider).loggedIn == false else { return }
            try? await Task.sleep(for: .milliseconds(450))
            login = provider
        }
    }

    private func apply() {
        let owner = name.trimmingCharacters(in: .whitespaces), lead = coordinator.trimmingCharacters(in: .whitespaces)
        if !owner.isEmpty { settings.value.ownerName = owner }
        // Checked in every squad first: a name that clashes anywhere changes nothing (the field says why).
        if !lead.isEmpty, lead != settings.value.coordinatorName, agents.renameCoordinators(to: lead) {
            settings.value.coordinatorName = lead
        }
    }

    /// The typed coordinator name cannot be used in every squad.
    private var coordinatorRefused: Bool {
        let lead = coordinator.trimmingCharacters(in: .whitespaces)
        return !lead.isEmpty && lead != settings.value.coordinatorName && !agents.coordinatorNameUsable(lead)
    }

    private func line<Field: View>(_ title: String, @ViewBuilder _ field: () -> Field) -> some View {
        HStack {
            Text(title).foregroundStyle(Desk.dim).frame(width: 100, alignment: .leading)
            field()
        }
    }
}
