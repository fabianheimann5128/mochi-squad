import Foundation
import MochiLink

/// One line in a project's team chat.
struct TeamLine: Codable, Identifiable, Equatable {
    enum Kind: String, Codable { case user, agent, notice }
    var id = UUID()
    let kind: Kind
    /// Name of the agent at the time of writing; empty for the user and for notices.
    var from = ""
    /// The agent itself. Names can change or be reused, so who may see a line is decided by this id.
    var agent: UUID?
    let text: String
    var date = Date()
    /// Where a user line came from when not typed in the app ("Telegram", "WhatsApp").
    var via: String?
    /// For a notice of the app: what it says as a key with values, so the iPhone words it in its own language.
    var word: NoticeWord?
}

/// Team chat per project as JSON lines in the app folder, separate from the clients' histories.
@MainActor final class TeamLog: ObservableObject {
    @Published private(set) var lines = [TeamLine]()
    /// The file holds lines before the first one shown ("Load earlier messages").
    @Published private(set) var hasEarlier = false
    private(set) var project = ""
    /// Lines shown when a squad chat opens; each "Load earlier messages" adds as many.
    static let page = 400
    private var shown = TeamLog.page
    /// Called for every appended line (messengers forward answers from here).
    var onAppend: ((TeamLine, String) -> Void)?
    private let folder: URL
    /// Only the end of a long log is read: enough for the lines that are shown.
    private static let tailBytes = 2 * 1024 * 1024

    init(folder: URL = AppPaths.folder("team")) { self.folder = folder }

    private func file(_ project: String) -> URL {
        folder.appendingPathComponent(String(MochiLook.stableHash(project), radix: 16) + ".jsonl")
    }

    func open(_ project: String) {
        self.project = project
        shown = Self.page
        read()
    }

    /// Shows the next page of earlier lines of the open squad chat.
    func loadEarlier() {
        guard hasEarlier else { return }
        shown += Self.page
        read()
    }

    private func read() {
        let (raw, more) = Self.lastLines(of: file(project), count: shown)
        lines = raw.compactMap { try? JSONFile.decoder.decode(TeamLine.self, from: Data($0)) }
        hasEarlier = more
    }

    /// The last `count` lines of a file, read backwards in pieces (a long log is never read whole for one page), and
    /// whether earlier lines are left.
    static func lastLines(of url: URL, count: Int, chunk: Int = 256 * 1024) -> (lines: [Data.SubSequence], more: Bool) {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return ([], false) }
        defer { try? handle.close() }
        var end = (try? handle.seekToEnd()) ?? 0
        var data = Data()
        while end > 0 {
            let start = end > UInt64(chunk) ? end - UInt64(chunk) : 0
            try? handle.seek(toOffset: start)
            data = ((try? handle.read(upToCount: Int(end - start))) ?? Data()) + data
            end = start
            // One more line than wanted: the first piece may begin inside a line.
            if data.reduce(0, { $1 == 10 ? $0 + 1 : $0 }) > count + 1 { break }
        }
        var all = data.split(separator: 10)
        // A read that starts mid-file begins inside a line; drop that fragment.
        if end > 0, !all.isEmpty { all.removeFirst() }
        return (Array(all.suffix(count)), all.count > count || end > 0)
    }

    private static func tail(of url: URL) -> Data {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return Data() }
        defer { try? handle.close() }
        let size = (try? handle.seekToEnd()) ?? 0
        let start = size > UInt64(tailBytes) ? size - UInt64(tailBytes) : 0
        try? handle.seek(toOffset: start)
        var data = (try? handle.readToEnd()) ?? Data()
        // A read that starts mid-file begins inside a line; drop that fragment.
        if start > 0, let cut = data.firstIndex(of: 10) { data = data[data.index(after: cut)...] }
        return data
    }

    /// The latest lines of any project's team chat, read from its file.
    func recent(project: String, count: Int = 60) -> [TeamLine] {
        if project == self.project { return Array(lines.suffix(count)) }
        return Self.tail(of: file(project)).split(separator: 10).suffix(count).compactMap { try? JSONFile.decoder.decode(TeamLine.self, from: Data($0)) }
    }

    func append(_ line: TeamLine, project: String) {
        if project == self.project { lines.append(line) }
        onAppend?(line, project)
        guard var data = try? JSONEncoder.compactISO.encode(line) else { return }
        data.append(10)
        let url = file(project)
        SaveGuard.save(t("squad chat", "Squad-Chat")) {
            if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                try handle.seekToEnd()
                try handle.write(contentsOf: data)
            } else {
                try JSONFile.write(data, to: url)
            }
        }
    }

    func notice(_ text: String, project: String) { append(TeamLine(kind: .notice, text: text), project: project) }

    /// A notice the iPhone words itself (see NoticeWording); the squad chat shows it in the Mac's language.
    func notice(_ word: NoticeWord, project: String) {
        append(TeamLine(kind: .notice, text: NoticeWording.text(word, t) ?? "", word: word), project: project)
    }

    /// The latest lines as context for an agent that is brought in (only for the open project in memory).
    /// `voices` are the agents whose lines the recipient may see; the user's lines always belong.
    /// Lines from before agent ids were stored fall back to the name, but only for an agent that still carries it.
    func context(project: String, owner: String, voices: [Agent], count: Int = 8) -> String {
        guard project == self.project else { return "" }
        let ids = Set(voices.map(\.id)), names = Set(voices.map(\.name))
        let recent = lines.filter { line in
            line.kind == .user || (line.kind == .agent && (line.agent.map(ids.contains) ?? names.contains(line.from)))
        }.suffix(count)
        guard !recent.isEmpty else { return "" }
        return RelayedMessage.teamContext + "\n" + recent.map {
            "- " + ($0.kind == .user ? owner : $0.from) + ": " + String($0.text.replacingOccurrences(of: "\n", with: " ").prefix(280))
        }.joined(separator: "\n")
    }
}

extension JSONEncoder {
    static let compactISO: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
}
