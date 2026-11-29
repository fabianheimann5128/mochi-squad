import Foundation

/// A saved chat of a client (from history.py list).
struct ChatEntry: Decodable, Identifiable, Hashable {
    let id, path, provider, title: String
    let modified: Double
    var providerKind: Provider { Provider(rawValue: provider) ?? .claude }
}

struct ChatLine: Decodable, Identifiable, Equatable {
    let id: Int
    let role, text, timestamp: String
}

struct ChatPage: Decodable {
    let messages: [ChatLine]
    let position: Int
    let older: Bool
    let usage: Usage
    /// What the agent did, in order; a "turn" opens the steps after a message of the user (history.py read).
    var steps: [WorkStep]?
}

/// One step of an agent between a message and its answer: a tool it used or a thought it noted. history.py hands over
/// only a kind and a short detail with secrets hidden; the wording is made here, in the user's language.
struct WorkStep: Decodable, Identifiable, Equatable {
    let id, kind, tool, detail: String

    var isTurn: Bool { kind == "turn" }
    var isThought: Bool { kind == "thought" }

    var label: String {
        let d = detail
        func with(_ english: String, _ german: String) -> String { d.isEmpty ? t(english, german) : t(english + ": " + d, german + ": " + d) }
        switch tool {
        case "read": return d.isEmpty ? t("reads a file", "liest eine Datei") : t("reads \(d)", "liest \(d)")
        case "write": return d.isEmpty ? t("writes a file", "schreibt eine Datei") : t("writes \(d)", "schreibt \(d)")
        case "edit": return d.isEmpty ? t("edits a file", "bearbeitet eine Datei") : t("edits \(d)", "bearbeitet \(d)")
        // The client describes its commands in a short sentence; that sentence says more than "runs a command".
        case "run": return d.isEmpty ? t("runs a command", "führt einen Befehl aus") : d
        case "search": return with("searches the files", "sucht in den Dateien")
        case "files": return with("looks through the files", "sieht Dateien durch")
        case "web": return with("searches the web", "sucht im Web")
        case "open": return with("opens a web page", "öffnet Webseite")
        case "delegate": return with("hands a part to a helper", "gibt einen Teil an einen Helfer")
        case "plan": return t("plans the next steps", "plant die nächsten Schritte")
        case "skill": return with("uses a skill", "nutzt einen Skill")
        case "image": return with("looks at an image", "sieht sich ein Bild an")
        case "thought": return d
        default: return with("uses a tool", "nutzt ein Werkzeug")
        }
    }

    var symbol: String {
        switch tool {
        case "read": return "doc.text"
        case "write", "edit": return "pencil"
        case "run": return "terminal"
        case "search", "files": return "magnifyingglass"
        case "web", "open": return "globe"
        case "delegate": return "person.2"
        case "plan": return "checklist"
        case "skill": return "book"
        case "image": return "photo"
        case "thought": return "sparkle"
        default: return "wrench.and.screwdriver"
        }
    }
}

/// The steps of one round: from a message of the user (its chat line's id) until the next.
struct WorkTurn: Equatable {
    /// The id of the user's chat line that opened it; empty when the reading began in the middle of a round.
    let id: String
    /// A squad chat or messenger round: its answer is in the squad chat, not in this chat.
    let team: Bool
    var steps: [WorkStep]

    /// Steps per round are capped: a long job keeps its latest ones.
    static let stepLimit = 300

    /// Adds steps read from a history to the rounds known so far. Steps before any "turn" continue the last round.
    static func add(_ steps: [WorkStep], to turns: [WorkTurn], keep: Int = 80) -> [WorkTurn] {
        var turns = turns
        for step in steps {
            if step.isTurn {
                turns.append(WorkTurn(id: step.id, team: RelayedMessage.isTeam(step.detail), steps: []))
                continue
            }
            if turns.isEmpty { turns.append(WorkTurn(id: "", team: false, steps: [])) }
            // A step read twice (the same position) counts once.
            guard !turns[turns.count - 1].steps.contains(where: { $0.id == step.id }) else { continue }
            turns[turns.count - 1].steps.append(step)
            if turns[turns.count - 1].steps.count > stepLimit { turns[turns.count - 1].steps.removeFirst() }
        }
        return Array(turns.suffix(keep))
    }

    /// For finished rounds: the id of the bubble each round's steps go under, the last answer bubble of the round.
    static func placement(_ turns: [WorkTurn], bubbles: [Bubble]) -> [String: WorkTurn] {
        let byTurn = Dictionary(turns.filter { !$0.team && !$0.steps.isEmpty }.map { ($0.id, $0) }, uniquingKeysWith: { _, b in b })
        var last = [String: String](), current = ""
        for bubble in bubbles {
            if bubble.kind == .user { current = String(bubble.id.split(separator: ".").first ?? ""); continue }
            last[current] = bubble.id
        }
        var result = [String: WorkTurn]()
        for (turn, bubble) in last { if let round = byTurn[turn] { result[bubble] = round } }
        return result
    }
}

/// Usage data of a session (from the status line or the history).
struct Usage: Decodable, Equatable {
    var model: String?
    var historyPath: String?
    var used, limit, cached, output, cacheWrite, fresh, skills, tools: Int?
    /// Tokens the session started with: instructions, tools, skills and the first exchange.
    var base: Int?
    /// Codex counts the last answer in `used`; Claude reports it separately (`output`), it joins the context next turn.
    var answerInside: Bool?
    var percent, five, week: Double?

    /// The context window split by what fills it; parts in tokens, in drawing order. Empty without numbers.
    var parts: [(kind: ContextPart, tokens: Int)] {
        // Numbers beyond any real context window are ignored rather than added up (they could overflow).
        let ceiling = 1 << 40
        guard let used, used > 0, used <= ceiling else { return [] }
        let output = self.output.map { min(max(0, $0), ceiling) }
        let window = self.limit.map { min(max(0, $0), ceiling) }
        let start = min(max(0, base ?? 0), used)
        if answerInside == true {
            // The answer is part of what the context holds.
            let answer = min(max(0, output ?? 0), used - start)
            let limit = max(window ?? used, used)
            return [(.base, start), (.conversation, used - start - answer), (.answer, answer), (.free, limit - used)].filter { $0.tokens > 0 }
        }
        // The answer comes on top of what was read; without a known window size there is no "free" part.
        let answer = max(0, output ?? 0)
        let filled = used + answer
        let limit = max(window ?? filled, filled)
        return [(.base, start), (.conversation, used - start), (.answer, answer), (.free, limit - filled)].filter { $0.tokens > 0 }
    }
}

enum ContextPart: CaseIterable {
    case base, conversation, answer, free
    var title: String {
        switch self {
        case .base: return t("Basics (instructions, skills)", "Grundwissen (Anweisungen, Skills)")
        case .conversation: return t("Chat so far", "Bisheriger Chat")
        case .answer: return t("Last answer", "Letzte Antwort")
        case .free: return t("Still free", "Noch frei")
        }
    }
}

/// Event from history.py activity: what an agent did last.
struct ActivityEvent: Decodable, Identifiable, Equatable {
    let id, stamp, text: String
    let file: String?
}

/// List of a project's saved chats. Separate from the open history so the sidebar does not redraw with every new line.
@MainActor final class ChatIndex: ObservableObject {
    @Published private(set) var entries = [ChatEntry]()

    func refresh(_ project: URL) async {
        let rows = (try? await PythonTool.run("history", ["list", project.path], as: [ChatEntry].self)) ?? []
        if rows != entries { entries = rows }
    }
}

/// History of the open chat. New lines are read incrementally and prepared as bubbles once.
@MainActor final class TranscriptStore: ObservableObject {
    @Published private(set) var bubbles = [Bubble]()
    @Published private(set) var lineCount = 0
    @Published private(set) var lastLine: ChatLine?
    @Published private(set) var older = false
    @Published private(set) var usage = Usage()
    @Published private(set) var issue: String?
    @Published private(set) var loading = false
    /// The latest rounds of steps (see WorkTurn); the last one is the round running now.
    @Published private(set) var turns = [WorkTurn]()
    /// Steps of finished rounds, by the id of the answer bubble they belong under.
    @Published private(set) var stepsAfter = [String: WorkTurn]()

    private var lines = [ChatLine]()
    /// The agent's own conversation shows no team chat: a round that began with a team chat or messenger message
    /// (and the agent's answer to it) stays in the team chat. True while the last line read belongs to such a round.
    private var inTeamRound = false
    /// The last line the chat shows, for appending bubbles.
    private var lastShown: ChatLine?
    private var position = 0
    private var file: String?
    private var generation = UUID()
    private var limit = 40
    private var busy = false

    func reset() {
        generation = UUID(); file = nil; position = 0; lines = []; bubbles = []; lineCount = 0; lastLine = nil
        inTeamRound = false; lastShown = nil; turns = []; stepsAfter = [:]; again = false
        older = false; usage = Usage(); issue = nil; limit = 40; busy = false; loading = false
    }

    /// A load was asked for while one ran: it runs again right after, so a change seen meanwhile is not left for the
    /// next regular look.
    private var again = false

    /// Loads new lines from `path`. `earlier` are older histories of the same agent that appear before it.
    func load(_ path: String, provider: Provider, earlier: [String] = [], more: Bool = false) async {
        if file == path, busy { again = true; return }
        await loadOnce(path, provider: provider, earlier: earlier, more: more)
        while again, file == path, !busy {
            again = false
            await loadOnce(path, provider: provider, earlier: earlier)
        }
    }

    private func loadOnce(_ path: String, provider: Provider, earlier: [String] = [], more: Bool = false) async {
        if file != path { reset(); file = path }
        guard !busy else { return }
        if more { limit += 60; position = 0 }
        guard let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? NSNumber)?.intValue,
              size != position else { return }
        if size < position { position = 0 }
        let initial = position == 0, token = generation
        busy = true; loading = initial
        defer { if generation == token { busy = false; loading = false } }
        do {
            let page = try await PythonTool.run("history", ["read", path, provider.rawValue, String(position), String(initial ? limit : 4000)],
                                                as: ChatPage.self)
            guard generation == token else { return }
            if initial {
                var all = page.messages, more = page.older
                if !earlier.isEmpty,
                   let before = try? await PythonTool.run("history", ["thread", String(limit)] + earlier, as: ChatPage.self) {
                    guard generation == token else { return }
                    all = Self.merge(before.messages, all)
                    more = more || before.older
                }
                lines = all; older = more
            } else {
                lines.append(contentsOf: page.messages)
            }
            position = page.position
            if page.usage.used != nil {
                // A read that continues where the last one stopped knows nothing about the session's start: keep it.
                // The base belongs to the session's start and does not change once known.
                var fresh = page.usage
                if !initial, let known = usage.base { fresh.base = known } else if fresh.base == nil { fresh.base = usage.base }
                usage = fresh
            } else if let model = page.usage.model { usage.model = model }
            // When appending, prepare only the new lines; finished bubbles stay untouched.
            if initial {
                // A page that starts in the middle of a round does not tell whose round it is: its answers wait, also
                // those appended later, until the next message of the user or "earlier messages" brings the question.
                let own = Self.personal(lines, inTeamRound: Self.startsUnknown(lines, older: older))
                inTeamRound = own.inTeamRound; lastShown = own.shown.last
                bubbles = Bubble.make(from: own.shown)
            } else {
                let own = Self.personal(page.messages, inTeamRound: inTeamRound)
                bubbles += Bubble.make(from: own.shown, after: lastShown)
                inTeamRound = own.inTeamRound; lastShown = own.shown.last ?? lastShown
            }
            let rounds = WorkTurn.add(page.steps ?? [], to: initial ? [] : turns)
            if rounds != turns { turns = rounds }
            let placed = WorkTurn.placement(rounds, bubbles: bubbles)
            if placed != stepsAfter { stepsAfter = placed }
            lineCount = lines.count
            lastLine = lines.last
            issue = nil
        } catch {
            if generation == token { issue = t("The history could not be loaded.", "Der Verlauf konnte nicht geladen werden.") }
        }
    }

    /// The user's own message is in the history, written at or after `since` (a little leeway for the clocks).
    func shows(_ text: String, since: Date) -> Bool {
        for line in lines.reversed() {
            if let stamp = Timestamp.date(line.timestamp), stamp < since.addingTimeInterval(-5) { return false }
            if line.role == "user", ChatOutbox.matches(text, line.text) { return true }
        }
        return false
    }

    /// The lines of the agent's own conversation: a team chat or messenger message and everything the agent says
    /// until the next message of the user belong to the team chat and are left out here.
    /// The lines from the first message of the user on.
    nonisolated static func fromFirstQuestion(_ lines: [ChatLine]) -> [ChatLine] {
        guard let first = lines.firstIndex(where: { $0.role == "user" }) else { return [] }
        return Array(lines[first...])
    }

    /// Whose round the first lines belong to is unknown when earlier lines exist and the page does not open with the
    /// user's message: until a message of the user shows, its answers are held back like those of a squad round.
    nonisolated static func startsUnknown(_ lines: [ChatLine], older: Bool) -> Bool { older && lines.first?.role != "user" }

    nonisolated static func personal(_ lines: [ChatLine], inTeamRound start: Bool) -> (shown: [ChatLine], inTeamRound: Bool) {
        var team = start, shown = [ChatLine]()
        for line in lines {
            if line.role == "user" {
                team = RelayedMessage.isTeam(line.text)
                // A cue of the app: its answer stays, the cue itself is not the user's message.
                if line.text.hasPrefix(RelayedMessage.appPrefix) { continue }
            }
            if !team { shown.append(line) }
        }
        return (shown, team)
    }

    /// Continuations contain copies of the old history: same role, time and text count only once.
    static func merge(_ before: [ChatLine], _ current: [ChatLine]) -> [ChatLine] {
        func key(_ line: ChatLine) -> String { line.role + "|" + line.timestamp + "|" + String(line.text.prefix(200)) }
        let known = Set(current.map(key))
        let merged = before.filter { !known.contains(key($0)) } + current
        return merged.enumerated().sorted { a, b in
            let left = a.element.timestamp.count > 8 ? a.element.timestamp : "~"
            let right = b.element.timestamp.count > 8 ? b.element.timestamp : "~"
            return left == right ? a.offset < b.offset : left < right
        }.map(\.element)
    }
}
