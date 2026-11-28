import Foundation

/// Where the phone's own messages stand on their way to the Mac. Kept apart from the views so the rules can be
/// tested: a receipt of the Mac always wins over an earlier failure, every unconfirmed message follows the same age
/// rule, and what is confirmed does not stay on the phone for ever.
public struct Outbox: Codable, Equatable, Sendable {
    /// Written here and not yet in the Mac's history.
    public var pending = Set<UUID>()
    /// The last attempt to send found no way to the Mac.
    public var unsent = Set<UUID>()
    /// The Mac's receipts: it has the message, the coordinator took it up, or it was not passed on.
    public var deliveredAt = [UUID: Date]()
    public var readAt = [UUID: Date]()
    public var refused = Set<UUID>()

    public init(pending: Set<UUID> = [], unsent: Set<UUID> = [], deliveredAt: [UUID: Date] = [:], readAt: [UUID: Date] = [:],
                refused: Set<UUID> = []) {
        self.pending = pending; self.unsent = unsent; self.deliveredAt = deliveredAt; self.readAt = readAt; self.refused = refused
    }

    /// Under the user's own messages, like in a messenger.
    public enum State: Equatable, Sendable {
        case sending
        /// No way to the Mac, or no word from it for too long: "try again" or "discard".
        case failed
        /// The Mac has it but did not pass it on (another squad by now).
        case refused
        case delivered(Date?)
        case read(Date?)
    }

    /// After this long without a receipt a message is no longer sent again by itself, and says so.
    public static let resendWindow: TimeInterval = 30 * 60
    /// Unconfirmed messages are kept at most this long (the Mac refuses older frames anyway).
    public static let keep: TimeInterval = 7 * 86_400
    /// Lines of the conversation kept on the phone.
    public static let keptLines = 300

    public func confirmed(_ id: UUID) -> Bool { readAt[id] != nil || deliveredAt[id] != nil || refused.contains(id) }

    public func state(of line: ChatLine, now: Date = Date()) -> State {
        // The Mac's word first: a late receipt overrules an earlier failed attempt.
        if refused.contains(line.id) { return .refused }
        if let read = readAt[line.id] { return .read(read) }
        if let delivered = deliveredAt[line.id] { return .delivered(delivered) }
        if unsent.contains(line.id) { return .failed }
        guard pending.contains(line.id) else { return .delivered(nil) }
        return now.timeIntervalSince(line.time) > Self.resendWindow ? .failed : .sending
    }

    /// The result of one attempt to send. A receipt that arrived meanwhile is not taken back by a failed attempt.
    public mutating func sent(_ id: UUID, ok: Bool) {
        guard !confirmed(id) else { unsent.remove(id); return }
        if ok { unsent.remove(id) } else { unsent.insert(id) }
    }

    /// A receipt of the Mac, with the time it wrote it. Only for the phone's own messages (the caller checks).
    public mutating func receipt(_ id: UUID, read: Bool, refused isRefused: Bool = false, at time: Date) {
        unsent.remove(id)
        if isRefused { refused.insert(id); return }
        if read { readAt[id] = readAt[id] ?? time }
        deliveredAt[id] = deliveredAt[id] ?? time
    }

    /// The Mac's history holds these lines: delivered, whether or not its receipt came through.
    public mutating func inHistory(_ ids: [UUID], now: Date = Date()) {
        for id in ids where pending.contains(id) { deliveredAt[id] = deliveredAt[id] ?? now }
        pending.subtract(ids)
        unsent.formIntersection(pending)
    }

    /// What to send again on a new connection: every own message that is not confirmed and still young enough. A
    /// message that went out but got no receipt goes again only to a Mac that remembers what it has (`inbox`);
    /// an older one would take a routine keyword twice.
    public func toResend(_ lines: [ChatLine], now: Date = Date(), inbox: Bool) -> [ChatLine] {
        lines.filter { line in
            guard line.kind == .user, pending.contains(line.id), !confirmed(line.id),
                  now.timeIntervalSince(line.time) <= Self.resendWindow else { return false }
            return unsent.contains(line.id) || inbox
        }
    }

    /// The user throws away a message that never arrived.
    public mutating func discard(_ id: UUID) {
        pending.remove(id); unsent.remove(id); refused.remove(id); deliveredAt[id] = nil; readAt[id] = nil
    }

    /// The lines worth keeping on the phone: the latest ones, and own messages still on their way (not for ever).
    public func kept(_ lines: [ChatLine], now: Date = Date()) -> [ChatLine] {
        let recent = Set(lines.suffix(Self.keptLines).map(\.id))
        return lines.filter { line in
            recent.contains(line.id) || (pending.contains(line.id) && !confirmed(line.id) && now.timeIntervalSince(line.time) < Self.keep)
        }
    }

    /// Forgets everything about lines that are no longer kept.
    public mutating func prune(to lines: [ChatLine]) {
        let ids = Set(lines.map(\.id))
        pending.formIntersection(ids); unsent.formIntersection(ids); refused.formIntersection(ids)
        deliveredAt = deliveredAt.filter { ids.contains($0.key) }
        readAt = readAt.filter { ids.contains($0.key) }
    }

    /// Whether the chat shows "… is thinking": for the user's own last message only once the Mac confirmed it, and
    /// for the coordinator's general work only while that report is fresh.
    public func thinking(lines: [ChatLine], questionsWait: Bool, coordinatorWorking: Bool, heard: Date?, now: Date = Date()) -> Bool {
        guard !questionsWait else { return false }
        if let last = lines.last(where: { $0.kind != .notice }), last.kind == .user {
            switch state(of: last, now: now) {
            case .delivered(let at), .read(let at):
                // Delivered and recent: an answer is on its way, even before the Mac reports the coordinator as working.
                if at != nil || !pending.contains(last.id), now.timeIntervalSince(last.time) < 300 { return true }
            case .sending, .failed, .refused:
                return false
            }
        }
        return coordinatorWorking && heard.map { now.timeIntervalSince($0) < Self.freshReport } == true
    }

    /// How long the Mac's word that someone is working counts.
    public static let freshReport: TimeInterval = 10 * 60
}

/// Frames may come late (iCloud after the direct way): a list that replaces the whole state (history, team,
/// questions) counts only if it is not older than the one shown. The time is the Mac's, written into each frame.
public struct Freshness: Codable, Equatable, Sendable {
    public var latest = [String: Date]()
    public init() {}

    /// True if a frame of this kind written at `sent` is the newest so far (it is then noted).
    public mutating func accept(_ kind: String, sent: Date) -> Bool {
        if let newest = latest[kind], sent < newest { return false }
        latest[kind] = sent
        return true
    }

    /// The last contact with the Mac: the time it wrote the frame, never later than now and never going back.
    public static func heard(_ previous: Date?, frame sent: Date, now: Date = Date()) -> Date {
        max(previous ?? .distantPast, min(sent, now))
    }
}

/// When the Live Activity is renewed, and when it counts as old: measured from the last real contact with the Mac.
public enum LiveTiming {
    public static let staleAfter: TimeInterval = 30 * 60
    public static let renewAfter: TimeInterval = 10 * 60

    /// The system greys the activity out at this time.
    public static func staleDate(heard: Date?, now: Date = Date()) -> Date {
        (heard ?? now).addingTimeInterval(staleAfter)
    }

    /// An update is pushed when the content changed, or now and then so the stale date moves on with the contact.
    public static func push(changed: Bool, pushed: Date, now: Date = Date()) -> Bool {
        changed || now.timeIntervalSince(pushed) > renewAfter
    }

    /// A new activity starts only from a fresh report: yesterday's state on the lock screen would mislead.
    public static func mayStart(heard: Date?, now: Date = Date()) -> Bool {
        heard.map { now.timeIntervalSince($0) < staleAfter } == true
    }
}
