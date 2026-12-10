import Foundation

/// The memory as a vault: a folder of Markdown notes and subfolders, linked with [[wiki links]], each note with optional
/// properties at the top. The same plain format Obsidian reads, so both can open the folder side by side; the code is our
/// own (Obsidian itself is closed source).
///
/// Everything stays inside the root: paths are resolved without following links out of it, hidden folders (.obsidian,
/// .trash, .git) are left alone, and notes larger than `maxNote` are listed but not opened for editing.
enum VaultFile {
    static let maxNote = 512 * 1024
    /// More is not listed (a vault that large is not a memory any more).
    static let maxFiles = 5000

    /// A link as written: target note, optional heading, optional shown text; `embed` for ![[…]].
    struct Link: Equatable, Hashable, Sendable {
        var target: String
        var heading: String?
        var alias: String?
        var embed = false
    }

    nonisolated(unsafe) private static let linkPattern = try! NSRegularExpression(pattern: #"(!?)\[\[([^\[\]\n]+?)\]\]"#)

    /// Every [[link]] in a text, in order, without those inside code (`…` or fenced blocks).
    static func links(in text: String) -> [Link] {
        let plain = withoutCode(text)
        let range = NSRange(plain.startIndex..., in: plain)
        return linkPattern.matches(in: plain, range: range).compactMap { match in
            guard let inner = Range(match.range(at: 2), in: plain) else { return nil }
            var raw = String(plain[inner]), alias: String?
            if let bar = raw.firstIndex(of: "|") { alias = String(raw[raw.index(after: bar)...]).trimmingCharacters(in: .whitespaces); raw = String(raw[..<bar]) }
            var heading: String?
            if let hash = raw.firstIndex(of: "#") { heading = String(raw[raw.index(after: hash)...]).trimmingCharacters(in: .whitespaces); raw = String(raw[..<hash]) }
            let target = raw.trimmingCharacters(in: .whitespaces)
            guard !target.isEmpty || heading != nil else { return nil }
            let embed = Range(match.range(at: 1), in: plain).map { !plain[$0].isEmpty } ?? false
            return Link(target: target, heading: heading, alias: alias?.isEmpty == true ? nil : alias, embed: embed)
        }
    }

    /// The text with code spans and fenced code blocks blanked out. Same length in UTF-16 (what NSRange counts), so a
    /// position found in it fits the text too, even after an emoji in code.
    static func withoutCode(_ text: String) -> String {
        var out = "", fence = false
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") { fence.toggle(); out += String(repeating: " ", count: line.utf16.count) + "\n"; continue }
            if fence { out += String(repeating: " ", count: line.utf16.count) + "\n"; continue }
            var inCode = false
            for character in line {
                if character == "`" { inCode.toggle(); out.append(" "); continue }
                out += inCode ? String(repeating: " ", count: character.utf16.count) : String(character)
            }
            out += "\n"
        }
        return String(out.dropLast())
    }

    // MARK: Properties

    /// The properties block as written, each property with every line that belongs to it (list items, nested lines,
    /// comments below it), and the lines before the first property. `end` is the line of the closing "---".
    private struct Block {
        struct Entry { var key: String; var value: String; var lines: [String]; var list = false }
        var lead = [String]()
        var entries = [Entry]()
        var end = 0
    }

    private static func block(_ lines: [String]) -> Block? {
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return nil }
        var block = Block(end: end)
        func belongs(_ line: String) {
            if block.entries.isEmpty { block.lead.append(line) } else { block.entries[block.entries.count - 1].lines.append(line) }
        }
        for line in lines[1..<end] {
            if line.hasPrefix("  - ") || line.hasPrefix("- "), !block.entries.isEmpty {
                let last = block.entries.count - 1
                let item = line.trimmingCharacters(in: .whitespaces).dropFirst(2).trimmingCharacters(in: .whitespaces)
                block.entries[last].value = block.entries[last].value.isEmpty ? unquote(item) : block.entries[last].value + ", " + unquote(item)
                block.entries[last].list = true
                block.entries[last].lines.append(line)
                continue
            }
            guard let colon = line.firstIndex(of: ":"), !line.hasPrefix(" ") else { belongs(line); continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            var value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            var list = false
            if value.hasPrefix("["), value.hasSuffix("]") {
                value = value.dropFirst().dropLast().split(separator: ",").map { unquote($0.trimmingCharacters(in: .whitespaces)) }.joined(separator: ", ")
                list = true
            }
            guard !key.isEmpty else { belongs(line); continue }
            block.entries.append(Block.Entry(key: key, value: unquote(value), lines: [line], list: list))
        }
        return block
    }

    /// The properties block ("---" … "---" at the very top) as ordered pairs, and where the body begins (in lines).
    /// Values stay as written; a list ("[a, b]" or "- a" lines) is kept as one comma-joined value.
    static func properties(of text: String) -> (pairs: [(key: String, value: String)], bodyLine: Int) {
        guard let block = block(text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)) else { return ([], 0) }
        return (block.entries.map { (key: $0.key, value: $0.value) }, block.end + 1)
    }

    /// The text cut where the body begins: `front` is the properties block exactly as written (with the line break
    /// after it), `body` the rest; front + body is the text again, byte for byte.
    static func split(_ text: String) -> (front: String, body: String) {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        guard let end = block(lines)?.end else { return ("", text) }
        let body = end + 1
        return (lines[..<body].joined(separator: "\n") + (body < lines.count ? "\n" : ""), lines[body...].joined(separator: "\n"))
    }

    /// A properties block (as `split` gives it) with these pairs. Unchanged properties keep their lines exactly as
    /// written (lists, nested blocks, comments, quotes): Obsidian's YAML is richer than the rows the editor shows, and a
    /// note must never lose what it cannot display. Only a property whose name or value was changed is written anew
    /// (a list as a list again); a removed one goes with its lines; a new one is added at its place.
    static func updating(front: String, to pairs: [(key: String, value: String)]) -> String {
        let lines = front.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let old = block(lines)
        let current = old?.entries ?? []
        if current.count == pairs.count, zip(current, pairs).allSatisfy({ $0.key == $1.key && $0.value == $1.value }) { return front }
        let cleaned = pairs.map { (key: $0.key.replacingOccurrences(of: ":", with: "").trimmingCharacters(in: .whitespaces), value: $0.value) }
            .filter { !$0.key.isEmpty }
        guard let old else {
            guard !cleaned.isEmpty else { return front }
            return (["---"] + cleaned.map { $0.key + ": " + quoteIfNeeded($0.value) } + ["---"]).joined(separator: "\n") + "\n"
        }
        var used = Set<Int>(), out = [String]()
        for pair in cleaned {
            guard let index = old.entries.indices.first(where: { !used.contains($0) && old.entries[$0].key == pair.key }) else {
                out.append(pair.key + ": " + quoteIfNeeded(pair.value))
                continue
            }
            used.insert(index)
            let entry = old.entries[index]
            out += entry.value == pair.value ? entry.lines : written(pair, like: entry)
        }
        // Nothing left to say: the block goes (as it always did), unless it holds comments of its own.
        if out.isEmpty, old.lead.allSatisfy({ $0.trimmingCharacters(in: .whitespaces).isEmpty }) { return "" }
        return ([lines[0]] + old.lead + out + [lines[old.end]]).joined(separator: "\n") + (lines.count > old.end + 1 ? "\n" : "")
    }

    /// A changed property in the form it had: a list stays a list (inline or one item per line), anything else one line.
    private static func written(_ pair: (key: String, value: String), like entry: Block.Entry) -> [String] {
        guard entry.list else { return [pair.key + ": " + quoteIfNeeded(pair.value)] }
        let items = pair.value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if let item = entry.lines.dropFirst().first(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("- ") }) {
            let indent = String(item.prefix { $0 == " " || $0 == "\t" })
            return [pair.key + ":"] + items.map { indent + "- " + quoteIfNeeded($0) }
        }
        return [pair.key + ": [" + items.map(quoteIfNeeded).joined(separator: ", ") + "]"]
    }

    /// The text with the properties block replaced by these pairs (or removed when there are none); the body untouched.
    /// Lossless like `updating`: what was not changed stays as written.
    static func setting(properties pairs: [(key: String, value: String)], in text: String) -> String {
        let parts = split(text)
        return updating(front: parts.front, to: pairs) + parts.body
    }

    private static func unquote(_ value: String) -> String {
        if value.count >= 2, (value.hasPrefix("\"") && value.hasSuffix("\"")) || (value.hasPrefix("'") && value.hasSuffix("'")) { return String(value.dropFirst().dropLast()) }
        return value
    }

    private static func quoteIfNeeded(_ value: String) -> String {
        let risky = value.contains(": ") || value.hasPrefix("[") || value.hasPrefix("{") || value.hasPrefix("#") || value.hasPrefix("\"") || value.hasPrefix("'")
        return risky ? "\"" + value.replacingOccurrences(of: "\"", with: "\\\"") + "\"" : value
    }

    // MARK: Names

    /// A file name for a note title: no slashes, no characters links cannot carry.
    static func safeName(_ title: String) -> String {
        let banned = CharacterSet(charactersIn: "/\\:*?\"<>|#^[]").union(.newlines).union(.controlCharacters)
        let cleaned = title.unicodeScalars.map { banned.contains($0) ? " " : String($0) }.joined()
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        let trimmed = cleaned.hasPrefix(".") ? String(cleaned.drop { $0 == "." }) : cleaned
        return String(trimmed.prefix(120))
    }
}

/// One entry of the folder tree.
struct VaultItem: Identifiable, Hashable, Sendable {
    let url: URL
    /// Path inside the vault, with "/" ("Squads/Shop/Shop.md").
    let path: String
    let isFolder: Bool
    var children: [VaultItem]?
    let modified: Date
    var id: String { path }
    var name: String { isFolder ? url.lastPathComponent : url.deletingPathExtension().lastPathComponent }
    var isMarkdown: Bool { !isFolder && url.pathExtension.lowercased() == "md" }
}

/// The links between notes, for backlinks and the graph.
struct VaultGraph: Sendable, Equatable {
    struct Edge: Hashable, Sendable { let from: String; let to: String }
    /// Notes by path.
    var notes = [String]()
    /// Resolved links (from → to), each once.
    var edges = [Edge]()
    /// Targets that have no note yet ("ghosts" in the graph), by name.
    var missing = [String: [String]]()
}

/// A scan of the vault: the tree, the notes, the links. Made off the main thread.
struct VaultScan: Sendable, Equatable {
    var root: URL
    var tree = [VaultItem]()
    var notes = [String: URL]()
    var graph = VaultGraph()
    /// Backlinks: note path → paths of the notes that link to it.
    var backlinks = [String: [String]]()
    var truncated = false

    static func make(root: URL) -> VaultScan {
        var cache = VaultLinkCache()
        return make(root: root, cache: &cache)
    }

    /// A scan that reads only the notes whose file changed since `cache` saw them (size, date to the nanosecond, file
    /// number): an unchanged vault is looked at, not read. `cache` is left holding the links of this scan.
    static func make(root: URL, cache: inout VaultLinkCache,
                     read: (URL) -> Data? = { AppPaths.readSmallFile($0, limit: VaultFile.maxNote) }) -> VaultScan {
        let root = root.standardizedFileURL.resolvingSymlinksInPath()
        var scan = VaultScan(root: root)
        var count = 0
        var stamps = [String: NoteStamp]()
        func walk(_ folder: URL, _ prefix: String) -> [VaultItem] {
            let fm = FileManager.default
            guard let names = try? fm.contentsOfDirectory(atPath: folder.path) else { return [] }
            var items = [VaultItem]()
            for name in names.sorted(by: { $0.localizedStandardCompare($1) == .orderedAscending }) where !name.hasPrefix(".") {
                guard count < VaultFile.maxFiles else { scan.truncated = true; break }
                let url = folder.appendingPathComponent(name)
                var info = stat()
                // Links are not followed: nothing outside the vault comes in through one.
                guard lstat(url.path, &info) == 0 else { continue }
                let kind = info.st_mode & S_IFMT
                let path = prefix.isEmpty ? name : prefix + "/" + name
                let modified = Date(timeIntervalSince1970: TimeInterval(info.st_mtimespec.tv_sec))
                if kind == S_IFDIR {
                    count += 1
                    items.append(VaultItem(url: url, path: path, isFolder: true, children: walk(url, path), modified: modified))
                } else if kind == S_IFREG {
                    count += 1
                    let item = VaultItem(url: url, path: path, isFolder: false, children: nil, modified: modified)
                    items.append(item)
                    if item.isMarkdown { scan.notes[path] = url; stamps[path] = NoteStamp(info) }
                }
            }
            // Folders first, like a file tree.
            return items.filter(\.isFolder) + items.filter { !$0.isFolder }
        }
        scan.tree = walk(root, "")
        // Links: a note is read (up to the size limit) only when it is new or its file changed.
        var edges = Set<VaultGraph.Edge>(), missing = [String: Set<String>]()
        let resolver = VaultResolver(paths: Array(scan.notes.keys))
        let known = cache.root == root ? cache.notes : [:]
        var seen = [String: VaultLinkCache.Entry]()
        for (path, url) in scan.notes {
            guard let stamp = stamps[path] else { continue }
            let links: [VaultFile.Link]
            if let entry = known[path], entry.stamp == stamp {
                links = entry.links
            } else {
                // Too large or unreadable: no links, and not tried again until the file changes.
                links = read(url).map { VaultFile.links(in: String(decoding: $0, as: UTF8.self)) } ?? []
            }
            seen[path] = VaultLinkCache.Entry(stamp: stamp, links: links)
            for link in links where !link.target.isEmpty {
                if let target = resolver.resolve(link.target, from: path) {
                    if target != path { edges.insert(.init(from: path, to: target)) }
                } else {
                    missing[link.target, default: []].insert(path)
                }
            }
        }
        scan.graph = VaultGraph(notes: scan.notes.keys.sorted(), edges: edges.sorted { ($0.from, $0.to) < ($1.from, $1.to) },
                                missing: missing.mapValues { $0.sorted() })
        for edge in scan.graph.edges { scan.backlinks[edge.to, default: []].append(edge.from) }
        cache = VaultLinkCache(root: root, notes: seen)
        return scan
    }

    /// Only the paths of the notes, read fresh (the same rules as `make`, without reading a note): what a move needs to
    /// know which links meant which note, even one written a moment ago.
    static func notePaths(root: URL) -> [String] {
        var found = [String](), count = 0
        func walk(_ folder: URL, _ prefix: String) {
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return }
            for name in names.sorted() where !name.hasPrefix(".") {
                guard count < VaultFile.maxFiles else { return }
                let url = folder.appendingPathComponent(name)
                var info = stat()
                guard lstat(url.path, &info) == 0 else { continue }
                let path = prefix.isEmpty ? name : prefix + "/" + name
                switch info.st_mode & S_IFMT {
                case S_IFDIR: count += 1; walk(url, path)
                case S_IFREG: count += 1; if url.pathExtension.lowercased() == "md" { found.append(path) }
                default: break
                }
            }
        }
        walk(root.standardizedFileURL.resolvingSymlinksInPath(), "")
        return found
    }
}

/// The links of each note as last read, with the state of its file then (size, date to the nanosecond, file number:
/// an atomic save gives the file a new number), so a scan reads only notes that changed. Small: links, no texts.
struct VaultLinkCache: Sendable {
    struct Entry: Sendable {
        var stamp: NoteStamp
        var links: [VaultFile.Link]
    }

    var root: URL?
    var notes = [String: Entry]()
}

/// Finds the note a link means, the way Obsidian does: a path ("Folder/Note") when given, otherwise the note with that
/// name; of several with the same name, the one closest to the linking note.
struct VaultResolver: Sendable {
    private var byName = [String: [String]]()
    private var byPath = Set<String>()

    init(paths: [String]) {
        for path in paths {
            let lower = path.lowercased()
            byPath.insert(lower)
            let name = (lower as NSString).lastPathComponent
            byName[(name as NSString).deletingPathExtension, default: []].append(path)
        }
    }

    func resolve(_ target: String, from: String? = nil) -> String? {
        var wanted = target.trimmingCharacters(in: .whitespaces)
        if wanted.lowercased().hasSuffix(".md") { wanted = String(wanted.dropLast(3)) }
        let lower = wanted.lowercased()
        if lower.contains("/") {
            let candidate = lower + ".md"
            if byPath.contains(candidate) { return byName.values.flatMap { $0 }.first { $0.lowercased() == candidate } }
        }
        guard let found = byName[(lower as NSString).lastPathComponent], !found.isEmpty else { return nil }
        if found.count == 1 || from == nil { return found.sorted().first }
        // The closest: the most leading folders shared with the linking note.
        let source = (from!.lowercased() as NSString).deletingLastPathComponent.split(separator: "/")
        return found.max { a, b in
            func shared(_ path: String) -> Int {
                zip(source, (path.lowercased() as NSString).deletingLastPathComponent.split(separator: "/")).prefix { $0 == $1 }.count
            }
            return (shared(a), -a.count) < (shared(b), -b.count)
        }
    }
}

/// The vault on screen: its scan, kept fresh, and the changes the user makes. Writes are atomic and stay inside the root.
@MainActor final class Vault: ObservableObject {
    @Published private(set) var scan: VaultScan
    /// Counts the scans that changed something (a cheap key for work that follows the vault, like the search).
    private(set) var generation = 0
    /// Told when the app moves notes, so their kept versions move along.
    private let keeper: MemoryKeeper?
    /// The open editor's draft, saved before the tree changes (a note moved, renamed or put in the Trash): otherwise the
    /// editor, closing afterwards, would write it to a place that is no longer its note's.
    private var draft: (id: UUID, flush: () -> Bool)?
    /// The links of every note from the last scan: the next scan reads only notes whose file changed.
    private var links = VaultLinkCache()
    /// How a scan reads a note (tests count the reads).
    private let read: @Sendable (URL) -> Data?

    enum Failure: LocalizedError {
        case outside, exists, tooLarge, notFound, unwritable, changed, unsaved
        var errorDescription: String? {
            switch self {
            case .outside: return t("That is not inside the memory folder.", "Das liegt nicht im Gedächtnis-Ordner.")
            case .exists: return t("Something with that name is already there.", "Dort gibt es schon etwas mit diesem Namen.")
            case .tooLarge: return t("This note is too large to open here.", "Diese Notiz ist zu groß, um sie hier zu öffnen.")
            case .notFound: return t("The note is no longer there.", "Die Notiz ist nicht mehr da.")
            case .unwritable: return t("The memory folder cannot be written.", "In den Gedächtnis-Ordner kann nicht geschrieben werden.")
            case .changed: return t("The note was changed elsewhere meanwhile.", "Die Notiz wurde inzwischen anderswo geändert.")
            case .unsaved: return t("The open note could not be saved first, so nothing was moved.",
                                    "Die offene Notiz ließ sich nicht zuerst speichern, deshalb wurde nichts verschoben.")
            }
        }
    }

    init(root: URL, keeper: MemoryKeeper? = nil,
         read: @escaping @Sendable (URL) -> Data? = { AppPaths.readSmallFile($0, limit: VaultFile.maxNote) }) {
        scan = VaultScan(root: root.standardizedFileURL.resolvingSymlinksInPath())
        self.keeper = keeper
        self.read = read
    }

    var root: URL { scan.root }

    /// Scans now, off the main thread, reading only the notes that changed since the last scan. The comparison with
    /// what is on screen runs off the main thread too.
    func refresh() async {
        let old = scan, cache = links, read = read, before = generation
        let (fresh, kept, same) = await Task.detached(priority: .userInitiated) {
            var cache = cache
            let fresh = VaultScan.make(root: old.root, cache: &cache, read: read)
            return (fresh, cache, fresh == old)
        }.value
        guard fresh.root == scan.root else { return }
        links = kept
        // Another scan came in between: compared with that one instead.
        if before == generation ? !same : fresh != scan { scan = fresh; generation += 1 }
    }

    /// Scans whenever the file system says something in the vault changed (agents and Obsidian write too), and every
    /// 30 seconds regardless in case it missed something; every two seconds where there are no such events. For as
    /// long as the calling task runs: the watch belongs to the page's task and ends with it, never outliving the page.
    func keepFresh() async {
        var watched = scan.root, events = FolderEvents(watched)
        defer { events?.stop() }
        var since = Date()
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(events == nil ? 2 : 1))
            guard !Task.isCancelled else { return }
            // The memory moved to another folder: that one is watched from now on.
            if watched != scan.root { events?.stop(); watched = scan.root; events = FolderEvents(watched) }
            if let events, !events.take(), Date().timeIntervalSince(since) < 30 { continue }
            since = Date()
            await refresh()
        }
    }

    func use(root: URL) {
        scan = VaultScan(root: root.standardizedFileURL.resolvingSymlinksInPath())
        Task { await refresh() }
    }

    // MARK: Paths

    /// The file for a vault path, checked to lie inside the root (no "..", no link on the way out).
    func url(for path: String) throws -> URL {
        guard !path.isEmpty, !path.split(separator: "/").contains(where: { $0 == ".." || $0 == "." }) else { throw Failure.outside }
        let url = root.appendingPathComponent(path)
        guard Self.inside(url, root) else { throw Failure.outside }
        return url
    }

    func path(of url: URL) -> String? {
        let standard = url.standardizedFileURL.path
        guard standard.hasPrefix(root.path + "/") else { return nil }
        return String(standard.dropFirst(root.path.count + 1))
    }

    /// Every folder on the way from the root is a real folder, not a link.
    nonisolated static func inside(_ url: URL, _ root: URL) -> Bool {
        let path = url.standardizedFileURL.path
        guard path.hasPrefix(root.path + "/") else { return false }
        var step = root
        for part in path.dropFirst(root.path.count + 1).split(separator: "/").dropLast() {
            step = step.appendingPathComponent(String(part))
            var info = stat()
            if lstat(step.path, &info) != 0 { return errno == ENOENT }
            if (info.st_mode & S_IFMT) != S_IFDIR { return false }
        }
        return true
    }

    func resolve(_ target: String, from: String?) -> String? { VaultResolver(paths: Array(scan.notes.keys)).resolve(target, from: from) }

    // MARK: Reading and writing

    func text(of path: String) throws -> String {
        let url = try url(for: path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure.notFound }
        guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { throw Failure.tooLarge }
        return String(decoding: data, as: UTF8.self)
    }

    /// Replaces a note that is there; never makes one (a note moved or deleted meanwhile does not come back at its old
    /// place). With `expecting`, only while the file still holds exactly that text, the one the editor loaded: a change
    /// saved meanwhile by Obsidian or an agent is never written over (`changed`).
    func save(_ text: String, to path: String, expecting: String? = nil) throws {
        let url = try url(for: path)
        guard text.utf8.count <= VaultFile.maxNote else { throw Failure.tooLarge }
        var info = stat()
        guard lstat(url.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { throw Failure.notFound }
        if let expecting {
            guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote), String(decoding: data, as: UTF8.self) == expecting else { throw Failure.changed }
        }
        do { try Data(text.utf8).write(to: url, options: .atomic) } catch { throw Failure.unwritable }
        keeper?.saved(url)
    }

    /// Writes a new note; never replaces one that is there.
    func create(_ text: String, at path: String) throws {
        let url = try url(for: path)
        guard text.utf8.count <= VaultFile.maxNote else { throw Failure.tooLarge }
        var info = stat()
        guard lstat(url.path, &info) != 0 else { throw Failure.exists }
        do { try Data(text.utf8).write(to: url, options: .withoutOverwriting) }
        catch let error as CocoaError where error.code == .fileWriteFileExists { throw Failure.exists }
        catch { throw Failure.unwritable }
    }

    /// A draft whose note changed (or went) elsewhere meanwhile, kept as a note of its own beside it, "Plan (conflict
    /// 2026-12-01 14.05).md", so neither version is lost. In the vault's top level when the note's folder is gone.
    /// Returns its path.
    func keepConflict(_ text: String, of path: String) throws -> String {
        let name = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
        var folder = (path as NSString).deletingLastPathComponent
        var isFolder: ObjCBool = false
        if !folder.isEmpty, !(FileManager.default.fileExists(atPath: try url(for: folder).path, isDirectory: &isFolder) && isFolder.boolValue) { folder = "" }
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd HH.mm"
        let stamp = format.string(from: Date())
        return try createNote(in: folder, title: t("\(name) (conflict \(stamp))", "\(name) (Konflikt \(stamp))"), text: text)
    }

    // MARK: The open editor's draft

    /// The editor that holds a draft: `flush` saves it and says whether nothing is left unsaved.
    func holdDraft(_ id: UUID, flush: @escaping () -> Bool) { draft = (id, flush) }

    func releaseDraft(_ id: UUID) { if draft?.id == id { draft = nil } }

    private func flushDraft() throws {
        if let draft, !draft.flush() { throw Failure.unsaved }
    }

    /// A new note in a folder ("" = the root), named after the title, numbered if taken. Returns its path.
    @discardableResult
    func createNote(in folder: String, title: String, text: String = "") throws -> String {
        let base = VaultFile.safeName(title).isEmpty ? t("Untitled", "Unbenannt") : VaultFile.safeName(title)
        let parent = folder.isEmpty ? root : try url(for: folder)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        var name = base, number = 1
        while FileManager.default.fileExists(atPath: parent.appendingPathComponent(name + ".md").path) { number += 1; name = base + " \(number)" }
        let path = (folder.isEmpty ? "" : folder + "/") + name + ".md"
        try create(text, at: path)
        Task { await refresh() }
        return path
    }

    @discardableResult
    func createFolder(in folder: String, name: String) throws -> String {
        let base = VaultFile.safeName(name).isEmpty ? t("New folder", "Neuer Ordner") : VaultFile.safeName(name)
        let parent = folder.isEmpty ? root : try url(for: folder)
        var final = base, number = 1
        while FileManager.default.fileExists(atPath: parent.appendingPathComponent(final).path) { number += 1; final = base + " \(number)" }
        let path = (folder.isEmpty ? "" : folder + "/") + final
        do { try FileManager.default.createDirectory(at: try url(for: path), withIntermediateDirectories: true) } catch { throw Failure.unwritable }
        Task { await refresh() }
        return path
    }

    /// Renames or moves a note or folder. Links to a moved note are updated in every note, as Obsidian does
    /// ([[Old]] → [[New]], keeping heading and shown text). Which note a link means is worked out with the full paths
    /// before the move (the closest note of that name), so a link to another note of the same name stays as it is,
    /// and a link written with a path ([[Folder/Note]]) gets the new path. The note's kept versions move along.
    /// Returns the new path.
    @discardableResult
    func move(_ path: String, to newPath: String) throws -> String {
        guard path != newPath else { return path }
        let from = try url(for: path), to = try url(for: newPath)
        // Only the capitals change ("notiz" → "Notiz"): on a Mac the new name already finds the note itself.
        let caseOnly = path.lowercased() == newPath.lowercased() && MemoryStore.sameItem(from, to)
        guard caseOnly || !FileManager.default.fileExists(atPath: to.path) else { throw Failure.exists }
        guard !newPath.hasPrefix(path + "/") else { throw Failure.outside }
        try flushDraft()
        let before = VaultScan.notePaths(root: root)
        var moved = [String: String]()
        for old in before where old == path || old.hasPrefix(path + "/") { moved[old] = newPath + old.dropFirst(path.count) }
        do {
            try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            if caseOnly {
                // Through a name in between, so the file system takes the new spelling.
                let between = from.deletingLastPathComponent().appendingPathComponent(".mochi-rename-" + UUID().uuidString)
                try FileManager.default.moveItem(at: from, to: between)
                do { try FileManager.default.moveItem(at: between, to: to) } catch {
                    try? FileManager.default.moveItem(at: between, to: from)
                    throw error
                }
            } else {
                try FileManager.default.moveItem(at: from, to: to)
            }
        } catch { throw Failure.unwritable }
        keeper?.moved(moved.map { (from: root.appendingPathComponent($0.key), to: root.appendingPathComponent($0.value)) })
        relink(before, moved)
        Task { await refresh() }
        return newPath
    }

    /// Every link that meant a moved note (or would mean another note after the move) written so it means the same
    /// note as before, in every note (outside code). A note changed meanwhile is left alone rather than written over.
    private func relink(_ before: [String], _ moved: [String: String]) {
        guard !moved.isEmpty else { return }
        let old = VaultResolver(paths: before), new = VaultResolver(paths: before.map { moved[$0] ?? $0 })
        for source in before {
            let now = moved[source] ?? source
            guard let text = try? text(of: now) else { continue }
            let changed = Self.relinked(text, from: source, now: now, before: old, after: new, moved: moved)
            if changed != text { try? save(changed, to: now, expecting: text) }
        }
    }

    /// The text with each link that would change its meaning rewritten. `source`/`now`: the linking note's path before
    /// and after the move; `moved`: old path → new path of every moved note.
    nonisolated static func relinked(_ text: String, from source: String, now: String, before: VaultResolver, after: VaultResolver,
                                     moved: [String: String]) -> String {
        guard let pattern = try? NSRegularExpression(pattern: #"(!?\[\[)([^\[\]\|#\n]+)((?:#[^\[\]\|\n]*)?(?:\|[^\[\]\n]*)?\]\])"#) else { return text }
        let plain = VaultFile.withoutCode(text)
        var result = text
        for match in pattern.matches(in: plain, range: NSRange(plain.startIndex..., in: plain)).reversed() {
            guard let nameRange = Range(match.range(at: 2), in: text) else { continue }
            let written = text[nameRange].trimmingCharacters(in: .whitespaces)
            guard let target = before.resolve(written, from: source) else { continue }
            let wanted = moved[target] ?? target
            // A link written as the exact path of its note names that path, so it follows the note even where the
            // name alone would still find it.
            let stalePath = written.contains("/") && exact(written, target) && !exact(written, wanted)
            if after.resolve(written, from: now) == wanted, !stalePath { continue }
            guard let link = linkName(for: wanted, was: target, written: written, from: now, after) else { continue }
            result.replaceSubrange(nameRange, with: link)
        }
        return result
    }

    /// Whether a link names this note by its full path.
    private nonisolated static func exact(_ written: String, _ path: String) -> Bool {
        let lower = written.lowercased()
        return (lower.hasSuffix(".md") ? lower : lower + ".md") == path.lowercased()
    }

    /// The link for a note, in the style it was written (name only, or with a path; ".md" kept), the shortest that
    /// finds exactly this note from where it is written.
    private nonisolated static func linkName(for wanted: String, was target: String, written: String, from: String,
                                             _ resolver: VaultResolver) -> String? {
        let suffix = written.lowercased().hasSuffix(".md") ? String(written.suffix(3)) : ""
        let full = (wanted as NSString).deletingPathExtension
        let name = (full as NSString).lastPathComponent
        let folder = (String(written.dropLast(suffix.count)) as NSString).deletingLastPathComponent
        var candidates = [String]()
        if folder.isEmpty {
            candidates = [name, full]
        } else if !exact(written, target), (wanted as NSString).deletingLastPathComponent == (target as NSString).deletingLastPathComponent {
            // A part of the path ("Jobs/Ads"), the note still in its folder: the same part with the new name.
            candidates = [folder + "/" + name, full]
        } else {
            candidates = [full]
        }
        return candidates.map { $0 + suffix }.first { resolver.resolve($0, from: from) == wanted }
    }

    /// Into the Trash (never deleted for good).
    func trash(_ path: String) throws {
        let url = try url(for: path)
        try flushDraft()
        do { try FileManager.default.trashItem(at: url, resultingItemURL: nil) } catch { throw Failure.unwritable }
        Task { await refresh() }
    }

    /// Notes whose name or text contains the words, best first (name hits before text hits); at most 50.
    nonisolated static func search(_ query: String, in notes: [String: URL]) -> [(path: String, line: String?)] {
        let words = query.lowercased().split(separator: " ").map(String.init).filter { !$0.isEmpty }
        guard !words.isEmpty else { return [] }
        var byName = [(String, String?)](), byText = [(String, String?)]()
        for (path, url) in notes.sorted(by: { $0.key < $1.key }) {
            // A newer search (one more letter typed) has taken over.
            if Task.isCancelled { return [] }
            let name = path.lowercased()
            if words.allSatisfy(name.contains) { byName.append((path, nil)); continue }
            guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { continue }
            let text = String(decoding: data, as: UTF8.self)
            guard words.allSatisfy(text.lowercased().contains) else { continue }
            let line = text.split(separator: "\n").first { line in words.contains { line.lowercased().contains($0) } }
            byText.append((path, line.map { String($0.trimmingCharacters(in: .whitespaces).prefix(140)) }))
        }
        return Array((byName + byText).prefix(50)).map { (path: $0.0, line: $0.1) }
    }
}
