import Foundation
import MochiLink

/// A suggestion the coordinator made on its own during a pulse (scripts/pulse.py, suggestions.jsonl).
struct Idea: Codable, Identifiable, Equatable {
    let id: String
    let time: String
    let text: String
    /// What the agent gets when the user says "Do it".
    let task: String
    /// The agent who should do it (its id), and its name when the idea was made.
    let agent: String
    let agentName: String
    let project: String?
}

/// Mochi's pulse, the app's side: sets up the job that looks every 15 minutes, tells it what only the app can see
/// (questions that wait long, agents that work for very long), and shows its suggestions with "Do it", "Later", "No".
/// The look itself costs no usage as long as nothing changes; see scripts/pulse.py.
@MainActor final class Pulse: ObservableObject {
    static let shared = Pulse()

    enum Answer: String { case yes, later, no }

    /// The suggestions waiting for an answer, oldest first.
    @Published private(set) var ideas = [Idea]()
    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: Pulse.enabledKey)
    /// Whether macOS really runs the job, checked after every install: false shows a hint in Settings.
    @Published private(set) var running: Bool?

    static let enabledKey = "pulseEnabled"
    static let interval = 900
    /// A question that waits this long, or an agent working this long, is worth a look.
    static let waitingLong: TimeInterval = 3600
    static let busyLong: TimeInterval = 45 * 60
    /// "Later" brings a suggestion back after this time; suggestions older than two days are dropped.
    static let snooze: TimeInterval = 3 * 3600
    static let maxAge: TimeInterval = 2 * 86_400

    private let folder: URL
    private var all = [Idea]()
    private var readSize = -1
    private var lastConfig: Data?
    private var lastSignals: Data?
    private var answers: [String: Record]
    private var delivered: Set<String>

    struct Record: Codable { var answer: String; var text: String; var time: String; var until: String?; var project: String? }

    init(folder: URL = AppPaths.support) {
        self.folder = folder
        answers = JSONFile.load([String: Record].self, from: folder.appendingPathComponent("suggestion-answers.json")) ?? [:]
        delivered = Set(UserDefaults.standard.stringArray(forKey: "ideasDelivered") ?? [])
        reload()
    }

    private var label: String { (Bundle.main.bundleIdentifier ?? "mochisquad") + ".pulse" }
    private var plist: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    // MARK: Switch

    func setEnabled(_ on: Bool) {
        enabled = on
        UserDefaults.standard.set(on, forKey: Self.enabledKey)
        lastConfig = nil
        if on { install() } else { uninstall() }
    }

    /// Makes sure macOS knows the job (after an update, the app's path may have changed).
    func installIfNeeded() { if enabled { install() } }

    /// Installing and removing run one after the other, so a quick off and on cannot end with the job removed.
    nonisolated private static let jobs = DispatchQueue(label: "mochisquad.pulse.launchd")

    private func install() {
        guard let script = AppPaths.script("pulse") else { return }
        let content: [String: Any] = [
            "Label": label,
            "ProgramArguments": [AppPaths.python.path, "-B", script.path],
            "StartInterval": Self.interval,
            "StandardErrorPath": AppPaths.file("pulse.log").path,
            "EnvironmentVariables": ["HOME": FileManager.default.homeDirectoryForCurrentUser.path, "MOCHI_LANG": L10n.language.rawValue],
        ]
        guard let data = try? PropertyListSerialization.data(fromPropertyList: content, format: .xml, options: 0) else { return }
        let target = plist, domain = "gui/\(getuid())", service = label
        let unchanged = (try? Data(contentsOf: target)) == data
        if !unchanged {
            try? FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: target, options: .atomic)
        }
        Self.jobs.async {
            if !(unchanged && Self.launchctl(["print", domain + "/" + service])) {
                Self.launchctl(["bootout", domain + "/" + service])
                if !Self.launchctl(["bootstrap", domain, target.path]) {
                    NSLog("Mochi Squad: the pulse job could not be started (launchctl bootstrap failed)")
                }
            }
            let ok = Self.launchctl(["print", domain + "/" + service])
            Task { @MainActor in Pulse.shared.running = ok }
        }
    }

    private func uninstall() {
        let target = plist, domain = "gui/\(getuid())", service = label
        try? FileManager.default.removeItem(at: target)
        running = nil
        Self.jobs.async { Self.launchctl(["bootout", domain + "/" + service]) }
    }

    @discardableResult
    nonisolated private static func launchctl(_ args: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = args
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    // MARK: What the job reads

    struct Member: Codable, Equatable { let id: String; let name: String; let job: String }
    struct Config: Codable, Equatable {
        var enabled: Bool
        var project: String
        var provider: String
        var owner: String
        var language: String
        var agent: Routine.AgentSnapshot?
        var team: [Member]
        var quietFrom = 22
        var quietTo = 7
        var maxPerDay = 3
    }
    /// Bound to its project: the job only uses signals of the project it looks at.
    struct Signal: Codable, Equatable { let id: String; let kind: String; let text: String; let project: String }

    /// Called every few seconds while the app runs. Writes only what changed; returns suggestions that just arrived.
    func refresh(config: Config, signals: [Signal]) -> [Idea] {
        write(config, to: "pulse.json", last: &lastConfig)
        // With the pulse off, nothing of the waiting questions is kept on disk.
        write(config.enabled ? signals : [], to: "pulse-signals.json", last: &lastSignals)
        reload()
        let fresh = ideas.filter { !delivered.contains($0.id) }
        if !fresh.isEmpty {
            delivered.formUnion(fresh.map(\.id))
            UserDefaults.standard.set(Array(delivered.suffix(300)), forKey: "ideasDelivered")
        }
        return fresh
    }

    private func write<T: Encodable>(_ value: T, to name: String, last: inout Data?) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(value), data != last else { return }
        // Remembered only once it is on disk: a failed write is tried again on the next refresh.
        guard (try? data.write(to: folder.appendingPathComponent(name), options: .atomic)) != nil else { return }
        last = data
    }

    /// Reads the suggestions again when the file grew, and works out which ones still wait.
    func reload(now: Date = Date()) {
        let file = folder.appendingPathComponent("suggestions.jsonl")
        let size = ((try? FileManager.default.attributesOfItem(atPath: file.path))?[.size] as? Int) ?? 0
        if size != readSize {
            readSize = size
            let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
            all = text.split(separator: "\n").suffix(200).compactMap { try? JSONDecoder().decode(Idea.self, from: Data($0.utf8)) }
        }
        let open = all.filter { idea in
            guard let made = Timestamp.date(idea.time), now.timeIntervalSince(made) < Self.maxAge else { return false }
            guard let record = answers[idea.id] else { return true }
            return record.answer == Answer.later.rawValue && (record.until.flatMap(Timestamp.date).map { $0 <= now } ?? true)
        }
        if open != ideas { ideas = open }
    }

    /// Notes the user's answer and returns the suggestion it was for (nil if it no longer waits, or if the answer
    /// could not be saved: then nothing may start, or the suggestion would be open again after a restart).
    @discardableResult
    func answer(_ id: String, _ answer: Answer, now: Date = Date()) -> Idea? {
        guard let idea = ideas.first(where: { $0.id == id }) else { return nil }
        let before = answers
        answers[id] = Record(answer: answer.rawValue, text: idea.text, time: Timestamp.string(now),
                             until: answer == .later ? Timestamp.string(now.addingTimeInterval(Self.snooze)) : nil,
                             project: idea.project)
        // Only the latest answers matter: "no" teaches the pulse what not to suggest again.
        if answers.count > 300 {
            let keep = answers.sorted { $0.value.time > $1.value.time }.prefix(300)
            answers = Dictionary(uniqueKeysWithValues: keep.map { ($0.key, $0.value) })
        }
        let file = folder.appendingPathComponent("suggestion-answers.json")
        do { try JSONFile.save(answers, to: file) } catch {
            answers = before
            return nil
        }
        if answer == .later {
            delivered.remove(id)
            UserDefaults.standard.set(Array(delivered.suffix(300)), forKey: "ideasDelivered")
        }
        reload(now: now)
        return idea
    }

    /// What exactly "Do it" sends, word for word: the user sees it before saying yes.
    static func handover(_ idea: Idea) -> String {
        NoticeWording.taskFor(idea.agentName, t) + "\n" + idea.task
    }

    /// How the phone shows a suggestion: like a question, with "Do it", "Later" and "No", and the full task.
    /// The answers carry no allow/deny marks: those would give an older iPhone quick actions on a notification that
    /// shows only the start of the task. And "Do it" is offered only if the phone gets the whole task, word for word
    /// as it is handed over; otherwise only "Later" and "No" (the Mac checks the same before it starts anything).
    static func approval(_ idea: Idea, coordinator: String, avatar: String) -> Approval {
        // The squad it is for, then the question, then the task word for word.
        // The parts travel too, so the phone frames them in its own language (finding I18); the task stays word for word.
        let parts = IdeaParts(squad: idea.project.map { URL(fileURLWithPath: $0).lastPathComponent }, text: idea.text,
                              agent: idea.agentName, task: idea.task)
        let context = parts.context(t)
        let whole = context.count <= Approval.maxContext
        // The role lets the phone label each answer in its own language.
        func option(_ answer: Answer, _ role: AnswerRole) -> Approval.Option {
            .init(key: answer.rawValue, title: PromptWording.answer(role, t), role: role.rawValue)
        }
        let options = (whole ? [option(.yes, .doIt)] : []) + [option(.later, .later), option(.no, .no)]
        return Approval(id: idea.id, agent: coordinator, avatar: avatar, permission: false, context: context,
                        options: options, time: Timestamp.date(idea.time) ?? Date(), idea: true, ideaParts: parts)
    }
}
