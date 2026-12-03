import CryptoKit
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
    /// For the user's own lines: the squad they were written to (`SquadID`), so a Mac that has switched squads
    /// meanwhile does not hand them to the wrong one. Optional, so older phones and Macs keep reading each other.
    public let squad: String?
    /// For the app's own notices: what the notice says, as a key with its values, so the phone words it in its own
    /// language (NoticeWording). `text` stays the Mac's sentence for older phones and for keys this phone does not know.
    public let word: NoticeWord?
    /// For the coordinator's answers: names of the files on the Mac that the answer shows (images, videos, tables …).
    /// The phone shows a card per file; the files themselves stay on the Mac. Optional, for older phones and Macs.
    public let files: [String]?

    public init(id: UUID = UUID(), kind: Kind, from: String, text: String, time: Date = Date(), squad: String? = nil,
                word: NoticeWord? = nil, files: [String]? = nil) {
        self.id = id
        self.kind = kind
        self.from = from
        self.text = String(text.prefix(ChatLine.maxText))
        self.time = time.millisecond
        self.squad = squad
        self.word = word
        let names = (files ?? []).prefix(ChatLine.maxFiles).map { String($0.prefix(200)) }
        self.files = names.isEmpty ? nil : Array(names)
    }

    public static func merging(history: [Self], local: [Self], pending: Set<UUID>) -> [Self] {
        var seen = Set<UUID>()
        return (history + local.filter { pending.contains($0.id) })
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.time < $1.time }
    }

    public static let maxText = 20_000
    public static let maxFiles = 8

    /// The latest lines that together take at most `budget` bytes on the way (oldest left out first), in their order.
    public static func fitting(_ lines: [Self], budget: Int) -> [Self] {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        var total = 0
        var start = lines.count
        for line in lines.reversed() {
            let size = (try? encoder.encode(line).count) ?? budget
            guard total + size <= budget else { break }
            total += size
            start -= 1
        }
        return Array(lines[start...])
    }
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
        /// While working: the latest steps of the round, in a few words each ("reads Package.swift"), newest last.
        /// Optional: older Macs send none, older phones ignore them.
        public let steps: [String]?
        /// A helper the coordinator started on its own for a piece of work, as opposed to an agent the user set up.
        /// Optional: Macs before 0.4 send none (every member is then an agent of the user's), older phones ignore it.
        public let helper: Bool?
        public init(id: UUID, name: String, job: String, avatar: String, working: Bool, coordinator: Bool, steps: [String]? = nil,
                    helper: Bool? = nil) {
            self.id = id; self.name = name; self.job = job; self.avatar = avatar; self.working = working; self.coordinator = coordinator
            self.helper = helper == true ? true : nil
            let kept = (steps ?? []).suffix(Self.maxSteps).map { String($0.prefix(120)) }
            self.steps = kept.isEmpty ? nil : Array(kept)
        }
        public static let maxSteps = 5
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
    /// The squad's stable id (`SquadID`): two squads may have the same folder name. Nil from older Macs.
    public let squad: String?
    public init(project: String, coordinator: String, members: [Member], routines: [Routine], time: Date = Date(), squad: String? = nil) {
        self.project = project; self.coordinator = coordinator; self.members = members; self.routines = routines; self.time = time.millisecond
        self.squad = squad
    }
    /// The longest task a routine takes; both apps say so instead of cutting it.
    public static let maxRoutineTask = 4000
}

/// A squad's stable id: its folder's full path, hashed. The folder name alone can be the same for two squads.
public enum SquadID {
    public static func of(path: String) -> String {
        let canonical = URL(fileURLWithPath: path).standardizedFileURL.path
        return SHA256.hash(data: Data(canonical.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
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
        /// What the answer means (an AnswerRole), so the phone labels it in its own language; nil where the title is
        /// the program's own words, and from older Macs. `title` stays the Mac's wording for older phones.
        public let role: String?
        public var id: String { key }
        public init(key: String, title: String, detail: String? = nil, allow: Bool? = nil, role: String? = nil) {
            self.key = key; self.title = title; self.detail = detail; self.allow = allow; self.role = role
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
    /// True if `context` had to be cut for the trip: then the phone does not offer to decide on it. Nil from older
    /// Macs, which cut at 2,000 characters without saying so.
    public let shortened: Bool?
    /// The full path of the folder a "may it work in this folder?" question is about (two folders can share a name).
    public let folder: String?
    /// What kind of question it is (a PromptKind), so the phone can word it in its own language. Older Macs send
    /// only "folder" and "fullAccess" or nothing; older phones word only those two and show `title` otherwise.
    public let kind: String?
    /// For a suggestion: its parts, so the phone frames them in its own language (`context` holds them in the Mac's).
    /// Only when they travel whole; nil from older Macs.
    public let ideaParts: IdeaParts?
    public init(id: String, agent: String, avatar: String, permission: Bool, context: String, options: [Option], time: Date = Date(),
                idea: Bool? = nil, title: String? = nil, explanation: String? = nil, caution: Bool? = nil,
                folder: String? = nil, kind: String? = nil, shortened: Bool = false, ideaParts: IdeaParts? = nil) {
        self.id = id; self.agent = agent; self.avatar = avatar; self.permission = permission
        self.context = String(context.prefix(Self.maxContext)); self.options = Array(options.prefix(8)); self.time = time.millisecond
        // Also shortened: a question whose start the Mac could not see on the console (`shortened`), and a folder whose
        // path is longer than travels (two folders could then look the same).
        self.shortened = shortened || context.count > Self.maxContext || explanation.map { $0.count > Self.maxExplanation } == true
            || folder.map { $0.count > Self.maxFolder } == true
        self.idea = idea == true ? true : nil
        self.title = title.map { String($0.prefix(200)) }
        self.explanation = explanation.map { String($0.prefix(Self.maxExplanation)) }
        self.caution = caution == true ? true : nil
        self.folder = folder.map { String($0.prefix(Self.maxFolder)) }
        self.kind = kind
        self.ideaParts = idea == true && context.count <= Self.maxContext ? ideaParts : nil
    }
    public var isIdea: Bool { idea == true }

    /// Longest text that travels; a longer question is marked as shortened.
    public static let maxContext = 8000
    public static let maxExplanation = 600
    public static let maxFolder = 1000
    /// What older phones put into a notification before cutting it.
    public static let notificationLimit = 300
    /// The phone has everything there is to decide on. An older Mac cut at 2,000 characters without saying so.
    public var complete: Bool { shortened.map { !$0 } ?? (context.count < 2000) }

    public var allowOption: Option? { options.first { $0.allow == true } }
    public var denyOption: Option? { options.first { $0.allow == false } }
}

/// Everything that travels between the two apps.
public enum LinkMessage: Codable, Equatable, Sendable {
    /// The phone introduces itself (sent on every connection, so the Mac knows the device's name).
    /// `binds`: this phone binds every message to the squad it shows (newer phones: true). The Mac then passes on no
    /// message without a squad from it; nil from older phones, whose messages go to the current squad as before.
    /// `key`: the phone's public key for replacing the code's secret (finding B23), sent while its pairing still uses
    /// the secret from the code; nil afterwards and from older phones.
    case hello(device: String, app: String, binds: Bool? = nil, key: Data? = nil)
    /// The Mac confirms the pairing and says how it is called. `inbox`: it remembers every message of the phone
    /// across restarts, so sending one again is safe (older Macs: nil, and the phone only resends what never went out).
    /// `cloud`: the Mac reads iCloud, so the phone reaches it also away from home; false for a Mac app signed without
    /// iCloud (built from source, or a download up to 0.3.2), nil from older Macs (not known).
    /// `rekey`: the Mac's half of the new secret, for the phone key named in it; nil from older Macs (the pairing then
    /// keeps the code's secret, as before).
    case welcome(mac: String, owner: String, inbox: Bool? = nil, cloud: Bool? = nil, rekey: RekeyAnswer? = nil)
    /// A line of the conversation: from the user on the phone, or from the coordinator on the Mac.
    case chat(ChatLine)
    /// The latest lines, when the phone opens or reconnects.
    case history([ChatLine])
    case snapshot(TeamSnapshot)
    /// The phone asks for history and snapshot.
    case refresh
    /// The phone starts a routine; the Mac answers in the chat. `op` is the request's own id, the same for every copy of
    /// it (iCloud may bring one twice, a restart may read it again): the Mac starts it once and confirms it with a
    /// receipt for `op` (read true: started, failed true: not started). Nil from older phones.
    case startRoutine(String, op: UUID? = nil)
    /// The Mac forgets this phone (or the phone this Mac): the pairing ends on both sides.
    case unpair
    /// Every question that waits for the user right now (empty: none). Sent whenever the list changes.
    /// `refused`: questions whose answer from the phone the Mac did not pass on (changed, too long, no longer open),
    /// so the phone makes their card answerable again at once. Nil from older Macs.
    case approvals([Approval], refused: [String]? = nil)
    /// The phone answers a waiting question with one of its options.
    case answer(approval: String, option: String)
    /// The phone makes a routine out of a task: the coordinator does it daily at this time (days 1 = Monday … 7; empty = daily).
    /// `squad` names the squad the phone showed, `squadID` is its stable id (`SquadID`); the Mac refuses the routine
    /// if its messenger squad has changed since. Optional, so older phones and Macs keep reading each other.
    /// `op`: the request's own id (one per form): the Mac saves one routine for it however often it arrives, under an id
    /// made from `op`, and confirms it with a receipt for `op`. Nil from older phones.
    case saveRoutine(task: String, hour: Int, minute: Int, days: [Int], squad: String? = nil, squadID: String? = nil, op: UUID? = nil)
    /// The Mac confirms a message of the phone: received (read false), or taken up by the coordinator (read true).
    /// `refused`: it arrived but was not passed on (it was written for another squad); nil from older Macs.
    /// `failed`: it arrived but could not be passed on (the session closed, the start failed, too old after a restart);
    /// nil from older Macs, which sent a plain "received" for it.
    /// The time is the frame's.
    case receipt(chat: UUID, read: Bool, refused: Bool? = nil, failed: Bool? = nil)
    /// A piece of a file: a photo or scan from the phone (it goes with the chat line `part.chat`), or a file the Mac
    /// sends back because the phone asked for it. Older apps do not know it and drop the frame.
    case file(FilePart)
    /// The phone asks for a file an answer named: `line` is the answer, `name` one of its `files`. The Mac sends it as
    /// `file` pieces, only from the squad's folders, or answers with a receipt for `op` (failed: not sent).
    case fetchFile(line: UUID, name: String, op: UUID)
}

extension LinkMessage {
    /// The phone's hello: the one message written into a direct connection before the Mac has proved itself.
    var introduces: Bool { if case .hello = self { return true }; return false }

    /// The request id of an operation that must run once (a routine started or saved from the phone).
    public var operation: UUID? {
        switch self {
        case .startRoutine(_, let op): return op
        case .saveRoutine(_, _, _, _, _, _, let op): return op
        case .fetchFile(_, _, let op): return op
        default: return nil
        }
    }
}

extension Pairing {
    /// Who the pairing is with, including its code: the Mac's id alone can stay the same while a new code is shown, and
    /// a new code is a new pairing (a conversation, a queue and the widget belong to exactly one of them). The secret
    /// agreed on after the code (finding B23) keeps the pairing's identity: it is the same pairing, better locked.
    public var identity: String { mac.uuidString + "/" + (origin ?? tag) }
}

/// What a routine's schedule says, worded on each side in its own language (`t` picks English or German), in the
/// same words as the Mac's routine summary: "daily at 08:00", "Mon–Fri at 08:00", "Tue, Wed, Sun at 07:30".
public enum RoutineWording {
    public static func summary(hour: Int, minute: Int, days: [Int], _ t: (String, String) -> String) -> String {
        let time = String(format: "%02d:%02d", hour, minute)
        let picked = Array(Set(days.filter { (1...7).contains($0) })).sorted()
        let short = t("Mon Tue Wed Thu Fri Sat Sun", "Mo Di Mi Do Fr Sa So").split(separator: " ").map(String.init)
        let rhythm = picked.isEmpty || picked.count == 7 ? t("daily", "täglich")
            : picked == [1, 2, 3, 4, 5] ? t("Mon–Fri", "Mo–Fr")
            : picked.map { short[$0 - 1] }.joined(separator: ", ")
        return rhythm + t(" at ", " um ") + time
    }

    /// The whole name of a weekday (1 = Monday), for VoiceOver.
    public static func dayName(_ day: Int, _ t: (String, String) -> String) -> String {
        let names = t("Monday Tuesday Wednesday Thursday Friday Saturday Sunday", "Montag Dienstag Mittwoch Donnerstag Freitag Samstag Sonntag")
            .split(separator: " ").map(String.init)
        return (1...7).contains(day) ? names[day - 1] : ""
    }
}

/// A message as it is sealed: with an id against duplicates and replays, and the time it was written.
public struct Frame: Codable, Equatable, Sendable {
    public let id: UUID
    public let from: LinkSide
    public let sent: Date
    public let message: LinkMessage
    /// The order in which one side sealed its frames (per link, counting up): two frames written in the same
    /// millisecond still have an order. Nil from older apps.
    public let seq: Int?
    public init(id: UUID = UUID(), from: LinkSide, sent: Date = Date(), message: LinkMessage, seq: Int? = nil) {
        self.id = id; self.from = from; self.sent = sent.millisecond; self.message = message; self.seq = seq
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
