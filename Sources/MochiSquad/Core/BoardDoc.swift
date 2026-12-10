import CoreGraphics
import Foundation
import os

/// A whiteboard the agent draws on while the user talks: a JSON file `<squad>/Whiteboards/<name>.board.json`.
/// The agent writes what should be on it (cards, connections, groups, charts) and how it should be arranged; the app
/// arranges and draws it live. Positions are optional: a card the user dragged keeps its place (`x`, `y`).
/// Everything is read leniently: unknown words fall back to sensible defaults, so a slightly wrong file still shows.
struct BoardDoc: Codable, Equatable {
    var title: String?
    /// How the cards are arranged: see `Arrangement`.
    var layout: String?
    /// The card in the middle (mind map, rings).
    var center: String?
    var nodes: [Node] = []
    var edges: [Edge]?
    var groups: [Group]?

    struct Node: Codable, Equatable, Identifiable {
        var id: String
        var text: String
        /// A second, smaller line.
        var detail: String?
        /// box, sticky, circle, diamond, pill, metric, chart, title
        var shape: String?
        /// yellow, orange, red, pink, purple, blue, teal, green, gray or #RRGGBB
        var color: String?
        var group: String?
        /// The card it hangs from (mind map, rings).
        var parent: String?
        /// Ring number around the centre (rings): 1 is the innermost.
        var ring: Int?
        /// A big number on a metric card ("12.400"), and how it changed ("+12 %").
        var value: String?
        var trend: String?
        var chart: Chart?
        /// One emoji in front of the text.
        var icon: String?
        /// Where the user (or the agent) put it; then the arrangement leaves it there.
        var x: Double?
        var y: Double?
        /// A size the user gave the card by dragging its corner; nil: the size its kind and text call for.
        var w: Double?
        var h: Double?

        init(id: String, text: String, shape: String? = nil, color: String? = nil, group: String? = nil, parent: String? = nil,
             x: Double? = nil, y: Double? = nil) {
            self.id = id; self.text = text; self.shape = shape; self.color = color; self.group = group; self.parent = parent
            self.x = x; self.y = y
        }

        var kind: Shape { Shape(rawValue: shape?.lowercased() ?? "") ?? (chart != nil ? .chart : value != nil ? .metric : .box) }
    }

    struct Chart: Codable, Equatable {
        /// bar, line, area, pie
        var type: String?
        var labels: [String] = []
        var values: [Double] = []
        var unit: String?

        var kind: ChartKind { ChartKind(rawValue: type?.lowercased() ?? "") ?? .bar }
    }

    struct Edge: Codable, Equatable, Identifiable {
        var from: String
        var to: String
        var label: String?
        var dashed: Bool?
        var id: String { from + "→" + to }
    }

    struct Group: Codable, Equatable, Identifiable {
        var id: String
        var title: String?
        var color: String?
    }

    enum Shape: String, CaseIterable { case box, sticky, circle, diamond, pill, metric, chart, title }
    enum ChartKind: String { case bar, line, area, pie }
    enum Arrangement: String, CaseIterable {
        case mindmap, rings, flow, steps, columns, dashboard, free
        /// Older or looser words for the same.
        init(word: String?) {
            switch word?.lowercased() ?? "" {
            case "mindmap", "mind-map", "mind_map", "tree", "radial": self = .mindmap
            case "rings", "ring", "circles", "onion", "target": self = .rings
            case "flow", "flowchart", "process", "diagram": self = .flow
            case "steps", "plan", "timeline", "roadmap", "sequence": self = .steps
            case "columns", "kanban", "board", "lanes": self = .columns
            case "dashboard", "grid", "cards": self = .dashboard
            case "free", "canvas", "manual": self = .free
            default: self = .mindmap
            }
        }
    }

    var arrangement: Arrangement { Arrangement(word: layout) }

    // MARK: Reading and writing

    static let suffix = ".board.json"
    static let maxBytes = 1_000_000
    static let maxNodes = 400

    static func isBoard(_ file: URL) -> Bool { file.lastPathComponent.lowercased().hasSuffix(suffix) }

    /// Why a board's file cannot be shown or written.
    enum Failure: LocalizedError, Equatable {
        case missing, tooLarge, unreadable, outside, notSaved(String)
        var errorDescription: String? {
            switch self {
            case .missing: return t("The board's file is gone.", "Die Datei des Whiteboards ist weg.")
            case .tooLarge: return t("The board is larger than 1 MB.", "Das Whiteboard ist größer als 1 MB.")
            case .unreadable: return t("The file is not a board right now.", "Die Datei ist gerade kein Whiteboard.")
            case .outside: return t("The whiteboard folder points outside the squad's folder.", "Der Whiteboard-Ordner verweist aus dem Squad-Ordner hinaus.")
            case .notSaved(let reason): return reason
            }
        }
    }

    /// The file's board, cleaned up: ids unique, texts not endless, connections only between cards that exist.
    static func read(_ data: Data) -> BoardDoc? {
        guard data.count <= maxBytes, var doc = try? JSONDecoder().decode(BoardDoc.self, from: data) else { return nil }
        doc.clean()
        return doc
    }

    static func read(_ file: URL) -> BoardDoc? { try? load(file).get() }
    static func read(_ file: URL, root: URL) -> BoardDoc? { try? load(file, root: root).get() }

    /// Reads at most `maxBytes` of a regular file (no link, no pipe); missing, too large and unreadable stay apart.
    static func load(_ file: URL) -> Result<BoardDoc, Failure> {
        guard let (handle, info) = AppPaths.openRegular(file.path) else {
            return .failure(FileManager.default.fileExists(atPath: file.path) ? .unreadable : .missing)
        }
        return load(handle, info)
    }

    /// The same, reached from the squad `root` down without following a link anywhere below it (see `Folder`).
    static func load(_ file: URL, root: URL) -> Result<BoardDoc, Failure> {
        guard let (folder, name) = Folder.path(of: file, in: root) else { return .failure(.outside) }
        do { return try Folder.open(folder, in: root).read(name) } catch { return .failure(error as? Failure ?? .unreadable) }
    }

    fileprivate static func load(_ handle: FileHandle, _ info: stat) -> Result<BoardDoc, Failure> {
        guard Int64(info.st_size) <= Int64(maxBytes) else { return .failure(.tooLarge) }
        guard let data = try? handle.read(upToCount: maxBytes + 1) ?? Data() else { return .failure(.unreadable) }
        guard data.count <= maxBytes else { return .failure(.tooLarge) }
        return read(data).map { .success($0) } ?? .failure(.unreadable)
    }

    /// The bytes to write: formatted while that fits, compact otherwise, and only if the app's own reader takes them
    /// back. A board that would no longer open is never written.
    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data = try encoder.encode(self)
        if data.count > Self.maxBytes {
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            data = try encoder.encode(self)
        }
        guard data.count <= Self.maxBytes else { throw Failure.tooLarge }
        guard Self.read(data) != nil else { throw Failure.unreadable }
        return data
    }

    /// Writes the user's change (`mine`, made on `base`) into what is in the file now: card by card and field by field,
    /// so what the agent wrote meanwhile stays. Where both changed the same field, the user's change wins (`clashes`).
    /// Nothing is written over a file that is gone or not a board, nor through a link out of `root` (the squad).
    static func save(base: BoardDoc, mine: BoardDoc, to file: URL, root: URL) throws -> (doc: BoardDoc, clashes: Int) {
        guard let (path, name) = Folder.path(of: file, in: root) else { throw Failure.outside }
        // One folder, held open from reading the file until the rename: a link put in its place meanwhile changes nothing.
        let folder = try Folder.open(path, in: root)
        let theirs = try folder.read(name).get()
        var (doc, clashes) = merge(base: base, mine: mine, theirs: theirs)
        doc.clean()
        try folder.write(try doc.encoded(), as: name)
        return (doc, clashes)
    }

    /// Three-way merge by id: what the user did not change comes from `theirs`, what they changed from `mine`.
    static func merge(base: BoardDoc, mine: BoardDoc, theirs: BoardDoc) -> (doc: BoardDoc, clashes: Int) {
        var clashes = 0
        func pick<V: Equatable>(_ b: V, _ m: V, _ t: V) -> V {
            if m == b { return t }
            if t != b && t != m { clashes += 1 }
            return m
        }
        func keyed<V: Equatable>(_ b: [V], _ m: [V], _ t: [V], id: (V) -> String, item: (V?, V?, V?) -> V?) -> [V] {
            let bs = Dictionary(b.map { (id($0), $0) }) { a, _ in a }, ms = Dictionary(m.map { (id($0), $0) }) { a, _ in a }
            let ts = Dictionary(t.map { (id($0), $0) }) { a, _ in a }
            var seen = Set<String>(), out = [(key: String, value: V)]()
            for value in t {
                let key = id(value)
                guard seen.insert(key).inserted, let kept = item(bs[key], ms[key], ts[key]) else { continue }
                out.append((key, kept))
            }
            // What only the user's side has (added, or brought back by ⌘Z) goes right after the card it follows there,
            // so a card taken back into a list keeps its place instead of moving to the end.
            var after: String?
            for value in m {
                let key = id(value)
                if seen.insert(key).inserted, let kept = item(bs[key], ms[key], ts[key]) {
                    let at = after.flatMap { previous in out.firstIndex { $0.key == previous } }.map { $0 + 1 } ?? (after == nil ? 0 : out.count)
                    out.insert((key, kept), at: at)
                }
                if out.contains(where: { $0.key == key }) { after = key }
            }
            return out.map(\.value)
        }
        func node(_ b: Node?, _ m: Node?, _ t: Node?) -> Node? {
            guard let b, let m, let t, m != b, t != b else { return pick(b, m, t) }
            // Both changed this card: field by field (every field of Node belongs here).
            var n = t
            func field<V: Equatable>(_ key: WritableKeyPath<Node, V>) { n[keyPath: key] = pick(b[keyPath: key], m[keyPath: key], t[keyPath: key]) }
            field(\.text); field(\.detail); field(\.shape); field(\.color); field(\.group); field(\.parent); field(\.ring)
            field(\.value); field(\.trend); field(\.chart); field(\.icon); field(\.x); field(\.y); field(\.w); field(\.h)
            return n
        }
        var doc = theirs
        doc.title = pick(base.title, mine.title, theirs.title)
        doc.layout = pick(base.layout, mine.layout, theirs.layout)
        doc.center = pick(base.center, mine.center, theirs.center)
        doc.nodes = keyed(base.nodes, mine.nodes, theirs.nodes, id: \.id, item: node)
        let edges = keyed(base.edges ?? [], mine.edges ?? [], theirs.edges ?? [], id: \.id, item: pick)
        doc.edges = edges.isEmpty && theirs.edges == nil && mine.edges == nil ? nil : edges
        let groups = keyed(base.groups ?? [], mine.groups ?? [], theirs.groups ?? [], id: \.id, item: pick)
        doc.groups = groups.isEmpty && theirs.groups == nil && mine.groups == nil ? nil : groups
        return (doc, clashes)
    }

    mutating func clean() {
        var seen = Set<String>()
        nodes = Array(nodes.prefix(Self.maxNodes)).compactMap { node in
            var node = node
            node.id = String(node.id.trimmingCharacters(in: .whitespaces).prefix(80))
            guard !node.id.isEmpty, seen.insert(node.id).inserted else { return nil }
            node.text = String(node.text.prefix(400))
            node.detail = node.detail.map { String($0.prefix(600)) }
            node.icon = node.icon.map { String($0.prefix(2)) }
            if let x = node.x, !x.isFinite || abs(x) > 100_000 { node.x = nil }
            if let y = node.y, !y.isFinite || abs(y) > 100_000 { node.y = nil }
            if let w = node.w { node.w = w.isFinite ? min(max(w, 60), 1_200) : nil }
            if let h = node.h { node.h = h.isFinite ? min(max(h, 40), 1_200) : nil }
            if var chart = node.chart {
                let count = min(chart.values.count, 40)
                chart.values = Array(chart.values.prefix(count)).map { $0.isFinite ? $0 : 0 }
                chart.labels = Array(chart.labels.prefix(count)).map { String($0.prefix(30)) }
                while chart.labels.count < chart.values.count { chart.labels.append("") }
                node.chart = chart
            }
            return node
        }
        edges = edges?.filter { seen.contains($0.from) && seen.contains($0.to) && $0.from != $0.to }.prefix(800).map { $0 }
        title = title.map { String($0.prefix(120)) }
    }

    /// One step of the user's, as only what it touched: for every card, link and group it changed, added or removed,
    /// how that one looked before and after (nil where it did not exist). Taking the step back (or bringing it again)
    /// puts those values onto the board as it is now, so whatever the agent drew meanwhile stays.
    struct Step {
        struct Change<V: Equatable> {
            var id: String
            var before: V?
            var after: V?
            /// Where it stood in the list, so a card brought back lands in its old place (and keeps its order).
            var beforeIndex: Int
            var afterIndex: Int
        }
        var nodes = [Change<Node>]()
        var edges = [Change<Edge>]()
        var groups = [Change<Group>]()
        var title: Change<String?>?
        var layout: Change<String?>?
        var center: Change<String?>?

        var isEmpty: Bool { nodes.isEmpty && edges.isEmpty && groups.isEmpty && title == nil && layout == nil && center == nil }

        init(from old: BoardDoc, to new: BoardDoc) {
            func changes<V: Equatable>(_ a: [V], _ b: [V], id: (V) -> String) -> [Change<V>] {
                var before = [String: (V, Int)](), after = [String: (V, Int)]()
                for (i, v) in a.enumerated() where before[id(v)] == nil { before[id(v)] = (v, i) }
                for (i, v) in b.enumerated() where after[id(v)] == nil { after[id(v)] = (v, i) }
                var seen = Set<String>(), out = [Change<V>]()
                for v in a + b {
                    let key = id(v)
                    guard seen.insert(key).inserted else { continue }
                    let x = before[key], y = after[key]
                    guard x?.0 != y?.0 else { continue }
                    out.append(Change(id: key, before: x?.0, after: y?.0, beforeIndex: x?.1 ?? Int.max, afterIndex: y?.1 ?? Int.max))
                }
                return out
            }
            func scalar(_ a: String?, _ b: String?) -> Change<String?>? {
                a == b ? nil : Change(id: "", before: .some(a), after: .some(b), beforeIndex: 0, afterIndex: 0)
            }
            nodes = changes(old.nodes, new.nodes, id: \.id)
            edges = changes(old.edges ?? [], new.edges ?? [], id: \.id)
            groups = changes(old.groups ?? [], new.groups ?? [], id: \.id)
            title = scalar(old.title, new.title)
            layout = scalar(old.layout, new.layout)
            center = scalar(old.center, new.center)
        }
    }

    /// Takes a step back (`undo`) or brings it again, onto the board as it is now. Only what the step touched is put
    /// back, and only where the board still shows the step's own result: what the agent changed meanwhile is kept.
    /// - A card both changed: field by field, the agent's fields stay, the user's are taken back.
    /// - A card the user added and the agent changed since: taking the step back keeps it (removing it would throw
    ///   the agent's work away without anyone seeing why).
    /// - A card the user deleted that the agent drew again under the same id: the agent's card stays.
    /// - A card the user changed that the agent deleted since: stays deleted (the agent's decision is newer).
    mutating func apply(_ step: Step, undo: Bool) {
        func put<V: Equatable>(_ list: [V], _ changes: [Step.Change<V>], id: (V) -> String, blend: (V, V, V) -> V) -> [V] {
            var list = list
            var inserts = [(index: Int, value: V)]()
            for change in changes {
                let expected = undo ? change.after : change.before
                let target = undo ? change.before : change.after
                let at = list.firstIndex { id($0) == change.id }
                let current = at.map { list[$0] }
                if current == expected {
                    switch (at, target) {
                    case let (at?, target?): list[at] = target
                    case let (at?, nil): list.remove(at: at)
                    case let (nil, target?): inserts.append((undo ? change.beforeIndex : change.afterIndex, target))
                    case (nil, nil): break
                    }
                } else if let at, let current, let expected, let target {
                    // Both changed the same item: the agent's part stays, the user's step is taken back or redone.
                    list[at] = blend(current, expected, target)
                }
                // Otherwise the agent added, removed or replaced it since: its version is kept.
            }
            for insert in inserts.sorted(by: { $0.index < $1.index }) {
                list.insert(insert.value, at: min(insert.index, list.count))
            }
            return list
        }
        func whole<V>(_ current: V, _ expected: V, _ target: V) -> V { current }
        func node(_ current: Node, _ expected: Node, _ target: Node) -> Node {
            var n = current
            func field<V: Equatable>(_ key: WritableKeyPath<Node, V>) {
                if current[keyPath: key] == expected[keyPath: key] { n[keyPath: key] = target[keyPath: key] }
            }
            field(\.text); field(\.detail); field(\.shape); field(\.color); field(\.group); field(\.parent); field(\.ring)
            field(\.value); field(\.trend); field(\.chart); field(\.icon); field(\.x); field(\.y); field(\.w); field(\.h)
            return n
        }
        func scalar(_ value: inout String?, _ change: Step.Change<String?>?) {
            guard let change, let expected = undo ? change.after : change.before, let target = undo ? change.before : change.after,
                  value == expected else { return }
            value = target
        }
        nodes = put(nodes, step.nodes, id: \.id, blend: node)
        if !step.edges.isEmpty {
            let list = put(edges ?? [], step.edges, id: \.id, blend: whole)
            edges = list.isEmpty && edges == nil ? nil : list
        }
        if !step.groups.isEmpty {
            let list = put(groups ?? [], step.groups, id: \.id, blend: whole)
            groups = list.isEmpty && groups == nil ? nil : list
        }
        scalar(&title, step.title); scalar(&layout, step.layout); scalar(&center, step.center)
    }

    /// A new, empty board in the squad's folder "Whiteboards", named after its title and the day.
    static func create(in project: URL, title: String, now: Date = Date()) throws -> URL {
        // An agent could have put a link there: nothing is created or written through one out of the squad.
        let folder = try Folder.open(["Whiteboards"], in: project, create: true)
        let day = ISO8601DateFormatter.string(from: now, timeZone: .current, formatOptions: [.withFullDate])
        let slug = title.lowercased().folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-")).prefix(40)
        let base = day + (slug.isEmpty ? "" : "-" + slug)
        let data = try BoardDoc(title: title, layout: Arrangement.mindmap.rawValue).encoded()
        for counter in 1...999 {
            let name = base + (counter == 1 ? "" : "-\(counter)") + suffix
            do {
                try folder.write(data, as: name, replace: false)
                return project.appendingPathComponent("Whiteboards", isDirectory: true).appendingPathComponent(name)
            } catch let error as CocoaError where error.code == .fileWriteFileExists { continue }
        }
        throw Failure.notSaved(t("There are too many boards of that name today.", "Heute gibt es zu viele Whiteboards mit diesem Namen."))
    }

    /// The squad's boards, newest first (read through the held folder, so a link in its place lists nothing).
    static func all(in project: URL) -> [URL] {
        guard let folder = try? Folder.open(["Whiteboards"], in: project) else { return [] }
        let base = project.appendingPathComponent("Whiteboards", isDirectory: true)
        return folder.files().filter { isBoard(URL(fileURLWithPath: $0.name)) }
            .sorted { $0.changed > $1.changed }.map { base.appendingPathComponent($0.name) }
    }

    // MARK: Bound to the squad's folder

    /// A folder inside a squad, opened from the squad down without following a link at any step below it. Reading,
    /// listing and writing go through this descriptor (`openat`, `renameat`), so a folder swapped for a link after
    /// the check cannot redirect a write; right before the rename the path is walked again and must still lead to the
    /// very same folder (device and inode), or nothing is written. The squad's own path may be a link: the user chose it.
    final class Folder {
        let descriptor: Int32
        private let top: Int32
        private let rootPath: String
        private let parts: [String]

        private init(descriptor: Int32, top: Int32, rootPath: String, parts: [String]) {
            self.descriptor = descriptor; self.top = top; self.rootPath = rootPath; self.parts = parts
        }

        deinit { close(descriptor); close(top) }

        /// Tests only: runs right before the rename of a file of this name, to swap the folder at the worst moment.
        static let beforeRename = OSAllocatedUnfairLock<[String: @Sendable () -> Void]>(initialState: [:])

        /// The folders below `root` and the file's name, by the path as given (links are not resolved here: the walk
        /// refuses them). nil for anything not below the squad.
        static func path(of file: URL, in root: URL) -> (folder: [String], name: String)? {
            let path = file.standardizedFileURL.path
            let bases = [root.standardizedFileURL.path, root.standardizedFileURL.resolvingSymlinksInPath().path]
            guard let base = bases.first(where: { $0 != "/" && path.hasPrefix($0 + "/") }) else { return nil }
            let parts = path.dropFirst(base.count + 1).split(separator: "/", omittingEmptySubsequences: false).map(String.init)
            guard let name = parts.last, !parts.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else { return nil }
            return (Array(parts.dropLast()), name)
        }

        static func open(_ parts: [String], in root: URL, create: Bool = false) throws -> Folder {
            let rootPath = root.standardizedFileURL.path
            var top = Darwin.open(rootPath, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
            // The squad's own folder (the user's choice) is made as before when a board is created in it.
            if top < 0, errno == ENOENT, create, (try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)) != nil {
                top = Darwin.open(rootPath, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
            }
            guard top >= 0 else { throw errno == ENOENT ? Failure.missing : Self.failure(errno) }
            var current = dup(top)
            guard current >= 0 else { let why = Self.failure(errno); close(top); throw why }
            for part in parts {
                var next = openat(current, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
                if next < 0, errno == ENOENT, create, mkdirat(current, part, 0o755) == 0 || errno == EEXIST {
                    next = openat(current, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
                }
                guard next >= 0 else {
                    let why = Self.failure(errno, at: current, part)
                    close(current); close(top)
                    throw why
                }
                close(current)
                current = next
            }
            return Folder(descriptor: current, top: top, rootPath: rootPath, parts: parts)
        }

        /// Why `name` could not be opened: a link (or anything else) where a folder or board belongs leads out.
        private static func failure(_ code: Int32, at folder: Int32? = nil, _ name: String? = nil) -> Failure {
            if let folder, let name {
                var info = stat()
                guard fstatat(folder, name, &info, AT_SYMLINK_NOFOLLOW) == 0 else { return code == ENOENT ? .missing : failure(code) }
                if (info.st_mode & S_IFMT) == S_IFLNK { return .outside }
                if (info.st_mode & S_IFMT) != S_IFDIR { return .unreadable }
            }
            return .notSaved(String(cString: strerror(code)))
        }

        func read(_ name: String) -> Result<BoardDoc, Failure> {
            let file = openat(descriptor, name, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
            guard file >= 0 else {
                var info = stat()
                return .failure(fstatat(descriptor, name, &info, AT_SYMLINK_NOFOLLOW) == 0 ? .unreadable : .missing)
            }
            let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
            var info = stat()
            guard fstat(file, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return .failure(.unreadable) }
            _ = fcntl(file, F_SETFL, fcntl(file, F_GETFL) & ~O_NONBLOCK)
            return BoardDoc.load(handle, info)
        }

        /// Regular files in the folder with their last change.
        func files() -> [(name: String, changed: Date)] {
            // A descriptor of its own, so listing never moves the held one.
            let own = openat(descriptor, ".", O_RDONLY | O_DIRECTORY | O_CLOEXEC)
            guard own >= 0, let list = fdopendir(own) else { return [] }
            defer { closedir(list) }
            var found = [(name: String, changed: Date)]()
            while let entry = readdir(list) {
                let name = withUnsafeBytes(of: entry.pointee.d_name) { String(decoding: $0.prefix(Int(entry.pointee.d_namlen)), as: UTF8.self) }
                var info = stat()
                guard name != ".", name != "..", fstatat(descriptor, name, &info, AT_SYMLINK_NOFOLLOW) == 0,
                      (info.st_mode & S_IFMT) == S_IFREG else { continue }
                found.append((name, Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9)))
            }
            return found
        }

        /// Whether the squad's path still leads to this very folder, step by step without links.
        func stillInPlace() -> Bool {
            var held = stat(), root = stat(), now = stat()
            guard fstat(descriptor, &held) == 0, fstat(top, &root) == 0, stat(rootPath, &now) == 0,
                  root.st_dev == now.st_dev, root.st_ino == now.st_ino else { return false }
            var current = dup(top)
            guard current >= 0 else { return false }
            defer { close(current) }
            for part in parts {
                let next = openat(current, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
                guard next >= 0 else { return false }
                close(current)
                current = next
            }
            var found = stat()
            return fstat(current, &found) == 0 && found.st_dev == held.st_dev && found.st_ino == held.st_ino
        }

        /// Writes `data` as `name`: first into a new file beside it (created here, never through a link), then renamed
        /// over it, both relative to the held folder. With `replace` false an existing file is never replaced.
        func write(_ data: Data, as name: String, replace: Bool = true) throws {
            let temp = "." + name + "." + UUID().uuidString.prefix(8) + ".tmp"
            let file = openat(descriptor, temp, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644)
            guard file >= 0 else { throw Self.failure(errno) }
            var code: Int32 = 0
            data.withUnsafeBytes { bytes in
                var offset = 0
                while offset < bytes.count {
                    let wrote = Darwin.write(file, bytes.baseAddress! + offset, bytes.count - offset)
                    if wrote < 0 { if errno == EINTR { continue }; code = errno; return }
                    offset += wrote
                }
            }
            if close(file) != 0, code == 0 { code = errno }
            guard code == 0 else { unlinkat(descriptor, temp, 0); throw Self.failure(code) }
            Self.beforeRename.withLock { $0[name] }?()
            guard stillInPlace() else { unlinkat(descriptor, temp, 0); throw Failure.outside }
            let moved = replace ? renameat(descriptor, temp, descriptor, name)
                                : renameatx_np(descriptor, temp, descriptor, name, UInt32(RENAME_EXCL))
            guard moved == 0 else {
                let code = errno
                unlinkat(descriptor, temp, 0)
                throw code == EEXIST ? CocoaError(.fileWriteFileExists) : Self.failure(code)
            }
        }
    }
}

// MARK: - Arranging

/// Where every card goes. Pure geometry, so it is tested without drawing anything.
struct BoardPlan: Equatable {
    var frames: [String: CGRect] = [:]
    /// Circles drawn behind the cards (rings), around the origin.
    var rings: [CGFloat] = []
    /// Lines the arrangement itself implies (mind map branches, the order of steps), besides the board's own.
    var implied: [BoardDoc.Edge] = []
    /// Frames of the groups, with room for their title.
    var groups: [String: CGRect] = [:]
    /// Step numbers (steps).
    var numbers: [String: Int] = [:]

    var bounds: CGRect {
        let all = Array(frames.values) + Array(groups.values) + rings.map { CGRect(x: -$0, y: -$0, width: 2 * $0, height: 2 * $0) }
        guard let first = all.first else { return CGRect(x: -200, y: -150, width: 400, height: 300) }
        return all.dropFirst().reduce(first) { $0.union($1) }
    }

    enum Direction { case up, down, left, right }

    /// The card next to `id` that way (the nearest, straight ahead counting more than aside); without a chosen card the
    /// first one in reading order. Lets the board be used with the keyboard alone.
    func neighbour(of id: String?, toward direction: Direction) -> String? {
        guard let id, let from = frames[id] else {
            return frames.min { ($0.value.minY, $0.value.minX, $0.key) < ($1.value.minY, $1.value.minX, $1.key) }?.key
        }
        var best: (key: String, cost: CGFloat)?
        for (key, frame) in frames where key != id {
            let dx = frame.midX - from.midX, dy = frame.midY - from.midY
            let (ahead, aside): (CGFloat, CGFloat) = switch direction {
            case .left: (-dx, dy)
            case .right: (dx, dy)
            case .up: (-dy, dx)
            case .down: (dy, dx)
            }
            guard ahead > 1 else { continue }
            let cost = ahead + 2 * abs(aside)
            if best.map({ cost < $0.cost || (cost == $0.cost && key < $0.key) }) ?? true { best = (key, cost) }
        }
        return best?.key ?? id
    }

    /// The size a card needs for its text and kind.
    static func size(of node: BoardDoc.Node, central: Bool = false) -> CGSize {
        let natural = naturalSize(of: node, central: central)
        guard node.w != nil || node.h != nil else { return natural }
        // A circle stays round whichever side the user pulled.
        if node.kind == .circle { let side = CGFloat(max(node.w ?? 0, node.h ?? 0)); return CGSize(width: side, height: side) }
        return CGSize(width: node.w.map { CGFloat($0) } ?? natural.width, height: node.h.map { CGFloat($0) } ?? natural.height)
    }

    static func naturalSize(of node: BoardDoc.Node, central: Bool = false) -> CGSize {
        let chars = Double(node.text.count) + Double(node.detail?.count ?? 0) * 0.8
        switch node.kind {
        case .title: return CGSize(width: max(320, min(760, chars * 17 + 20)), height: 64)
        case .chart: return CGSize(width: 340, height: 230)
        case .metric: return CGSize(width: 210, height: 118)
        case .circle:
            // Room for the longest word on one line.
            let longest = Double(node.text.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(\.count).max() ?? 1)
            let side = central ? min(300, max(190, longest * 11 + 70)) : max(120, min(220, max(70 + chars * 2.2, longest * 9 + 60)))
            return CGSize(width: side, height: side)
        case .diamond: return CGSize(width: 170, height: 120)
        case .pill: return CGSize(width: max(130, min(260, 40 + chars * 7.5)), height: 46)
        case .sticky:
            return CGSize(width: 180, height: max(150, min(260, 70 + ceil(chars / 18) * 19)))
        case .box:
            let width = central ? 240.0 : 210.0
            return CGSize(width: width, height: max(64, min(260, 36 + ceil(chars / (width / 8.4)) * 19)))
        }
    }

    static func make(_ doc: BoardDoc) -> BoardPlan {
        var plan = BoardPlan()
        let nodes = doc.nodes
        guard !nodes.isEmpty else { return plan }
        let ids = Set(nodes.map(\.id))
        let center = doc.center.flatMap { ids.contains($0) ? $0 : nil }
            ?? nodes.first(where: { $0.parent == nil || !ids.contains($0.parent!) })?.id ?? nodes[0].id
        func size(_ node: BoardDoc.Node) -> CGSize { Self.size(of: node, central: node.id == center && [.mindmap, .rings].contains(doc.arrangement)) }
        // Collected apart from the plan, which the arrangements also get to write into.
        var placed = [String: CGRect]()
        func put(_ node: BoardDoc.Node, at point: CGPoint) {
            let s = size(node)
            placed[node.id] = CGRect(x: point.x - s.width / 2, y: point.y - s.height / 2, width: s.width, height: s.height)
        }

        switch doc.arrangement {
        case .mindmap: mindmap(doc, center: center, put: put, plan: &plan)
        case .rings: rings(doc, center: center, put: put, plan: &plan)
        case .flow: flow(doc, put: put)
        case .steps: steps(doc, put: put, plan: &plan)
        case .columns: columns(doc, size: size, plan: &plan)
        case .dashboard: dashboard(doc, size: size, plan: &plan)
        case .free: dashboard(BoardDoc(nodes: nodes.filter { $0.x == nil || $0.y == nil }), size: size, plan: &plan)
        }
        plan.frames.merge(placed) { _, new in new }
        // Steps: one height for all boxes, so the row reads as one.
        if doc.arrangement == .steps {
            let boxes = nodes.filter { $0.kind == .box }.compactMap { plan.frames[$0.id] }
            let tallest = boxes.map(\.height).max() ?? 0
            for node in nodes where node.kind == .box {
                if let frame = plan.frames[node.id] { plan.frames[node.id] = frame.insetBy(dx: 0, dy: (frame.height - tallest) / 2) }
            }
        }

        // What was placed by hand stays where it was put (top left corner).
        for node in nodes {
            if let x = node.x, let y = node.y {
                let s = size(node)
                plan.frames[node.id] = CGRect(x: x, y: y, width: s.width, height: s.height)
            }
        }
        // Groups around their cards (columns draw their own).
        if doc.arrangement != .columns {
            for group in doc.groups ?? [] {
                let members = nodes.filter { $0.group == group.id }.compactMap { plan.frames[$0.id] }
                guard let first = members.first else { continue }
                let box = members.dropFirst().reduce(first) { $0.union($1) }
                plan.groups[group.id] = CGRect(x: box.minX - 24, y: box.minY - 50, width: box.width + 48, height: box.height + 74)
            }
        }
        return plan
    }

    /// Children by parent; cards without a known parent hang from the centre.
    private static func tree(_ doc: BoardDoc, center: String) -> [String: [String]] {
        let ids = Set(doc.nodes.map(\.id))
        var children = [String: [String]]()
        for node in doc.nodes where node.id != center {
            let parent = node.parent.flatMap { ids.contains($0) && $0 != node.id ? $0 : nil } ?? center
            children[parent, default: []].append(node.id)
        }
        // A loop of parents (a → b → a) would never reach the centre: those hang from the centre directly.
        var reached = Set([center]), queue = [center]
        while let next = queue.popLast() {
            for child in children[next] ?? [] where reached.insert(child).inserted { queue.append(child) }
        }
        for node in doc.nodes where !reached.contains(node.id) {
            for key in children.keys { children[key]?.removeAll { $0 == node.id } }
            children[center, default: []].append(node.id)
            reached.insert(node.id)
        }
        return children
    }

    /// Branches to the right and to the left of the centre, balanced; every twig in its own row, a parent in the
    /// middle of its twigs (like XMind or Miro). Nothing can overlap, however big the map grows.
    private static func mindmap(_ doc: BoardDoc, center: String, put: (BoardDoc.Node, CGPoint) -> Void, plan: inout BoardPlan) {
        let byID = Dictionary(doc.nodes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let children = tree(doc, center: center)
        func leaves(_ id: String) -> Int { (children[id] ?? []).isEmpty ? 1 : (children[id] ?? []).map(leaves).reduce(0, +) }
        func height(_ id: String) -> Double {
            let own = (byID[id].map { size(of: $0).height } ?? 60) + 22
            let below = (children[id] ?? []).map(height).reduce(0, +)
            return max(own, below)
        }
        if let root = byID[center] { put(root, .zero) }
        let rootHalf = byID[center].map { size(of: $0, central: true).width / 2 } ?? 110
        var right = [String](), left = [String](), weightRight = 0, weightLeft = 0
        for id in children[center] ?? [] {
            if weightRight <= weightLeft { right.append(id); weightRight += leaves(id) } else { left.append(id); weightLeft += leaves(id) }
        }
        // Each level as wide as its widest card (a chart, a title), so wide cards never reach into the next level.
        var widths = [Double: [Int: Double]]()
        func measure(_ id: String, depth: Int, sign: Double) {
            widths[sign, default: [:]][depth] = max(widths[sign]?[depth] ?? 210, byID[id].map { size(of: $0).width } ?? 210)
            for child in children[id] ?? [] { measure(child, depth: depth + 1, sign: sign) }
        }
        for (side, sign) in [(right, 1.0), (left, -1.0)] { for id in side { measure(id, depth: 1, sign: sign) } }
        func column(_ depth: Int, sign: Double) -> Double {
            let w = widths[sign] ?? [:]
            // Step by step: one long expression is too much for some compiler versions to type-check.
            var x: Double = rootHalf + 45 + (w[1] ?? 210) / 2
            for d in 1..<max(depth, 1) {
                let here: Double = w[d] ?? 210, next: Double = w[d + 1] ?? 210
                x += here / 2 + 70 + next / 2
            }
            return x
        }
        func place(_ id: String, depth: Int, top: Double, sign: Double) {
            let h = height(id)
            let x = sign * column(depth, sign: sign)
            if let node = byID[id] { put(node, CGPoint(x: x, y: top + h / 2)) }
            let kids = children[id] ?? []
            var y = top + (h - kids.map(height).reduce(0, +)) / 2
            for child in kids {
                place(child, depth: depth + 1, top: y, sign: sign)
                plan.implied.append(.init(from: id, to: child))
                y += height(child)
            }
        }
        for (side, sign) in [(right, 1.0), (left, -1.0)] {
            var y = -side.map(height).reduce(0, +) / 2
            for id in side {
                place(id, depth: 1, top: y, sign: sign)
                plan.implied.append(.init(from: center, to: id))
                y += height(id)
            }
        }
    }

    private static func rings(_ doc: BoardDoc, center: String, put: (BoardDoc.Node, CGPoint) -> Void, plan: inout BoardPlan) {
        let byID = Dictionary(doc.nodes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let children = tree(doc, center: center)
        var depth = [center: 0], queue = [center]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            for child in children[next] ?? [] { depth[child] = (depth[next] ?? 0) + 1; queue.append(child) }
        }
        var rings = [Int: [String]]()
        for node in doc.nodes where node.id != center {
            rings[max(1, node.ring ?? depth[node.id] ?? 1), default: []].append(node.id)
        }
        if let root = byID[center] { put(root, .zero) }
        let centerHalf = byID[center].map { size(of: $0, central: true).width / 2 } ?? 95
        var radius = centerHalf + 20, reach = centerHalf
        for (index, ring) in rings.keys.sorted().enumerated() {
            let members = rings[ring] ?? []
            // Half the diagonal of the largest card: no card of this ring reaches further from its place.
            let half = members.compactMap { byID[$0] }.map { let s = size(of: $0); return hypot(s.width, s.height) / 2 }.max() ?? 70
            // Far enough out that the cards on this ring have room side by side, and clear of the ring inside.
            let around = members.count > 1 ? (2 * half + 20) / (2 * sin(Double.pi / Double(members.count))) : 0
            radius = max(radius + (index == 0 ? 95 : 130), Double(members.count) * 190 / (2 * .pi), reach + half + 24, around)
            reach = radius + half
            plan.rings.append(radius)
            let offset = ring.isMultiple(of: 2) ? Double.pi / Double(max(1, members.count)) : 0
            for (index, id) in members.enumerated() {
                let angle = -Double.pi / 2 + offset + 2 * Double.pi * Double(index) / Double(max(1, members.count))
                if let node = byID[id] { put(node, CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)) }
            }
        }
    }

    private static func flow(_ doc: BoardDoc, put: (BoardDoc.Node, CGPoint) -> Void) {
        let edges = doc.edges ?? []
        var rank = [String: Int]()
        for node in doc.nodes { rank[node.id] = 0 }
        if edges.isEmpty {
            for (index, node) in doc.nodes.enumerated() { rank[node.id] = index }
        } else {
            // Longest path from the start; a loop stops growing after as many rounds as there are cards.
            for _ in 0..<doc.nodes.count {
                var changed = false
                for edge in edges where (rank[edge.to] ?? 0) < (rank[edge.from] ?? 0) + 1 && (rank[edge.from] ?? 0) + 1 < doc.nodes.count {
                    rank[edge.to] = (rank[edge.from] ?? 0) + 1
                    changed = true
                }
                if !changed { break }
            }
        }
        var columns = [Int: [BoardDoc.Node]]()
        for node in doc.nodes { columns[rank[node.id] ?? 0, default: []].append(node) }
        // Each column as wide as its widest card.
        var left = [Int: Double](), x = 0.0, previous: Double?
        for column in columns.keys.sorted() {
            let width = max(210, columns[column]!.map { size(of: $0).width }.max() ?? 210)
            x += previous.map { $0 / 2 + 80 + width / 2 } ?? 0
            left[column] = x
            previous = width
        }
        for (column, members) in columns {
            let heights = members.map { size(of: $0).height + 50 }
            var y = -heights.reduce(0, +) / 2
            for (index, node) in members.enumerated() {
                put(node, CGPoint(x: left[column] ?? 0, y: y + heights[index] / 2))
                y += heights[index]
            }
        }
    }

    private static func steps(_ doc: BoardDoc, put: (BoardDoc.Node, CGPoint) -> Void, plan: inout BoardPlan) {
        let perRow = doc.nodes.count <= 5 ? max(1, doc.nodes.count) : 4
        // Columns as wide and rows as tall as their largest card, with the usual room between them.
        var widths = [Int: Double](), heights = [Int: Double]()
        for (index, node) in doc.nodes.enumerated() {
            let s = size(of: node)
            widths[index % perRow] = max(widths[index % perRow] ?? 0, s.width)
            heights[index / perRow] = max(heights[index / perRow] ?? 0, s.height)
        }
        func offset(_ i: Int, _ sizes: [Int: Double], step: Double, gap: Double) -> Double {
            (0..<i).reduce(0) { x, k in x + max(step, (sizes[k] ?? 0) / 2 + gap + (sizes[k + 1] ?? 0) / 2) }
        }
        for (index, node) in doc.nodes.enumerated() {
            let row = index / perRow, column = index % perRow
            put(node, CGPoint(x: offset(column, widths, step: 270, gap: 60), y: offset(row, heights, step: 230, gap: 60)))
            plan.numbers[node.id] = index + 1
            if index > 0 { plan.implied.append(.init(from: doc.nodes[index - 1].id, to: node.id)) }
        }
    }

    private static func columns(_ doc: BoardDoc, size: (BoardDoc.Node) -> CGSize, plan: inout BoardPlan) {
        var lanes = (doc.groups ?? []).map(\.id)
        for node in doc.nodes where !lanes.contains(node.group ?? "") { if !lanes.contains("") { lanes.append("") } }
        var x = 0.0
        for lane in lanes {
            let members = doc.nodes.filter { node in (node.group ?? "") == lane || (lane.isEmpty && !(doc.groups ?? []).contains { $0.id == node.group }) }
            // A lane as wide as its widest card (a chart is 340), so neighbouring lanes never cover each other.
            let width = max(220, members.map { size($0).width }.max() ?? 220)
            var y = 0.0
            for node in members {
                let s = size(node)
                plan.frames[node.id] = CGRect(x: x + (width - s.width) / 2, y: y, width: s.width, height: s.height)
                y += s.height + 16
            }
            if !lane.isEmpty { plan.groups[lane] = CGRect(x: x - 14, y: -58, width: width + 28, height: max(200, y + 72)) }
            x += width + 30
        }
    }

    /// Cards in rows, wide ones (charts) taking their room; also the fallback for anything without a place.
    private static func dashboard(_ doc: BoardDoc, size: (BoardDoc.Node) -> CGSize, plan: inout BoardPlan) {
        let width = 1100.0
        var x = 0.0, y = 0.0, rowHeight = 0.0
        // Titles first, each on its own row.
        for node in doc.nodes.sorted(by: { ($0.kind == .title ? 0 : 1) < ($1.kind == .title ? 0 : 1) }) {
            let s = size(node)
            if node.kind == .title || x + s.width > width, x > 0 { x = 0; y += rowHeight + 22; rowHeight = 0 }
            plan.frames[node.id] = CGRect(x: x, y: y, width: s.width, height: s.height)
            rowHeight = max(rowHeight, s.height)
            x += s.width + 22
            if node.kind == .title { x = width + 1 }
        }
    }
}
