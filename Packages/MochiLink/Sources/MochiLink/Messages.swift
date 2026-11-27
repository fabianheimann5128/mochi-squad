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
