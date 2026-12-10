import Foundation

/// The job-application tracker, the first Mochi app. Its data lives in the app data (apps/applications), never in the
/// repository: the code is public, the user's applications are not. Agents add entries through Mochi's tools or by
/// dropping a JSON file into the app's inbox in the project folder; an existing spreadsheet can be imported.
struct JobApplication: Codable, Identifiable, Equatable {
    enum Stage: String, Codable, CaseIterable, Identifiable {
        case draft, sent, received, talking, offer, rejected, bounced, withdrawn
        var id: String { rawValue }

        /// The pipeline's columns, in order; the rest are endings.
        static let pipeline: [Stage] = [.draft, .sent, .received, .talking, .offer]
        static let endings: [Stage] = [.rejected, .bounced, .withdrawn]

        var title: String {
            switch self {
            case .draft: return t("Draft", "Entwurf")
            case .sent: return t("Sent", "Gesendet")
            case .received: return t("Confirmed", "Eingang bestätigt")
            case .talking: return t("Talking", "Im Gespräch")
            case .offer: return t("Offer", "Angebot")
            case .rejected: return t("Rejected", "Absage")
            case .bounced: return t("Undeliverable", "Unzustellbar")
            case .withdrawn: return t("Withdrawn", "Zurückgezogen")
            }
        }
        var symbol: String {
            switch self {
            case .draft: return "pencil"
            case .sent: return "paperplane"
            case .received: return "tray.and.arrow.down"
            case .talking: return "bubble.left.and.bubble.right"
            case .offer: return "star"
            case .rejected: return "xmark"
            case .bounced: return "exclamationmark.arrow.triangle.2.circlepath"
            case .withdrawn: return "arrow.uturn.backward"
            }
        }
        var open: Bool { Self.pipeline.contains(self) }

        /// Free-text states as agents and spreadsheets write them ("Versandt – Gmail bestätigt", "Absage erhalten").
        static func guess(_ text: String) -> Stage {
            let s = text.lowercased()
            if s.contains("unzustell") || s.contains("nicht zugestellt") || s.contains("bounce") || s.contains("undeliver") { return .bounced }
            if s.contains("absage") || s.contains("abgesagt") || s.contains("reject") || s.contains("nicht weiterverfolgt") { return .rejected }
            if s.contains("zurückgezogen") || s.contains("withdraw") || s.contains("zurückgestellt") { return .withdrawn }
            if s.contains("angebot") || s.contains("offer") || s.contains("zusage") { return .offer }
            if s.contains("gespräch") || s.contains("einladung") || s.contains("interview") || s.contains("kennenlernen") { return .talking }
            if s.contains("eingang") || s.contains("prüfung") || s.contains("received") || s.contains("talentpool") { return .received }
            if s.contains("entwurf") || s.contains("draft") { return .draft }
            return .sent
        }
    }

    /// Something that happened: sent, a reply, a bounce, a talk. The timeline of an application.
    struct Event: Codable, Equatable, Identifiable {
        var id = UUID()
        var date: Date
        var text: String
        var stage: Stage?
        var link: String?
    }

    var id = UUID()
    /// Where it came from, to recognise it again (a Gmail message id, a row id); never two entries with the same key.
    var key: String?
    var company: String
    var role: String
    var stage: Stage = .sent
    var website: String?
    var posting: String?
    var source: String?
    var contact: String?
    var email: String?
    var channel: String?
    var location: String?
    var workModel: String?
    var category: String?
    var focus: String?
    var sent: Date?
    var lastReply: Date?
    var reply: String?
    var nextStep: String?
    var followUp: Date?
    var resume: String?
    var coverLetter: String?
    var sentProof: String?
    var replyProof: String?
    var notes: String?
    /// Through what it went out: Codex, Mochi, a browser, computer use, by hand.
    var via: String?
    var events: [Event] = []

    init(company: String, role: String) {
        self.company = company
        self.role = role
    }

    /// Waiting for an answer longer than this counts as "follow up".
    static let followUpDays = 10

    func dueForFollowUp(now: Date = Date()) -> Bool {
        if let followUp { return followUp <= now && stage.open }
        guard stage == .sent, lastReply == nil, let sent else { return false }
        return now.timeIntervalSince(sent) > Double(Self.followUpDays) * 86_400
    }
}

/// How often and when Mochi sends the next application. Set in the app or by telling Mochi in the chat.
struct SendingPlan: Codable, Equatable {
    var active = false
    /// Minutes between two applications.
    var minutes = 20
    /// Only between these hours (local time); `until` is the last hour that still sends (17 = until 17:59). A new plan
    /// sends in office hours; a saved plan keeps the hours it stored.
    var from = 8
    var until = 17
    /// 1 = Monday … 7 = Sunday; empty = every day.
    var days: [Int] = [1, 2, 3, 4, 5]
    /// At most this many applications a day (1–30); 0, as older plans stored it, counts as the highest.
    var dailyLimit = SendingPlan.maxPerDay
    /// What kind of jobs, where, and what to leave out: the brief the sending routine works with.
    var brief = ""
    /// Mochi looks through the connected mailbox every 30 minutes, day and night, for replies while applications wait
    /// for one; nil counts as on.
    var checkReplies: Bool?
    var repliesOn: Bool { checkReplies != false }

    static let minuteChoices = [10, 15, 20, 30, 45, 60, 90, 120]
    /// The store promises "at most 30 a day".
    static let maxPerDay = 30
    static let limitChoices = [5, 10, 20, 30]

    /// The daily limit as it applies.
    var limit: Int { dailyLimit <= 0 ? Self.maxPerDay : min(dailyLimit, Self.maxPerDay) }

    /// How many applications a day the plan sends at most: what interval and hours allow, never more than the limit.
    var perDay: Int {
        let hours = max(0, until - from + 1)
        return min(hours * 60 / max(minutes, 1), limit)
    }

    /// True when this plan sends where `old` did not or sends more: switched on, a higher limit, a shorter interval,
    /// earlier or later hours, or more days. Such a change asked for by Mochi waits for the user's click in the app.
    func sendsMore(than old: SendingPlan) -> Bool {
        guard active else { return false }
        guard old.active else { return true }
        let days = Set(self.days.isEmpty ? Array(1...7) : self.days), oldDays = Set(old.days.isEmpty ? Array(1...7) : old.days)
        return limit > old.limit || perDay > old.perDay || minutes < old.minutes || from < old.from || until > old.until
            || !days.isSubset(of: oldDays)
    }

    func inWindow(_ date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        let weekday = (calendar.component(.weekday, from: date) + 5) % 7 + 1  // Sunday = 1 → 7
        return hour >= from && hour <= until && (days.isEmpty || days.contains(weekday))
    }

    /// The next moment an application goes out, or nil when the plan is off.
    func next(after date: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard active, minutes > 0, from <= until else { return nil }
        var probe = date
        for _ in 0..<(8 * 24 * 60 / max(minutes, 5)) {
            probe = probe.addingTimeInterval(Double(minutes) * 60)
            if inWindow(probe, calendar: calendar) { return probe }
            if calendar.component(.hour, from: probe) > until || !inWindow(probe.addingTimeInterval(3600), calendar: calendar) {
                // Jump to the start of the next window instead of stepping through the night.
                var parts = calendar.dateComponents([.year, .month, .day], from: probe)
                parts.hour = from; parts.minute = 0
                if let start = calendar.date(from: parts), start > probe, inWindow(start, calendar: calendar) { return start }
            }
        }
        return nil
    }

    /// "every 20 min · 08:00–17:59 · Mon–Fri · at most 30 a day"
    var summary: String {
        let names = Routine.dayNames
        let dayText = days.isEmpty || days.count == 7 ? t("every day", "täglich")
            : days == [1, 2, 3, 4, 5] ? t("Mon–Fri", "Mo–Fr")
            : days.sorted().map { names[$0] }.joined(separator: ", ")
        return t("every \(minutes) min", "alle \(minutes) Min.") + " · " + String(format: "%02d:00–%02d:59", from, until) + " · " + dayText
            + " · " + t("at most \(perDay) a day", "höchstens \(perDay) am Tag")
    }

    mutating func clamp() {
        minutes = min(max(minutes, 5), 24 * 60)
        from = min(max(from, 0), 23)
        until = min(max(until, from), 23)
        days = Array(Set(days.filter { (1...7).contains($0) })).sorted()
        dailyLimit = limit
        brief = String(brief.prefix(4000))
    }
}

/// Numbers for the dashboard.
struct ApplicationStats: Equatable {
    var total = 0
    var thisWeek = 0
    var answered = 0
    var talking = 0
    var offers = 0
    var rejected = 0
    var bounced = 0
    var followUp = 0
    /// Applications sent per week, oldest first (up to 12 weeks).
    var weeks: [(start: Date, count: Int)] = []

    static func == (a: Self, b: Self) -> Bool {
        a.total == b.total && a.thisWeek == b.thisWeek && a.answered == b.answered && a.talking == b.talking
            && a.offers == b.offers && a.rejected == b.rejected && a.bounced == b.bounced && a.followUp == b.followUp
            && a.weeks.map(\.count) == b.weeks.map(\.count)
    }

    var delivered: Int { max(total - bounced, 0) }
    var replyRate: Double { delivered == 0 ? 0 : Double(answered) / Double(delivered) }

    init() {}

    init(_ items: [JobApplication], now: Date = Date(), calendar: Calendar = .current) {
        var calendar = calendar
        calendar.firstWeekday = 2
        let real = items.filter { $0.stage != .draft }
        total = real.count
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        thisWeek = real.filter { ($0.sent ?? .distantPast) >= weekStart }.count
        answered = real.filter { $0.lastReply != nil || [.received, .talking, .offer, .rejected].contains($0.stage) }.count
        talking = real.filter { $0.stage == .talking }.count
        offers = real.filter { $0.stage == .offer }.count
        rejected = real.filter { $0.stage == .rejected }.count
        bounced = real.filter { $0.stage == .bounced }.count
        followUp = real.filter { $0.dueForFollowUp(now: now) }.count
        weeks = (0..<12).reversed().map { back in
            let start = calendar.date(byAdding: .weekOfYear, value: -back, to: weekStart) ?? weekStart
            let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) ?? start
            return (start, real.filter { guard let sent = $0.sent else { return false }; return sent >= start && sent < end }.count)
        }
    }
}

@MainActor final class JobApplicationStore: ObservableObject {
    nonisolated static let appID = "applications"
    static let shared = JobApplicationStore()

    @Published private(set) var items: [JobApplication]
    @Published private(set) var plan: SendingPlan
    @Published private(set) var lastImport: String?

    private let folder: URL

    init(folder: URL = AppPaths.folder("apps").appendingPathComponent(JobApplicationStore.appID, isDirectory: true)) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        items = JSONFile.load([JobApplication].self, from: folder.appendingPathComponent("applications.json")) ?? []
        var plan = JSONFile.load(SendingPlan.self, from: folder.appendingPathComponent("plan.json")) ?? SendingPlan()
        plan.clamp()
        self.plan = plan
        wasWaiting = waitingForReply
    }

    /// After the app was removed with its data (the folder went to the Trash): starts empty, so nothing old is written back.
    func forgetData() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        items = []
        plan = SendingPlan()
        lastImport = nil
        noteWaiting()
    }

    var stats: ApplicationStats { ApplicationStats(items) }

    /// Newest first.
    var sorted: [JobApplication] { items.sorted { ($0.sent ?? .distantPast) > ($1.sent ?? .distantPast) } }

    func items(in stage: JobApplication.Stage) -> [JobApplication] { sorted.filter { $0.stage == stage } }

    /// Company or role as compared: case, accents, spaces and punctuation do not count ("Müller GmbH" = "MULLER gmbh").
    nonisolated static func normalised(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }.map(String.init).joined()
    }

    nonisolated static func sameJob(_ a: JobApplication, company: String, role: String) -> Bool {
        normalised(a.company) == normalised(company) && normalised(a.role) == normalised(role)
    }

    /// The application already made to this company for this role, whatever its stage (a rejection included).
    func previous(company: String, role: String) -> JobApplication? {
        sorted.first { $0.stage != .draft && Self.sameJob($0, company: company, role: role) }
    }

    /// Applications that count as sent on the day of `now` (local time).
    func sentToday(now: Date = Date(), calendar: Calendar = .current) -> Int {
        items.filter { $0.stage != .draft && $0.sent.map { calendar.isDate($0, inSameDayAs: now) } == true }.count
    }

    // MARK: Changes

    func upsert(_ item: JobApplication) {
        if let index = items.firstIndex(where: { $0.id == item.id || ($0.key != nil && $0.key == item.key) }) {
            var merged = item
            merged.id = items[index].id
            items[index] = merged
        } else {
            items.append(item)
        }
        persist()
    }

    func move(_ id: UUID, to stage: JobApplication.Stage, note: String? = nil) {
        guard let index = items.firstIndex(where: { $0.id == id }), items[index].stage != stage else { return }
        items[index].stage = stage
        items[index].events.append(.init(date: Date(), text: note ?? t("Moved to “\(stage.title)”", "Verschoben nach „\(stage.title)“"), stage: stage))
        if [.received, .talking, .offer, .rejected].contains(stage) { items[index].lastReply = items[index].lastReply ?? Date() }
        persist()
    }

    func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    func setPlan(_ new: SendingPlan) {
        var new = new
        new.clamp()
        guard new != plan else { return }
        plan = new
        try? JSONFile.save(plan, to: folder.appendingPathComponent("plan.json"))
        onPlanChange?(plan)
    }

    /// Called when the plan changed, so the sending routine follows it (set by the app).
    var onPlanChange: ((SendingPlan) -> Void)?
    /// Called when an application starts or stops waiting for a reply as a whole (`waitingForReply` changed), so the
    /// reply check switches itself on or off (set by the app).
    var onWaitingChange: ((Bool) -> Void)?
    private var wasWaiting = false

    private func persist() {
        try? JSONFile.save(items, to: folder.appendingPathComponent("applications.json"))
        noteWaiting()
    }

    private func noteWaiting() {
        let now = waitingForReply
        guard now != wasWaiting else { return }
        wasWaiting = now
        onWaitingChange?(now)
    }

    // MARK: Agents

    /// An entry from an agent (tool call or inbox file). Keys as in `fields`; unknown keys are ignored.
    @discardableResult
    func record(_ fields: [String: String], now: Date = Date()) -> Result<JobApplication, RecordError> {
        func field(_ key: String, _ limit: Int = 400) -> String? {
            let value = fields[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty || value == "-" ? nil : String(value.prefix(limit))
        }
        let key = field("key", 120)
        // A reply needs only the key of the application it answers; a new entry needs company and role.
        let byID = fields["id"].flatMap(UUID.init(uuidString:)).flatMap { id in items.first { $0.id == id } }
        let byKey = byID ?? key.flatMap { k in items.first { $0.key == k || $0.key == "gmail-" + k || "gmail-" + ($0.key ?? "") == k } }
        guard let company = field("company", 160) ?? byKey?.company, let role = field("role", 200) ?? byKey?.role else { return .failure(.missing) }
        // Without a known key, the same company and role is the same application: a reply finds it, and a second
        // sending never becomes a second entry.
        let earlier = byKey == nil ? previous(company: company, role: role) : nil
        let known = byKey ?? earlier
        let when = Self.date(fields["sent"]) ?? now
        // A sending more than an hour after the first one is a second application, kept as a warning in the timeline;
        // within the hour it is the same sending told twice. Without a stage it is an update of the known entry.
        if let earlier, let told = field("stage"), (JobApplication.Stage(rawValue: told) ?? JobApplication.Stage.guess(told)) == .sent,
           abs(when.timeIntervalSince(earlier.sent ?? when)) > 3600 {
            var item = earlier
            item.events.append(.init(date: when, text: t("Sent again to the same job: an application should go out only once",
                                                         "Noch einmal an dieselbe Stelle geschickt: eine Bewerbung soll nur einmal rausgehen"),
                                     stage: nil, link: field("proof", 600)))
            upsert(item)
            return .success(item)
        }
        var item = known ?? JobApplication(company: company, role: role)
        item.company = company; item.role = role; item.key = item.key ?? key
        let stage = field("stage").map(JobApplication.Stage.init(rawValue:)) ?? nil
        let newStage = stage ?? field("stage").map(JobApplication.Stage.guess) ?? (item.events.isEmpty ? .sent : item.stage)
        for (path, keyName) in [(\JobApplication.posting, "posting"), (\.website, "website"), (\.email, "email"), (\.contact, "contact"),
                                (\.channel, "channel"), (\.source, "source"), (\.location, "location"), (\.category, "category"),
                                (\.resume, "resume"), (\.coverLetter, "cover_letter"), (\.sentProof, "proof"), (\.nextStep, "next_step"),
                                (\.reply, "reply"), (\.replyProof, "reply_proof"), (\.via, "via")] as [(WritableKeyPath<JobApplication, String?>, String)] {
            if let value = field(keyName, 600) { item[keyPath: path] = value }
        }
        if let note = field("note", 2000) { item.notes = [item.notes, note].compactMap { $0 }.joined(separator: "\n") }
        if item.sent == nil, newStage != .draft { item.sent = Self.date(fields["sent"]) ?? now }
        let replied = Self.date(fields["replied"])
        if newStage != item.stage || item.events.isEmpty || replied != nil {
            let when = replied ?? (newStage == .sent ? item.sent ?? now : now)
            let duplicate = item.events.contains { abs($0.date.timeIntervalSince(when)) < 60 && $0.stage == newStage }
            if !duplicate {
                item.events.append(.init(date: when, text: field("reply", 300) ?? field("note", 300) ?? newStage.title, stage: newStage,
                                         link: field("reply_proof", 600) ?? field("proof", 600)))
            }
        }
        if let replied { item.lastReply = max(item.lastReply ?? replied, replied) }
        else if [.received, .talking, .offer, .rejected].contains(newStage), item.stage != newStage { item.lastReply = now }
        item.stage = newStage
        upsert(item)
        return .success(items.first { $0.id == item.id || ($0.key != nil && $0.key == item.key) } ?? item)
    }

    enum RecordError: Error { case missing }

    /// Every inbox file is read once and then removed. The inbox lies in the project folder, where agents may write.
    func readInbox(projects: [URL]) {
        let fm = FileManager.default
        for inbox in projects.map(Self.inbox(in:)) + [Self.sharedInbox] {
            for file in (try? fm.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil)) ?? [] where file.pathExtension == "json" {
                defer { try? fm.removeItem(at: file) }
                guard let data = AppPaths.readSmallFile(file, limit: 64_000),
                      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
                record(object.compactMapValues { $0 as? String ?? ($0 as? NSNumber)?.stringValue })
            }
        }
    }

    /// One inbox for agents outside Mochi (Codex, a browser agent, a script): ~/Library/Caches/dev.mochisquad.app/apps/applications/inbox.
    nonisolated static var sharedInbox: URL {
        let folder = AppPaths.shared.appendingPathComponent("apps/applications/inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The stages of an application that still waits for a reply (what open.json lists).
    nonisolated static let waitingStages: Set<JobApplication.Stage> = [.sent, .received, .talking]

    /// At least one application waits for a reply: only then does the reply check have anything to look for.
    var waitingForReply: Bool { items.contains { Self.waitingStages.contains($0.stage) } }

    /// What the reply check reads: the applications that still wait, with address and key. Written into the project.
    func writeOpenList(projects: [URL]) {
        let open = sorted.filter { Self.waitingStages.contains($0.stage) }.prefix(400).map { item -> [String: String] in
            var row = ["company": item.company, "role": item.role, "stage": item.stage.rawValue, "key": item.key ?? ""]
            if let email = item.email { row["email"] = email }
            if let sent = item.sent { row["sent"] = ISO8601DateFormatter().string(from: sent) }
            return row
        }
        guard let data = try? JSONSerialization.data(withJSONObject: Array(open), options: [.prettyPrinted]) else { return }
        for project in projects {
            let folder = Self.inbox(in: project).deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? data.write(to: folder.appendingPathComponent("open.json"), options: .atomic)
        }
    }

    /// What the sending routine reads before it applies: every company and job applied to so far (rejections
    /// included), how many went out today and the daily limit. Written into the project as applied.json.
    func writeAppliedList(projects: [URL], now: Date = Date()) {
        let iso = ISO8601DateFormatter()
        let rows = sorted.filter { $0.stage != .draft }.prefix(3000).map { item -> [String: String] in
            var row = ["company": item.company, "role": item.role, "stage": item.stage.rawValue]
            for (name, value) in [("posting", item.posting), ("website", item.website), ("email", item.email)] { if let value { row[name] = value } }
            if let sent = item.sent { row["sent"] = iso.string(from: sent) }
            return row
        }
        let list: [String: Any] = ["daily_limit": plan.limit, "sent_today": sentToday(now: now), "applications": Array(rows)]
        guard let data = try? JSONSerialization.data(withJSONObject: list, options: [.prettyPrinted, .sortedKeys]) else { return }
        for project in projects {
            let folder = Self.inbox(in: project).deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? data.write(to: folder.appendingPathComponent("applied.json"), options: .atomic)
        }
    }

    nonisolated static func appliedList(in project: URL) -> URL {
        inbox(in: project).deletingLastPathComponent().appendingPathComponent("applied.json")
    }

    nonisolated static func inbox(in project: URL) -> URL {
        project.appendingPathComponent(".mochi/apps/applications/inbox", isDirectory: true)
    }

    // MARK: Import

    /// Imports a spreadsheet (headers as the Lagebild/Codex tracker writes them, or close to them). Rows whose key is
    /// known are updated, not doubled; without an ID column the same company and role (on the same day, when both
    /// have a date) is the same row. Returns how many were new and how many updated.
    func importSpreadsheet(_ file: URL, via: String? = nil) async -> (new: Int, updated: Int)? {
        guard let script = AppPaths.script("xlsx_rows") else { return nil }
        let output: Data? = await Task.detached {
            let process = Process(), pipe = Pipe()
            process.executableURL = AppPaths.python
            process.arguments = ["-I", "-B", script.path, file.path]
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            guard (try? process.run()) != nil else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return process.terminationStatus == 0 ? data : nil
        }.value
        guard let output, let table = try? JSONDecoder().decode(Table.self, from: output) else { return nil }
        var fresh = 0, updated = 0
        for row in table.rows {
            guard var item = Self.item(from: row) else { continue }
            item.via = via ?? item.via
            if let index = items.firstIndex(where: { $0.key != nil && $0.key == item.key }) ?? (item.key == nil ? Self.match(item, in: items) : nil) {
                item.id = items[index].id
                item.key = item.key ?? items[index].key
                // What the user changed by hand in the app (stage, follow-up) stays, unless the sheet knows of a reply.
                if items[index].stage != .sent, item.stage == .sent { item.stage = items[index].stage }
                item.followUp = items[index].followUp
                // Events added in Mochi (a reply found in the mailbox, a move by hand) stay.
                let extra = items[index].events.filter { old in !item.events.contains { abs($0.date.timeIntervalSince(old.date)) < 60 && $0.stage == old.stage } }
                item.events += extra
                if let mine = items[index].lastReply, mine > (item.lastReply ?? .distantPast) { item.lastReply = mine }
                if items[index].stage != .sent, ![.sent].contains(items[index].stage), item.stage == .received || item.stage == .sent {
                    if extra.contains(where: { $0.stage == items[index].stage }) { item.stage = items[index].stage }
                }
                items[index] = item
                updated += 1
            } else {
                items.append(item)
                fresh += 1
            }
        }
        persist()
        lastImport = file.lastPathComponent
        return (fresh, updated)
    }

    /// The entry a row without an ID stands for: the same company and role, sent on the same day if both know the day.
    nonisolated static func match(_ row: JobApplication, in items: [JobApplication], calendar: Calendar = .current) -> Int? {
        items.firstIndex { item in
            guard sameJob(item, company: row.company, role: row.role) else { return false }
            guard let a = item.sent, let b = row.sent else { return true }
            return calendar.isDate(a, inSameDayAs: b)
        }
    }

    private struct Table: Decodable {
        let rows: [[String: String]]
    }

    /// One spreadsheet row → an application. Column names in German or English.
    nonisolated static func item(from row: [String: String]) -> JobApplication? {
        func value(_ names: String...) -> String? {
            // An exact header wins ("Antwort"); only then one that starts with the name ("Versandt am (Berlin)").
            // Headers are compared in a fixed order, so "Antwort" never picks "Antwort am" by chance.
            for name in names {
                let wanted = name.lowercased()
                let exact = row.first { $0.key.lowercased() == wanted }
                let prefixed = row.keys.sorted().first { $0.lowercased().hasPrefix(wanted) }.flatMap { key in row[key].map { (key: key, value: $0) } }
                if let hit = (exact ?? prefixed)?.value, !hit.isEmpty, !hit.hasSuffix("öffnen") { return hit }
            }
            return nil
        }
        func link(_ names: String...) -> String? {
            for name in names { if let v = value(name), v.hasPrefix("http") { return v } }
            return nil
        }
        guard let company = value("Firma", "Company"), let role = value("Jobbezeichnung", "Stelle", "Role", "Position"),
              company.lowercased() != "firma" else { return nil }
        var item = JobApplication(company: company, role: role)
        item.key = value("ID", "Key")
        let status = value("Status") ?? ""
        item.stage = JobApplication.Stage.guess(status)
        item.reply = value("Antwort", "Reply")
        if let reply = item.reply?.lowercased(), item.stage == .sent, reply.contains("einladung") || reply.contains("gespräch") { item.stage = .talking }
        item.sent = date(value("Versandt", "Sent"))
        item.lastReply = date(value("Antwort am", "Replied"))
        item.contact = value("Ansprechpartner", "Contact")
        item.email = value("E-Mail", "Email")
        item.website = link("Webseite", "Website")
        item.source = value("Fundquelle", "Source")
        item.posting = link("Link zur Jobanzeige", "Posting", "Job link")
        item.channel = value("Bewerbungsweg", "Channel")
        item.nextStep = value("Nächster Schritt", "Next step")
        item.notes = value("Notizen", "Notes")
        item.sentProof = link("Bewerbungsbeleg", "Proof")
        item.replyProof = link("Antwortbeleg")
        item.location = value("Firmenland", "Country")
        item.workModel = value("Arbeitsmodell", "Work model")
        item.category = value("Jobkategorie", "Category")
        item.focus = value("Fachlicher Schwerpunkt", "Focus")
        if let sent = item.sent { item.events.append(.init(date: sent, text: t("Sent", "Gesendet") + (item.channel.map { " · " + $0 } ?? ""), stage: .sent, link: item.sentProof)) }
        if let replied = item.lastReply {
            item.events.append(.init(date: replied, text: item.reply ?? status, stage: item.stage, link: item.replyProof))
        } else if item.stage != .sent, !status.isEmpty {
            item.events.append(.init(date: item.sent ?? Date(), text: status, stage: item.stage))
        }
        return item
    }

    nonisolated static func date(_ text: String?) -> Date? {
        guard let text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        let local = DateFormatter()
        local.locale = Locale(identifier: "en_US_POSIX")
        local.isLenient = false
        // Two-digit years ("15.01.24", as DKB and Sparkasse export them) mean 2000–2099.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        local.twoDigitStartDate = gregorian.date(from: DateComponents(year: 2000, month: 1, day: 1))
        // Each writing is matched by its exact shape first, so a four-digit-year format never reads "15.01.24" as the year 15.
        let formats: [(shape: String, format: String)] = [
            (#"^\d{4}-\d{1,2}-\d{1,2}T\d{1,2}:\d{2}:\d{2}$"#, "yyyy-M-d'T'H:mm:ss"),
            (#"^\d{4}-\d{1,2}-\d{1,2}T\d{1,2}:\d{2}$"#, "yyyy-M-d'T'H:mm"),
            (#"^\d{4}-\d{1,2}-\d{1,2}$"#, "yyyy-M-d"),
            (#"^\d{1,2}\.\d{1,2}\.\d{4} \d{1,2}:\d{2}:\d{2}$"#, "d.M.yyyy H:mm:ss"),
            (#"^\d{1,2}\.\d{1,2}\.\d{4} \d{1,2}:\d{2}$"#, "d.M.yyyy H:mm"),
            (#"^\d{1,2}\.\d{1,2}\.\d{4}$"#, "d.M.yyyy"),
            (#"^\d{1,2}\.\d{1,2}\.\d{2}$"#, "d.M.yy"),
        ]
        // Slashes and other separators ("2024/01/15", "15/01/2024", "15-01-24") are read like the writings above.
        var shaped = text
        if text.range(of: #"^\d{4}[/.]\d{1,2}[/.]\d{1,2}$"#, options: .regularExpression) != nil {
            shaped = text.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ".", with: "-")
        } else if text.range(of: #"^\d{1,2}([/-])\d{1,2}\1\d{2,4}( |$)"#, options: .regularExpression) != nil {
            shaped = text.replacingOccurrences(of: "/", with: ".").replacingOccurrences(of: "-", with: ".")
        }
        for (shape, format) in formats where shaped.range(of: shape, options: .regularExpression) != nil {
            local.dateFormat = format
            return local.date(from: shaped)
        }
        return ISO8601DateFormatter().date(from: text)
    }
}
