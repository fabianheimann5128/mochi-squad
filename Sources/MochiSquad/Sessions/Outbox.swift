import Foundation

/// Messages the user typed into an agent's chat while a session runs, from the moment of sending until the client's
/// own history holds them.
///
/// Both clients take typed input while they work and queue it, but write it into their history only when the turn
/// picks it up: Claude Code at its next step, Codex after the turn. Until then the chat had nothing to show, and a
/// message seemed to vanish for a minute. Here it stays visible with its state, and it never disappears unseen:
/// it leaves only once the history shows it or the user removes it.
///
/// The user's own direct messages are not held back while the agent works (SessionManager.shouldHold is for relayed
/// squad and agent messages, whose answer would otherwise be mixed into the running turn). They wait only while the
/// input line is not free: during the start, while a question of the client is on screen, or while a paste is still
/// waiting for its Return. Sending "now" in those moments would answer the question, so there is no such button.
///
/// Every message is bound to the session, project and plan it was typed for. If the agent has another session by the
/// time the input is free (it was restarted, switched plan or squad), the message is not delivered there but marked,
/// with "Send again". Open messages are kept in a private file, so quitting the app does not lose them.
@MainActor final class ChatOutbox: ObservableObject {
    enum State: String, Codable, Equatable {
        /// The input line is not free yet; the app tries again by itself.
        case waiting
        /// Pasted into the session's input; its Return is still to come.
        case typed
        /// In the session's input and submitted; the client takes it up at its next step.
        case delivered
        /// Not delivered (see `Reason`); "Send again" is offered.
        case failed
        /// Submitted, but the session ended before its history showed the message: it may or may not have arrived.
        case unconfirmed
    }

    enum Reason: String, Codable, Equatable {
        /// The session ended before the message could go in.
        case ended
        /// The agent now runs another session (restarted, other plan or squad): the message was not handed over there.
        case otherSession
        /// The app was quit before the message went in.
        case quit
    }

    /// Where a message was meant to go: the session on screen when it was sent, its project and the plan it used.
    struct Target: Codable, Equatable {
        let session: UUID
        let project: String
        let account: String?
        let provider: String
    }

    struct Entry: Identifiable, Equatable, Codable {
        let id: UUID
        let agent: UUID
        let text: String
        let sent: Date
        var state: State
        var delivered: Date?
        var target: Target?
        var reason: Reason?
    }

    @Published private(set) var entries = [Entry]() {
        didSet { if entries != oldValue { save() } }
    }

    /// History lines (per agent, by their number) that already confirmed a message, and when: the next look must not
    /// take the same line for a second, still unconfirmed message. Kept for `receiptWindow`, longer than a history
    /// line can confirm a message sent before it.
    private var consumed = [UUID: [Int: Date]]()
    nonisolated static let receiptWindow: TimeInterval = 10 * 60

    /// How long a delivered message is kept after its session ended without the history showing it, before it is
    /// marked as unconfirmed (never dropped silently).
    nonisolated static let afterEnd: TimeInterval = 60
    /// Messages older than this are dropped from the saved list at launch.
    nonisolated static let keep: TimeInterval = 7 * 24 * 3600

    /// The private file the open messages live in; nil keeps them in memory only (tests).
    private let file: URL?
    /// With confirmation, a handed-over message counts as "typed" until the session reports its Return (`submitted`).
    private let confirms: Bool
    /// Tells whether a message's target is no longer the agent's live session; such a message is not delivered.
    var stale: ((Entry) -> Bool)?

    init(file: URL? = nil, confirms: Bool = false) {
        self.file = file
        self.confirms = confirms
        guard let file, let saved = JSONFile.load([Entry].self, from: file) else { return }
        // After a restart no session of before runs any more: nothing goes in on its own, everything is shown with its state.
        let now = Date()
        entries = saved.filter { now.timeIntervalSince($0.sent) < Self.keep }.map { entry in
            var entry = entry
            switch entry.state {
            case .waiting, .typed: entry.state = .failed; entry.reason = .quit
            case .delivered: entry.state = .unconfirmed
            case .failed, .unconfirmed: break
            }
            return entry
        }
    }

    private func save() {
        guard let file else { return }
        let open = entries
        SaveGuard.save(t("waiting messages", "wartenden Nachrichten")) { try JSONFile.save(open, to: file) }
    }

    func entries(for agent: UUID) -> [Entry] { entries.filter { $0.agent == agent } }

    /// Puts a message in and tries to hand it over at once. `deliver` returns true when the session took it, false when
    /// the input is not free yet, nil when no session runs that could take it. `target` binds it to a session.
    @discardableResult
    func add(_ text: String, agent: UUID, target: Target? = nil, now: Date = Date(), deliver: (Entry) -> Bool?) -> Entry {
        let entry = Entry(id: UUID(), agent: agent, text: text, sent: now, state: .waiting, target: target)
        entries.append(entry)
        pump(agent: agent, now: now, deliver: deliver)
        return entries.first { $0.id == entry.id } ?? entry
    }

    /// One attempt for each waiting message, oldest first. A later message of the same agent never overtakes an
    /// earlier one that still waits. `agent` limits the attempt to one agent's messages.
    func pump(agent: UUID? = nil, now: Date = Date(), deliver: (Entry) -> Bool?) {
        var blocked = Set<UUID>()
        for index in entries.indices where entries[index].state == .waiting && (agent == nil || entries[index].agent == agent) {
            let entry = entries[index]
            guard !blocked.contains(entry.agent) else { continue }
            if stale?(entry) == true {
                entries[index].state = .failed; entries[index].reason = .otherSession
                blocked.insert(entry.agent)
                continue
            }
            switch deliver(entry) {
            case true?: entries[index].state = confirms ? .typed : .delivered; entries[index].delivered = now
            case false?: blocked.insert(entry.agent)
            case nil: entries[index].state = .failed; entries[index].reason = .ended; blocked.insert(entry.agent)
            }
        }
    }

    /// The session reports whether the Return of a typed message went in.
    func submitted(_ id: UUID, _ ok: Bool, now: Date = Date()) {
        guard let index = entries.firstIndex(where: { $0.id == id }), entries[index].state == .typed else { return }
        if ok { entries[index].state = .delivered; entries[index].delivered = now }
        else { entries[index].state = .failed; entries[index].reason = .ended }
    }

    /// Takes out what the client's history now shows. `receipt` returns the history line that shows a message, if
    /// any, among the lines not yet taken by another message: one history line confirms one message only.
    /// `running` tells whether the agent still has a running session.
    func settle(agent: UUID, now: Date = Date(), running: Bool, receipt: (Entry, Set<Int>) -> Int?) {
        settle(agent: agent, now: now, running: running, remember: true, receipt: receipt)
    }

    /// `remember`: the line numbers are the history's own (stable), so a line that confirmed a message stays taken
    /// for the next looks too, not only within this one.
    private func settle(agent: UUID, now: Date, running: Bool, remember: Bool, receipt: (Entry, Set<Int>) -> Int?) {
        var used = (consumed[agent] ?? [:]).filter { now.timeIntervalSince($0.value) < Self.receiptWindow }
        var taken = remember ? Set(used.keys) : Set<Int>(), done = Set<UUID>()
        for entry in entries where entry.agent == agent && [.delivered, .typed, .unconfirmed].contains(entry.state) {
            if let line = receipt(entry, taken) {
                taken.insert(line); done.insert(entry.id)
                if remember { used[line] = now }
            }
        }
        if remember { consumed[agent] = used.isEmpty ? nil : used }
        entries.removeAll { done.contains($0.id) }
        for index in entries.indices where entries[index].agent == agent && !running {
            switch entries[index].state {
            // A message still waiting when its session ended cannot go in any more; it stays, marked, to be sent again.
            case .waiting, .typed: entries[index].state = .failed; entries[index].reason = .ended
            // Delivered into a session that has ended meanwhile, and the history never showed it: kept, with its text.
            case .delivered:
                if let at = entries[index].delivered, now.timeIntervalSince(at) > Self.afterEnd { entries[index].state = .unconfirmed }
            case .failed, .unconfirmed: break
            }
        }
    }

    /// For callers that only know whether a message shows: every message that shows takes a line of its own.
    func settle(agent: UUID, now: Date = Date(), running: Bool, shown: (Entry) -> Bool) {
        var next = 0
        settle(agent: agent, now: now, running: running, remember: false) { entry, _ in
            guard shown(entry) else { return nil }
            next -= 1
            return next
        }
    }

    func remove(_ id: UUID) { entries.removeAll { $0.id == id } }

    /// Same message in the history as in the outbox: compared without spacing, control characters and the word joiner
    /// (the client may rewrap a paste; RelayedMessage.neutral adds the joiner). Equal, or for long messages one is the
    /// start of the other (a client that shortened the message in its history), so two long messages with the same
    /// opening and different endings stay apart.
    nonisolated static func matches(_ sent: String, _ history: String) -> Bool {
        func flat(_ text: String) -> String {
            let skip = CharacterSet.whitespacesAndNewlines.union(.controlCharacters).union(CharacterSet(charactersIn: "\u{2060}…"))
            return String(String.UnicodeScalarView(text.unicodeScalars.filter { !skip.contains($0) }))
        }
        let a = flat(sent), b = flat(history)
        guard !a.isEmpty, !b.isEmpty else { return false }
        if a == b { return true }
        let shorter = a.count < b.count ? a : b, longer = a.count < b.count ? b : a
        return shorter.count >= 120 && longer.hasPrefix(shorter)
    }
}
