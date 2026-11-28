import CryptoKit
import Foundation

/// Manages all running sessions and the collaboration of the agents: agent post, team chat,
/// waiting messages and the coordinator's tools. The interface only observes.
@MainActor final class SessionManager: ObservableObject {
    enum Handover { case delivered(AgentSession), queued(AgentSession), started(AgentSession), failed(String) }

    nonisolated static let maxRunning = 8
    nonisolated static let relayLimit = 24
    nonisolated static let relayWindow: TimeInterval = 1800
    /// Longest task text handed to one recipient of a team message.
    nonisolated static let teamTextLimit = 8000

    @Published private(set) var sessions = [AgentSession]()
    /// Who is writing in a project's team chat right now (names).
    @Published private(set) var teamTyping = [String: [String]]()
    /// Message for the user: one sentence on what happened. A new message forgets the fix of the previous one.
    @Published var notice: String? { didSet { if notice != oldValue { noticeFix = nil } } }
    /// The one button that fixes what the notice is about; nil when there is nothing to fix (then "OK").
    @Published var noticeFix: Fix?

    /// What the button under a notice does.
    enum Fix {
        case retry(() -> Void)
        case processes
        case settings

        var title: String {
            switch self {
            case .retry: return t("Try again", "Nochmal versuchen")
            case .processes: return t("Show processes", "Prozesse anzeigen")
            case .settings: return t("Open settings", "Einstellungen öffnen")
            }
        }
    }

    /// A start that failed: the sentence and the button that helps.
    func report(_ error: Error, retry: @escaping () -> Void) {
        notice = error.localizedDescription
        switch error as? SessionError {
        case .tooMany: noticeFix = .processes
        default: noticeFix = .retry(retry)
        }
    }
    /// Sessions the interface is showing are not cleaned up.
    var pinned = Set<UUID>()

    let agents: AgentStore
    let settings: SettingsStore
    let routines: RoutineStore
    let team: TeamLog
    let bridge = ToolBridge()

    private var feeds = [UUID: TeamFeed]()
    private var waiting = [WaitingPost]()
    private var relays = [String: [Date]]()
    private var loops = [Task<Void, Never>]()

    init(agents: AgentStore, settings: SettingsStore, routines: RoutineStore, team: TeamLog) {
        self.agents = agents
        self.settings = settings
        self.routines = routines
        self.team = team
    }

    func start() {
        guard loops.isEmpty else { return }
        bridge.start { [weak self] name, args, caller in await self?.tool(name, args, caller: caller) ?? ["error": "Mochi Squad is quitting."] }
        loops = [
            Task { [weak self] in await self?.every(.seconds(2)) { await $0.pumpTeam() } },
            Task { [weak self] in await self?.every(.seconds(3)) { $0.retryWaiting() } },
            Task { [weak self] in await self?.every(.seconds(10)) { $0.prune(); SaveGuard.retry() } },
        ]
    }

    func shutdown() {
        loops.forEach { $0.cancel() }
        loops = []
        bridge.stop()
        sessions.forEach { $0.end() }
        sessions = []
        agents.flush()
    }

    private func every(_ interval: Duration, _ work: (SessionManager) async -> Void) async {
        while !Task.isCancelled {
            await work(self)
            try? await Task.sleep(for: interval)
        }
    }

    // MARK: Sessions

    func liveSession(for agent: UUID) -> AgentSession? { sessions.last { $0.agentID == agent && $0.isRunning } }
    func latestSession(for agent: UUID) -> AgentSession? { sessions.last { $0.agentID == agent } }
    var runningCount: Int { sessions.filter(\.isRunning).count }

    @discardableResult
    func launch(_ agent: Agent, task: String, parentChat: String? = nil) throws -> AgentSession {
        var agent = agent
        // Only a plan of the agent's own program; anything else starts with the regular sign-in.
        if let id = agent.account, !settings.accounts(for: agent.provider).contains(where: { $0.id == id }) { agent.account = nil }
        let project = URL(fileURLWithPath: agent.project, isDirectory: true)
        guard FileManager.default.fileExists(atPath: project.path) else { throw SessionError.projectMissing }
        guard runningCount < Self.maxRunning else { throw SessionError.tooMany }
        let session = try AgentSession(agent: agent, project: project, task: task)
        var tools: (config: String, token: String)?
        if agent.isCoordinator {
            guard let config = bridge.mcpConfig else { session.end(); throw SessionError.toolsNotReady }
            // An own token per session: the tool server then knows which coordinator is asking.
            tools = (config, bridge.grant(to: session.id))
        }
        let team = agents.agents(in: project).filter { !$0.isCoordinator && $0.id != agent.id && mayReach(agent, $0) }
            .map { "\($0.name) (\($0.jobTitle))" }
        let spec = SessionSpec(agent: agent, project: project, task: task, sessionID: session.id, owner: settings.value.owner,
                               team: team, parentChat: parentChat)
        session.onPost = { [weak self, weak session] to, text in
            guard let self, let session else { return "Session ended." }
            return self.deliver(from: session, to: to, text: text)
        }
        session.onJournal = { [weak self] path in self?.agents.remember(journal: path, for: agent.id) }
        session.onWorkingChanged = { [weak self] in self?.keepAwake() }
        do { try session.launch(spec: spec, tools: tools) } catch {
            bridge.revoke(session: session.id)
            session.end()
            throw error
        }
        agents.update(agent.id) { $0.lastTask = task; $0.lastLine = nil; $0.updated = Date() }
        sessions.append(session)
        return session
    }

    /// Restarts an agent's session so that a changed model or changed rights apply at once. Claude agents continue
    /// in the same chat. Messages that were waiting for the old session go to the new one.
    func restart(_ agent: Agent) {
        if let live = liveSession(for: agent.id) { close(live, keepWaiting: true) }
        // Only Claude agents continue their chat; Codex begins a new one.
        let task = RelayedMessage.postPrefix + AppPaths.appName + ": Your settings were just changed (model \(agent.model), access \(agent.access.rawValue)). Confirm that briefly in one sentence"
            + (agent.provider == .claude ? " and then carry on where we were." : ".")
        do { try launch(agent, task: task, parentChat: resumableChat(for: agent)) } catch { report(error) { [weak self] in self?.restart(agent) } }
    }

    /// After a change to the agent: if it now has fewer rights than its running session, that session ends at once.
    func settle(_ agent: Agent) {
        guard let live = liveSession(for: agent.id) else { return }
        let lessAccess = agent.access.rank < live.access.rank, noComputer = live.computerUse && agent.computerUse != true
        guard lessAccess || noComputer else { return }
        close(live)
        notice = t("\(agent.name)'s running session was ended so that the reduced rights apply at once.",
                   "Die laufende Sitzung von \(agent.name) wurde beendet, damit die geringeren Rechte sofort gelten.")
    }

    /// Ends and forgets a session. Messages still waiting for it are not dropped silently: the user is told,
    /// unless `keepWaiting` says that a new session of the same agent takes them over.
    func close(_ session: AgentSession, keepWaiting: Bool = false) {
        if !keepWaiting {
            let lost = waiting.filter { $0.session == session.id }
            waiting.removeAll { $0.session == session.id }
            if !lost.isEmpty, let agent = agents.agent(session.agentID) {
                let text = t("\(lost.count == 1 ? "A message" : "\(lost.count) messages") for \(agent.name) had not been delivered yet when the session was closed. Send \(lost.count == 1 ? "it" : "them") again if still needed.",
                             "\(lost.count == 1 ? "Eine Nachricht" : "\(lost.count) Nachrichten") an \(agent.name) \(lost.count == 1 ? "war" : "waren") noch nicht zugestellt, als die Sitzung geschlossen wurde. Schick sie bei Bedarf noch einmal.")
                if lost.contains(where: { RelayedMessage.isTeam($0.message) }) { team.notice(text, project: agent.project) } else { notice = text }
            }
        }
        feeds[session.id] = nil
        pinned.remove(session.id)
        bridge.revoke(session: session.id)
        session.end()
        sessions.removeAll { $0.id == session.id }
    }

    /// Closes every session that was started with the given ChatGPT subscription, whatever its agent is set to now.
    func closeSessions(using account: String) {
        sessions.filter { $0.account == account }.forEach { close($0) }
    }

    /// Keeps macOS from throttling the hidden app while sessions are open, and keeps the Mac from falling asleep
    /// while an agent is working or the user chose to keep it awake. The display may still turn off.
    private var activity: NSObjectProtocol?
    private var activityLevel = AwakeLevel.none
    enum AwakeLevel { case none, appOnly, wholeMac }

    nonisolated static func awakeLevel(open: Int, working: Bool, always: Bool) -> AwakeLevel {
        if working || always { return .wholeMac }
        return open > 0 ? .appOnly : .none
    }

    func keepAwake() {
        let level = Self.awakeLevel(open: runningCount, working: sessions.contains { $0.isRunning && $0.working },
                                    always: settings.value.alwaysAwake == true)
        guard level != activityLevel else { return }
        if let held = activity { ProcessInfo.processInfo.endActivity(held); activity = nil }
        switch level {
        case .none: break
        case .appOnly: activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiatedAllowingIdleSystemSleep], reason: "Agent sessions are open")
        case .wholeMac: activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated], reason: "Agents are working")
        }
        activityLevel = level
    }

    /// Releases ended sessions after a short while, unless the interface is showing them.
    private func prune() {
        keepAwake()
        settleHandovers()
        let stale = sessions.filter { s in
            !s.isRunning && !pinned.contains(s.id) && (s.endedAt.map { Date().timeIntervalSince($0) > 20 } ?? false)
        }
        stale.forEach { close($0, keepWaiting: true) }
    }

    /// Agents whose conversation is being summarised right now.
    @Published private(set) var compacting = Set<UUID>()

    /// A fresh session after tidying up, until its client has written its own history: the agent's chats as they
    /// were before, to put back if the new session ends without one.
    private struct PendingHandover { let session: UUID; let agent: UUID; let journals: [String] }
    private var handovers = [PendingHandover]()

    private func settleHandovers() {
        handovers.removeAll { handover in
            guard let session = sessions.first(where: { $0.id == handover.session }) else { return true }
            if journalAppeared(for: handover) { return true }
            guard !session.isRunning else { return false }
            // The new session ended without a history of its own: the old chat is the agent's chat again.
            agents.update(handover.agent) { $0.journals = handover.journals }
            notice = t("The fresh session could not start; the chat stays as it was.", "Die frische Sitzung konnte nicht starten; der Chat bleibt, wie er war.")
            return true
        }
    }

    private func journalAppeared(for handover: PendingHandover) -> Bool {
        guard let agent = agents.agent(handover.agent) else { return true }
        return agent.journals.contains { !handover.journals.contains($0) && FileManager.default.fileExists(atPath: $0) }
    }

    /// The newest conversation of an agent that a person had (not a routine run), as a history file.
    func latestConversation(of agent: Agent) -> String? {
        agent.journals.reversed().first { !(agent.routineJournals ?? []).contains($0) && FileManager.default.fileExists(atPath: $0) }
    }

    /// "Tidy up": the agent's long conversation is summarised and the agent goes on in a fresh session that starts
    /// with the summary. The old conversation moves to "More chats". Returns an error text, or nil on success.
    ///
    /// Everything the summary depends on is noted at the start (session, history and the exact content summarised,
    /// provider and plan) and checked again before the switch: if anything moved on meanwhile, nothing is replaced.
    /// What the new session needs is checked before the old one ends, and the old chat comes back if the new
    /// session does not start.
    func compact(_ agent: Agent) async -> String? {
        guard !compacting.contains(agent.id) else { return nil }
        let before = latestSession(for: agent.id)
        if let before, before.isRunning, before.working {
            return t("\(agent.name) is working right now. Tidy up once the answer is there.", "\(agent.name) arbeitet gerade. Räum auf, sobald die Antwort da ist.")
        }
        guard let journal = latestConversation(of: agent) else {
            return t("There is no conversation to tidy up yet.", "Es gibt noch keinen Verlauf zum Aufräumen.")
        }
        let liveID = before?.isRunning == true ? before?.id : nil
        if let problem = startProblem(for: agent, replacing: liveID) { return problem }
        let provider = agent.provider, account = agent.account, model = agent.model
        // The history is read in the format of the program that wrote it.
        let format: Provider = URL(fileURLWithPath: journal).lastPathComponent.hasPrefix("rollout-") ? .codex : .claude
        compacting.insert(agent.id)
        defer { compacting.remove(agent.id) }
        struct Result: Decodable { let summary: String?; let error: String?; let revision: String? }
        let args = [format.rawValue, provider.rawValue, journal, account ?? "", provider == .codex ? model : ""]
        guard let result = try? await PythonTool.run("compact", args, as: Result.self) else {
            return t("The summary could not be made.", "Die Zusammenfassung ließ sich nicht erstellen.")
        }
        guard let summary = result.summary, !summary.isEmpty else { return result.error ?? t("The summary is empty.", "Die Zusammenfassung ist leer.") }
        // Checked again after the wait.
        guard let current = agents.agent(agent.id) else { return nil }
        guard current.provider == provider, current.account == account else {
            return t("\(agent.name)'s program or plan changed meanwhile; nothing was handed over. Tidy up again.",
                     "Programm oder Abo von \(agent.name) wurden zwischendurch geändert; nichts wurde übergeben. Räum noch einmal auf.")
        }
        let now = latestSession(for: agent.id)
        let nowID = now?.isRunning == true ? now?.id : nil
        if liveID != nil, nowID == nil {
            return t("The session was ended meanwhile, so nothing was handed over.", "Die Sitzung wurde zwischendurch beendet, daher wurde nichts übergeben.")
        }
        // The same content, not just the same size: a correction of equal length counts too.
        let revision = await Task.detached { Self.revision(of: journal) }.value
        let moved = latestConversation(of: current) != journal || result.revision == nil || revision != result.revision
            || nowID != liveID || now?.working == true
        guard !moved else {
            return t("The chat went on while the summary was being written; nothing was replaced. Tidy up again when it is quiet.",
                     "Der Chat ging weiter, während die Zusammenfassung entstand; nichts wurde ersetzt. Räum noch einmal auf, wenn Ruhe ist.")
        }
        if let problem = startProblem(for: current, replacing: nowID) { return problem }
        let previous = current.journals
        if let now, now.isRunning { close(now) }
        agents.archiveConversations(of: current.id)
        do {
            let session = try launch(current, task: Self.compactTask(summary))
            handovers.append(PendingHandover(session: session.id, agent: current.id, journals: previous))
            return nil
        } catch {
            agents.update(current.id) { $0.journals = previous }
            return error.localizedDescription + " " + t("The chat stays as it was.", "Der Chat bleibt, wie er war.")
        }
    }

    /// Why a fresh session for `agent` could not start right now, checked without starting it. A running session
    /// that the fresh one replaces frees its place.
    private func startProblem(for agent: Agent, replacing live: UUID?) -> String? {
        guard FileManager.default.fileExists(atPath: agent.project) else { return SessionError.projectMissing.localizedDescription }
        guard live != nil || runningCount < Self.maxRunning else { return SessionError.tooMany.localizedDescription }
        if agent.isCoordinator, bridge.mcpConfig == nil { return SessionError.toolsNotReady.localizedDescription }
        return nil
    }

    /// A fingerprint of a history's content.
    nonisolated static func revision(of path: String) -> String? {
        guard let handle = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty { hash.update(data: chunk) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    nonisolated static func fileSize(_ path: String) -> Int {
        ((try? FileManager.default.attributesOfItem(atPath: path)[.size]) as? NSNumber)?.intValue ?? -1
    }

    nonisolated static let compactMark = "[Summary of our earlier conversation]"
    nonisolated static func compactTask(_ summary: String) -> String {
        compactMark + "\n" + summary + "\n\nThis fresh session continues from that summary; the full earlier conversation is "
            + "no longer in your context. Reply with one short sentence that you have the summary, then wait for my next message."
    }

    func resumableChat(for agent: Agent) -> String? {
        guard agent.provider == .claude else { return nil }
        // Only Claude Code histories can be continued; after a provider switch the list holds Codex histories too.
        // A routine's run is no conversation to pick up: the chat continues from the last real session.
        return agent.journals.reversed().lazy
            .filter { !(agent.routineJournals ?? []).contains($0) && FileManager.default.fileExists(atPath: $0) }
            .map { URL(fileURLWithPath: $0).deletingPathExtension().lastPathComponent }
            .first { UUID(uuidString: $0) != nil }
    }

    // MARK: Agent post

    /// How long a relayed message waits for a busy agent before it is delivered anyway.
    nonisolated static let patience: TimeInterval = 900

    /// Should a relayed message wait? While an agent is in the middle of an answer, a message slipped in would
    /// be read as part of that turn: the rest of a private answer would then land in the team chat, or a team
    /// answer would stop halfway. So it waits until the agent is idle, but not forever.
    nonisolated static func shouldHold(working: Bool, waited: TimeInterval) -> Bool { working && waited < patience }

    /// Hands a message from an agent or the team chat to an agent's running session, or starts the agent with it.
    func hand(_ message: String, to agent: Agent) -> Handover {
        if let live = liveSession(for: agent.id) {
            if !Self.shouldHold(working: live.working, waited: 0), live.send(message) { return .delivered(live) }
            waiting.append(WaitingPost(session: live.id, agent: agent.id, message: message, since: Date()))
            return .queued(live)
        }
        do { return .started(try launch(agent, task: message, parentChat: resumableChat(for: agent))) }
        catch { return .failed(error.localizedDescription) }
    }

    /// Who wrote to whom last (recipient → sender → time), so that answers always stay possible.
    private var contacts = [UUID: [UUID: Date]]()

    /// May `sender` address `target` on its own? An agent with full access or computer use takes tasks only from
    /// colleagues with the same rights; otherwise a restricted agent could trigger more through it than it may itself.
    /// Answers to someone who wrote within the last half hour always go through.
    func mayReach(_ sender: Agent, _ target: Agent, replies: Bool = true) -> Bool {
        if replies, let asked = contacts[sender.id]?[target.id], Date().timeIntervalSince(asked) < 1800 { return true }
        // What counts is what the sender's running session may do, not what is configured by now.
        let live = liveSession(for: sender.id)
        let senderFull = sender.access == .full && (live.map { $0.access == .full } ?? true)
        let senderComputer = sender.computerUse == true && (live.map(\.computerUse) ?? true)
        let full = target.access != .full || senderFull
        let computer = target.computerUse != true || senderComputer || senderFull
        return full && computer
    }

    private func sameName(_ a: String, _ b: String) -> Bool { a.compare(b, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }

    /// Message from one agent to another named agent of the same project. The receipts are read by agents
    /// and therefore always in English.
    /// Mochi Memory, where agents save lasting facts through `post remember`.
    var memory: MemoryStore?

    func deliver(from origin: AgentSession, to name: String, text: String) -> String {
        if name == "@memory" || name == "@memory-me" {
            guard let memory else { return "Mochi Memory is not available right now." }
            let saver = agents.agent(origin.agentID)
            // The entry records who saved it by stable id and what that session could do, not just a name.
            let reach = (origin.access == .full ? "f" : "") + (origin.computerUse ? "c" : "") + (saver?.isCoordinator == true ? "x" : "")
            let source = MemorySource(agent: origin.agentID.uuidString, reach: reach, from: MemorySource.key(of: origin.project.path))
            do {
                let note = try memory.remember(text, project: name == "@memory" ? origin.project.path : nil,
                                               author: saver?.name ?? "Agent", source: source)
                return "Saved in Mochi Memory (\(note.title))."
            } catch {
                return "Not saved: " + (error.localizedDescription)
            }
        }
        // The coordinator cannot be reached by agents: through its tools they could trigger more than they may themselves.
        let sender = agents.agent(origin.agentID)
        let colleagues = agents.agents(in: origin.project).filter { !$0.isCoordinator && $0.id != origin.agentID }
        let people = colleagues.filter { other in sender.map { mayReach($0, other) } ?? false }
        if let blocked = colleagues.first(where: { sameName($0.name, name) }), !people.contains(blocked) {
            return "\(blocked.name) has full access or operates the computer and cannot be reached by you directly. Ask \(settings.value.owner) to pass the message on."
        }
        let roster = people.map { "\($0.name) (\($0.jobTitle))" }.joined(separator: ", ")
        if name == "?" { return roster.isEmpty ? "No other agents in this project." : "Reachable: " + roster }
        guard let target = people.first(where: { sameName($0.name, name) }) else {
            return "No agent named \"\(name)\". Reachable: " + roster
        }
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return "The message is empty." }
        guard allowRelays(1, project: origin.project.path) else {
            return "The limit of \(Self.relayLimit) agent messages per half hour is reached. Summarise the state in the chat."
        }
        contacts[target.id, default: [:]][origin.agentID] = Date()
        let message = RelayedMessage.postPrefix + (sender?.name ?? "Agent") + " (" + (sender?.jobTitle ?? "") + "): " + String(body.prefix(12_000))
        switch hand(message, to: target) {
        case .delivered: return "Delivered to \(target.name). The answer will appear as a new message in your chat."
        case .queued: return "\(target.name) is busy. The message will be delivered as soon as the input is free; if the session is closed before that, it is lost."
        case .started: return "\(target.name) was started with your message."
        case .failed(let reason): return reason
        }
    }

    /// Relays are limited per project so that a talkative team does not slow other projects down.
    private func allowRelays(_ count: Int, project: String) -> Bool {
        let now = Date()
        var log = (relays[project] ?? []).filter { now.timeIntervalSince($0) <= Self.relayWindow }
        defer { relays[project] = log }
        guard log.count + count <= Self.relayLimit else { return false }
        log.append(contentsOf: Array(repeating: now, count: count))
        return true
    }

    /// Deliver waiting messages as soon as the recipient's input is free.
    private func retryWaiting() {
        guard !waiting.isEmpty else { return }
        let pending = waiting
        waiting = []
        for item in pending {
            let agent = agents.agent(item.agent)
            let forTeam = RelayedMessage.isTeam(item.message)
            func tell(_ text: String) {
                if forTeam, let agent { team.notice(text, project: agent.project) } else { notice = text }
            }
            let waited = Date().timeIntervalSince(item.since)
            if let live = sessions.first(where: { $0.id == item.session }), live.isRunning {
                // First the agent finishes what it is saying; after a quarter of an hour the message goes in regardless.
                if Self.shouldHold(working: live.working, waited: waited) { waiting.append(item); continue }
                if live.send(item.message) { continue }
                if waited <= Self.patience + 300 { waiting.append(item); continue }
                // The input stayed blocked (for example by an unanswered question of the client): give up and say so.
                feeds[item.session]?.answered = true
                tell(t("A message for \(agent?.name ?? "an agent") could not be delivered for 20 minutes.",
                       "Eine Nachricht an \(agent?.name ?? "einen Agenten") konnte 20 Minuten lang nicht zugestellt werden."))
            } else if let agent {
                // The session is gone (ended or restarted): the agent's current or a fresh session takes the message.
                let result = hand(item.message, to: agent)
                if forTeam { track(result, agent: agent) } else if case .failed(let reason) = result { tell(agent.name + ": " + reason) }
            }
        }
    }

    // MARK: Team chat

    /// A message of the user to the team. `via` names the messenger it arrived through, nil for the app itself.
    func isCoordinator(_ id: UUID?) -> Bool {
        guard let id else { return false }
        return agents.agents.first { $0.id == id }?.isCoordinator == true
    }

    func sendToTeam(_ text: String, project: URL, via: String? = nil, id: UUID = UUID()) {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return }
        guard via != "iPhone" || !team.recent(project: project.path, count: 400).contains(where: { $0.id == id }) else { return }
        team.append(TeamLine(id: id, kind: .user, text: body, via: via), project: project.path)
        relay(body, from: nil, project: project, via: via)
    }

    /// A task the user approved for one agent (a suggestion of the pulse): it goes to that agent only, word for word.
    /// Names in the text bring in nobody else. False if the agent is not part of the project.
    @discardableResult
    func sendTask(_ text: String, to agentID: UUID, project: URL) -> Bool {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, let target = agents.agents(in: project).first(where: { $0.id == agentID }) else { return false }
        team.append(TeamLine(id: UUID(), kind: .user, text: target.isCoordinator ? body : "@\(target.name) " + body), project: project.path)
        let voices = agents.agents(in: project).filter { $0.id == target.id }
        let message = RelayedMessage.teamPrefix + settings.value.owner + ": " + String(body.prefix(Self.teamTextLimit))
            + team.context(project: project.path, owner: settings.value.owner, voices: voices) + RelayedMessage.teamHint
            + "Answer briefly for everyone in the team chat. With @name you bring in a colleague when their role is needed; otherwise mention nobody."
        track(hand(message, to: target), agent: target)
        return true
    }

    /// After the tour: Mochi greets the user and asks what they are working on, to hire the first agents with them.
    func welcome(_ coordinator: Agent) {
        let owner = settings.value.owner
        let message = RelayedMessage.appPrefix + "\(owner) has just set up Mochi Squad and finished the tour. Greet \(owner) in one short, "
            + "warm sentence and ask what they are working on right now. Then, from the answer, suggest one to three fitting agents "
            + "(name, role, model) in plain words; once \(owner) agrees, create them with create_agent. Keep every message short and "
            + "free of technical terms. Write in the language \(owner) uses (\(L10n.language.rawValue))."
        // Not tracked as a team message: the conversation belongs in Mochi's own chat, not in the squad chat.
        if case .failed(let reason) = hand(message, to: coordinator) { notice = coordinator.name + ": " + reason }
    }

    /// A new agent says hello in the team chat: two sentences on who it is and what it does.
    func introduce(_ agent: Agent) {
        let project = URL(fileURLWithPath: agent.project, isDirectory: true)
        guard !agent.isCoordinator, agents.agents(in: project).contains(where: { $0.id == agent.id }) else { return }
        team.notice(t("👋 \(agent.name) joined the squad.", "👋 \(agent.name) ist neu im Squad."), project: project.path)
        let voices = agents.agents(in: project).filter { $0.id == agent.id }
        let message = RelayedMessage.teamPrefix + settings.value.owner + ": "
            + "You have just joined this team. Introduce yourself to everyone in two short, friendly sentences: "
            + "who you are and what you will take care of here. Mention nobody with @ and start no work."
            + team.context(project: project.path, owner: settings.value.owner, voices: voices) + RelayedMessage.teamHint
            + "Answer in the language \(settings.value.owner) uses (\(L10n.language.rawValue))."
        track(hand(message, to: agent), agent: agent)
    }

    /// Passes a team message on to everyone addressed with @name. `origin` is the writing agent, nil for the user.
    /// `remote` marks a message of the user that came in through a messenger.
    @discardableResult
    private func relay(_ text: String, from origin: Agent?, project: URL, skip: Set<UUID> = [], via: String? = nil) -> Set<UUID> {
        let remote = via != nil
        // Only the user calls the coordinator; agents do not reach it in the team chat either (see deliver).
        // An agent without the same rights does not call colleagues with full access or computer use.
        let everyone = agents.agents(in: project)
        let people = everyone.filter { other in
            guard let origin else { return true }
            return other.id != origin.id && !other.isCoordinator && mayReach(origin, other)
        }
        if let origin {
            let dropped = everyone.filter { $0.id != origin.id && !$0.isCoordinator && !people.contains($0) && Mention.contains(text, $0.name) }
            if !dropped.isEmpty {
                let names = dropped.map(\.name).joined(separator: ", ")
                team.notice(t("\(origin.name) cannot bring in \(names) on its own (full access or computer use). Address them with @name if needed.",
                              "\(origin.name) kann \(names) nicht selbst dazuholen (Vollzugriff oder Computer-Nutzung). Sprich sie bei Bedarf mit @Name an."),
                            project: project.path)
            }
        }
        var targets = people.filter { Mention.contains(text, $0.name) && !skip.contains($0.id) }
        if remote {
            // From a messenger the user talks to the coordinator and to nobody else: it knows every chat and
            // process and hands work on itself. That holds whatever rights the coordinator has, because only the
            // paired account of the user gets this far.
            targets = everyone.filter(\.isCoordinator)
            guard !targets.isEmpty else {
                team.notice(t("This squad has no coordinator yet. Open Mochi Squad on your Mac once.",
                              "Dieser Squad hat noch keinen Koordinator. Öffne Mochi Squad einmal auf deinem Mac."), project: project.path)
                return []
            }
        } else if origin == nil {
            // @all really means everyone, the coordinator included. Without a mention the coordinator answers, every time.
            if Mention.addressesEveryone(text) { targets = people }
            if targets.isEmpty { targets = people.filter(\.isCoordinator) }
            guard !targets.isEmpty else {
                team.notice(t("Address an agent with @name.", "Sprich einen Agenten mit @Name an."), project: project.path)
                return []
            }
        } else {
            guard !targets.isEmpty else { return [] }
            guard allowRelays(targets.count, project: project.path) else {
                team.notice(t("Pause: the agents reached the limit of \(Self.relayLimit) relays per half hour.",
                              "Pause: Die Agenten haben das Limit von \(Self.relayLimit) Weitergaben je halbe Stunde erreicht."), project: project.path)
                return []
            }
        }
        if text.count > Self.teamTextLimit {
            team.notice(t("That message is very long. The agents received its first \(Self.teamTextLimit) characters; put longer material into a file in the squad's folder.",
                          "Diese Nachricht ist sehr lang. Die Agenten haben die ersten \(Self.teamTextLimit) Zeichen bekommen; längeres Material gehört als Datei in den Ordner des Squads."),
                        project: project.path)
        }
        let sender = origin?.name ?? settings.value.owner
        for target in targets {
            if let origin { contacts[target.id, default: [:]][origin.id] = Date() }
            // The context holds only voices that could address this recipient directly; the coordinator sees only the user.
            let voices = everyone.filter { $0.id == target.id || (!target.isCoordinator && mayReach($0, target, replies: false)) }
            // From a messenger the user talks with the coordinator; the app shows it as such ("from the iPhone").
            let message = (via.map { RelayedMessage.messenger($0, sender: sender) } ?? RelayedMessage.teamPrefix + sender + ": ")
                + String(text.prefix(Self.teamTextLimit))
                + team.context(project: project.path, owner: settings.value.owner, voices: voices) + RelayedMessage.teamHint
                + (remote ? "The user wrote this from their phone and reads your answer there. Answer yourself, briefly and in plain sentences. Use your tools to look up the state of agents and processes or to hand out work; do not mention anyone with @name."
                          : "Answer briefly for everyone in the team chat. With @name you bring in a colleague when their role is needed; otherwise mention nobody.")
            track(hand(message, to: target), agent: target)
        }
        return Set(targets.map(\.id))
    }

    private func track(_ result: Handover, agent: Agent) {
        switch result {
        case .delivered(let s), .queued(let s):
            if var feed = feeds[s.id] {
                feed.answered = false; feed.asked = Date()
                feeds[s.id] = feed
            } else {
                let size = s.usage.historyPath.flatMap { (try? FileManager.default.attributesOfItem(atPath: $0)[.size] as? NSNumber)?.intValue } ?? 0
                feeds[s.id] = TeamFeed(offset: size, since: Date(), open: false)
            }
        case .started(let s):
            feeds[s.id] = TeamFeed(offset: 0, since: Date().addingTimeInterval(-2), open: true)
        case .failed(let reason):
            team.notice(agent.name + ": " + reason, project: agent.project)
        }
    }

    /// Reads new answers of the team sessions from their histories and puts them into the team chat.
    private func pumpTeam() async {
        for session in sessions {
            guard let before = feeds[session.id], let path = session.usage.historyPath,
                  let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? NSNumber)?.intValue,
                  size != before.offset else { continue }
            let from = size < before.offset ? 0 : before.offset
            guard let page = try? await PythonTool.run("history", ["read", path, session.provider.rawValue, String(from), "4000"], as: ChatPage.self),
                  var feed = feeds[session.id], feed.offset == before.offset, let agent = agents.agent(session.agentID) else { continue }
            var replies = [(String, Date)]()
            for line in page.messages {
                let date = Timestamp.date(line.timestamp)
                if line.role == "user" { feed.open = RelayedMessage.isTeam(line.text); feed.called = []; continue }
                guard feed.open, date.map({ $0 >= feed.since }) ?? true else { continue }
                feed.answered = true
                replies.append((line.text, date ?? Date()))
            }
            feed.offset = page.position
            feeds[session.id] = feed
            for (text, date) in replies {
                team.append(TeamLine(kind: .agent, from: agent.name, agent: agent.id, text: text, date: date), project: agent.project)
                let called = relay(text, from: agent, project: session.project, skip: feeds[session.id]?.called ?? [])
                feeds[session.id]?.called.formUnion(called)
            }
        }
        feeds = feeds.filter { id, _ in sessions.contains { $0.id == id } }
        // A team question that gets no more answers counts as done after two quiet minutes; otherwise later work would show "is typing".
        for session in sessions where !session.working {
            if let feed = feeds[session.id], !feed.answered, Date().timeIntervalSince(feed.asked) > 120 { feeds[session.id]?.answered = true }
        }
        updateTyping()
    }

    private func updateTyping() {
        var typing = [String: [String]]()
        for session in sessions {
            guard let feed = feeds[session.id], session.isRunning, session.prompt == nil else { continue }
            let fresh = !feed.answered && (session.working || Date().timeIntervalSince(feed.asked) < 120)
            guard fresh || (feed.open && session.working), let agent = agents.agent(session.agentID) else { continue }
            typing[agent.project, default: []].append(agent.name)
        }
        if typing != teamTyping { teamTyping = typing }
    }

    /// Team sessions of a project whose client is waiting for an answer in the console right now.
    func teamPrompts(project: URL) -> [AgentSession] {
        sessions.filter { feeds[$0.id] != nil && $0.isRunning && $0.prompt != nil && $0.project == project }
    }

    // MARK: The coordinator's tools

    /// Answers a tool call. `caller` is the session that made it; every decision about rights is based on that
    /// session and its agent, never on the coordinator of the project the call is about. Texts are read by agents: English.
    func tool(_ name: String, _ args: [String: String], caller: UUID?) async -> [String: Any] {
        guard let session = sessions.first(where: { $0.id == caller && $0.isRunning }),
              let lead = agents.agent(session.agentID), lead.isCoordinator else {
            return ["error": "Only a running coordinator session may use these tools."]
        }
        switch name {
        case "list_projects":
            return ["projects": settings.projects.map { ["path": $0.path, "name": $0.lastPathComponent] }]
        case "overview":
            return ["projects": settings.projects.map(overview)]
        case "list_models":
            var programs: [[String: Any]] = [["program": Provider.claude.title, "default": ClaudeModels.standard,
                                              "models": ClaudeModels.all.map { ["id": $0.id, "name": $0.label] }]]
            let codex = CodexCatalog.models()
            if !codex.isEmpty {
                programs.append(["program": Provider.codex.title, "default": Provider.codex.defaultModel(),
                                 "models": codex.map { ["id": $0.slug, "name": $0.display_name ?? $0.slug] }])
            }
            return ["programs": programs]
        case "list_jobs":
            return ["jobs": sessions.map { s -> [String: String] in
                ["id": s.id.uuidString, "agent": agents.agent(s.agentID)?.name ?? "", "project": s.project.path,
                 "provider": s.provider.title, "state": s.isRunning ? "running" : (s.failed ? "interrupted" : "finished"),
                 "working": s.working ? "yes" : "no", "task": String(s.task.prefix(300))]
            }]
        default: break
        }
        guard let project = settings.projects.first(where: { $0.path == args["project"] }) else {
            return ["error": "Unknown project. Use a path from list_projects."]
        }
        let team = agents.agents(in: project).filter { !$0.isCoordinator }
        switch name {
        case "list_agents":
            return ["agents": team.map { ["id": $0.id.uuidString, "name": $0.name, "job": $0.jobTitle, "provider": $0.provider.title,
                                          "instructions": String($0.instructions.prefix(400))] }]
        case "start_named_agent":
            guard let agent = team.first(where: { $0.id.uuidString == args["agent"] }), let task = args["task"] else {
                return ["error": "Agent not found."]
            }
            // The coordinator reads histories and tasks of other agents. It therefore tasks agents with full access or
            // computer use only if the calling session may do the same; otherwise that stays with the user.
            guard mayReach(lead, agent, replies: false) else {
                return ["error": "\(agent.name) has full access or operates the computer. Only \(settings.value.owner) gives such tasks; ask them to write to \(agent.name) directly."]
            }
            guard allowRelays(1, project: project.path) else { return ["error": "Limit reached: at most \(Self.relayLimit) tasks per half hour."] }
            // Marked as the coordinator's message so that the task does not look typed by the user in the chat.
            let from = lead.project == project.path ? lead.name : "\(lead.name), \(URL(fileURLWithPath: lead.project).lastPathComponent)"
            switch hand(RelayedMessage.postPrefix + from + " (coordinator): " + task, to: agent) {
            case .delivered(let s), .queued(let s), .started(let s): return ["session": s.id.uuidString, "state": s.isRunning ? "running" : "starting"]
            case .failed(let reason): return ["error": reason]
            }
        case "create_agent":
            return createAgent(args, in: project, by: lead)
        case "list_chats", "read_chat":
            guard let rows = try? await PythonTool.run("history", ["list", project.path], as: [ChatEntry].self) else {
                return ["error": "The histories cannot be read."]
            }
            if name == "list_chats" { return ["chats": rows.prefix(50).map { ["id": $0.id, "provider": $0.provider, "title": $0.title] }] }
            guard let chat = rows.first(where: { $0.id == args["chat"] }),
                  let page = try? await PythonTool.run("history", ["read", chat.path, chat.provider, "0", "16"], as: ChatPage.self) else {
                return ["error": "Chat not found."]
            }
            return ["older": page.older, "messages": page.messages.map { ["role": $0.role, "text": String($0.text.prefix(6000))] }]
        default:
            return ["error": "Unknown tool."]
        }
    }

    /// Agents the coordinators created lately, against a coordinator that keeps creating.
    private var created = [Date]()
    static let createLimit = 5
    static let teamSizeLimit = 20

    /// A new agent on the coordinator's word: never with full access or computer use, those stay the user's decision.
    private func createAgent(_ args: [String: String], in project: URL, by lead: Agent) -> [String: Any] {
        let clean = { (key: String, limit: Int) in String((args[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(limit)) }
        let name = clean("name", 30), job = clean("job", 60), instructions = clean("instructions", 2000)
        let everyone = agents.agents(in: project)
        guard !name.isEmpty, name.rangeOfCharacter(from: CharacterSet(charactersIn: "@:\n")) == nil else {
            return ["error": "Give the agent a short name without @ or colons."]
        }
        guard !everyone.contains(where: { $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) else {
            return ["error": "\(name) already exists in this project. Pick another name."]
        }
        guard everyone.count < Self.teamSizeLimit else { return ["error": "This project already has \(Self.teamSizeLimit) agents."] }
        guard let access = Agent.Access(rawValue: args["access"] ?? ""), access != .full else {
            return ["error": "Access must be 'edit' or 'read'. Full access is only given by \(settings.value.owner) in the app."]
        }
        created = created.filter { Date().timeIntervalSince($0) < 3600 }
        guard created.count < Self.createLimit else { return ["error": "At most \(Self.createLimit) new agents per hour."] }
        var agent = Agent(name: name, job: job, project: project.path)
        agent.instructions = instructions
        let model = args["model"] ?? "default"
        if model == "default" || ClaudeModels.all.contains(where: { $0.id == model }) {
            agent.provider = .claude
            agent.model = model == "default" ? ClaudeModels.standard : model
        } else if CodexCatalog.models().contains(where: { $0.slug == model }) {
            agent.provider = .codex
            agent.model = model
        } else {
            return ["error": "Unknown model. Use an id from list_models or 'default'."]
        }
        agent.access = access
        agents.save(agent)
        created.append(Date())
        team.notice(t("🧩 \(lead.name) created \(name) (\(agent.modelLabel), \(access.title)). You can change everything in the agent's settings.",
                      "🧩 \(lead.name) hat \(name) angelegt (\(agent.modelLabel), \(access.title)). Ändern kannst du alles in den Einstellungen des Agenten."),
                    project: project.path)
        if let saved = agents.agent(agent.id) { introduce(saved) }
        return ["created": ["id": agent.id.uuidString, "name": name, "project": project.path, "model": agent.model, "access": access.rawValue]]
    }

    private func overview(_ project: URL) -> [String: Any] {
        let people = agents.agents(in: project).filter { !$0.isCoordinator }
        return [
            "name": project.lastPathComponent, "path": project.path,
            "agents": people.map { agent -> [String: Any] in
                ["name": agent.name, "job": agent.jobTitle, "provider": agent.provider.title,
                 "working": sessions.contains { $0.agentID == agent.id && $0.working },
                 "session_open": liveSession(for: agent.id) != nil,
                 "last_task": String(agent.lastTask.prefix(200)),
                 "last_update": agent.updated.map(Timestamp.string) ?? ""]
            },
            "routines": routines.routines.filter { $0.project == project.path }.map { routine -> [String: Any] in
                ["agent": routine.agent.name, "time": routine.time, "days": routine.days.isEmpty ? "daily" : routine.days.map(String.init).joined(separator: ","),
                 "active": routine.active, "task": String(routine.task.prefix(200))]
            },
            "recent_routine_runs": routines.runs.filter { $0.project == project.path }.suffix(3).map { run -> [String: Any] in
                ["agent": run.name ?? "", "start": run.start, "ok": run.code == 0, "summary": String((run.output ?? "").suffix(600))]
            },
        ]
    }
}

enum SessionError: LocalizedError {
    case projectMissing, tooMany, toolsNotReady
    var errorDescription: String? {
        switch self {
        case .toolsNotReady: return t("Mochi is still getting ready. Try again in a moment.",
                                      "Mochi macht sich gerade noch bereit. Versuch es gleich noch einmal.")
        case .projectMissing: return t("The squad's folder cannot be reached right now, for example because a drive is not connected.",
                                       "Der Ordner des Squads ist gerade nicht erreichbar, zum Beispiel weil eine Festplatte fehlt.")
        case .tooMany: return t("\(SessionManager.maxRunning) Mochis are already working. End one of them first.",
                                "Es arbeiten schon \(SessionManager.maxRunning) Mochis gleichzeitig. Beende zuerst einen davon.")
        }
    }
}

/// Where a team session stands in its history and whether its answers belong in the team chat.
struct TeamFeed {
    var offset: Int
    var since: Date
    var open = true
    var answered = false
    var asked = Date()
    /// Colleagues the agent has already brought in during the current answer.
    var called = Set<UUID>()
}

struct WaitingPost {
    let session: UUID
    let agent: UUID
    let message: String
    let since: Date
}
