import Foundation

/// A task an agent carries out at fixed times. macOS (launchd) starts it even when the app is closed.
struct Routine: Codable, Identifiable, Equatable {
    /// What routine.py needs to know about the agent. Always taken from the agent as it is when saving.
    struct AgentSnapshot: Codable, Equatable {
        var id: String, name: String, job: String, instructions: String, persona: String
        var model: String, effort: String, canEdit: Bool, isCoordinator: Bool
        var account: String?
        init(_ agent: Agent) {
            id = agent.id.uuidString; name = agent.name; job = agent.jobTitle; instructions = agent.instructions
            persona = agent.persona; model = agent.model; effort = agent.effort; canEdit = agent.canEdit; isCoordinator = agent.isCoordinator
            account = agent.account
        }
    }

    var id = String(UUID().uuidString.prefix(8)).lowercased()
    var project: String
    var agentID: UUID
    var provider: String
    var agent: AgentSnapshot
    var task = ""
    var hour = 8
    var minute = 0
    /// 1 = Monday … 7 = Sunday; empty = daily.
    var days: [Int] = []
    var active = false
    /// Its agent is archived: the routine keeps its settings but does not run until the agent comes back.
    var sleeping: Bool?
    var allowWeb = false
    /// What starts the routine; nil means a fixed time.
    var trigger: Trigger?
    /// For `.hours`: every how many hours.
    var every: Int?
    /// For `.folder`: the folder whose changes start the routine.
    var folder: String?
    /// Tell the user only when there is something new; otherwise the run stays silent.
    var quiet: Bool?
    /// For `.keyword`: the word that starts the routine from Telegram or WhatsApp, for example "#report".
    var keyword: String?
    /// For `.link`: the secret part of the start link.
    var key: String?
    /// A watcher: it checks a condition at its own interval and reports only when the condition is met.
    var watch: Watch?
    /// A paced routine (an app's sending plan): every `minutes`, only inside its hours and days, at most `limit` a day.
    var pace: Pace?

    /// routine.py keeps the rules: outside the hours or days, or with the day's limit reached, a start costs nothing.
    struct Pace: Codable, Equatable {
        var minutes: Int
        var from: Int
        var until: Int
        var days: [Int]
        var limit: Int
    }

    /// What a watcher looks for and how often. routine.py keeps the rules: nothing at night (unless `night` is false),
    /// and after a report a rest of `cooldown` hours before it checks again.
    struct Watch: Codable, Equatable {
        /// The condition in plain words ("the price of … is below 200 €").
        var condition: String
        /// Minutes between two checks, at least `minMinutes`.
        var minutes: Int
        /// Hours of rest after a report (default 6).
        var cooldown: Int?
        /// Silent between 22:00 and 07:00 (default true).
        var night: Bool?

        static let minMinutes = 15
        static let choices = [15, 30, 60, 120, 240, 480, 1440]
        var interval: Int { max(Self.minMinutes, min(minutes, 1440)) }
        var checksPerDay: Int { (night == false ? 24 * 60 : 15 * 60) / interval }
        /// More than this many checks a day weigh noticeably on the plan.
        var heavy: Bool { checksPerDay > 24 }
        /// A watcher that checks once a day runs at a fixed time of day, not every 24 hours from whenever it was
        /// set up: a 24-hour rhythm that happens to fall into the night rest would be skipped every single day (B26).
        /// The routine's own time if it lies in the day (07:00–21:59) or night rest is off, otherwise 08:00.
        func dailyTime(hour: Int, minute: Int) -> (hour: Int, minute: Int)? {
            guard interval >= 1440 else { return nil }
            let inDay = (7..<22).contains(hour) && (0..<60).contains(minute)
            return night == false || inDay ? (min(max(hour, 0), 23), min(max(minute, 0), 59)) : (8, 0)
        }
        var rhythm: String {
            interval < 60 ? t("every \(interval) minutes", "alle \(interval) Minuten")
                : interval == 60 ? t("every hour", "jede Stunde")
                : interval % 60 == 0 && interval < 1440 ? t("every \(interval / 60) hours", "alle \(interval / 60) Stunden")
                : t("once a day", "einmal am Tag")
        }
    }

    enum Trigger: String, Codable, CaseIterable { case time, hours, folder, keyword, link }
    static let hourChoices = [1, 2, 3, 4, 6, 12]
    var kind: Trigger { trigger ?? .time }
    /// Switched on and its agent not in the archive: the one meaning of "runs" for schedules, wakes, keywords,
    /// start links, lists and starts alike.
    var awake: Bool { active && sleeping != true }
    var hours: Int { Self.hourChoices.contains(every ?? 0) ? every! : 1 }

    init(agent: Agent) {
        project = agent.project; agentID = agent.id; provider = agent.provider.rawValue; self.agent = AgentSnapshot(agent)
    }

    /// The part the user edits. Two routines that agree here differ at most in what the app keeps current itself.
    var plan: [String] {
        [task, "\(hour)", "\(minute)", days.map(String.init).joined(separator: ","), "\(active)", "\(allowWeb)",
         kind.rawValue, "\(hours)", folder ?? "", "\(quiet == true)", keyword ?? "", key ?? "",
         watch.map { "\($0.condition)|\($0.interval)|\($0.cooldown ?? 6)|\($0.night ?? true)" } ?? "",
         pace.map { "\($0.minutes)|\($0.from)|\($0.until)|\($0.days)|\($0.limit)" } ?? ""]
    }

    /// "#Report " → "#report"; nil when nothing usable is left. One word, so it cannot swallow normal sentences.
    static func normalized(keyword: String?) -> String? {
        // The same rule as when a message comes in (`match`): any whitespace ends the keyword, so it may hold none.
        guard let raw = keyword?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !raw.isEmpty,
              !raw.contains(where: { $0.isWhitespace || $0.isNewline }) else { return nil }
        let word = raw.hasPrefix("#") ? raw : "#" + raw
        return word.count > 1 && word.count <= 32 ? word : nil
    }

    /// A random secret for the start link.
    static func newKey() -> String {
        let letters = Array("abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        var generator = SystemRandomNumberGenerator()
        return String((0..<24).map { _ in letters.randomElement(using: &generator)! })
    }

    /// mochisquad://run?routine=<id>&key=<key>; anything after "&text=" goes along as the task of that run.
    var startLink: URL? {
        guard kind == .link, let key else { return nil }
        var parts = URLComponents()
        parts.scheme = "mochisquad"; parts.host = "run"
        parts.queryItems = [URLQueryItem(name: "routine", value: id), URLQueryItem(name: "key", value: key)]
        return parts.url
    }

    /// One line for lists: "daily at 08:00", "every 2 hours", "when Downloads changes".
    var summary: String {
        if let watch { return t("Watches ", "Beobachtet ") + watch.rhythm }
        switch kind {
        case .time: return rhythm + t(" at ", " um ") + time
        case .hours: return hours == 1 ? t("every hour", "jede Stunde") : t("every \(hours) hours", "alle \(hours) Stunden")
        case .folder: return t("when “\(folderName)” changes", "wenn sich „\(folderName)“ ändert")
        case .keyword: return t("when you write “\(keyword ?? "#")”", "wenn du „\(keyword ?? "#")“ schreibst")
        case .link: return t("with its start link", "über den Start-Link")
        }
    }
    var folderName: String { folder.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "–" }

    static var dayNames: [String] {
        L10n.language == .en ? ["", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] : ["", "Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
    }

    var time: String { String(format: "%02d:%02d", hour, minute) }
    var rhythm: String {
        if days.isEmpty { return t("daily", "täglich") }
        if days.sorted() == [1, 2, 3, 4, 5] { return t("Mon–Fri", "Mo–Fr") }
        return days.sorted().filter { (1...7).contains($0) }.map { Self.dayNames[$0] }.joined(separator: ", ")
    }
}

/// One run of a routine from routine-runs.jsonl.
struct RoutineRun: Decodable, Identifiable {
    let routine: String
    let project: String?
    let agent: String?
    let name: String?
    let start: String
    let end: String?
    let code: Int?
    let output: String?
    let journal: String?
    /// A quiet routine found nothing new.
    let silent: Bool?
    /// A watcher found its condition not met: what it saw (for "last checked").
    let seen: String?
    /// The run's own id (older logs have none).
    let run: String?
    /// Started from the app (a test run, a keyword or a start link) rather than by macOS.
    let manual: Bool?
    /// The user stopped it under "Running tasks".
    let stopped: Bool?
    var id: String { run ?? routine + "|" + start + "|" + (end ?? "") }
    /// Worth telling the user about: not a quiet "nothing new", not a run the user stopped and not a run skipped by
    /// macOS's own schedule.
    var deliverable: Bool { silent != true && stopped != true && (code != 75 || manual == true) }
}

@MainActor final class RoutineStore: ObservableObject {
    @Published private(set) var routines: [Routine]
    @Published private(set) var runs = [RoutineRun]()
    /// Routines whose macOS schedule could not be set up, with the reason. "Active" alone proves nothing.
    @Published private(set) var scheduleIssues = [String: String]()
    /// Routines whose test run, started from the app, is still going.
    @Published private(set) var testing = Set<String>()
    /// Called for every run that finished while the app was open (not for those read at launch).
    var onFinished: ((RoutineRun) -> Void)?
    private var runsLoaded = false
    private let file: URL
    private let runFile: URL
    private var runOffset = 0
    private var label: String { (Bundle.main.bundleIdentifier ?? "mochisquad") + ".routine." }

    init(file: URL = AppPaths.file("routines.json"), runFile: URL = AppPaths.file("routine-runs.jsonl")) {
        self.file = file
        self.runFile = runFile
        routines = JSONFile.load([Routine].self, from: file) ?? []
        readRuns()
        runsLoaded = true
    }

    func routines(for agent: UUID) -> [Routine] { routines.filter { $0.agentID == agent } }
    func runs(for routine: String) -> [RoutineRun] { runs.filter { $0.routine == routine } }

    /// The agent as the agent store has it now (set by the app). A routine form only knows the agent as it was when
    /// it opened; rights, archive and owner are taken from here.
    var currentAgent: ((UUID) -> Agent?)?

    /// Stores task and schedule. Rights, model, subscription and whether the agent sleeps in the archive always come
    /// from the agent as it is now: a form that was open for a while must not bring back what the user has changed
    /// since, nor wake a routine whose agent went into the archive. False if its agent is gone.
    @discardableResult
    func save(_ routine: Routine, agent given: Agent) -> Bool {
        let id = routines.first { $0.id == routine.id }?.agentID ?? given.id
        guard let agent = currentAgent.map({ $0(id) }) ?? (id == given.id ? given : nil) else { return false }
        var routine = routine
        routine.agentID = agent.id
        routine.agent = Routine.AgentSnapshot(agent)
        routine.provider = agent.provider.rawValue
        routine.project = agent.project
        routine.sleeping = agent.archived == true ? true : nil
        if let index = routines.firstIndex(where: { $0.id == routine.id }) { routines[index] = routine } else { routines.append(routine) }
        persist()
        install(routine)
        return true
    }

    func remove(_ routine: Routine) {
        routines.removeAll { $0.id == routine.id }
        persist()
        uninstall(routine.id)
    }

    /// Keeps the agent details in all its routines current. Nothing is deleted here: a routine whose agent is
    /// missing (for example after a damaged agents file) stays until the user removes the agent or the project.
    func sync(with agents: [Agent]) {
        var changed = false
        for (index, routine) in routines.enumerated() {
            guard let agent = agents.first(where: { $0.id == routine.agentID }) else { continue }
            let snapshot = Routine.AgentSnapshot(agent)
            let sleeping: Bool? = agent.archived == true ? true : nil
            if routine.agent != snapshot || routine.provider != agent.provider.rawValue || routine.sleeping != sleeping {
                routines[index].agent = snapshot; routines[index].provider = agent.provider.rawValue
                routines[index].sleeping = sleeping; changed = true
                install(routines[index])
            }
        }
        if changed { persist() }
    }

    /// The user removed these agents: their routines and schedules go with them.
    func removeRoutines(of agents: [UUID]) {
        let gone = routines.filter { agents.contains($0.agentID) }
        guard !gone.isEmpty else { return }
        gone.forEach { uninstall($0.id) }
        routines.removeAll { routine in gone.contains { $0.id == routine.id } }
        persist()
    }

    /// Starts the routine right away, even when it is paused. `false` if the helper could not be started.
    @discardableResult
    func runNow(_ routine: Routine, input: String? = nil, fromLink: Bool = false) -> Bool {
        start(routine, input: input, fromLink: fromLink) == .started
    }

    enum Start { case started, alreadyRunning, failed }

    /// Starts the routine right away, unless a run of it is still going (the helper would only skip it).
    func start(_ routine: Routine, input: String? = nil, fromLink: Bool = false) -> Start {
        // A start the app made itself counts as running at once, before the helper has taken its lock.
        if testing.contains(routine.id) || Self.isRunning(routine.id) { return .alreadyRunning }
        if routines.first(where: { $0.id == routine.id })?.sleeping == true { return .failed }
        guard let script = AppPaths.script("routine") else { return .failed }
        let process = Process()
        process.executableURL = AppPaths.python
        process.arguments = ["-B", script.path, routine.id, "--now"]
            + (input.map { ["--input", String($0.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000))] } ?? [])
            + (fromLink ? ["--from-link"] : [])
        process.environment = AppPaths.helperEnvironment()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let id = routine.id
        process.terminationHandler = { [weak self] _ in
            Task { @MainActor in
                self?.testing.remove(id)
                self?.readRuns()
            }
        }
        guard (try? process.run()) != nil else { return .failed }
        testing.insert(id)
        return .started
    }

    /// The helper holds a lock while a run works (scripts/routine.py, single_run); a lock we cannot take means busy.
    nonisolated static func isRunning(_ id: String, folder: URL = AppPaths.support.appendingPathComponent("locks")) -> Bool {
        let path = folder.appendingPathComponent(id + ".lock").path
        let handle = Darwin.open(path, O_RDONLY)
        guard handle >= 0 else { return false }
        defer { Darwin.close(handle) }
        if flock(handle, LOCK_EX | LOCK_NB) != 0 { return true }
        flock(handle, LOCK_UN)
        return false
    }

    // MARK: Running runs ("Running tasks" lists them and can stop them)

    /// The process id a run keeps in its lock while it works (scripts/routine.py, single_run); nil when no run holds
    /// the lock, or the lock is from an older helper without an id.
    nonisolated static func runningProcess(_ id: String, folder: URL = AppPaths.support.appendingPathComponent("locks")) -> pid_t? {
        guard isRunning(id, folder: folder),
              let text = try? String(contentsOf: folder.appendingPathComponent(id + ".lock"), encoding: .utf8),
              let pid = pid_t(text.trimmingCharacters(in: .whitespacesAndNewlines)), pid > 1 else { return nil }
        return pid
    }

    /// The routines with a run going right now, whether the app or macOS started it.
    func runningNow(folder: URL = AppPaths.support.appendingPathComponent("locks")) -> [Routine] {
        routines.filter { testing.contains($0.id) || Self.isRunning($0.id, folder: folder) }
    }

    /// Ends the routine's current run: SIGTERM to the run's process group (the helper, its client and what that
    /// started), which the helper records as stopped by the user. Never the app's own group: then only the helper,
    /// which ends its client itself. False if no run with a known process holds the lock.
    @discardableResult
    func stopRun(_ routine: Routine, folder: URL = AppPaths.support.appendingPathComponent("locks")) -> Bool {
        guard let pid = Self.runningProcess(routine.id, folder: folder) else { return false }
        let group = getpgid(pid)
        return group > 1 && group != getpgrp() ? killpg(group, SIGTERM) == 0 : kill(pid, SIGTERM) == 0
    }

    /// The active keyword routine a messenger message starts, and the rest of the message as its input.
    /// "#report the shop" starts the routine with the keyword "#report" and the input "the shop".
    /// Only routines of `project` (the messenger's project) answer, like the messages that go to its team chat.
    func match(message: String, project: String? = nil) -> (routine: Routine, input: String)? {
        let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let first = text.split(maxSplits: 1, whereSeparator: { $0.isWhitespace || $0.isNewline }).first.map { String($0).lowercased() } ?? ""
        guard first.hasPrefix("#"),
              // A sleeping routine (its agent is archived) is no match, so it cannot hide an awake one with the same word.
              let routine = routines.first(where: { $0.awake && $0.kind == .keyword && Routine.normalized(keyword: $0.keyword) == first
                                                    && (project == nil || $0.project == project) }) else { return nil }
        return (routine, String(text.dropFirst(first.count)).trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Starts a routine from its start link, if the link's key is right. Returns the routine that runs.
    @discardableResult
    func open(link url: URL) -> Routine? {
        guard url.scheme == "mochisquad", url.host == "run", let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let value = { (name: String) in parts.queryItems?.first { $0.name == name }?.value }
        guard let id = value("routine"), let key = value("key"),
              let routine = routines.first(where: { $0.id == id && $0.awake && $0.kind == .link }),
              let expected = routine.key, Self.same(key, expected) else { return nil }
        return start(routine, input: value("text"), fromLink: true) == .started ? routine : nil
    }

    /// Compares secrets in constant time.
    nonisolated static func same(_ a: String, _ b: String) -> Bool {
        let x = Array(a.utf8), y = Array(b.utf8)
        guard x.count == y.count else { return false }
        return zip(x, y).reduce(0) { $0 | ($1.0 ^ $1.1) } == 0
    }

    /// Take over new runs from the position read last. Runs read while the app is open are delivered at once and
    /// remembered as delivered; the ones read at launch wait for `deliverMissed`.
    func readRuns() {
        guard let handle = try? FileHandle(forReadingFrom: runFile) else { return }
        defer { try? handle.close() }
        let size = (try? handle.seekToEnd()).map(Int.init) ?? 0
        if size < runOffset { runOffset = 0; runs = [] }
        guard size > runOffset else { return }
        try? handle.seek(toOffset: UInt64(runOffset))
        guard let data = try? handle.readToEnd(), let end = data.lastIndex(of: 10) else { return }
        let complete = data[...end]
        runOffset += complete.count
        let fresh = complete.split(separator: 10).compactMap { try? JSONDecoder().decode(RoutineRun.self, from: Data($0)) }
        runs = Array((runs + fresh).suffix(500))
        guard runsLoaded else { return }
        fresh.forEach { onFinished?($0) }
        markDelivered(fresh)
    }

    private static let seenKey = "routineRunsSeen"
    private static let deliveredKey = "routineRunsDelivered"

    /// What was delivered: the end time of the newest run handled, and the ids of the last runs handled, so that two
    /// runs ending in the same second are told apart.
    private func markDelivered(_ handled: [RoutineRun]) {
        guard !handled.isEmpty else { return }
        let defaults = UserDefaults.standard
        let ids = (defaults.stringArray(forKey: Self.deliveredKey) ?? []) + handled.map(\.id)
        defaults.set(Array(ids.suffix(300)), forKey: Self.deliveredKey)
        let newest = handled.map { $0.end ?? $0.start }.max() ?? ""
        if newest > (defaults.string(forKey: Self.seenKey) ?? "") { defaults.set(newest, forKey: Self.seenKey) }
    }

    /// Runs that finished while the app was closed and were not delivered yet: the last five worth telling from the
    /// past day, once, right after launch, like runs that finish while the app is open.
    func deliverMissed(now: Date = Date()) {
        let defaults = UserDefaults.standard
        let seen = defaults.string(forKey: Self.seenKey) ?? ""
        let delivered = Set(defaults.stringArray(forKey: Self.deliveredKey) ?? [])
        let open = runs.filter { run in
            (run.end ?? run.start) >= seen && !delivered.contains(run.id)
                && (Timestamp.date(run.end ?? run.start).map { now.timeIntervalSince($0) < 86_400 } ?? false)
        }
        open.filter(\.deliverable).suffix(5).forEach { onFinished?($0) }
        markDelivered(open)
    }

    /// Sets up the launchd jobs of all routines and checks that macOS really knows them
    /// (for example after an update, when the app's path changed, or when a job got lost).
    func installAll() { routines.forEach(install) }

    private func persist() {
        SaveGuard.save(t("routines", "Routinen")) { [routines, file] in try JSONFile.save(routines, to: file) }
        MacWake.update(routines)
    }

    private func plist(_ id: String) -> URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label)\(id).plist")
    }

    private func install(_ routine: Routine) {
        // A keyword or a start link starts the routine through the app; macOS has nothing to schedule.
        guard routine.awake, routine.kind != .keyword, routine.kind != .link, let script = AppPaths.script("routine") else {
            uninstall(routine.id); return
        }
        let valid = routine.days.filter { (1...7).contains($0) }
        let weekdays = valid.isEmpty ? [nil] : valid.map { Optional($0 % 7) }
        let intervals: [[String: Int]] = weekdays.map { day in
            var entry = ["Hour": routine.hour, "Minute": routine.minute]
            if let day { entry["Weekday"] = day }
            return entry
        }
        var content: [String: Any] = [
            "Label": label + routine.id,
            // caffeinate keeps the Mac from falling asleep again while the run is under way (after a wake, for example).
            "ProgramArguments": ["/usr/bin/caffeinate", "-i", AppPaths.python.path, "-B", script.path, routine.id],
            "StandardErrorPath": AppPaths.file("routine-\(routine.id).log").path,
            // The helper finds the app's data through HOME: it gets the home the app itself uses.
            "EnvironmentVariables": ["HOME": FileManager.default.homeDirectoryForCurrentUser.path, "MOCHI_LANG": L10n.language.rawValue],
        ]
        switch routine.kind {
        case .time: content["StartCalendarInterval"] = intervals
        case .hours:
            if let daily = routine.watch?.dailyTime(hour: routine.hour, minute: routine.minute) {
                content["StartCalendarInterval"] = [["Hour": daily.hour, "Minute": daily.minute]]
            } else {
                content["StartInterval"] = routine.pace.map { max($0.minutes, 5) * 60 } ?? routine.watch.map { $0.interval * 60 } ?? routine.hours * 3600
            }
        case .keyword, .link: return
        case .folder:
            guard let folder = routine.folder else { uninstall(routine.id); return }
            // macOS starts the routine itself when the folder changes; a burst of changes starts it at most every two minutes.
            content["WatchPaths"] = [folder]
            content["ThrottleInterval"] = 120
        }
        let id = routine.id, target = plist(id)
        let failed = t("macOS did not accept the schedule. The routine will not start on its own; save it again or check ~/Library/LaunchAgents.",
                       "macOS hat den Zeitplan nicht angenommen. Die Routine startet nicht von selbst; speichere sie erneut oder prüfe ~/Library/LaunchAgents.")
        guard let data = try? PropertyListSerialization.data(fromPropertyList: content, format: .xml, options: 0) else { return }
        let unchanged = (try? Data(contentsOf: target)) == data
        if !unchanged {
            do {
                try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                try data.write(to: target, options: .atomic)
            } catch {
                scheduleIssues[id] = failed
                return
            }
        }
        let domain = "gui/\(getuid())", path = target.path, service = label + id
        let watch = routine.kind == .folder && !unchanged ? script : nil
        schedule(id) { [weak self] in
            // A new or moved folder watch: its state is noted before macOS starts watching, so the first real change counts.
            if let watch { Self.baseline(id, script: watch) }
            // An unchanged file is no proof that the job is loaded: ask launchd, and load it if it is missing.
            var loaded = unchanged && Self.launchctl(["print", domain + "/" + service])
            if !loaded {
                Self.launchctl(["bootout", domain + "/" + service])
                loaded = Self.launchctl(["bootstrap", domain, path]) && Self.launchctl(["print", domain + "/" + service])
            }
            let ok = loaded
            await self?.noteSchedule(id, issue: ok ? nil : failed)
        }
    }

    private func noteSchedule(_ id: String, issue: String?) { scheduleIssues[id] = issue }

    private func uninstall(_ id: String) {
        scheduleIssues[id] = nil
        let target = plist(id)
        let existed = FileManager.default.fileExists(atPath: target.path)
        // Without a file there may still be a job this run loaded (an install whose bootstrap is still under way):
        // it is unloaded too. A routine never scheduled in this run starts no launchctl at all.
        guard existed || jobs[id] != nil else { return }
        let domain = "gui/\(getuid())", service = label + id
        try? FileManager.default.removeItem(at: target)
        schedule(id) { Self.launchctl(["bootout", domain + "/" + service]) }
    }

    /// The launchd work of each routine, one step after the other: archiving and bringing back quickly must not let
    /// an old bootout land after a new bootstrap, which would leave the plist on disk but the job unloaded.
    private var jobs = [String: Task<Void, Never>]()

    func schedule(_ id: String, _ work: @escaping @Sendable () async -> Void) {
        let previous = jobs[id]
        jobs[id] = Task.detached(priority: .utility) {
            await previous?.value
            await work()
        }
    }

    /// Waits until the launchd work queued so far for this routine is done (for tests).
    func settled(_ id: String) async { await jobs[id]?.value }

    /// Stands in for /bin/launchctl in tests, so nothing reaches launchd. Nil: the real one.
    nonisolated(unsafe) static var launchctlStandIn: (([String]) -> Bool)?

    /// Notes a watched folder's state through the helper (scripts/routine.py --baseline), waiting at most ten seconds.
    nonisolated private static func baseline(_ id: String, script: URL) {
        let process = Process()
        process.executableURL = AppPaths.python
        process.arguments = ["-B", script.path, id, "--baseline"]
        process.environment = AppPaths.helperEnvironment()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return }
        let deadline = Date().addingTimeInterval(10)
        while process.isRunning, Date() < deadline { Thread.sleep(forTimeInterval: 0.05) }
        if process.isRunning { process.terminate() }
    }

    /// Runs launchctl; true if it reported success.
    @discardableResult
    nonisolated private static func launchctl(_ args: [String]) -> Bool {
        if let standIn = launchctlStandIn { return standIn(args) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = args
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}
