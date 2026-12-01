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
    struct Link: Equatable, Hashable {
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

    /// The text with code spans and fenced code blocks blanked out (same length, so positions stay valid).
    static func withoutCode(_ text: String) -> String {
        var out = "", fence = false
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") { fence.toggle(); out += String(repeating: " ", count: line.count) + "\n"; continue }
            if fence { out += String(repeating: " ", count: line.count) + "\n"; continue }
            var inCode = false
            for character in line {
                if character == "`" { inCode.toggle(); out.append(" "); continue }
                out.append(inCode ? " " : character)
            }
            out += "\n"
        }
        return String(out.dropLast())
    }

    // MARK: Properties

    /// The properties block ("---" … "---" at the very top) as ordered pairs, and where the body begins (in lines).
    /// Values stay as written; a list ("[a, b]" or "- a" lines) is kept as one comma-joined value.
    static func properties(of text: String) -> (pairs: [(key: String, value: String)], bodyLine: Int) {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return ([], 0) }
        var pairs = [(key: String, value: String)]()
        for line in lines[1..<end] {
            if line.hasPrefix("  - ") || line.hasPrefix("- "), let last = pairs.indices.last {
                let item = line.trimmingCharacters(in: .whitespaces).dropFirst(2).trimmingCharacters(in: .whitespaces)
                pairs[last].value = pairs[last].value.isEmpty ? unquote(item) : pairs[last].value + ", " + unquote(item)
                continue
            }
            guard let colon = line.firstIndex(of: ":"), !line.hasPrefix(" ") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            var value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("["), value.hasSuffix("]") { value = value.dropFirst().dropLast().split(separator: ",").map { unquote($0.trimmingCharacters(in: .whitespaces)) }.joined(separator: ", ") }
            guard !key.isEmpty else { continue }
            pairs.append((key, unquote(value)))
        }
        return (pairs, end + 1)
    }

    /// The text with the properties block replaced by these pairs (or removed when there are none); the body untouched.
    static func setting(properties pairs: [(key: String, value: String)], in text: String) -> String {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let body = Array(lines.dropFirst(properties(of: text).bodyLine))
        let cleaned = pairs.map { (key: $0.key.replacingOccurrences(of: ":", with: "").trimmingCharacters(in: .whitespaces), value: $0.value) }
            .filter { !$0.key.isEmpty }
        guard !cleaned.isEmpty else { return body.joined(separator: "\n") }
        let block = ["---"] + cleaned.map { $0.key + ": " + quoteIfNeeded($0.value) } + ["---"]
        return (block + body).joined(separator: "\n")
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
        let root = root.standardizedFileURL.resolvingSymlinksInPath()
        var scan = VaultScan(root: root)
        var count = 0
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
                    if item.isMarkdown { scan.notes[path] = url }
                }
            }
            // Folders first, like a file tree.
            return items.filter(\.isFolder) + items.filter { !$0.isFolder }
        }
        scan.tree = walk(root, "")
        // Links: read every note (up to the size limit) once.
        var edges = Set<VaultGraph.Edge>(), missing = [String: Set<String>]()
        let resolver = VaultResolver(paths: Array(scan.notes.keys))
        for (path, url) in scan.notes {
            guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { continue }
            for link in VaultFile.links(in: String(decoding: data, as: UTF8.self)) where !link.target.isEmpty {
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
        return scan
    }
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
    private var watching: Task<Void, Never>?

    enum Failure: LocalizedError {
        case outside, exists, tooLarge, notFound, unwritable
        var errorDescription: String? {
            switch self {
            case .outside: return t("That is not inside the memory folder.", "Das liegt nicht im Gedächtnis-Ordner.")
            case .exists: return t("Something with that name is already there.", "Dort gibt es schon etwas mit diesem Namen.")
            case .tooLarge: return t("This note is too large to open here.", "Diese Notiz ist zu groß, um sie hier zu öffnen.")
            case .notFound: return t("The note is no longer there.", "Die Notiz ist nicht mehr da.")
            case .unwritable: return t("The memory folder cannot be written.", "In den Gedächtnis-Ordner kann nicht geschrieben werden.")
            }
        }
    }

    init(root: URL) { scan = VaultScan(root: root.standardizedFileURL.resolvingSymlinksInPath()) }

    var root: URL { scan.root }

    /// Scans now, off the main thread, and then every two seconds while `watch` runs (agents and Obsidian write too).
    func refresh() async {
        let root = scan.root
        let fresh = await Task.detached(priority: .userInitiated) { VaultScan.make(root: root) }.value
        if fresh.root == scan.root, fresh != scan { scan = fresh }
    }

    func watch() {
        guard watching == nil else { return }
        watching = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stopWatching() { watching?.cancel(); watching = nil }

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

    func save(_ text: String, to path: String) throws {
        let url = try url(for: path)
        guard text.utf8.count <= VaultFile.maxNote else { throw Failure.tooLarge }
        do { try Data(text.utf8).write(to: url, options: .atomic) } catch { throw Failure.unwritable }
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
        try save(text, to: path)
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

    /// Renames or moves a note or folder. Links to a renamed note are updated in every note, as Obsidian does
    /// ([[Old]] → [[New]], keeping heading and shown text). Returns the new path.
    @discardableResult
    func move(_ path: String, to newPath: String) throws -> String {
        guard path != newPath else { return path }
        let from = try url(for: path), to = try url(for: newPath)
        guard !FileManager.default.fileExists(atPath: to.path) else { throw Failure.exists }
        guard !newPath.hasPrefix(path + "/") else { throw Failure.outside }
        let oldNotes = scan.notes.keys.filter { $0 == path || $0.hasPrefix(path + "/") }
        do {
            try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: from, to: to)
        } catch { throw Failure.unwritable }
        // Renamed notes: their links elsewhere follow.
        var renames = [String: String]()
        for old in oldNotes {
            let new = newPath + old.dropFirst(path.count)
            let oldName = ((old as NSString).lastPathComponent as NSString).deletingPathExtension
            let newName = ((new as NSString).lastPathComponent as NSString).deletingPathExtension
            if oldName != newName { renames[oldName] = newName }
        }
        if !renames.isEmpty { relink(renames) }
        Task { await refresh() }
        return newPath
    }

    /// [[old]] → [[new]] in every note (outside code), heading and shown text kept.
    private func relink(_ renames: [String: String]) {
        let lowered = Dictionary(renames.map { ($0.key.lowercased(), $0.value) }, uniquingKeysWith: { a, _ in a })
        for (path, url) in scan.notes {
            guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { continue }
            let text = String(decoding: data, as: UTF8.self)
            let changed = Self.relinked(text, lowered)
            if changed != text { try? save(changed, to: path) }
        }
    }

    nonisolated static func relinked(_ text: String, _ renames: [String: String]) -> String {
        guard let pattern = try? NSRegularExpression(pattern: #"(!?\[\[)([^\[\]\|#\n]+)((?:#[^\[\]\|\n]*)?(?:\|[^\[\]\n]*)?\]\])"#) else { return text }
        let plain = VaultFile.withoutCode(text)
        var result = text
        for match in pattern.matches(in: plain, range: NSRange(plain.startIndex..., in: plain)).reversed() {
            guard let nameRange = Range(match.range(at: 2), in: text) else { continue }
            let name = text[nameRange].trimmingCharacters(in: .whitespaces)
            let last = (name as NSString).lastPathComponent
            guard let new = renames[last.lowercased()] else { continue }
            let folder = (name as NSString).deletingLastPathComponent
            result.replaceSubrange(nameRange, with: folder.isEmpty ? new : folder + "/" + new)
        }
        return result
    }

    /// Into the Trash (never deleted for good).
    func trash(_ path: String) throws {
        let url = try url(for: path)
        do { try FileManager.default.trashItem(at: url, resultingItemURL: nil) } catch { throw Failure.unwritable }
        Task { await refresh() }
    }

    /// Notes whose name or text contains the words, best first (name hits before text hits); at most 50.
    nonisolated static func search(_ query: String, in notes: [String: URL]) -> [(path: String, line: String?)] {
        let words = query.lowercased().split(separator: " ").map(String.init).filter { !$0.isEmpty }
        guard !words.isEmpty else { return [] }
        var byName = [(String, String?)](), byText = [(String, String?)]()
        for (path, url) in notes.sorted(by: { $0.key < $1.key }) {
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
