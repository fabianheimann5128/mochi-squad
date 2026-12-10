import AppKit
import SwiftTerm

/// A question the client asks in the console, such as approving a command, with its answers.
struct ClientPrompt: Equatable {
    struct Option: Equatable, Identifiable {
        let key, label: String
        var id: String { key }
    }
    let context: [String]
    let options: [Option]
    /// For menus without numbers: position of the marked line; chosen with arrow keys and Return.
    var marked: Int?
    /// False when the question's beginning is not on the screen (no frame, rule or gap above it) or more lines belong
    /// to it than `context` keeps: then it is decided on the Mac only, where the console shows it whole (finding I04).
    var complete = true
}

/// What a session needs to start. Written as spec.json for launcher.py.
/// Paths are deliberately not part of it: the launcher derives them from the session folder.
struct SessionSpec: Encodable {
    struct AgentPart: Encodable {
        let name, job, instructions, persona, model, effort: String
        let canEdit, isCoordinator, fullAccess, computerUse: Bool
        var isHelper = false
    }
    let provider: String
    let project: String
    let task: String
    let sessionId: String
    /// The launcher looks up the agent's skills by this id.
    let agentId: String
    let owner: String
    /// Interface language: the fallback when the language of a message is unclear.
    let language: String
    let agent: AgentPart
    let team: [String]
    /// The agent's group in the squad and what its group colleagues worked on last (shared within the group).
    var group: String?
    var groupNotes: [String] = []
    /// Further group colleagues left out of `groupNotes` (the briefing says so instead of skipping them silently).
    var groupMore = 0
    /// Extra ChatGPT subscription, or empty for the regular sign-in.
    let account: String
    let postEnabled = true
    var parentChat: String?
    /// For a helper: the name of the coordinator that started it and reads its report.
    var lead: String?

    init(agent: Agent, project: URL, task: String, sessionID: UUID, owner: String, team: [String], parentChat: String?) {
        provider = agent.provider.rawValue
        self.project = project.path
        self.task = task
        sessionId = sessionID.uuidString.lowercased()
        agentId = agent.id.uuidString
        self.owner = owner
        language = L10n.language.rawValue
        self.agent = AgentPart(name: agent.name, job: agent.jobTitle, instructions: agent.instructions, persona: agent.persona,
                               model: agent.model, effort: agent.effort, canEdit: agent.canEdit, isCoordinator: agent.isCoordinator,
                               fullAccess: agent.fullAccess == true, computerUse: agent.computerUse == true,
                               isHelper: agent.helper == true && !agent.isCoordinator)
        self.team = team
        account = agent.account ?? ""
        self.parentChat = parentChat
    }
}

enum LaunchError: LocalizedError {
    case resourcesMissing, startFailed
    var errorDescription: String? {
        switch self {
        case .resourcesMissing: return t("Parts of the app are missing. Please install Mochi Squad again.", "Der App fehlen Bestandteile. Installiere Mochi Squad bitte neu.")
        case .startFailed: return t("The session could not be started.", "Die Sitzung konnte nicht gestartet werden.")
        }
    }
}

/// A running agent session in the embedded terminal.
@MainActor final class AgentSession: NSObject, Identifiable, ObservableObject {
    let id = UUID()
    let agentID: UUID
    /// Access level this session was started with; it applies until the session ends.
    let access: Agent.Access
    /// The session was started with computer use.
    let computerUse: Bool
    /// Extra ChatGPT subscription this session was started with; nil for the regular sign-in.
    let account: String?
    /// The client ended with an error.
    private(set) var failed = false
    /// The agent's settings at start (see Agent.sessionSignature).
    let signature: String
    /// The launcher waits in the console for a sign-in to the client.
    @Published private(set) var needsLogin = false
    /// The console lines in which the client said it is too old for its model (see ClientCheck.reported).
    @Published private(set) var clientError: String?
    let project: URL
    let provider: Provider
    let task: String
    let started = Date()
    let terminal = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 640, height: 440))

    @Published private(set) var usage = Usage()
    @Published private(set) var status = t("Starting", "Wird gestartet")
    @Published private(set) var isRunning = false
    /// The client is writing to its history right now, so it is working.
    @Published private(set) var working = false
    /// Since when the session has not been working: its start, or the end of its last turn. The limit of open
    /// sessions ends the one quiet for longest first (SessionManager.makeRoom).
    private(set) var quietSince = Date()
    /// Set while the client waits for a choice in the console.
    @Published private(set) var prompt: ClientPrompt?
    /// Counts every question that appears. The same question asked again is a new one, so an old answer
    /// (from the phone, say) cannot confirm it.
    private(set) var promptSerial = 0
    private var autoAnswered: Date?
    /// The question just answered and when: the program needs a moment to clear it from the screen, and until
    /// then a fresh scan would see it again and show it as a new question.
    private var justAnswered: (ask: ClientPrompt, at: Date)?
    @Published var replyDraft = ""
    /// When a message went in last: the client starts on it at once, but shows it on screen or in its history only a
    /// moment later. Until then the session counts as working, so the chat shows movement right away.
    private var lastSent: Date?
    /// The last messages that went in. The client shows each one in its history, and a numbered list there is the
    /// user's own text, not one of the client's questions (TerminalPromptScanner.parse).
    private var recentSent = [String]()
    /// The question on the screen and since when it stands unchanged, and one the safety set aside because it is
    /// evidently no question (TerminalPromptScanner.staleQuestion): that one no longer blocks a message.
    private var askSeen: (ask: ClientPrompt, since: Date)?
    private var staleAsk: ClientPrompt?
    nonisolated static let startGrace: TimeInterval = 4
    private(set) var endedAt: Date?

    /// Agent post: (recipient, text) → receipt for the sender.
    var onPost: ((String, String) -> String)?
    /// New history detected (path of the history file).
    var onJournal: ((String) -> Void)?
    /// Called when the session starts or stops working, so the Mac's sleep setting follows at once.
    var onWorkingChanged: (() -> Void)?
    /// The client said this plan's limit is reached (showsLimit). At most once per turn, and only for a limit line
    /// that is new on the screen: one still standing above the input after a short turn does not count again.
    @Published private(set) var hitLimit = false
    var onLimit: (() -> Void)?
    /// Limit lines on the screen at the last look.
    private var limitLines = 0

    /// Launch data and status file. Inside the app data, which agents may neither read nor write.
    private let folder: URL
    /// Outbox: the only place outside the project this session's sandbox may write to.
    private let outbox: URL
    /// The session's own folder outside the project (its outbox); the chat looks up files the agent names there too.
    var outboxFolder: URL { outbox }
    /// What a message typed for this session is bound to (ChatOutbox.Target).
    var target: ChatOutbox.Target {
        ChatOutbox.Target(session: id, project: project.path, account: account, provider: provider.rawValue)
    }
    private var watcher: Process?
    private var timer: Timer?
    private var pendingSubmit: Date?
    private var sessionKey: String { id.uuidString.lowercased() }

    init(agent: Agent, project: URL, task: String) throws {
        agentID = agent.id
        access = agent.access
        signature = agent.sessionSignature
        computerUse = agent.computerUse == true
        account = agent.account
        self.project = project
        provider = agent.provider
        self.task = task
        let key = id.uuidString.lowercased()
        folder = AppPaths.sessions.appendingPathComponent(key, isDirectory: true)
        outbox = AppPaths.outboxes.appendingPathComponent(key, isDirectory: true)
        for directory in [folder, outbox] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        }
        super.init()
        terminal.processDelegate = self
        terminal.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        terminal.nativeBackgroundColor = NSColor(srgbRed: 0.08, green: 0.08, blue: 0.08, alpha: 1)
        terminal.nativeForegroundColor = NSColor(white: 0.93, alpha: 1)
    }

    /// Starts the client through launcher.py. `tools` are configuration and token of the tool server for a coordinator.
    func launch(spec: SessionSpec, tools: (config: String, token: String)?) throws {
        guard let launcher = AppPaths.script("launcher") else { throw LaunchError.resourcesMissing }
        let specFile = folder.appendingPathComponent("spec.json")
        do {
            try JSONFile.save(spec, to: specFile)
            if let tools { try JSONFile.write(Data(tools.config.utf8), to: folder.appendingPathComponent("mcp.json")) }
        } catch { throw LaunchError.startFailed }

        var env = AppPaths.helperEnvironment()
        for key in env.keys where key.hasPrefix("CLAUDE_CODE_") || key.hasPrefix("CLAUDE_AGENT_SDK_") || key.hasPrefix("CLAUDE_PREVIEW_")
            || ["CLAUDECODE", "CLAUDE_PID", "CLAUDE_EFFORT", "ANTHROPIC_BASE_URL"].contains(key) {
            env[key] = nil
        }
        env["TERM"] = "xterm-256color"
        env["COLORTERM"] = "truecolor"
        env["LANG"] = env["LANG"] ?? "en_US.UTF-8"
        // The token exists only in the coordinator's environment, not in a file.
        env[ToolBridge.tokenVariable] = tools?.token
        terminal.startProcess(executable: AppPaths.python.path, args: ["-B", launcher.path, "run", specFile.path],
                              environment: env.map { $0.key + "=" + $0.value }, currentDirectory: project.path)
        guard terminal.process.running else { throw LaunchError.startFailed }
        isRunning = true
        status = t("Active", "Aktiv")
        if provider == .codex, let monitor = AppPaths.script("context") {
            let process = Process()
            process.executableURL = AppPaths.python
            process.arguments = ["-B", monitor.path, "codex", folder.appendingPathComponent("context.json").path, project.path,
                                 spec.sessionId, String(getpid())]
            // The watcher reads the history in the chosen subscription's folder.
            if let home = AppPaths.accountHome(spec.account, provider: .codex) {
                process.environment = ProcessInfo.processInfo.environment.merging(["CODEX_HOME": home.path]) { $1 }
            }
            if (try? process.run()) != nil { watcher = process }
        }
        // .common: also runs while the user scrolls or has a menu open.
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in Task { @MainActor in self?.tick() } }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Visible text of the console, at most the last `lines` non-empty lines.
    func screenText(lines: Int = 40) -> String {
        let screen = terminal.getTerminal()
        let rows = (0..<screen.rows).map { (screen.getLine(row: $0)?.translateToString(trimRight: true) ?? "").replacingOccurrences(of: "\u{0}", with: " ") }
        return rows.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.suffix(lines).joined(separator: "\n")
    }

    private func tick() {
        if let data = AppPaths.readSmallFile(folder.appendingPathComponent("context.json")),
           var next = try? JSONDecoder().decode(Usage.self, from: data) {
            // Accept only real histories of the client; anything else is dropped.
            if let path = next.historyPath, !Self.isJournal(path) { next.historyPath = usage.historyPath }
            if let path = next.historyPath, path != usage.historyPath { onJournal?(path) }
            if next != usage { usage = next }
        }
        let touched = usage.historyPath.flatMap { try? FileManager.default.attributesOfItem(atPath: $0)[.modificationDate] as? Date }
        // Busy means: the history was written just now, or the client itself says it can be interrupted. The second
        // sign covers long steps (a command that runs for minutes) during which nothing is written.
        let now = isRunning && (touched.map { Date().timeIntervalSince($0) < 7 } == true || Self.showsBusy(screenText(lines: 8))
                                || lastSent.map { Date().timeIntervalSince($0) < Self.startGrace } == true)
        if now != working {
            working = now
            if !now { quietSince = Date() }
            onWorkingChanged?()
        }
        if working, hitLimit { hitLimit = false }
        let lines = isRunning ? Self.limitLines(screenText(lines: 8)) : 0
        if Self.newLimit(working: working, counted: hitLimit, before: limitLines, now: lines) { hitLimit = true; onLimit?() }
        limitLines = Self.limitBaseline(working: working, before: limitLines, now: lines)
        var ask = isRunning ? TerminalPromptScanner.scan(terminal, sent: recentSent) : nil
        noteStale(ask)
        if ask != nil, ask == staleAsk { ask = nil }
        // The client introduces Claude in Chrome once with a screen that only waits for Return. The user already
        // switched computer use on for this agent, so the app confirms it instead of leaving the session waiting.
        if computerUse, let notice = ask, TerminalPromptScanner.isChromeIntroduction(notice) {
            terminal.send(txt: TerminalPromptScanner.continueKey)
            ask = nil
        }
        // The colour scheme on the program's first start: nothing to decide, the app takes the suggested one.
        // Once per start: a second Return on a later screen could answer a real question.
        // "No history yet" means the file is not written: its path is known from the start (the launcher names it).
        let started = usage.historyPath.map { FileManager.default.fileExists(atPath: $0) } ?? false
        if ask == nil, isRunning, !started, autoAnswered == nil, PromptGuide.answersItself(screenText(lines: 30)) {
            autoAnswered = Date()
            terminal.send(txt: "\r")
        }
        if let done = justAnswered, Date().timeIntervalSince(done.at) < 2, let shown = ask,
           shown.context == done.ask.context, shown.options == done.ask.options {
            ask = nil
        }
        // The program's own suggestions about itself: declined for every agent (they are not the agent's questions).
        if let shown = ask, let key = PromptGuide.programNag(shown), let option = shown.options.first(where: { $0.key == key }) {
            if ask != prompt { promptSerial += 1; prompt = shown }
            if answer(option, to: shown, serial: promptSerial) { ask = nil }
        }
        // Full access: the user decided once, in the agent's settings, that it works without asking.
        if access == .full, let shown = ask, let key = PromptGuide.fullAccessAnswer(shown),
           let option = shown.options.first(where: { $0.key == key }) {
            if ask != prompt { promptSerial += 1; prompt = shown }
            if answer(option, to: shown, serial: promptSerial) { ask = nil }
        }
        if ask != prompt {
            if let ask, prompt.map({ $0.context != ask.context || $0.options != ask.options }) ?? true { promptSerial += 1 }
            prompt = ask
        }
        // While no history exists yet, the launcher may be waiting at the sign-in (see launcher.LOGIN_NOTICE).
        let login = isRunning && usage.historyPath == nil && Self.waitingForSignIn(screenText())
        if login != needsLogin { needsLogin = login }
        if isRunning { noteClientError() }
        collectPost()
    }

    /// The client's question on the screen right now, or nil; never one the safety set aside (noteStale).
    private func scanPrompt() -> ClientPrompt? {
        let ask = TerminalPromptScanner.scan(terminal, sent: recentSent)
        return ask != nil && ask == staleAsk ? nil : ask
    }

    /// The safety against a chat that waits forever: a "question" that came up right after a message went in and has
    /// stood unchanged for long, while the client is idle and its cursor waits on its empty input line outside the
    /// answers, is that message in the client's history. It is set aside until something else shows.
    private func noteStale(_ ask: ClientPrompt?) {
        guard let ask else { askSeen = nil; staleAsk = nil; return }
        if askSeen?.ask != ask { askSeen = (ask, Date()) }
        guard ask != staleAsk, let seen = askSeen,
              TerminalPromptScanner.staleQuestion(since: seen.since, sent: lastSent, working: working) else { return }
        let screen = terminal.getTerminal()
        let cursor = screen.getCursorLocation()
        guard (1...4).contains(cursor.x), let row = screen.getLine(row: cursor.y),
              TerminalPromptScanner.waitsForMessage(beforeCursor: row.translateToString(trimRight: true, startCol: 0, endCol: cursor.x),
                                                    row: row.translateToString(trimRight: true), besides: ask) else { return }
        staleAsk = ask
    }

    /// Keeps the client's "too old for this model" error, which the chat shows as an update card instead.
    private func noteClientError() {
        let screen = screenText(lines: 16)
        let lower = screen.lowercased()
        guard lower.contains("newer is required") || lower.contains("permission profiles") || lower.contains("rechteprofile"),
              ClientCheck.reported(in: screen, provider: provider) != nil, screen != clientError else { return }
        clientError = screen
    }

    /// Both clients show "esc to interrupt" in their status line for as long as a turn is running.
    nonisolated static func showsBusy(_ screen: String) -> Bool {
        screen.lowercased().filter { !$0.isWhitespace }.contains("esctointerrupt")
    }

    /// Claude Code and Codex announce a reached plan limit with a line of their own that begins "You've hit your …":
    /// "… session limit · resets 3pm", "… weekly limit", "… usage limit. Upgrade to …". Only such a line among the
    /// last ones counts, after the client's own marks (⎿ ■ ● …); an agent's answer that mentions a limit mid-sentence
    /// does not. A fast-mode limit ("fast limit", "fast mode limit") only pauses fast mode and is no plan limit.
    ///
    /// The screen cannot prove who wrote a line (the client, a quote, the agent's answer): it only raises the
    /// question. Switching on its own also needs the client's usage numbers (SessionManager.limitReached).
    nonisolated static func showsLimit(_ screen: String) -> Bool { limitLines(screen) > 0 }

    /// How many such lines stand among the last ones.
    nonisolated static func limitLines(_ screen: String) -> Int {
        screen.split(separator: "\n").suffix(6).filter { raw in
            let line = raw.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
                .trimmingCharacters(in: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "'")).inverted)
            return line.hasPrefix("you've hit your") && line.contains("limit") && !line.contains("fast")
        }.count
    }

    /// A limit counts when the client is idle, it was not counted in this turn yet, and a limit line came onto the
    /// screen since the last look; one that merely stays visible after another short turn is the old one.
    nonisolated static func newLimit(working: Bool, counted: Bool, before: Int, now: Int) -> Bool {
        !working && !counted && now > before
    }

    /// What the next look compares with. During a turn only lines that leave the screen count (so a line printed at
    /// the end of the turn is still new once the client is idle); when idle, what is there now.
    nonisolated static func limitBaseline(working: Bool, before: Int, now: Int) -> Int {
        working ? min(before, now) : now
    }

    /// Only history files in the clients' folders count (links resolved).
    nonisolated static func isJournal(_ path: String) -> Bool {
        let resolved = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
        let env = ProcessInfo.processInfo.environment
        // The client folders of extra subscriptions count as well.
        let roots = [(env["CLAUDE_CONFIG_DIR"] ?? NSHomeDirectory() + "/.claude") + "/projects", (env["CODEX_HOME"] ?? NSHomeDirectory() + "/.codex"),
                     AppPaths.support.appendingPathComponent("accounts/codex").path, AppPaths.support.appendingPathComponent("accounts/claude").path]
        return resolved.hasSuffix(".jsonl") && roots.contains {
            resolved.hasPrefix(URL(fileURLWithPath: $0).standardizedFileURL.resolvingSymlinksInPath().path + "/")
        }
    }

    /// Collects letters from the outbox. The sender is certain: only this session can write there.
    private func collectPost() {
        guard let onPost, let names = try? FileManager.default.contentsOfDirectory(atPath: outbox.path) else { return }
        for name in names.sorted().prefix(20) where name.hasPrefix("out-") && name.hasSuffix(".json") {
            let file = outbox.appendingPathComponent(name)
            defer { try? FileManager.default.removeItem(at: file) }
            let receipt = outbox.appendingPathComponent(String(name.dropLast(5)) + ".result")
            guard let data = AppPaths.readSmallFile(file), let letter = try? JSONDecoder().decode([String: String].self, from: data),
                  let to = letter["to"] else {
                try? Data("Not delivered: the message is too large or unreadable.".utf8).write(to: receipt, options: .atomic)
                continue
            }
            // A website preview takes a while (rendering three widths and a slow scroll): its receipt follows when it is done.
            if to == "@preview" {
                let text = letter["text"] ?? "", project = project
                Task { @MainActor in
                    let answer = await SitePreview.shared.run(text, project: project)
                    try? Data(answer.utf8).write(to: receipt, options: .atomic)
                }
                continue
            }
            try? Data(onPost(to, letter["text"] ?? "").utf8).write(to: receipt, options: .atomic)
        }
    }

    fileprivate func terminated(exitCode: Int32?) {
        isRunning = false
        working = false
        onWorkingChanged?()
        prompt = nil
        endedAt = Date()
        failed = exitCode != 0
        noteClientError()
        status = exitCode == 0 ? t("Finished", "Beendet") : t("Interrupted", "Unterbrochen")
        // The client writes its last lines shortly after the end; clean up after that.
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            self?.tick()
            self?.noteClientError()
            self?.stopObserving()
        }
    }

    private func stopObserving() {
        timer?.invalidate()
        timer = nil
        if watcher?.isRunning == true { watcher?.terminate() }
        watcher = nil
    }

    /// Ends the client and removes all files of the session. The client leads its own process group, so the
    /// signal reaches its helpers too; whatever is still alive after a moment is killed, so that a session
    /// closed to take rights away is really gone.
    func end() {
        let pid = terminal.process.shellPid
        if terminal.process.running {
            terminal.terminate()
            if pid > 1 {
                killpg(pid, SIGTERM)
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 3) {
                    // Signal 0 only asks whether anyone in the group is left.
                    if killpg(pid, 0) == 0 { killpg(pid, SIGKILL) }
                }
                // The terminal stopped watching its child with terminate(), so nobody collects its exit: without
                // this, every session the app ends stays behind as a zombie process until the app quits.
                Self.reapLater(pid, tries: Self.reapTries)
            }
        }
        stopObserving()
        if endedAt == nil { endedAt = Date() }
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.removeItem(at: outbox)
    }

    /// How often an ended client is looked for, every 0.1 s: past the SIGKILL after 3 s, with room to spare.
    nonisolated static let reapTries = 100

    /// Collects the exit of an own child process that ended, off the main thread, without waiting: looked for every
    /// 0.1 s, at most `tries` times.
    nonisolated static func reapLater(_ pid: pid_t, tries: Int) {
        guard tries > 0, !reap(pid) else { return }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.1) { reapLater(pid, tries: tries - 1) }
    }

    /// Collects the exit of the child `pid` if it has ended. True when there is nothing left to collect: collected
    /// now, or already collected elsewhere (the terminal does so when the client ends on its own), or no child of ours.
    nonisolated static func reap(_ pid: pid_t) -> Bool {
        var status: Int32 = 0
        let result = waitpid(pid, &status, WNOHANG)
        if result == pid { return true }
        return result == -1 && errno != EINTR
    }

    /// Answers the client's open question: `shown` and `serial` are the question the user saw when choosing.
    /// Nothing is sent unless exactly that question is still open, in the app and on the console; otherwise the card
    /// updates instead, so a choice never confirms something the user has not seen. `done` learns whether the
    /// answer really went in (for a menu without numbers only after its delayed Return).
    @discardableResult
    func answer(_ option: ClientPrompt.Option, to shown: ClientPrompt, serial: Int, done: ((Bool) -> Void)? = nil) -> Bool {
        guard isRunning, let ask = prompt, ask == shown, promptSerial == serial, ask.options.contains(option) else {
            done?(false); return false
        }
        guard let current = scanPrompt(), current == ask else {
            let now = scanPrompt()
            if now != nil { promptSerial += 1 }
            prompt = now
            done?(false); return false
        }
        if let marked = ask.marked, option.key.hasPrefix("pos:"), let target = Int(option.key.dropFirst(4)) {
            terminal.send(txt: String(repeating: target >= marked ? "\u{1b}[B" : "\u{1b}[A", count: abs(target - marked)))
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(150))
                // Return only if the same menu of the same occurrence is still there and the mark sits on the chosen line.
                guard let self, self.isRunning, self.promptSerial == serial, let now = self.scanPrompt(),
                      now.options == ask.options, now.context == ask.context, now.marked == target else { done?(false); return }
                self.terminal.send(txt: "\r")
                done?(true)
            }
        } else {
            terminal.send(txt: option.key)
            done?(true)
        }
        justAnswered = (ask, Date())
        prompt = nil
        return true
    }

    /// True while a message that was just pasted still waits for its Return.
    var submitPending: Bool { pendingSubmit.map { Date().timeIntervalSince($0) < 1.2 } ?? false }

    /// Pastes text into the client's empty input line and submits it. False if the input is not free.
    /// The client's input line is empty: a pasted message has left it, so its Return was taken. False while text
    /// still waits there, while a menu is on screen and when the line cannot be found.
    var inputIsEmpty: Bool {
        guard isRunning, scanPrompt() == nil else { return false }
        let screen = terminal.getTerminal()
        let cursor = screen.getCursorLocation()
        guard (1...4).contains(cursor.x), let row = screen.getLine(row: cursor.y) else { return false }
        return TerminalPromptScanner.isInputPrompt(row.translateToString(trimRight: true, startCol: 0, endCol: cursor.x))
    }

    /// The launcher waits at the sign-in (launcher.LOGIN_NOTICE) until the program reports it done; what the program
    /// shows after that (its first-start notes, for example) is an ordinary question in the chat again.
    nonisolated static func waitingForSignIn(_ screen: String) -> Bool {
        guard let marker = screen.range(of: "MOCHI-SIGN-IN") else { return false }
        let after = screen[marker.upperBound...].lowercased()
        // Only a line that confirms the sign-in ends the wait; "You are not signed in." says the opposite.
        let success = ["login successful", "successfully logged in", "logged in successfully", "signed in"]
        let negation = ["not ", "n't", "no longer", "failed", "error", "unable", "expired"]
        return !after.split(whereSeparator: \.isNewline).contains { line in
            success.contains { line.contains($0) } && !negation.contains { line.contains($0) }
        }
    }

    /// The sign-in address the program printed, in case the browser did not open by itself. Only the providers' own hosts.
    nonisolated static func signInLink(_ screen: String) -> URL? {
        let hosts = ["claude.ai", "console.anthropic.com", "auth.openai.com", "chatgpt.com"]
        let pattern = try? NSRegularExpression(pattern: #"https://[^\s"'<>]+"#)
        let range = NSRange(screen.startIndex..., in: screen)
        for match in pattern?.matches(in: screen, range: range) ?? [] {
            guard let found = Range(match.range, in: screen), let url = URL(string: String(screen[found])),
                  let host = url.host?.lowercased(), hosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) else { continue }
            return url
        }
        return nil
    }

    /// Types a sign-in code the browser showed into the waiting program. Only the characters such codes have.
    func enterSignInCode(_ code: String) {
        let clean = String(code.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || "-_#.".unicodeScalars.contains($0) }.map(Character.init))
        guard isRunning, needsLogin, !clean.isEmpty, clean.count <= 512 else { return }
        terminal.send(txt: clean + "\r")
    }

    /// `submitted` reports whether the Return went in after the paste (false when the session ended first).
    func send(_ text: String, submitted: ((Bool) -> Void)? = nil) -> Bool {
        // If a menu is on screen right now, the Return would confirm a question.
        guard isRunning, !submitPending, scanPrompt() == nil else { return false }
        let screen = terminal.getTerminal()
        let cursor = screen.getCursorLocation()
        guard (1...4).contains(cursor.x), let row = screen.getLine(row: cursor.y),
              TerminalPromptScanner.isInputPrompt(row.translateToString(trimRight: true, startCol: 0, endCol: cursor.x)) else { return false }
        // The word joiner stays: it keeps typed text from passing for one of the app's headers (RelayedMessage.neutral).
        let clean = String(String.UnicodeScalarView(text.unicodeScalars.filter {
            !CharacterSet.controlCharacters.contains($0) || $0 == "\n" || $0 == "\t" || $0 == "\u{2060}"
        }))
        guard !clean.isEmpty else { return false }
        pendingSubmit = Date()
        // Noted before the paste: the text shows in the input line at once and then in the client's history.
        recentSent = Array((recentSent + [clean]).suffix(TerminalPromptScanner.sentKept))
        terminal.send(txt: "\u{1b}[200~" + clean + "\u{1b}[201~")
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(100))
            guard let self, self.isRunning else { submitted?(false); return }
            self.terminal.send(txt: "\r")
            submitted?(true)
            self.lastSent = Date()
            if !self.working { self.working = true; self.onWorkingChanged?() }
        }
        return true
    }
}

extension AgentSession: LocalProcessTerminalViewDelegate {
    nonisolated func processTerminated(source: TerminalView, exitCode: Int32?) {
        Task { @MainActor in self.terminated(exitCode: exitCode) }
    }
    nonisolated func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
    nonisolated func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
    nonisolated func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
}

/// Detects the client's menus on the visible console screen.
enum TerminalPromptScanner {
    private static let optionLine = try! Regex(#"([❯›>]\s*)?(\d)[.)]\s+(\S.*)"#, as: (Substring, Substring?, Substring, Substring).self)

    /// `sent`: the messages that went in last (see parse).
    @MainActor static func scan(_ terminal: LocalProcessTerminalView, sent: [String] = []) -> ClientPrompt? {
        let screen = terminal.getTerminal()
        let raw = (0..<screen.rows).map { row in
            (screen.getLine(row: row)?.translateToString(trimRight: true) ?? "").replacingOccurrences(of: "\u{0}", with: " ")
        }
        // The client's empty input line: the cursor waits right behind its prompt sign.
        let cursor = screen.getCursorLocation()
        var input: Int?
        if (1...4).contains(cursor.x), raw.indices.contains(cursor.y), let row = screen.getLine(row: cursor.y),
           isInputPrompt(row.translateToString(trimRight: true, startCol: 0, endCol: cursor.x)) {
            input = cursor.y
        }
        return parse(screen: raw, input: input, sent: sent)
    }

    /// The question on a screen as the console shows it, row by row; `input` is the row of the client's empty input line.
    static func parse(screen raw: [String], input: Int? = nil, sent: [String] = []) -> ClientPrompt? {
        let lines = raw.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " \t│|╭╮╰╯─")) }
        // A frame's top or a rule above a question marks where it begins; trimmed, such a line looks empty.
        return parse(lines, starts: Set(raw.indices.filter { isRule(raw[$0]) }), input: input, sent: sent)
    }

    /// How many of the last messages are kept to tell the user's own numbered lists from the client's questions.
    static let sentKept = 3

    /// How long a "question" stands unchanged before the safety looks at it (staleQuestion).
    static let staleAfter: TimeInterval = 120

    /// The safety against a chat that waits forever: a "question" that came up right after a message went in (not
    /// before it, and within seconds) and has stood unchanged for `staleAfter` while the client is idle. A real
    /// question also comes up during work, but then the client's input line is gone: the caller checks that too
    /// (waitsForMessage).
    static func staleQuestion(since: Date, sent: Date?, working: Bool, now: Date = Date()) -> Bool {
        guard !working, let sent else { return false }
        let after = since.timeIntervalSince(sent)
        return after > -2 && after < 15 && now.timeIntervalSince(since) >= staleAfter
    }

    /// The cursor waits behind the client's prompt sign alone, on a line that is none of the question's answers:
    /// the client waits for a message, not for a choice.
    static func waitsForMessage(beforeCursor: String, row: String, besides ask: ClientPrompt) -> Bool {
        guard isInputPrompt(beforeCursor) else { return false }
        let line = row.replacingOccurrences(of: "\u{0}", with: " ").trimmingCharacters(in: CharacterSet(charactersIn: " \t│|╭╮╰╯─"))
        return line.wholeMatch(of: optionLine) == nil && !ask.options.contains { !$0.label.isEmpty && line.contains($0.label) }
    }

    /// A line drawn only of frame or rule characters (a box's top, a separator).
    static func isRule(_ line: String) -> Bool {
        let drawn = line.trimmingCharacters(in: .whitespaces)
        return drawn.count >= 3 && drawn.allSatisfy { "─━═┌┐└┘╭╮╰╯▔▁-".contains($0) }
    }

    /// The most lines of a question kept above its answers.
    static let contextLines = 12

    /// The question's lines above its answers (row `end`), back to where it begins: a frame's top or a rule
    /// (`starts`, or a drawn line), or two empty lines. Complete only if that beginning is on the screen and no more
    /// than `contextLines` lines lie between; the top of the screen proves nothing (the start may have scrolled away).
    static func context(above end: Int, in lines: [String], starts: Set<Int>) -> (lines: [String], complete: Bool) {
        var kept = [String](), gap = 0, index = end - 1
        while index >= 0 {
            let line = lines[index]
            if starts.contains(index) || isRule(line) { return (kept.reversed(), true) }
            if line.isEmpty {
                gap += 1
                if gap >= 2, !kept.isEmpty { return (kept.reversed(), true) }
            } else {
                gap = 0
                if kept.count == contextLines { return (kept.reversed(), false) }
                kept.append(line)
            }
            index -= 1
        }
        return (kept.reversed(), false)
    }

    /// Is only the client's prompt character in front of the cursor? Empty terminal cells arrive as NUL, not as spaces.
    static func isInputPrompt(_ beforeCursor: String) -> Bool {
        ["❯", "›", ">"].contains(beforeCursor.trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\u{0}"))))
    }

    /// Numbered lines from 1, one of them marked (❯ or ›); otherwise a menu without numbers with "Enter to confirm".
    /// `starts`: rows where a question may begin (a frame's top or a rule that the trimming emptied).
    ///
    /// Both clients show the user's earlier messages in their history behind the same signs ("> " or "❯ " in Claude
    /// Code, "› " in Codex), so a message "1. Buy milk / 2. Call mum" looks like a menu there. It is none when
    /// - the client's empty input line (`input`, the row where the cursor waits behind the prompt sign) lies below
    ///   it: while the client asks, its input line is gone; or
    /// - its lines are the numbered lines of one of the messages that went in last (`sent`).
    /// The question is the last menu on the screen: a message further up in the history never stands for it.
    static func parse(_ lines: [String], starts: Set<Int> = [], input: Int? = nil, sent: [String] = []) -> ClientPrompt? {
        let messages = sent.map(numberedLines).filter { !$0.isEmpty }
        var found: (options: [ClientPrompt.Option], first: Int)?
        var options = [ClientPrompt.Option](), first = -1, last = -1, marked = false
        func keep() {
            guard (2...6).contains(options.count), marked, first >= 0, input.map({ last >= $0 }) ?? true,
                  !isEcho(options, of: messages) else { return }
            found = (options, first)
        }
        for (index, line) in lines.enumerated() {
            guard let match = line.wholeMatch(of: optionLine) else {
                if !options.isEmpty, line.isEmpty || index - first > 12 {
                    keep()
                    options = []; first = -1; marked = false
                }
                continue
            }
            let number = String(match.2)
            if number == "1" { options = []; first = index; marked = false }
            guard first >= 0, number == String(options.count + 1) else { options = []; first = -1; marked = false; continue }
            if match.1 != nil { marked = true }
            options.append(.init(key: number, label: String(match.3).trimmingCharacters(in: .whitespaces)))
            last = index
        }
        if !options.isEmpty { keep() }
        if let found {
            let above = context(above: found.first, in: lines, starts: starts)
            return ClientPrompt(context: above.lines, options: found.options, complete: above.complete)
        }
        return plainMenu(lines, starts: starts, input: input) ?? notice(lines, starts: starts)
    }

    /// The numbered lines of a message, as (number, text).
    private static func numberedLines(_ message: String) -> [(number: String, text: String)] {
        message.split(whereSeparator: \.isNewline).compactMap { line in
            guard let match = line.trimmingCharacters(in: .whitespaces).wholeMatch(of: optionLine) else { return nil }
            return (String(match.2), String(match.3).trimmingCharacters(in: .whitespaces))
        }
    }

    /// Every answer is a numbered line of the same message (its start, if the console wrapped a long line).
    private static func isEcho(_ options: [ClientPrompt.Option], of messages: [[(number: String, text: String)]]) -> Bool {
        messages.contains { lines in
            options.allSatisfy { option in
                !option.label.isEmpty && lines.contains { $0.number == option.key && $0.text.hasPrefix(option.label) }
            }
        }
    }

    /// The one-time introduction to Claude in Chrome: a notice, nothing to decide.
    static func isChromeIntroduction(_ prompt: ClientPrompt) -> Bool {
        prompt.options.map(\.key) == [continueKey] && prompt.context.first == "Claude in Chrome"
    }

    /// Key of the single answer to a notice: Return.
    static let continueKey = "\r"

    /// A screen the client shows once and that only waits for Return ("Enter to continue"), for example the
    /// introduction to Claude in Chrome. Without a card for it the session would sit there unanswered.
    private static func notice(_ lines: [String], starts: Set<Int>) -> ClientPrompt? {
        guard let hint = lines.lastIndex(where: { $0.localizedCaseInsensitiveContains("enter to continue") }),
              lines[(hint + 1)...].allSatisfy(\.isEmpty) else { return nil }
        let above = context(above: hint, in: lines, starts: starts)
        let context = above.lines.filter { !$0.allSatisfy { "─━-—=".contains($0) } }
        return ClientPrompt(context: context, options: [.init(key: continueKey, label: "Continue")], complete: above.complete)
    }

    /// `input`: the client's empty input line; a menu above it is text in the history (see parse).
    private static func plainMenu(_ lines: [String], starts: Set<Int>, input: Int? = nil) -> ClientPrompt? {
        guard let pointer = lines.lastIndex(where: { $0.hasPrefix("❯ ") || $0.hasPrefix("› ") }),
              lines[pointer...].prefix(6).contains(where: { $0.localizedCaseInsensitiveContains("enter to confirm") }) else { return nil }
        var start = pointer, end = pointer
        while start > 0, !lines[start - 1].isEmpty { start -= 1 }
        while end + 1 < lines.count, !lines[end + 1].isEmpty, !lines[end + 1].localizedCaseInsensitiveContains("enter to confirm") { end += 1 }
        let block = Array(lines[start...end])
        guard (2...6).contains(block.count), block.allSatisfy({ $0.count < 90 }), input.map({ $0 <= end }) ?? true else { return nil }
        let options = block.enumerated().map { index, line in
            ClientPrompt.Option(key: "pos:\(index)", label: line.replacingOccurrences(of: "^[❯›]\\s*", with: "", options: .regularExpression))
        }
        let above = context(above: start, in: lines, starts: starts)
        return ClientPrompt(context: above.lines, options: options, marked: pointer - start, complete: above.complete)
    }
}
