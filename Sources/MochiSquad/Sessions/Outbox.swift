import Foundation

/// Messages the user typed into an agent's chat while a session runs, from the moment of sending until the client's
/// own history holds them.
///
/// Both clients take typed input while they work and queue it, but write it into their history only when the turn
/// picks it up: Claude Code at its next step, Codex after the turn. Until then the chat had nothing to show, and a
/// message seemed to vanish for a minute. Here it stays visible with its state, and it never disappears unseen:
/// it leaves only once the history shows it, or, delivered, after its session is gone.
///
/// The user's own direct messages are not held back while the agent works (SessionManager.shouldHold is for relayed
/// squad and agent messages, whose answer would otherwise be mixed into the running turn). They wait only while the
/// input line is not free: during the start, while a question of the client is on screen, or while a paste is still
/// waiting for its Return. Sending "now" in those moments would answer the question, so there is no such button.
@MainActor final class ChatOutbox: ObservableObject {
    enum State: Equatable {
        /// The input line is not free yet; the app tries again by itself.
        case waiting
        /// In the session's input; the client takes it up at its next step.
        case delivered
        /// The session ended before the message could go in.
        case failed
    }

    struct Entry: Identifiable, Equatable {
        let id: UUID
        let agent: UUID
        let text: String
        let sent: Date
        var state: State
        var delivered: Date?
    }

    @Published private(set) var entries = [Entry]()

    /// How long a delivered message is kept after its session ended without the history showing it.
    nonisolated static let afterEnd: TimeInterval = 60

    func entries(for agent: UUID) -> [Entry] { entries.filter { $0.agent == agent } }

    /// Puts a message in and tries to hand it over at once. `deliver` returns true when the session took it, false when
    /// the input is not free yet, nil when no session runs that could take it.
    @discardableResult
    func add(_ text: String, agent: UUID, now: Date = Date(), deliver: (Entry) -> Bool?) -> Entry {
        let entry = Entry(id: UUID(), agent: agent, text: text, sent: now, state: .waiting)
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
            switch deliver(entry) {
            case true?: entries[index].state = .delivered; entries[index].delivered = now
            case false?: blocked.insert(entry.agent)
            case nil: entries[index].state = .failed; blocked.insert(entry.agent)
            }
        }
    }

    /// Takes out what the client's history now shows. `shown` tells whether a message is in the history (written after
    /// it was sent); `running` whether the agent still has a running session.
    func settle(agent: UUID, now: Date = Date(), running: Bool, shown: (Entry) -> Bool) {
        entries.removeAll { entry in
            guard entry.agent == agent else { return false }
            if entry.state == .delivered, shown(entry) { return true }
            // Delivered into a session that has ended meanwhile: the history is final, nothing more will come.
            if entry.state == .delivered, !running, let at = entry.delivered, now.timeIntervalSince(at) > Self.afterEnd { return true }
            return false
        }
        // A message still waiting when its session ended cannot go in any more; it stays, marked, to be sent again.
        if !running {
            for index in entries.indices where entries[index].agent == agent && entries[index].state == .waiting {
                entries[index].state = .failed
            }
        }
    }

    func remove(_ id: UUID) { entries.removeAll { $0.id == id } }

    /// Same message in the history as in the outbox: compared without spacing, control characters and the word joiner
    /// (the client may rewrap a paste; RelayedMessage.neutral adds the joiner). Equal, or for long messages a long
    /// common start, so a message the client shortened in its history still counts.
    nonisolated static func matches(_ sent: String, _ history: String) -> Bool {
        func flat(_ text: String) -> String {
            let skip = CharacterSet.whitespacesAndNewlines.union(.controlCharacters).union(CharacterSet(charactersIn: "\u{2060}"))
            return String(String.UnicodeScalarView(text.unicodeScalars.filter { !skip.contains($0) }))
        }
        let a = flat(sent), b = flat(history)
        guard !a.isEmpty, !b.isEmpty else { return false }
        if a == b { return true }
        let common = min(a.count, b.count, 400)
        return common >= 120 && a.prefix(common) == b.prefix(common)
    }
}
