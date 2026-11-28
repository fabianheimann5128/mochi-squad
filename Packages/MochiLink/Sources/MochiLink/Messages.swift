import Foundation

/// Which end of a link wrote a frame.
public enum LinkSide: String, Codable, Sendable {
    case mac, phone
    public var other: LinkSide { self == .mac ? .phone : .mac }
}

/// A line of the conversation with the coordinator.
public struct ChatLine: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable { case user, coordinator, notice }
    public let id: UUID
    public let kind: Kind
    /// Who speaks: the coordinator's name for its answers.
    public let from: String
    public let text: String
    public let time: Date

    public init(id: UUID = UUID(), kind: Kind, from: String, text: String, time: Date = Date()) {
        self.id = id
        self.kind = kind
        self.from = from
        self.text = String(text.prefix(ChatLine.maxText))
        self.time = time.millisecond
    }

    public static func merging(history: [Self], local: [Self], pending: Set<UUID>) -> [Self] {
        var seen = Set<UUID>()
        return (history + local.filter { pending.contains($0.id) })
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.time < $1.time }
    }

    public static let maxText = 20_000
}

/// What the phone shows about the team: who is there, who works right now, which routines can be started.
public struct TeamSnapshot: Codable, Equatable, Sendable {
    public struct Member: Codable, Equatable, Identifiable, Sendable {
        public let id: UUID
        public let name: String
        public let job: String
        /// Key of the agent's Mochi avatar, so the phone can draw the same figure.
        public let avatar: String
        public let working: Bool
        public let coordinator: Bool
        public init(id: UUID, name: String, job: String, avatar: String, working: Bool, coordinator: Bool) {
            self.id = id; self.name = name; self.job = job; self.avatar = avatar; self.working = working; self.coordinator = coordinator
        }
    }
    public struct Routine: Codable, Equatable, Identifiable, Sendable {
        public let id: String
        public let agent: String
        public let summary: String
        public let task: String
        public let running: Bool
        public init(id: String, agent: String, summary: String, task: String, running: Bool) {
            self.id = id; self.agent = agent; self.summary = summary; self.task = task; self.running = running
        }
    }
    public let project: String
    public let coordinator: String
    public let members: [Member]
    public let routines: [Routine]
    public let time: Date
    public init(project: String, coordinator: String, members: [Member], routines: [Routine], time: Date = Date()) {
        self.project = project; self.coordinator = coordinator; self.members = members; self.routines = routines; self.time = time.millisecond
    }
}

/// A question an agent's program asks before it goes on, such as "may I run this command?". The phone shows it and
/// answers with one of the options; the Mac checks that the same question is still open before it passes the answer on.
public struct Approval: Codable, Equatable, Identifiable, Sendable {
    public struct Option: Codable, Equatable, Identifiable, Sendable {
        /// What the Mac sends to the program for this answer.
        public let key: String
        public let title: String
        /// The program's own wording, when it says more than the title.
        public let detail: String?
        /// For approvals: true for the plain "allow", false for "deny", nil for anything else.
        public let allow: Bool?
        public var id: String { key }
        public init(key: String, title: String, detail: String? = nil, allow: Bool? = nil) {
            self.key = key; self.title = title; self.detail = detail; self.allow = allow
        }
    }
    /// Stands for this agent and this exact question; a changed question gets a new id.
    public let id: String
    public let agent: String
    public let avatar: String
    /// True for a yes/no approval, false for another question of the program.
    public let permission: Bool
    /// What the program shows above the answers (the command, the file, the question).
    public let context: String
    public let options: [Option]
    public let time: Date
    /// A suggestion the coordinator made on its own ("Do it", "Later", "No"), not a question of a program.
    /// Optional, so older Macs and phones read each other's messages.
    public let idea: Bool?
    /// The question in plain words ("May Mochi work in this folder?") with a short explanation; nil from older Macs.
    public let title: String?
    public let explanation: String?
    /// A decision with real consequences (full access): drawn in the warning colour.
    public let caution: Bool?
    public init(id: String, agent: String, avatar: String, permission: Bool, context: String, options: [Option], time: Date = Date(),
                idea: Bool? = nil, title: String? = nil, explanation: String? = nil, caution: Bool? = nil) {
        self.id = id; self.agent = agent; self.avatar = avatar; self.permission = permission
        self.context = String(context.prefix(2000)); self.options = Array(options.prefix(8)); self.time = time.millisecond
        self.idea = idea == true ? true : nil
        self.title = title.map { String($0.prefix(200)) }
        self.explanation = explanation.map { String($0.prefix(600)) }
        self.caution = caution == true ? true : nil
    }
    public var isIdea: Bool { idea == true }

    public var allowOption: Option? { options.first { $0.allow == true } }
    public var denyOption: Option? { options.first { $0.allow == false } }
}

/// Everything that travels between the two apps.
public enum LinkMessage: Codable, Equatable, Sendable {
    /// The phone introduces itself (sent on every connection, so the Mac knows the device's name).
    case hello(device: String, app: String)
    /// The Mac confirms the pairing and says how it is called.
    case welcome(mac: String, owner: String)
    /// A line of the conversation: from the user on the phone, or from the coordinator on the Mac.
    case chat(ChatLine)
    /// The latest lines, when the phone opens or reconnects.
    case history([ChatLine])
    case snapshot(TeamSnapshot)
    /// The phone asks for history and snapshot.
    case refresh
    /// The phone starts a routine; the Mac answers in the chat.
    case startRoutine(String)
    /// The Mac forgets this phone (or the phone this Mac): the pairing ends on both sides.
    case unpair
    /// Every question that waits for the user right now (empty: none). Sent whenever the list changes.
    case approvals([Approval])
    /// The phone answers a waiting question with one of its options.
    case answer(approval: String, option: String)
    /// The phone makes a routine out of a task: the coordinator does it daily at this time (days 1 = Monday … 7; empty = daily).
    case saveRoutine(task: String, hour: Int, minute: Int, days: [Int])
}

/// A message as it is sealed: with an id against duplicates and replays, and the time it was written.
public struct Frame: Codable, Equatable, Sendable {
    public let id: UUID
    public let from: LinkSide
    public let sent: Date
    public let message: LinkMessage
    public init(id: UUID = UUID(), from: LinkSide, sent: Date = Date(), message: LinkMessage) {
        self.id = id; self.from = from; self.sent = sent.millisecond; self.message = message
    }
}

extension Date {
    /// Frames carry times to the millisecond; rounding here keeps a time equal to itself after the trip.
    var millisecond: Date { Date(timeIntervalSince1970: (timeIntervalSince1970 * 1000).rounded() / 1000) }
}

/// Text as it is read aloud: code blocks, links, URLs and Markdown marks would only be spelled out.
public enum SpokenText {
    public static func plain(_ text: String, limit: Int = 3000) -> String {
        var out = text
        out = out.replacingOccurrences(of: #"```[\s\S]*?```"#, with: " ", options: .regularExpression)
        out = out.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#, with: "$1", options: .regularExpression)
        out = out.replacingOccurrences(of: #"https?://\S+"#, with: " ", options: .regularExpression)
        out = out.replacingOccurrences(of: #"[*_`#>|~]+"#, with: " ", options: .regularExpression)
        out = out.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return String(out.trimmingCharacters(in: .whitespacesAndNewlines).prefix(limit))
    }
}
