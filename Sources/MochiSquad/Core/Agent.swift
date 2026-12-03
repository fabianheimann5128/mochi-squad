import Foundation

/// The supported agent programs. Sign-in happens in the client itself, with the user's own subscription.
enum Provider: String, Codable, CaseIterable, Identifiable {
    case claude, codex
    var id: String { rawValue }
    var title: String { self == .claude ? "Claude Code" : "Codex" }
    var vendor: String { self == .claude ? "Anthropic" : "OpenAI" }
    /// The name people know: what the agent runs on, in the pickers.
    var brand: String { self == .claude ? "Claude" : "ChatGPT" }

    /// Models to choose from. `account` is an extra ChatGPT subscription whose plan may offer a different list.
    func models(account: String? = nil) -> [String] {
        self == .claude ? ClaudeModels.all.map(\.id) : CodexCatalog.models(account: account).map(\.slug)
    }

    /// The model a new agent gets, and the fallback for an agent whose model is no longer offered.
    func defaultModel(account: String? = nil) -> String {
        self == .claude ? ClaudeModels.standard : models(account: account).first ?? ""
    }

    /// Name of a model as people know it ("Opus 5.5", "GPT-6.2-Sol"); unknown ids are shown as they are.
    func label(for model: String, account: String? = nil) -> String {
        switch self {
        case .claude: return ClaudeModels.all.first { $0.id == model }?.label ?? model
        case .codex: return CodexCatalog.models(account: account).first { $0.slug == model }?.display_name ?? model
        }
    }

    func efforts(for model: String, account: String? = nil) -> [String] {
        switch self {
        case .claude: return model.contains("haiku") ? [] : ["low", "medium", "high", "xhigh", "max"]
        case .codex:
            let all = CodexCatalog.models(account: account)
            let entry = all.first { $0.slug == model } ?? all.first
            return entry?.supported_reasoning_levels.map(\.effort) ?? ["low", "medium", "high"]
        }
    }
}

/// The Claude models an agent can work with. Claude Code takes the exact ids; the short names always mean the
/// newest model of a family and stay available for agents that were created with them.
enum ClaudeModels {
    struct Model { let id: String, label: String }
    static let standard = "claude-opus-5-5"
    static var all: [Model] {
        [Model(id: "claude-fable-5-2", label: "Fable 5.2"),
         Model(id: "claude-opus-5-5", label: "Opus 5.5"),
         Model(id: "claude-sonnet-5-5", label: "Sonnet 5.5"),
         Model(id: "claude-haiku-5-5", label: "Haiku 5.5"),
         Model(id: "opus", label: t("Opus · always the newest", "Opus · immer das neueste")),
         Model(id: "sonnet", label: t("Sonnet · always the newest", "Sonnet · immer das neueste")),
         Model(id: "haiku", label: t("Haiku · always the newest", "Haiku · immer das neueste"))]
    }
}

/// Model list that Codex caches itself (models_cache.json in its home folder).
enum CodexCatalog {
    struct Model: Decodable {
        struct Level: Decodable { let effort: String }
        let slug: String
        let display_name: String?
        let visibility: String
        let supported_reasoning_levels: [Level]
    }

    private static let lock = NSLock()
    private static var cache = [String: (stamp: Date, size: Int, models: [Model])]()
    /// Fetches under way, per subscription ("" = the regular one): a second caller waits for the same one.
    private static var fetches = [String: Task<Bool, Never>]()
    /// Folders looked in; tests point them at scratch folders.
    static var standardHome: () -> URL = {
        URL(fileURLWithPath: ProcessInfo.processInfo.environment["CODEX_HOME"] ?? NSHomeDirectory() + "/.codex")
    }
    static var accountHome: (String) -> URL? = { AppPaths.accountHome($0, provider: .codex) }
    /// The helper that fetches a list (scripts/codex_models.py); tests put a fake in.
    static var fetcher: (String?) async -> Void = { account in
        struct Result: Decodable { let ok: Bool }
        _ = try? await PythonTool.run("codex_models", [account ?? ""], as: Result.self)
    }

    /// The list of the given subscription, or the standard one while that subscription has none yet
    /// (`provisional` says so; fetchIfMissing then fetches the subscription's own).
    static func models(account: String? = nil) -> [Model] {
        let mine = own(account: account)
        return !mine.isEmpty || account == nil ? mine : own(account: nil)
    }

    /// Only the subscription's own list, without falling back to the standard one.
    static func own(account: String?) -> [Model] {
        let home: URL?
        if let account { home = accountHome(account) } else { home = standardHome() }
        return home.map { load($0.appendingPathComponent("models_cache.json")) } ?? []
    }

    /// The subscription has no usable list of its own yet; what `models` shows comes from the regular plan.
    static func provisional(account: String?) -> Bool { account != nil && own(account: account).isEmpty }

    /// Whether the subscription's own list has to be fetched: missing, empty or unreadable. An extra plan counts on
    /// its own, even while the regular plan's list stands in for it.
    static func missing(account: String? = nil) -> Bool {
        if let account, accountHome(account) == nil { return false }
        return own(account: account).isEmpty
    }

    /// A freshly signed-in Codex has no model list yet: it is fetched once (free, no model runs). True if there is one.
    /// Calls for the same subscription at the same time share one fetch.
    @discardableResult
    static func fetchIfMissing(account: String? = nil) async -> Bool {
        guard missing(account: account) else { return true }
        let key = account ?? ""
        let task = lock.withLock {
            let task = fetches[key] ?? Task { await fetcher(account); return !own(account: account).isEmpty }
            fetches[key] = task
            return task
        }
        let ok = await task.value
        lock.withLock { if fetches[key] == task { fetches[key] = nil } }
        return ok
    }

    /// Re-read only when the file changed: Codex refreshes it after sign-in and plan changes. Entries that cannot be
    /// read are skipped on their own, so one odd entry does not hide the whole list.
    private static func load(_ file: URL) -> [Model] {
        struct Lenient: Decodable {
            let model: Model?
            init(from decoder: Decoder) throws { model = try? Model(from: decoder) }
        }
        struct Cache: Decodable { let models: [Lenient] }
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.path)
        let stamp = attributes?[.modificationDate] as? Date ?? .distantPast
        let size = (attributes?[.size] as? NSNumber)?.intValue ?? -1
        lock.lock(); defer { lock.unlock() }
        if let known = cache[file.path], known.stamp == stamp, known.size == size { return known.models }
        let data = AppPaths.readSmallFile(file, limit: 16_000_000)
        let models = (data.flatMap { try? JSONDecoder().decode(Cache.self, from: $0) }?.models ?? [])
            .compactMap(\.model).filter { $0.visibility == "list" && !$0.slug.isEmpty }
        cache[file.path] = (stamp, size, models)
        return models
    }
}

/// A named agent in a project.
struct Agent: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var job: String
    var instructions = ""
    var persona = ""
    var provider = Provider.claude
    var model = ""
    var effort = ""
    var project: String
    var avatar = MochiLook.random().key
    var isCoordinator = false
    /// Started by the coordinator for a piece of work (start_helper), not set up by the user: it reports back to the
    /// coordinator, and is put away by itself once it has been idle for a while (SessionManager.tidyHelpers).
    var helper: Bool?
    /// May change files in the project; commands then run in the client's sandbox.
    var canEdit = false
    /// Full access to the whole Mac: no sandbox, no confirmations. Only when the user explicitly asks for it.
    var fullAccess: Bool?
    /// May operate the computer: apps and browser with Codex, the Chrome browser with Claude Code.
    var computerUse: Bool?
    /// Id of an extra ChatGPT subscription (Codex only); nil uses the regular sign-in.
    var account: String?
    var journals: [String] = []
    /// History files written by routine runs. They are shown in the chat like any other, but a new message never
    /// continues from one, and one that was dropped from `journals` is not attached a second time.
    var routineJournals: [String]?
    /// Conversations moved out of the chat by tidying up. "More chats" lists them even where the client keeps no
    /// index entry for them (some Codex histories).
    var archivedJournals: [String]?
    /// Group inside the squad ("Facebook"), at most one per agent; nil = none. A group exists while it has members.
    var group: String?
    /// Moved to the archive: out of the list, the squad chat and the coordinator's reach, nothing deleted.
    var archived: Bool?
    /// The plan the agent works on while its own one is at its limit (see SessionManager+StandIn). Provider, model
    /// and plan above stay as the user set them; nil: none.
    var standIn: StandIn?

    struct StandIn: Codable, Hashable {
        var provider: Provider
        var model: String
        var effort: String
        var account: String?
        var since: Date
        /// When the agent's own plan starts over, if its client said so.
        var until: Date?
        /// A return that failed is tried again from here on; `until` stays the own plan's reset time.
        var retry: Date?
    }

    /// The agent as its sessions start: on its stand-in plan while it has one.
    var running: Agent {
        guard let standIn else { return self }
        var copy = self
        copy.provider = standIn.provider; copy.model = standIn.model; copy.effort = standIn.effort; copy.account = standIn.account
        copy.standIn = nil
        return copy
    }

    /// The id of a plan in the usage numbers (scripts/limits.py): "claude", "codex", "claude:<id>", "codex:<id>".
    static func planID(_ provider: Provider, _ account: String?) -> String {
        provider.rawValue + (account.map { ":" + $0 } ?? "")
    }
    var lastTask = ""
    var lastLine: String?
    /// What the session that wrote `lastTask` and `lastLine` could do ("read", "edit", "full", with "+computer"), so a
    /// group briefing judges those texts by the rights they were written with, not by today's settings. Nil: unknown.
    var lastReach: String?
    var updated: Date?

    static let journalLimit = 8

    /// "edit+computer" for these rights.
    static func reach(_ access: Access, computer: Bool) -> String { access.rawValue + (computer ? "+computer" : "") }

    /// How far an agent may reach, in three levels.
    enum Access: String, CaseIterable, Identifiable {
        case read, edit, full
        var id: String { rawValue }
        /// The higher, the more the agent may do.
        var rank: Int { ["read": 0, "edit": 1, "full": 2][rawValue]! }
        var title: String {
            switch self {
            case .read: return t("Look only", "Nur anschauen")
            case .edit: return t("Work in its folder", "Im Squad-Ordner arbeiten")
            case .full: return t("Full access", "Vollzugriff")
            }
        }
        var note: String {
            switch self {
            case .read: return t("Reads files, but never in protected areas, and changes nothing. A good start for an agent that only looks things up.",
                                 "Liest Dateien, aber nie in geschützten Bereichen, und ändert nichts. Ein guter Start für einen Agenten, der nur nachschaut.")
            case .edit: return t("Creates and changes files in the squad's folder, reads your Downloads, Documents and Desktop and uses the web without asking. Everything else on your Mac stays protected.",
                                 "Legt Dateien im Squad-Ordner an und ändert sie, liest ohne Rückfrage Downloads, Dokumente und Schreibtisch und nutzt das Web. Alles andere auf deinem Mac bleibt geschützt.")
            case .full: return t("No protected work area and no confirmations: the agent can read, change and delete every file and app on this Mac. Only for agents you trust completely.",
                                 "Ohne geschützten Arbeitsbereich und ohne Rückfragen: Der Agent kann alle Dateien und Programme dieses Macs lesen, ändern und löschen. Nur für Agenten, denen du voll vertraust.")
            }
        }
    }

    /// Models and reasoning levels on offer for this agent's provider and subscription.
    var models: [String] { provider.models(account: account) }
    var efforts: [String] { provider.efforts(for: model, account: account) }
    var modelLabel: String { provider.label(for: model, account: account) }

    /// Every agent has an explicit model; if it is missing or does not fit the provider, the provider's default applies.
    /// The reasoning depth is checked as well, also when the model stays: another plan or model may not offer it.
    func withModel() -> Agent {
        var copy = self
        if !models.isEmpty, !models.contains(model) { copy.model = provider.defaultModel(account: account) }
        if !copy.effort.isEmpty, !copy.efforts.contains(copy.effort) { copy.effort = "" }
        return copy
    }

    /// Everything that is fixed when a session starts. If it differs later, the session needs a restart.
    var sessionSignature: String {
        [provider.rawValue, model, effort, access.rawValue, account ?? "", computerUse == true ? "cu" : "", name, job, instructions, persona]
            .joined(separator: "\u{1f}")
    }

    var access: Access {
        get { fullAccess == true ? .full : canEdit ? .edit : .read }
        set { canEdit = newValue != .read; fullAccess = newValue == .full ? true : nil }
    }

    /// The coordinator's title follows the interface language; other agents keep what the user typed.
    var jobTitle: String {
        if isCoordinator { return t("Your assistant", "Dein Assistent") }
        return job.isEmpty ? "Agent" : job
    }

    static func coordinator(name: String, project: String, provider: Provider = .claude) -> Agent {
        // The one Mochi does small things itself, so it may write in the squad's folder (sandboxed) from the start.
        Agent(name: name, job: "", provider: provider, model: provider.defaultModel(), project: project,
              avatar: MochiLook.coordinator.key, isCoordinator: true, canEdit: true)
    }
}

/// Starting points for new agents. Everything stays editable afterwards.
struct AgentTemplate: Identifiable {
    let job, instructions, symbol: String
    let canEdit: Bool
    var id: String { symbol }

    static var all: [AgentTemplate] {
        [
            AgentTemplate(job: t("Developer", "Entwickler"),
                          instructions: t("Implements tasks in the code, writes tests and explains changes in a few sentences.",
                                          "Setzt Aufgaben im Code um, schreibt Tests und erklärt Änderungen in wenigen Sätzen."),
                          symbol: "chevron.left.forwardslash.chevron.right", canEdit: true),
            AgentTemplate(job: "Researcher",
                          instructions: t("Researches thoroughly from primary sources and saves the results with references as a file.",
                                          "Recherchiert gründlich an Originalquellen und legt Ergebnisse mit Quellenangaben als Datei ab."),
                          symbol: "text.magnifyingglass", canEdit: true),
            AgentTemplate(job: "Reviewer",
                          instructions: t("Reviews code and texts critically and names concrete, prioritised improvements. Changes nothing itself.",
                                          "Prüft Code und Texte kritisch und nennt konkrete, priorisierte Verbesserungen. Ändert selbst nichts."),
                          symbol: "checkmark.seal", canEdit: false),
            AgentTemplate(job: t("Writer", "Autor"),
                          instructions: t("Writes and revises texts in the squad's folder, clear and easy to follow.",
                                          "Schreibt und überarbeitet Texte im Ordner des Squads klar und verständlich."),
                          symbol: "pencil.line", canEdit: true),
        ]
    }
}

/// All agents of all projects, stored in agents.json.
@MainActor final class AgentStore: ObservableObject {
    @Published private(set) var agents: [Agent]
    /// The file existed but could not be read. It was backed up; dependent data stays untouched.
    let loadFailed: Bool
    private let file: URL
    private let saver = Debouncer()

    init(file: URL = AppPaths.file("agents.json")) {
        self.file = file
        let loaded = JSONFile.load([Agent].self, from: file)
        loadFailed = loaded == nil && FileManager.default.fileExists(atPath: file.path)
        if loadFailed {
            let backup = file.deletingPathExtension().appendingPathExtension("damaged-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: file, to: backup)
        }
        agents = (loaded ?? []).map { $0.withModel() }
    }

    /// The squad's agents at work: archived ones are left out everywhere they could be reached.
    func agents(in project: URL) -> [Agent] { agents.filter { $0.project == project.path && $0.archived != true } }
    /// Every agent of a squad, archived ones included (for removing the squad).
    func all(in project: URL) -> [Agent] { agents.filter { $0.project == project.path } }
    /// The archive of a squad, newest change first.
    func archived(in project: URL) -> [Agent] {
        agents.filter { $0.project == project.path && $0.archived == true }.sorted { ($0.updated ?? .distantPast) > ($1.updated ?? .distantPast) }
    }
    /// The squad's groups by name, in the order they were first used.
    func groups(in project: URL) -> [String] {
        var seen = [String]()
        for agent in agents(in: project) { if let group = agent.group, !seen.contains(group) { seen.append(group) } }
        return seen
    }

    /// A group name as stored: one line, trimmed, short; empty means none.
    static func groupName(_ raw: String) -> String? {
        // No colon or "·": "@group" is written in squad chat messages, whose headers end at a colon.
        let flat = raw.components(separatedBy: .newlines).joined(separator: " ").replacingOccurrences(of: ":", with: "").replacingOccurrences(of: "·", with: "")
        let name = String(flat.trimmingCharacters(in: .whitespaces).prefix(30))
        return name.isEmpty ? nil : name
    }

    /// Two names the squad chat cannot tell apart: equal ignoring case and accents, or one is the start of the
    /// other up to a word boundary as the mention parser sees it ("Fox" and "Fox Jr" or "Fox-Jr": "@Fox-Jr" also calls Fox).
    nonisolated static func clash(_ a: String, _ b: String) -> Bool {
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        if a.compare(b, options: options) == .orderedSame { return true }
        func starts(_ long: String, with short: String) -> Bool {
            guard !short.isEmpty, let range = long.range(of: short, options: options.union(.anchored)), range.upperBound < long.endIndex else { return false }
            // Mention ends a name at anything that is not a letter or digit.
            return !long[range.upperBound].isLetter && !long[range.upperBound].isNumber
        }
        return starts(a, with: b) || starts(b, with: a)
    }

    /// What is wrong with a group name in a squad. Agents, groups and the words for everyone share one namespace:
    /// "@Nora" must never call an agent and a group at once, and "@alle" always means the whole squad.
    enum GroupCheck: Equatable { case ok(String), empty, unusable, agentName(String), existing(String) }

    func checkGroup(_ raw: String, in project: URL, renaming old: String? = nil) -> GroupCheck {
        guard let name = Self.groupName(raw) else { return .empty }
        if Self.unusable(name) || name.contains("@") { return .unusable }
        if let agent = all(in: project).first(where: { Self.clash($0.name, name) }) { return .agentName(agent.name) }
        // The group being renamed does not count: "Dev" may become "dev".
        if let other = groups(in: project).first(where: { $0 != old && Self.clash($0, name) }) { return .existing(other) }
        return .ok(name)
    }

    /// Puts an agent into a group (or none). The coordinator stays outside groups: it serves the whole squad.
    /// False if the name cannot be used (see checkGroup); an existing group is joined whatever the spelling of its case.
    @discardableResult
    func setGroup(_ id: UUID, _ name: String?) -> Bool {
        guard let agent = agent(id), !agent.isCoordinator else { return false }
        guard let name, AgentStore.groupName(name) != nil else { update(id) { $0.group = nil }; return true }
        let project = URL(fileURLWithPath: agent.project)
        switch checkGroup(name, in: project) {
        case .ok(let clean): update(id) { $0.group = clean }
        case .existing(let group) where Self.groupName(name).map({ $0.compare(group, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) == true:
            update(id) { $0.group = group }
        default: return false
        }
        return true
    }

    /// Renames a group (nil or empty: the group is dissolved, its members stay in the squad). A name that belongs to an
    /// agent or another group is refused unless `merge` says the user chose to join the two groups. False if refused.
    @discardableResult
    func renameGroup(_ old: String, to new: String?, in project: URL, merge: Bool = false) -> Bool {
        var clean: String?
        if let new, AgentStore.groupName(new) != nil {
            switch checkGroup(new, in: project, renaming: old) {
            case .ok(let name): clean = name
            case .existing(let other) where merge: clean = other
            default: return false
            }
        }
        for agent in agents(in: project) where agent.group == old { update(agent.id) { $0.group = clean } }
        return true
    }

    /// Archives or brings back an agent; the coordinator stays.
    func setArchived(_ id: UUID, _ archived: Bool) {
        guard agent(id)?.isCoordinator == false else { return }
        update(id) { $0.archived = archived ? true : nil; if archived { $0.group = nil } }
    }
    func agent(_ id: UUID?) -> Agent? { id.flatMap { id in agents.first { $0.id == id } } }
    func coordinator(in project: URL) -> Agent? { agents.first { $0.project == project.path && $0.isCoordinator } }

    /// Every project has exactly one coordinator; the user adds further agents.
    func ensureCoordinator(in project: URL, name: String, provider: Provider = .claude) {
        guard coordinator(in: project) == nil else { return }
        agents.append(Agent.coordinator(name: name, project: project.path, provider: provider).withModel())
        persist()
    }

    /// After a damaged agents file: bring back the agents that routines still describe, with their ids,
    /// so those routines keep their owner. Returns how many agents came back.
    @discardableResult
    func restore(from routines: [Routine]) -> Int {
        var restored = 0
        // An agent whose routines sleep was in the archive: it comes back there, so nothing starts that the user put away.
        // Where its routines disagree, the archive wins until the user brings it back.
        let asleep = Set(routines.filter { $0.sleeping == true }.map(\.agentID))
        for routine in routines where agent(routine.agentID) == nil {
            guard let provider = Provider(rawValue: routine.provider) else { continue }
            let snapshot = routine.agent
            // One project never gets two coordinators.
            let lead = snapshot.isCoordinator && coordinator(in: URL(fileURLWithPath: routine.project)) == nil
            var agent = Agent(id: routine.agentID, name: snapshot.name, job: lead ? "" : snapshot.job, instructions: snapshot.instructions,
                              persona: snapshot.persona, provider: provider, model: snapshot.model, effort: snapshot.effort,
                              project: routine.project, isCoordinator: lead, canEdit: snapshot.canEdit)
            agent.account = snapshot.account
            if lead { agent.avatar = MochiLook.coordinator.key }
            if !lead, asleep.contains(routine.agentID) { agent.archived = true }
            agents.append(agent.withModel())
            restored += 1
        }
        if restored > 0 { persist() }
        return restored
    }

    /// An agent works only with a plan of its own program; a plan that is gone or belongs to the other program
    /// is dropped, so no agent ends up in a folder without a sign-in. Returns how many agents changed.
    @discardableResult
    func keepAccounts(_ accounts: [Account]) -> Int {
        var changed = 0
        for index in agents.indices {
            // A stand-in on a plan that is gone ends: the agent is never moved to that program's regular sign-in silently.
            if let standIn = agents[index].standIn, let id = standIn.account,
               !accounts.contains(where: { $0.id == id && $0.program == standIn.provider }) {
                agents[index].standIn = nil
                changed += 1
            }
            guard let id = agents[index].account else { continue }
            if accounts.contains(where: { $0.id == id && $0.program == agents[index].provider }) { continue }
            agents[index].account = nil
            agents[index] = agents[index].withModel()
            changed += 1
        }
        if changed > 0 { persist() }
        return changed
    }

    /// Agents of a removed subscription work with the regular sign-in again. Ids are unique only per program: older
    /// data may hold a Codex and a Claude plan with the same id, and removing one must leave the other alone.
    func releaseAccount(_ id: String, provider: Provider) {
        // Back on the regular sign-in: model and reasoning depth are checked against what that plan offers.
        for index in agents.indices where agents[index].account == id && agents[index].provider == provider {
            agents[index].account = nil
            agents[index] = agents[index].withModel()
        }
        // An agent working with that plan as a stand-in goes back to its own plan: its sessions there were closed with
        // the plan, and the next one must not start on the program's regular sign-in instead.
        for index in agents.indices where agents[index].standIn?.account == id && agents[index].standIn?.provider == provider {
            agents[index].standIn = nil
        }
        persist()
    }

    /// Does another agent in the same project already carry this name? Compared like delivery does: ignoring case and accents.
    /// A name the squad chat could not tell apart: taken, a word that calls everyone (@all), containing what the chat
    /// reads as structure (@, colons, line breaks, control characters), the start of another name up to a word boundary
    /// ("Fox" next to "Fox Jr" or "Fox-Jr", where "@Fox-Jr" would also call Fox), or the name of a group.
    func nameTaken(_ name: String, by agent: Agent) -> Bool { nameIssue(name, by: agent) != nil }

    /// Why a name cannot be used, so the user is told the real reason.
    enum NameIssue: Equatable { case tooLong, characters, everyone, taken }

    func nameIssue(_ name: String, by agent: Agent) -> NameIssue? {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        if let issue = Self.issue(wanted) { return issue }
        let project = URL(fileURLWithPath: agent.project)
        if groups(in: project).contains(where: { Self.clash($0, wanted) }) { return .taken }
        return agents.contains { other in
            other.project == agent.project && other.id != agent.id && Self.clash(other.name, wanted)
        } ? .taken : nil
    }

    /// Words and characters no agent name may have. Longer than 40 characters it would not fit the headers of the
    /// squad chat and the agent post (RelayedMessage.headerName), which cut it there.
    nonisolated static func unusable(_ name: String) -> Bool { issue(name) != nil }

    nonisolated static func issue(_ name: String) -> NameIssue? {
        guard !name.isEmpty else { return nil }
        if name.count > 40 { return .tooLong }
        let structure = CharacterSet(charactersIn: "@:").union(.newlines).union(.controlCharacters).union(.illegalCharacters)
        // An emoji made of several parts (🧑🏽‍💻, 🏳️‍🌈) holds joiners and selectors that count as control characters on
        // their own; inside the emoji they are part of one visible sign.
        let joiners: Set<UInt32> = [0x200D, 0xFE0E, 0xFE0F]
        for character in name {
            let scalars = character.unicodeScalars
            let emoji = scalars.count > 1 && scalars.contains { $0.properties.isEmojiPresentation || $0.properties.isEmojiModifier || $0.value == 0xFE0F }
            for scalar in scalars where structure.contains(scalar) {
                if emoji, joiners.contains(scalar.value) || (0xE0020...0xE007F).contains(scalar.value) { continue }
                return .characters
            }
        }
        if Mention.everyone.contains(where: { $0.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) { return .everyone }
        return nil
    }

    /// Can every squad's coordinator be called this? The same rules as for any agent, checked in every squad.
    func coordinatorNameUsable(_ name: String) -> Bool {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        guard !wanted.isEmpty, wanted.count <= 40 else { return false }
        return !agents.filter(\.isCoordinator).contains { nameTaken(wanted, by: $0) } && !Self.unusable(wanted)
    }

    /// Renames the coordinators of all squads. False (nothing changed) if the name clashes in any of them.
    @discardableResult
    func renameCoordinators(to name: String) -> Bool {
        guard coordinatorNameUsable(name) else { return false }
        let wanted = name.trimmingCharacters(in: .whitespaces)
        for index in agents.indices where agents[index].isCoordinator { agents[index].name = wanted }
        persist()
        return true
    }

    /// Stores what the user edited. What the app tracks on its own (history files, previews) is kept from the stored
    /// agent: an editor that was open for a while must not write an older state over it.
    func save(_ agent: Agent) {
        var agent = agent.withModel()
        if let index = agents.firstIndex(where: { $0.id == agent.id }) {
            let stored = agents[index]
            agent.journals = stored.journals; agent.routineJournals = stored.routineJournals
            // "New chat" or "Tidy up" may have moved conversations meanwhile; only the store knows where they are now.
            agent.archivedJournals = stored.archivedJournals
            agent.lastTask = stored.lastTask; agent.lastLine = stored.lastLine; agent.lastReach = stored.lastReach
            agent.updated = stored.updated
            // Group and archive are set from the list, not in the editor: an editor open meanwhile keeps them.
            agent.group = stored.group; agent.archived = stored.archived
            // A stand-in plan is the app's own doing; the editor never sees it.
            agent.standIn = stored.standIn
            agents[index] = agent
        } else {
            agents.append(agent)
        }
        persist()
    }

    func update(_ id: UUID, _ change: (inout Agent) -> Void) {
        guard let index = agents.firstIndex(where: { $0.id == id }) else { return }
        var copy = agents[index]
        change(&copy)
        if copy != agents[index] { agents[index] = copy; persist() }
    }

    /// Deletes an agent. False, with nothing removed, if its chats could not be added to the squad's own list first:
    /// the agent's record would otherwise be the only way to some of them, and the dialog promises they stay readable.
    @discardableResult
    func remove(_ agent: Agent) -> Bool {
        guard !agent.isCoordinator else { return false }
        // "More chats" finds some conversations only through the agent's record (Codex histories without an index
        // entry): they move to the squad's own list first, so the dialog's "chats stay readable" holds.
        if let stored = self.agent(agent.id),
           !keep(stored.journals + (stored.routineJournals ?? []) + (stored.archivedJournals ?? []), project: stored.project) { return false }
        agents.removeAll { $0.id == agent.id }
        persist()
        return true
    }

    static func removeFailed(_ name: String) -> String {
        t("\(name) was not deleted: the list that keeps its chats readable could not be saved. Nothing was changed; try again.",
          "\(name) wurde nicht gelöscht: Die Liste, die seine Chats lesbar hält, ließ sich nicht speichern. Es wurde nichts geändert; versuch es noch einmal.")
    }

    /// Conversations of deleted agents, per squad (kept-chats.json, read by history.py list).
    struct KeptChat: Codable, Equatable { let project: String; let path: String }
    var keptFile: URL { file.deletingLastPathComponent().appendingPathComponent("kept-chats.json") }

    /// Adds the paths to the list, written at once. Nothing is pushed out to make room: only entries whose file is gone
    /// leave it. False if the list could not be read or written; it is then left as it was.
    private func keep(_ paths: [String], project: String) -> Bool {
        guard !paths.isEmpty else { return true }
        var kept = [KeptChat]()
        if FileManager.default.fileExists(atPath: keptFile.path) {
            guard let stored = JSONFile.load([KeptChat].self, from: keptFile) else { return false }
            kept = stored.filter { FileManager.default.fileExists(atPath: $0.path) }
        }
        for path in paths where !kept.contains(KeptChat(project: project, path: path)) { kept.append(KeptChat(project: project, path: path)) }
        do { try JSONFile.save(kept, to: keptFile) } catch { return false }
        return true
    }

    func removeProject(_ project: URL) {
        agents.removeAll { $0.project == project.path }
        persist()
    }

    /// Remembers a history file of the agent so its chat continues across sessions.
    func remember(journal: String, for id: UUID) {
        update(id) {
            guard !$0.journals.contains(journal) else { return }
            $0.journals.append(journal)
            // Only the most recent ones count for the chat; older ones stay under "More chats".
            if $0.journals.count > Agent.journalLimit { $0.journals.removeFirst($0.journals.count - Agent.journalLimit) }
        }
    }

    /// The agent's conversations leave its chat and show under "More chats"; routine runs stay attached.
    func archiveConversations(of id: UUID) {
        update(id) { agent in
            let routines = agent.routineJournals ?? []
            let moved = agent.journals.filter { !routines.contains($0) }
            agent.archivedJournals = Array((((agent.archivedJournals ?? []).filter { !moved.contains($0) }) + moved).suffix(100))
            agent.journals = agent.journals.filter { routines.contains($0) }
        }
    }

    /// Adds the history of a routine run to the agent's chat, once. The preview moves only forward in time.
    func attach(routineJournal journal: String, to id: UUID, lastLine: String?, finished: Date) {
        update(id) {
            guard !($0.routineJournals ?? []).contains(journal), !$0.journals.contains(journal) else { return }
            $0.routineJournals = Array((($0.routineJournals ?? []) + [journal]).suffix(60))
            $0.journals.append(journal)
            if $0.journals.count > Agent.journalLimit { $0.journals.removeFirst($0.journals.count - Agent.journalLimit) }
            // Routines run in the sandbox, without full access or the computer (launcher.validate_spec, unattended).
            if finished > ($0.updated ?? .distantPast) {
                $0.lastLine = lastLine; $0.updated = finished; $0.lastReach = Agent.reach($0.canEdit ? .edit : .read, computer: false)
            }
        }
    }

    /// Write right away (e.g. when the app quits).
    func flush() { saver.flush { self.write() } }

    private func persist() { saver.run { self.write() } }
    private func write() { SaveGuard.save(t("agents", "Agenten")) { [agents, file] in try JSONFile.save(agents, to: file) } }
}
