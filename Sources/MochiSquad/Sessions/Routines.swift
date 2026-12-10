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

    /// The name of one of the apps' own routines, from its id or, for runs of earlier versions whose history names no
    /// id, from how its task begins. nil for a routine the user made (those have no name).
    static func title(id: String, task: String = "") -> String? {
        let known: [(id: String, start: String, name: String)] = [
            ("app-" + JobApplicationStore.appID + "-replies", "Check the user's connected mailbox for replies to job applications",
             t("Replies to applications", "Antworten auf Bewerbungen")),
            ("app-" + JobApplicationStore.appID, "Send the next job application", t("Send applications", "Bewerbungen senden")),
            ("app-" + FinanceStore.appID + "-read", "Read the receipts waiting in", t("Read receipts", "Belege lesen")),
            ("app-" + FinanceStore.appID + "-mail", "Look through the user's connected mailbox for invoices",
             t("Invoices from the mailbox", "Rechnungen aus dem Postfach")),
            ("app-" + ShoppingStore.appID + "-prices", "Check the prices on the user's shopping watchlist", t("Price check", "Preischeck")),
        ]
        if !id.isEmpty { return known.first { $0.id == id }?.name }
        let start = task.trimmingCharacters(in: .whitespacesAndNewlines)
        return known.first { start.hasPrefix($0.start) }?.name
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
    /// A failure the user was already told about that keeps happening (routine.py, note_outcome).
    let repeated: Bool?
    /// "first" or "again" (still failing after a day) for a failure the user hears about.
    let failure: String?
    /// The first run that worked after failures.
    let recovered: Bool?
    /// The user stopped it under "Running tasks".
    let stopped: Bool?
    /// Ended by something else than the user (macOS reloading or removing its job, for example): it runs again at its
    /// next time. No failure.
    let interrupted: Bool?
    var id: String { run ?? routine + "|" + start + "|" + (end ?? "") }
    /// Worth telling the user about: not a quiet "nothing new", not a run the user stopped or that was interrupted, not
    /// a run skipped by macOS's own schedule and not a failure the user already knows about; the first run that works
    /// again after a failure always. The same rule as routine.py's deliverable().
    var deliverable: Bool {
        stopped != true && interrupted != true && repeated != true && (code != 75 || manual == true)
            && (silent != true || recovered == true)
    }
    /// A failure worth pointing out (the same rule as pulse.py's failed_runs): not a run that worked or was skipped,
    /// not one the user stopped or that was interrupted, and not a failure that only repeats one the user knows about.
    var failed: Bool {
        guard let code, code != 0, code != 75 else { return false }
        return repeated != true && stopped != true && interrupted != true
    }

    /// The program whose sign-in ran out when that is why this run failed (the raw note stays in `output`).
    var signInExpired: Provider? {
        guard let code, code != 0, code != 75, code != 77, stopped != true, interrupted != true else { return nil }
        return SignInTrouble.provider(in: output ?? "")
    }

    /// What the notification and the phone say about this run. A result that waited carries its time.
    func message(now: Date = Date()) -> String {
        let output = output ?? ""
        var body: String
        if code == 0 {
            body = silent == true ? (seen ?? "") : Notifier.summary(of: output)
            if recovered == true { body = t("Works again.", "Klappt wieder.") + (body.isEmpty ? "" : " " + body) }
        } else if code == 75 {
            body = Notifier.summary(of: output, limit: 160)
        } else if code == 77 {
            // A folder macOS keeps closed: the reason itself says what to do.
            body = Notifier.summary(of: output, limit: 400)
        } else if let provider = signInExpired {
            // An expired sign-in: one plain sentence with what to do, not the program's note about tokens.
            body = SignInTrouble.message(provider, routines: true)
        } else {
            let reason = Notifier.summary(of: output, limit: 160)
            body = (failure == "again" ? t("Still not working: ", "Klappt immer noch nicht: ") : t("This did not work: ", "Das hat nicht geklappt: "))
                + reason + " " + t("Ask Mochi in the app what to do. I'll tell you once it works again.",
                                   "Frag Mochi in der App, was zu tun ist. Sobald es wieder klappt, sage ich dir Bescheid.")
        }
        if body.isEmpty { body = t("Done.", "Fertig.") }
        guard let date = Timestamp.date(end ?? start), now.timeIntervalSince(date) > 3600 else { return body }
        return Self.when(date) + ": " + body
    }

    /// "Yesterday, 23:10" or "03.12.26, 08:00" for a result that waited.
    static func when(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = L10n.language.locale
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter.string(from: date)
    }
}

@MainActor final class RoutineStore: ObservableObject {
    @Published private(set) var routines: [Routine]
    @Published private(set) var runs = [RoutineRun]()
    /// Routines whose macOS schedule could not be set up, with the reason. "Active" alone proves nothing.
    @Published private(set) var scheduleIssues = [String: String]()
    /// Routines whose test run, started from the app, is still going.
    @Published private(set) var testing = Set<String>()
    /// Called for every run worth telling, once: when it finishes while the app is open, or after launch for the
    /// runs that finished while it was closed.
    var onFinished: ((RoutineRun) -> Void)?
    /// Called instead of `onFinished` when more than `digestAbove` results wait at once: one message for all.
    var onDigest: (([RoutineRun]) -> Void)?
    static let digestAbove = 3
    /// Runs macOS started at night (22:00 to 07:00, the watchers' night rest) are told in the morning, not dropped.
    nonisolated static let quietFrom = 22, quietUntil = 7
    nonisolated static func quiet(_ date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= quietFrom || hour < quietUntil
    }
    private var runsLoaded = false
    private let file: URL
    private let runFile: URL
    private var runOffset = 0
    /// Where the helper keeps its locks (scripts/routine.py, single_run) and where a stop by the user is marked.
    private let locks: URL
    /// Where the launchd jobs of the routines live.
    private let launchAgents: URL
    /// Routines whose launchd job changed while a run of theirs was going: reloading the job would end that run, so
    /// the new job is set up once the run is over (`readRuns`).
    private(set) var pendingReload = Set<String>()
    private var label: String { (Bundle.main.bundleIdentifier ?? "mochisquad") + ".routine." }

    init(file: URL = AppPaths.file("routines.json"), runFile: URL = AppPaths.file("routine-runs.jsonl"),
         locks: URL = AppPaths.support.appendingPathComponent("locks"),
         launchAgents: URL = AppPaths.launchAgents) {
        self.file = file
        self.runFile = runFile
        self.locks = locks
        self.launchAgents = launchAgents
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
    /// started). A marker next to the lock (<id>.stop) tells the helper that the user stopped it: only then it records
    /// "stopped by you"; any other SIGTERM (launchd reloading the job, for example) counts as interrupted.
    /// Never the app's own group: then only the helper, which ends its client itself. False if no run with a known
    /// process holds the lock.
    @discardableResult
    func stopRun(_ routine: Routine, folder: URL = AppPaths.support.appendingPathComponent("locks")) -> Bool {
        guard let pid = Self.runningProcess(routine.id, folder: folder) else { return false }
        let marker = Self.stopMarker(routine.id, folder: folder)
        FileManager.default.createFile(atPath: marker.path, contents: nil)
        let group = getpgid(pid)
        let sent = group > 1 && group != getpgrp() ? killpg(group, SIGTERM) == 0 : kill(pid, SIGTERM) == 0
        if !sent { try? FileManager.default.removeItem(at: marker) }
        return sent
    }

    /// The marker of a stop the user asked for (scripts/routine.py, stopped_by_user).
    nonisolated static func stopMarker(_ id: String, folder: URL) -> URL { folder.appendingPathComponent(id + ".stop") }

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

    /// Take over new runs from the position read last. Runs read while the app is open are delivered at once (at
    /// night: in the morning) and remembered as delivered; the ones read at launch wait for `deliverMissed`.
    func readRuns() {
        reloadDeferred()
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
        guard runsLoaded, !fresh.isEmpty else { return }
        deliverMissed()
    }

    /// Sets up the launchd jobs that waited for a run to end.
    private func reloadDeferred() {
        for id in pendingReload where !Self.isRunning(id, folder: locks) {
            pendingReload.remove(id)
            if let routine = routines.first(where: { $0.id == id }) { install(routine) }
        }
    }

    private static let seenKey = "routineRunsSeen"
    private static let deliveredKey = "routineRunsDelivered"

    /// What was delivered: the end time of the newest run handled, and the ids of the last runs handled, so that two
    /// runs ending in the same second are told apart. The mark never passes a run that waits for the morning.
    private func markDelivered(_ handled: [RoutineRun], held: [RoutineRun] = []) {
        guard !handled.isEmpty else { return }
        let defaults = UserDefaults.standard
        let ids = (defaults.stringArray(forKey: Self.deliveredKey) ?? []) + handled.map(\.id)
        defaults.set(Array(ids.suffix(300)), forKey: Self.deliveredKey)
        var newest = handled.map { $0.end ?? $0.start }.max() ?? ""
        if let waiting = held.map({ $0.end ?? $0.start }).min() { newest = min(newest, waiting) }
        if newest > (defaults.string(forKey: Self.seenKey) ?? "") { defaults.set(newest, forKey: Self.seenKey) }
    }

    /// Tells every run not told yet, once: right after launch (also when routine.py started the app in the background
    /// for a result), whenever new runs are read, and in the morning for what waited through the night. Nothing is
    /// dropped for its age; many results at once become one message (`onDigest`). Only without any mark (a fresh
    /// install) history older than a day stays untold.
    func deliverMissed(now: Date = Date(), calendar: Calendar = .current) {
        let defaults = UserDefaults.standard
        let seen = defaults.string(forKey: Self.seenKey) ?? ""
        let delivered = Set(defaults.stringArray(forKey: Self.deliveredKey) ?? [])
        let open = runs.filter { run in
            (run.end ?? run.start) >= seen && !delivered.contains(run.id)
                && (!seen.isEmpty || (Timestamp.date(run.end ?? run.start).map { now.timeIntervalSince($0) < 86_400 } ?? false))
        }
        // At night only what the user started is answered; what macOS started and is worth telling waits for the morning.
        let night = Self.quiet(now, calendar: calendar)
        let held = night ? open.filter { $0.manual != true && $0.deliverable } : []
        let waiting = Set(held.map(\.id))
        let handled = open.filter { !waiting.contains($0.id) }
        let worth = handled.filter(\.deliverable)
        if worth.count > Self.digestAbove, let onDigest { onDigest(worth) } else { worth.forEach { onFinished?($0) } }
        markDelivered(handled, held: held)
        holding = !held.isEmpty
    }

    /// Whether results wait for the morning (set by `deliverMissed`). The app then leaves a note when it quits, so
    /// the morning job starts it at 7 to tell them (scripts/routine.py, morning_wake).
    private(set) var holding = false

    /// The note for the morning job; scripts/routine.py leaves the same one for results that come in at night.
    nonisolated static func morningMarker(in folder: URL = AppPaths.support) -> URL { folder.appendingPathComponent("wake-morning") }

    /// One message for many results that waited: how many, and from whom.
    static func digest(_ runs: [RoutineRun]) -> String {
        let names = runs.reduce(into: [String]()) { list, run in
            let name = run.name ?? t("Routine", "Routine")
            if !list.contains(name) { list.append(name) }
        }
        let failed = runs.filter { $0.code != 0 && $0.code != 75 }.count
        return t("\(runs.count) results are waiting for you (\(names.prefix(5).joined(separator: ", "))). ",
                 "\(runs.count) Ergebnisse warten auf dich (\(names.prefix(5).joined(separator: ", "))). ")
            + (failed > 0 ? t("\(failed) of them did not work. ", "\(failed) davon haben nicht geklappt. ") : "")
            + t("You can read them in the app.", "Du kannst sie in der App lesen.")
    }

    /// Sets up the launchd jobs of all routines and checks that macOS really knows them
    /// (for example after an update, when the app's path changed, or when a job got lost).
    func installAll() {
        routines.forEach(install)
        installMorning()
    }

    private func persist() {
        SaveGuard.save(t("routines", "Routinen")) { [routines, file] in try JSONFile.save(routines, to: file) }
        MacWake.update(routines)
        installMorning()
    }

    /// The daily job at the end of the night (scripts/routine.py --morning): it starts the closed app in the background
    /// when results waited through the night, so they reach the user in the morning. Nil without an installed app
    /// (routine.py could not start it).
    static func morningJob(label: String, script: URL, bundle: Bundle = .main) -> [String: Any]? {
        let environment = jobEnvironment(bundle: bundle)
        guard environment["MOCHI_APP_BUNDLE"] != nil else { return nil }
        return [
            "Label": label,
            "ProgramArguments": [AppPaths.python.path, "-B", script.path, "--morning"],
            "StartCalendarInterval": [["Hour": quietUntil, "Minute": 0]],
            "StandardErrorPath": AppPaths.file("routine-morning.log").path,
            "EnvironmentVariables": environment,
        ]
    }

    private var morningLabel: String { (Bundle.main.bundleIdentifier ?? "mochisquad") + ".morning" }
    /// The job as checked with launchd in this run; nil before the first check.
    private var morningInstalled: Data?

    /// Keeps the morning job while a routine can run without the app (on a schedule or a folder), removes it
    /// otherwise. Only an installed app has one: routine.py starts the app by its bundle id.
    private func installMorning() {
        guard Self.jobEnvironment()["MOCHI_APP_BUNDLE"] != nil else { return }
        let target = launchAgents.appendingPathComponent(morningLabel + ".plist")
        let domain = "gui/\(getuid())", service = domain + "/" + morningLabel, path = target.path
        let wanted = routines.contains { $0.awake && $0.kind != .keyword && $0.kind != .link }
        guard wanted, let script = AppPaths.script("routine"), let content = Self.morningJob(label: morningLabel, script: script),
              let data = try? PropertyListSerialization.data(fromPropertyList: content, format: .xml, options: 0) else {
            morningInstalled = nil
            guard FileManager.default.fileExists(atPath: path) else { return }
            try? FileManager.default.removeItem(at: target)
            schedule("morning") { Self.launchctl(["bootout", service]) }
            return
        }
        guard data != morningInstalled else { return }
        let unchanged = (try? Data(contentsOf: target)) == data
        if !unchanged {
            try? FileManager.default.createDirectory(at: launchAgents, withIntermediateDirectories: true)
            guard (try? data.write(to: target, options: .atomic)) != nil else { return }
        }
        morningInstalled = data
        // An unchanged file is no proof that the job is loaded: ask launchd, and load it if it is missing.
        schedule("morning") {
            if unchanged, Self.launchctl(["print", service]) { return }
            Self.launchctl(["bootout", service])
            Self.launchctl(["bootstrap", domain, path])
        }
    }

    private func plist(_ id: String) -> URL {
        launchAgents.appendingPathComponent("\(label)\(id).plist")
    }

    /// The launchd job of a routine, or nil if macOS has nothing to schedule for it.
    static func job(_ routine: Routine, label: String, script: URL, bundle: Bundle = .main) -> [String: Any]? {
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
            "EnvironmentVariables": jobEnvironment(bundle: bundle),
        ]
        switch routine.kind {
        case .time: content["StartCalendarInterval"] = intervals
        case .hours:
            if let daily = routine.watch?.dailyTime(hour: routine.hour, minute: routine.minute) {
                content["StartCalendarInterval"] = [["Hour": daily.hour, "Minute": daily.minute]]
            } else {
                content["StartInterval"] = routine.pace.map { max($0.minutes, 5) * 60 } ?? routine.watch.map { $0.interval * 60 } ?? routine.hours * 3600
            }
        case .keyword, .link: return nil
        case .folder:
            guard let folder = routine.folder else { return nil }
            // macOS starts the routine itself when the folder changes; a burst of changes starts it at most every two minutes.
            content["WatchPaths"] = [folder]
            content["ThrottleInterval"] = 120
            // macOS only notices changes right in the folder, not in its subfolders: a look every 15 minutes catches
            // those. It costs nothing while nothing changed (routine.py compares the folder's fingerprint first).
            content["StartInterval"] = Self.folderLook
        }
        return content
    }

    private func install(_ routine: Routine) {
        // A keyword or a start link starts the routine through the app; macOS has nothing to schedule.
        guard routine.awake, routine.kind != .keyword, routine.kind != .link, let script = AppPaths.script("routine"),
              let content = Self.job(routine, label: label, script: script) else {
            uninstall(routine.id); return
        }
        let id = routine.id, target = plist(id)
        let failed = t("The routine could not be scheduled, so it will not start on its own. Save it again; if that does not help, restart your Mac.",
                       "Die Routine ließ sich nicht einplanen und startet darum nicht von selbst. Speichere sie noch einmal; hilft das nicht, starte den Mac neu.")
        guard let data = try? PropertyListSerialization.data(fromPropertyList: content, format: .xml, options: 0) else { return }
        let unchanged = (try? Data(contentsOf: target)) == data
        // A changed job is reloaded with bootout and bootstrap, and bootout ends a run launchd started (SIGTERM).
        // While a run is going (after an update, a language switch, or when a test build and the installed app take
        // turns) nothing is written yet: the new job is set up once the run is over.
        if !unchanged, FileManager.default.fileExists(atPath: target.path), Self.isRunning(id, folder: locks) {
            pendingReload.insert(id)
            return
        }
        pendingReload.remove(id)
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

    /// Seconds between two looks at a watched folder besides macOS's own notice.
    static let folderLook = 900

    /// What the helper gets from launchd: the home the app itself uses (it finds the app's data through HOME), the
    /// language and, for an installed app, its bundle id: routine.py starts the app with it in the background when a
    /// result is worth telling and the app is closed.
    static func jobEnvironment(bundle: Bundle = .main) -> [String: String] {
        var environment = ["HOME": AppPaths.home.path, "MOCHI_LANG": L10n.language.rawValue]
        if bundle.bundleURL.pathExtension == "app", let id = bundle.bundleIdentifier { environment["MOCHI_APP_BUNDLE"] = id }
        return environment
    }

    private func noteSchedule(_ id: String, issue: String?) { scheduleIssues[id] = issue }

    private func uninstall(_ id: String) {
        scheduleIssues[id] = nil
        pendingReload.remove(id)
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
