import CryptoKit
import Darwin
import Foundation

/// Where an entry came from. The app writes it at the end of the entry's line as an Obsidian comment, which
/// Obsidian hides in its reading view: "%%mochi:1 agent=<id> reach=fc from=<project>%%" or "%%mochi:1 user%%".
/// scripts/memory.py reads the same format; both readers must stay alike.
struct MemorySource: Equatable {
    /// Typed by the user in the app.
    var user = false
    /// The stable id of the agent that saved it.
    var agent: String?
    /// What that agent's session could do when it saved: f full access, c computer use, x coordinator.
    var reach = ""
    /// The project the agent worked in, as a short hash of its folder.
    var from: String?
    /// Confirmed by the user: every agent may get it.
    var confirmed = false

    static let prefix = "%%mochi:1"

    var marker: String {
        var parts = [Self.prefix]
        if user { parts.append("user") }
        if let agent { parts += ["agent=" + agent, "reach=" + (reach.isEmpty ? "-" : reach)] }
        if let from { parts.append("from=" + from) }
        if confirmed { parts.append("ok") }
        return parts.joined(separator: " ") + "%%"
    }

    /// nil when the marker is not exactly in the form the app writes.
    static func parse(_ marker: String) -> MemorySource? {
        guard marker.hasPrefix(prefix + " "), marker.hasSuffix("%%"), marker.count > prefix.count + 3 else { return nil }
        var source = MemorySource(), seen = Set<String>()
        for token in marker.dropFirst(prefix.count + 1).dropLast(2).split(separator: " ").map(String.init) {
            let key = String(token.prefix { $0 != "=" })
            guard seen.insert(key).inserted else { return nil }
            let value = String(token.dropFirst(key.count + 1))
            switch key {
            case "user" where token == key: source.user = true
            case "ok" where token == key: source.confirmed = true
            case "agent" where UUID(uuidString: value) != nil: source.agent = value.uppercased()
            case "reach" where value == "-" || (!value.isEmpty && Set(value).count == value.count && value.allSatisfy { "fcx".contains($0) }):
                source.reach = value == "-" ? "" : value
            case "from" where value.count == 16 && value.allSatisfy(\.isHexDigit): source.from = value.lowercased()
            default: return nil
            }
        }
        // Exactly one of the two, and an agent always with its reach.
        guard source.user != (source.agent != nil), source.agent == nil || seen.contains("reach") else { return nil }
        return source
    }

    /// The short, stable key of a project folder: the same as `project_key` in scripts/memory.py.
    static func key(of project: String) -> String {
        var resolved = project
        if let real = realpath(project, nil) { resolved = String(cString: real); free(real) }
        return SHA256.hash(data: Data(resolved.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

/// One line of Mochi Memory: a fact, who saved it and when (empty for lines the user wrote).
struct MemoryEntry: Identifiable, Equatable {
    let note: URL
    /// Line in its note; stable until the note changes.
    let line: Int
    var text: String
    var author: String?
    var date: String?
    /// The app's marker; nil for a line without one.
    var source: MemorySource?
    /// A marker was there but not in the app's form: where the line came from is unknown.
    var broken = false

    var id: String { note.path + "#\(line)" }
    /// The user's own: typed in the app, or written by hand without a byline.
    var byUser: Bool { source?.user == true || (source == nil && !broken && author == nil) }
    /// From an agent (or of unknown origin) and not confirmed by the user yet. Agents with more rights than its
    /// author, and agents of other projects for facts about the user, get it only once it is confirmed.
    var unconfirmed: Bool { !byUser && source?.confirmed != true }
}

/// A note of Mochi Memory: one about the user, or one per project.
struct MemoryNote: Identifiable, Equatable {
    enum Kind: Equatable { case profile, project }
    let url: URL
    let kind: Kind
    let title: String
    /// Project folder for project notes.
    let project: String?
    var entries: [MemoryEntry]
    var id: String { url.path }
}

/// Mochi Memory: plain Markdown notes in a folder the user may open in Obsidian. The app is the only writer on
/// behalf of agents (they ask through their post tool); the user edits freely, in Obsidian or in the app.
@MainActor final class MemoryStore: ObservableObject {
    @Published private(set) var notes = [MemoryNote]()
    @Published private(set) var folder: URL
    nonisolated static let profileTitle = "About me"
    static let profileIntro = "What your agents remember about you. You can change or delete any line."
    static let projectIntro = "What your agents remember about this squad. About the person: [[\(profileTitle)]]"
    /// Intros earlier versions wrote: notes that still carry one hold nothing but the app's own lines as well.
    static let earlierIntros = ["What the team remembers about this project. About the person: [[\(profileTitle)]]"]

    enum Failure: LocalizedError {
        case empty, tooLong, secret, duplicate, unwritable, full, changed
        var errorDescription: String? {
            switch self {
            case .empty: return t("There is nothing to remember.", "Es gibt nichts zu merken.")
            case .tooLong: return t("Too long for one entry: save one short sentence (at most \(MemoryStore.maxEntry) characters).",
                                    "Zu lang für einen Eintrag: speichere einen kurzen Satz (höchstens \(MemoryStore.maxEntry) Zeichen).")
            case .secret: return t("This looks like a password, key or token. Mochi Memory does not keep things like that.",
                                   "Das sieht nach einem Passwort, Schlüssel oder Token aus. So etwas behält Mochi Memory nicht.")
            case .duplicate: return t("This is already in memory.", "Das steht schon im Gedächtnis.")
            case .unwritable: return t("The memory folder cannot be written.", "In den Gedächtnis-Ordner kann nicht geschrieben werden.")
            case .full: return t("This note is full. Tidy it up first, or start a new note in Obsidian.", "Diese Notiz ist voll. Räum sie erst auf, oder leg in Obsidian eine neue Notiz an.")
            case .changed: return t("The note was changed elsewhere in the meantime. Look again and try once more.",
                                    "Die Notiz wurde zwischendurch woanders geändert. Schau noch einmal und versuch es erneut.")
            }
        }
    }

    /// Longest entry: the same limit for saving and for the briefing.
    nonisolated static let maxEntry = 400
    /// Largest note that is read or written.
    nonisolated static let maxNote = 512 * 1024

    init(folder: URL) {
        self.folder = folder
        PreviewLocks.update(memory: folder)
        reload()
    }

    /// ~/Mochi Memory unless the user chose another folder (for example a folder in their Obsidian vault).
    static func folder(chosen: String?) -> URL {
        if let chosen, chosen.hasPrefix("/") { return URL(fileURLWithPath: chosen, isDirectory: true) }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Mochi Memory", isDirectory: true)
    }

    func use(_ folder: URL) {
        self.folder = folder
        PreviewLocks.update(memory: folder)
        reload()
    }

    func reload() {
        let fresh = Self.markdown(in: folder).compactMap(Self.read)
        if fresh != notes { notes = fresh }
    }

    var profile: MemoryNote? { notes.first { $0.kind == .profile } }
    func note(for project: String) -> MemoryNote? { notes.first { $0.project == project } }

    /// Everything about the user (nil) or a project, from every note about it: the app shows what agents get.
    func entries(for project: String?) -> [MemoryEntry] {
        notes.filter { project == nil ? $0.kind == .profile : $0.project == project }.flatMap(\.entries)
    }

    /// Saves a fact in the project's note, or in the note about the user. Returns the note it went into.
    @discardableResult
    func remember(_ raw: String, project: String?, author: String, source: MemorySource, date: Date = Date()) throws -> MemoryNote {
        let text = Self.clean(raw)
        guard !text.isEmpty else { throw Failure.empty }
        guard text.count <= Self.maxEntry else { throw Failure.tooLong }
        guard !Self.looksSecret(text) else { throw Failure.secret }
        // The folder may have changed outside the app (Obsidian): look again before choosing or creating a note.
        reload()
        guard !entries(for: project).contains(where: { $0.text.caseInsensitiveCompare(text) == .orderedSame }) else { throw Failure.duplicate }
        let url = try ensureNote(project: project)
        let data = try Self.data(of: url)
        guard Self.note(from: data, at: url) != nil else { throw Failure.changed }
        var lines = Self.lines(of: data)
        while lines.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { lines.removeLast() }
        let day = date.formatted(.iso8601.year().month().day())
        let name = author.replacingOccurrences(of: "·", with: "").replacingOccurrences(of: "%%", with: "%").trimmingCharacters(in: .whitespaces)
        lines.append("- " + text + " · " + (name.isEmpty ? "Agent" : name) + " · " + day + " " + source.marker)
        try Self.write(lines.joined(separator: "\n") + "\n", to: url, replacing: data)
        reload()
        guard let note = Self.read(url) else { throw Failure.changed }
        return note
    }

    /// Changes or removes (nil) one entry; the rest of the note stays exactly as it was. A fact the user corrects
    /// counts as confirmed by them.
    func edit(_ entry: MemoryEntry, to text: String?) throws {
        if let text {
            let cleaned = Self.clean(text)
            if !cleaned.isEmpty {
                guard cleaned.count <= Self.maxEntry else { throw Failure.tooLong }
                guard !Self.looksSecret(cleaned) else { throw Failure.secret }
                return try change(entry, to: Self.line(entry, text: cleaned, confirmed: true))
            }
        }
        try change(entry, to: nil)
    }

    /// The user vouches for a fact an agent saved: from now on every agent may get it.
    func confirm(_ entry: MemoryEntry) throws {
        try change(entry, to: Self.line(entry, text: entry.text, confirmed: true))
    }

    /// Finds the entry by its line and everything the line says (text, byline, date and marker), only below the
    /// note's properties. If the note changed meanwhile and that line is not there exactly once, nothing happens.
    private func change(_ entry: MemoryEntry, to replacement: String?) throws {
        let data = try Self.data(of: entry.note)
        var lines = Self.lines(of: data)
        let body = Self.frontMatter(lines).body
        func same(_ index: Int) -> Bool {
            guard index >= body, index < lines.count, let found = Self.parse(line: lines[index], index: index, note: entry.note) else { return false }
            return found.text == entry.text && found.author == entry.author && found.date == entry.date
                && found.source == entry.source && found.broken == entry.broken
        }
        var index = entry.line
        if !same(index) {
            let found = lines.indices.filter(same)
            guard found.count == 1 else { reload(); throw Failure.changed }
            index = found[0]
        }
        if let replacement { lines[index] = replacement } else { lines.remove(at: index) }
        try Self.write(lines.joined(separator: "\n"), to: entry.note, replacing: data)
        reload()
    }

    private static func line(_ entry: MemoryEntry, text: String, confirmed: Bool) -> String {
        var source = entry.source
        if confirmed, !entry.byUser {
            // An agent's fact keeps its origin and is marked confirmed; one of unknown origin becomes the user's.
            if source?.agent != nil { source?.confirmed = true } else { source = MemorySource(user: true) }
        }
        let trailer = [entry.author, entry.date].compactMap { $0 }.joined(separator: " · ")
        return "- " + text + (trailer.isEmpty ? "" : " · " + trailer) + (source.map { " " + $0.marker } ?? "")
    }

    // MARK: Moving to another folder

    struct Move: Equatable {
        /// The memory now lives in the new folder.
        var switched: Bool
        /// Files that could not be moved or that changed while moving, as paths inside the old folder; they stay there.
        var stayed: [String]
        /// Files and folders whose name was already taken in the new folder, as paths inside it: both are kept, the
        /// moved one under this name ("Name (Mochi).md").
        var renamed: [String] = []
    }

    /// Moves the whole memory to another folder: every note and folder in it (the notes about the user and the squads,
    /// daily notes, inbox, processes, archive, the user's own notes, documents and attachments), in the same folder
    /// structure. Hidden files and links stay where they are. A note about the user or a squad that exists in both
    /// places is merged when it holds nothing but what the app writes. Nothing in the new folder is ever written over:
    /// on a name clash both are kept, the moved one as "Name (Mochi).md", and `renamed` says so. Everything is written
    /// to the new folder first: if any of that fails, all of it is undone and the memory stays where it was. Only then
    /// are the old files removed; one that changed meanwhile stays, so the change is not lost. The kept versions of the
    /// notes move along (`keeper`).
    func move(to target: URL, keeper: MemoryKeeper? = nil) -> Move {
        let fm = FileManager.default
        try? fm.createDirectory(at: target, withIntermediateDirectories: true)
        // The same folder under another path (a link): nothing to move.
        if Self.sameItem(target, folder) {
            use(target)
            return Move(switched: true, stayed: [])
        }
        // The documents must be able to follow before anything moves: a file called "Unterlagen" (or a topic name
        // taken by a file) in the target would leave them behind while the memory already used the new folder.
        guard MemoryDocuments.canMove(from: folder, to: target) else {
            return Move(switched: false, stayed: [MemoryDocuments.folderName])
        }
        struct Planned { var url: URL; var data: Data; var original: Data?; var note: MemoryNote }
        struct Copy { var from: URL; var to: URL; var relative: String; var stamp: [FileAttributeKey: Any]? }
        var targets = Self.markdown(in: target).compactMap { url -> Planned? in
            guard let data = AppPaths.readSmallFile(url, limit: Self.maxNote), let note = Self.note(from: data, at: url) else { return nil }
            return Planned(url: url, data: data, original: data, note: note)
        }
        func exists(_ url: URL) -> Bool { var info = stat(); return lstat(url.path, &info) == 0 }
        func isFolder(_ url: URL) -> Bool { var info = stat(); return lstat(url.path, &info) == 0 && (info.st_mode & S_IFMT) == S_IFDIR }
        let inside = target.resolvingSymlinksInPath().path.lowercased()
        func inTarget(_ url: URL) -> String { String(url.path.dropFirst(target.path.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/")) }
        // Paths given out in this move (lowercased, as most Macs ignore case in names): two moved files never meet.
        var given = Set<String>()
        var renamed = [String]()
        /// The wanted place, or when its name is taken "Name (Mochi).md", "Name (Mochi 2).md", …
        func free(_ wanted: URL) -> URL {
            func taken(_ url: URL) -> Bool { exists(url) || given.contains(url.path.lowercased()) }
            var url = wanted
            if taken(wanted) {
                let ext = wanted.pathExtension, stem = ext.isEmpty ? wanted.lastPathComponent : wanted.deletingPathExtension().lastPathComponent
                var number = 1
                repeat {
                    let name = stem + (number == 1 ? " (Mochi)" : " (Mochi \(number))") + (ext.isEmpty ? "" : "." + ext)
                    url = wanted.deletingLastPathComponent().appendingPathComponent(name, isDirectory: wanted.hasDirectoryPath)
                    number += 1
                } while taken(url)
                renamed.append(inTarget(url))
            }
            given.insert(url.path.lowercased())
            return url
        }
        var sources = [(url: URL, data: Data, relative: String)]()
        var copies = [Copy](), folders = [(from: URL, to: URL)](), stayed = [String](), versions = [(from: String, to: String)]()
        // Where everything in the old folder goes, folder by folder.
        func walk(_ dir: URL, into place: URL, relative: String, archived: Bool) {
            for name in ((try? fm.contentsOfDirectory(atPath: dir.path)) ?? []).sorted() where !name.hasPrefix(".") {
                let item = dir.appendingPathComponent(name), path = relative.isEmpty ? name : relative + "/" + name
                var info = stat()
                guard lstat(item.path, &info) == 0 else { stayed.append(path); continue }
                switch info.st_mode & S_IFMT {
                case S_IFDIR:
                    // The new folder inside the old one: it is not moved into itself, and a folder around it (say the
                    // vault, when the memory was its parent folder) stays where it is and is reported.
                    if Self.sameItem(item, target) { continue }
                    if inside.hasPrefix(item.resolvingSymlinksInPath().path.lowercased() + "/") { stayed.append(path); continue }
                    var into = place.appendingPathComponent(name, isDirectory: true)
                    // A folder of that name is joined; a file or link of that name is kept, the folder gets a new name.
                    if isFolder(into), !given.contains(into.path.lowercased()) { given.insert(into.path.lowercased()) } else { into = free(into) }
                    folders.append((item, into))
                    walk(item, into: into, relative: path, archived: archived || (relative.isEmpty && VaultLayout.archive.contains(name)))
                case S_IFREG:
                    let wanted = place.appendingPathComponent(name)
                    if item.pathExtension == "md", !archived, let data = AppPaths.readSmallFile(item, limit: Self.maxNote),
                       let note = Self.note(from: data, at: item), !targets.contains(where: { Self.sameItem($0.url, item) }) {
                        sources.append((item, data, path))
                        let twin = targets.firstIndex { $0.note.kind == note.kind && (note.kind == .profile || $0.note.project == note.project) }
                        if let twin, Self.onlyEntries(data) {
                            var lines = Self.lines(of: targets[twin].data)
                            while lines.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { lines.removeLast() }
                            let known = Set(targets[twin].note.entries.map { $0.text.lowercased() })
                            let source = Self.lines(of: data)
                            lines += note.entries.filter { !known.contains($0.text.lowercased()) }.map { source[$0.line] }
                            let merged = Data((lines.joined(separator: "\n") + "\n").utf8)
                            if merged.count <= Self.maxNote, let mergedNote = Self.note(from: merged, at: targets[twin].url) {
                                targets[twin].data = merged
                                targets[twin].note = mergedNote
                                continue
                            }
                        }
                        // Kept whole, in its folder, under a free name.
                        let url = free(wanted)
                        versions.append((path, inTarget(url)))
                        targets.append(Planned(url: url, data: data, original: nil, note: Self.note(from: data, at: url) ?? note))
                    } else {
                        let url = free(wanted)
                        if item.pathExtension == "md" { versions.append((path, inTarget(url))) }
                        copies.append(Copy(from: item, to: url, relative: path, stamp: try? fm.attributesOfItem(atPath: item.path)))
                    }
                default:
                    // Links and other special files are not followed; they stay and are reported.
                    stayed.append(path)
                }
            }
        }
        walk(folder.resolvingSymlinksInPath(), into: target, relative: "", archived: false)
        // Write everything; on the first failure undo what was written.
        var made = [URL](), written = [Planned](), copied = [URL]()
        func undo() {
            for url in copied.reversed() { try? fm.removeItem(at: url) }
            for done in written.reversed() {
                if let original = done.original { try? original.write(to: done.url, options: .atomic) } else { try? fm.removeItem(at: done.url) }
            }
            for url in made.reversed() { rmdir(url.path) }
        }
        do {
            for pair in folders where !isFolder(pair.to) {
                try fm.createDirectory(at: pair.to, withIntermediateDirectories: false)
                made.append(pair.to)
            }
            for planned in targets where planned.data != planned.original {
                if let original = planned.original {
                    try Self.write(planned.data, to: planned.url, replacing: original)
                } else {
                    try planned.data.write(to: planned.url, options: .withoutOverwriting)
                }
                written.append(planned)
            }
            for copy in copies {
                try fm.copyItem(at: copy.from, to: copy.to)
                copied.append(copy.to)
            }
        } catch {
            undo()
            return Move(switched: false, stayed: sources.map(\.relative) + copies.map(\.relative))
        }
        // Everything is in the new folder. A file changed meanwhile stays where it is, so the change is not lost.
        for source in sources {
            let now = AppPaths.readSmallFile(source.url, limit: Self.maxNote)
            if now != source.data || (try? fm.removeItem(at: source.url)) == nil { stayed.append(source.relative) }
        }
        for copy in copies {
            let now = try? fm.attributesOfItem(atPath: copy.from.path)
            let same = copy.stamp != nil && now?[.size] as? NSNumber == copy.stamp?[.size] as? NSNumber
                && now?[.modificationDate] as? Date == copy.stamp?[.modificationDate] as? Date
            if !same || (try? fm.removeItem(at: copy.from)) == nil { stayed.append(copy.relative) }
        }
        // Folders left empty go; the old memory folder itself stays.
        for pair in folders.reversed() { rmdir(pair.from.path) }
        keeper?.carried(versions, from: folder, to: target)
        use(target)
        return Move(switched: true, stayed: stayed, renamed: renamed)
    }

    /// True when a note holds only what the app writes itself: its two properties, title, intro, entries and blank
    /// lines. Such a note can be merged into another without losing anything.
    static func onlyEntries(_ data: Data) -> Bool {
        let lines = lines(of: data)
        let head = frontMatter(lines)
        guard head.body >= 2 else { return false }
        // Every property line is one of the app's own: no lists, no nested values, no other properties.
        guard lines[1..<(head.body - 1)].allSatisfy({ line in
            line.trimmingCharacters(in: .whitespaces).isEmpty
                || (!line.hasPrefix(" ") && !line.hasPrefix("\t") && ["mochi", "project"].contains(line.prefix { $0 != ":" }.lowercased()))
        }) else { return false }
        return lines[head.body...].allSatisfy { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            return trimmed.isEmpty || trimmed.hasPrefix("# ") || trimmed == profileIntro || trimmed == projectIntro
                || earlierIntros.contains(trimmed) || appIntro(trimmed) || parse(line: line, index: 0) != nil
        }
    }

    /// The same file system object, also when reached by different paths (links, a second mount point).
    static func sameItem(_ a: URL, _ b: URL) -> Bool {
        func real(_ url: URL) -> String {
            guard let resolved = realpath(url.path, nil) else { return url.standardizedFileURL.path }
            defer { free(resolved) }
            return String(cString: resolved)
        }
        let left = real(a), right = real(b)
        if left == right { return true }
        let key = URLResourceKey.fileResourceIdentifierKey
        guard let one = (try? URL(fileURLWithPath: left).resourceValues(forKeys: [key]))?.fileResourceIdentifier as? NSObject,
              let two = (try? URL(fileURLWithPath: right).resourceValues(forKeys: [key]))?.fileResourceIdentifier else { return false }
        return one.isEqual(two)
    }

    // MARK: Files

    /// The Markdown files directly in a folder; the folder itself may be a link (to a vault elsewhere).
    /// Every note of the vault, in subfolders too (like memory.vault_notes): not in hidden folders nor in the archive,
    /// links not followed, at most VaultFile.maxFiles.
    nonisolated static func markdown(in folder: URL) -> [URL] {
        let root = folder.resolvingSymlinksInPath()
        var found = [URL]()
        func walk(_ url: URL, top: Bool) {
            let names = ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []).sorted()
            for name in names where !name.hasPrefix(".") {
                guard found.count < VaultFile.maxFiles else { return }
                let item = url.appendingPathComponent(name)
                var info = stat()
                guard lstat(item.path, &info) == 0 else { continue }
                if (info.st_mode & S_IFMT) == S_IFDIR {
                    if top, VaultLayout.archive.contains(name) { continue }
                    walk(item, top: false)
                } else if (info.st_mode & S_IFMT) == S_IFREG, item.pathExtension == "md" {
                    found.append(item)
                }
            }
        }
        walk(root, top: true)
        return found
    }

    static func data(of url: URL) throws -> Data {
        guard let data = AppPaths.readSmallFile(url, limit: maxNote) else { throw Failure.changed }
        return data
    }

    static func lines(of data: Data) -> [String] {
        String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
    }

    /// One line, without line breaks or the app's comment markers.
    private static func clean(_ raw: String) -> String {
        raw.components(separatedBy: .newlines).joined(separator: " ").replacingOccurrences(of: "%%", with: "%")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The note about the user, so a freshly connected vault opens on something.
    /// The vault's layout for these squads: its folders, an overview note per squad in "02 Squads/<Squad>", and squad
    /// notes of earlier versions (on the top level) moved into their folder. Nothing is overwritten; a note whose place is
    /// taken stays where it is.
    func arrange(projects: [URL]) {
        let fm = FileManager.default
        guard (try? fm.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else { return }
        for name in VaultLayout.folders(in: folder) { try? fm.createDirectory(at: folder.appendingPathComponent(name, isDirectory: true), withIntermediateDirectories: true) }
        reload()
        for note in notes where note.kind == .project && note.url.deletingLastPathComponent().standardizedFileURL == folder.resolvingSymlinksInPath().standardizedFileURL {
            guard let project = note.project else { continue }
            let name = Self.fileName(URL(fileURLWithPath: project).lastPathComponent)
            let home = folder.appendingPathComponent(VaultLayout.squads).appendingPathComponent(name, isDirectory: true)
            let target = home.appendingPathComponent(name + ".md")
            guard !fm.fileExists(atPath: target.path) else { continue }
            try? fm.createDirectory(at: home, withIntermediateDirectories: true)
            try? fm.moveItem(at: note.url, to: target)
        }
        reload()
        // The note about the user first: the overview notes link to it by its real name.
        _ = try? ensureNote(project: nil)
        reload()
        for project in projects { _ = try? ensureNote(project: project.path) }
        reload()
    }

    func ensureProfile() throws {
        _ = try ensureNote(project: nil)
        reload()
    }

    /// The intros the app writes into new notes since the vault update (in the interface's language).
    static var newProfileIntro: String { t("What your agents remember about you. You can change or delete any line.",
                                           "Was deine Agenten sich über dich merken. Du kannst jede Zeile ändern oder löschen.") }
    static func overviewIntro(_ squad: String, profile: String) -> String {
        t("Overview of \(squad): agents read this note first. Link every note of this squad here. About the person: [[\(profile)]]",
          "Übersicht von \(squad): Agenten lesen diese Notiz zuerst. Verlinke hier jede Notiz dieses Squads. Über die Person: [[\(profile)]]")
    }

    /// A line the app wrote itself as an intro, in either language.
    static func appIntro(_ line: String) -> Bool {
        line.hasPrefix("Overview of ") || line.hasPrefix("Übersicht von ")
            || line == "What your agents remember about you. You can change or delete any line."
            || line == "Was deine Agenten sich über dich merken. Du kannst jede Zeile ändern oder löschen."
    }

    /// The note for a project (or the user), created with its properties on first use.
    private func ensureNote(project: String?) throws -> URL {
        if let project, let note = note(for: project) { return note.url }
        if project == nil, let profile { return profile.url }
        // A new note about the user is named in the interface's language; an existing one keeps its name (links to it).
        let title = project.map { URL(fileURLWithPath: $0).lastPathComponent } ?? t(Self.profileTitle, "Über mich")
        // A squad's note is its overview note, in its own folder under "02 Squads"; the note about the user stays on top.
        let home = project == nil ? folder : folder.appendingPathComponent(VaultLayout.squads, isDirectory: true)
            .appendingPathComponent(Self.fileName(title), isDirectory: true)
        try? FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        var url = home.appendingPathComponent(Self.fileName(title) + ".md")
        var number = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = home.appendingPathComponent(Self.fileName(title) + " \(number).md"); number += 1
        }
        let profileName = profile?.url.deletingPathExtension().lastPathComponent ?? t(Self.profileTitle, "Über mich")
        let head = project.map { "---\nmochi: project\nproject: \(Self.quoted($0))\n---\n# \(Self.fileName(title))\n\n\(Self.overviewIntro(Self.fileName(title), profile: profileName))\n\n" }
            ?? "---\nmochi: profile\n---\n# \(Self.fileName(title))\n\n\(Self.newProfileIntro)\n\n"
        do { try Data(head.utf8).write(to: url, options: .withoutOverwriting) } catch { throw Failure.unwritable }
        return url
    }

    /// Writes a note only if it still holds what was read (`replacing`), so a change made elsewhere meanwhile is
    /// never overwritten.
    private static func write(_ text: String, to url: URL, replacing original: Data) throws {
        try write(Data(text.utf8), to: url, replacing: original)
    }

    private static func write(_ data: Data, to url: URL, replacing original: Data) throws {
        guard data.count <= maxNote else { throw Failure.full }
        guard AppPaths.readSmallFile(url, limit: maxNote) == original else { throw Failure.changed }
        do { try data.write(to: url, options: .atomic) } catch { throw Failure.unwritable }
    }

    /// A YAML string in double quotes. Backslashes, quotes and every control character (line breaks too) are
    /// escaped, so any folder name comes back exactly as it was.
    static func quoted(_ value: String) -> String {
        var result = "\""
        for scalar in value.unicodeScalars {
            switch scalar {
            case "\\": result += "\\\\"
            case "\"": result += "\\\""
            case "\n": result += "\\n"
            case "\r": result += "\\r"
            case "\t": result += "\\t"
            default:
                if scalar.value < 0x20 || scalar.value == 0x7F { result += String(format: "\\u%04X", scalar.value) } else { result.unicodeScalars.append(scalar) }
            }
        }
        return result + "\""
    }

    /// The value of a property: one pair of outer quotes is removed and the escapes of `quoted` are undone.
    static func unquoted(_ raw: String) -> String {
        let value = raw.trimmingCharacters(in: .whitespaces)
        guard value.count >= 2, let first = value.first, first == value.last, first == "\"" || first == "'" else { return value }
        let inner = String(value.dropFirst().dropLast())
        guard first == "\"" else { return inner.replacingOccurrences(of: "''", with: "'") }
        var result = String.UnicodeScalarView()
        var scalars = inner.unicodeScalars.makeIterator()
        while let scalar = scalars.next() {
            guard scalar == "\\", let next = scalars.next() else { result.append(scalar); continue }
            switch next {
            case "n": result.append("\n")
            case "r": result.append("\r")
            case "t": result.append("\t")
            case "0": result.append("\0")
            case "u", "x":
                var hex = ""
                for _ in 0..<(next == "u" ? 4 : 2) { if let digit = scalars.next() { hex.unicodeScalars.append(digit) } }
                if let code = UInt32(hex, radix: 16), let decoded = Unicode.Scalar(code) { result.append(decoded) } else { result.append(contentsOf: hex.unicodeScalars) }
            default: result.append(next)
            }
        }
        return String(result)
    }

    static func fileName(_ title: String) -> String {
        let cleaned = title.components(separatedBy: CharacterSet(charactersIn: "/\\:*?\"<>|#^[]")).joined(separator: " ")
            .components(separatedBy: .controlCharacters).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return cleaned.isEmpty ? "Project" : String(cleaned.prefix(60))
    }

    /// Passwords, keys and tokens are kept out of memory. This is pattern matching: it catches the usual forms,
    /// not every possible one.
    nonisolated static func looksSecret(_ text: String) -> Bool { !SecretFilter.ranges(in: text).isEmpty }

    /// The top-level properties of a note and the line its body starts at. Indented lines and list items belong to
    /// a property above them and are never read as properties of their own (the same rule as scripts/memory.py).
    static func frontMatter(_ lines: [String]) -> (props: [String: String], body: Int) {
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return ([:], 0) }
        var props = [String: String]()
        for line in lines[1..<end] where !line.hasPrefix(" ") && !line.hasPrefix("\t") && !line.hasPrefix("-") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            if !key.isEmpty { props[key] = unquoted(String(line[line.index(after: colon)...])) }
        }
        return (props, end + 1)
    }

    static func read(_ url: URL) -> MemoryNote? {
        guard let data = AppPaths.readSmallFile(url, limit: maxNote) else { return nil }
        return note(from: data, at: url)
    }

    static func note(from data: Data, at url: URL) -> MemoryNote? {
        guard String(data: data, encoding: .utf8) != nil else { return nil }
        let lines = lines(of: data)
        let head = frontMatter(lines)
        let kind: MemoryNote.Kind
        switch head.props["mochi"] {
        case "profile": kind = .profile
        case "project" where !(head.props["project"] ?? "").isEmpty: kind = .project
        default: return nil
        }
        let title = lines.dropFirst(head.body).first { $0.hasPrefix("# ") }.map { String($0.dropFirst(2)).trimmingCharacters(in: .whitespaces) }
            ?? url.deletingPathExtension().lastPathComponent
        let entries = lines.enumerated().dropFirst(head.body).compactMap { parse(line: $0.element, index: $0.offset, note: url) }
        return MemoryNote(url: url, kind: kind, title: title, project: kind == .project ? head.props["project"] : nil, entries: entries)
    }

    /// "- text · author · 2026-11-27 %%mochi:1 …%%", or any other bullet the user wrote. Links ("- [[…]]") are not
    /// entries. Only a marker at the very end of the line counts, so a fact cannot bring its own.
    static func parse(line: String, index: Int, note: URL = URL(fileURLWithPath: "/")) -> MemoryEntry? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("+ ") else { return nil }
        var body = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        var source: MemorySource?, broken = false
        if body.hasSuffix("%%"), let start = body.range(of: "%%mochi", options: .backwards) {
            source = MemorySource.parse(String(body[start.lowerBound...]))
            broken = source == nil
            body = String(body[..<start.lowerBound]).trimmingCharacters(in: .whitespaces)
        }
        guard !body.isEmpty, !body.hasPrefix("[[") else { return nil }
        let parts = body.components(separatedBy: " · ")
        if parts.count >= 3, let day = parts.last, day.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil {
            let author = parts[parts.count - 2].trimmingCharacters(in: .whitespaces)
            return MemoryEntry(note: note, line: index, text: parts.dropLast(2).joined(separator: " · "), author: author.isEmpty ? nil : author,
                               date: day, source: source, broken: broken || author.isEmpty)
        }
        return MemoryEntry(note: note, line: index, text: body, author: nil, date: nil, source: source, broken: broken)
    }
}

/// What looks like a password, key or token in a line. Only the secret part counts, so the rest of the line can stay:
/// "Passwort für Netflix: hunter22" loses "hunter22", nothing else. File paths, web addresses and long names made of
/// words are no secrets. scripts/memory.py (secret_spans) follows the same rules; both must stay alike.
enum SecretFilter {
    /// A word that names a secret, then (maybe "für Netflix") ":" or "=", then the secret.
    nonisolated static let named = #"(?i)\b(?:password|passwort|kennwort|passwd|pwd|pw|pin(?:-?code)?|api[_ -]?key|secret|geheimnis|token|zugangsdaten|zugangscode)\b[*_]*"#
        + between + #"[*_]*\s*[:=][\s*_]*"# + value
    /// "My Netflix password is hunter2", "Das Kennwort von X ist Y".
    nonisolated static let said = #"(?i)\b(?:password|passwort|kennwort|passwd|pin(?:-?code)?|api[_ -]?key|token|zugangscode)\b[*_]*"#
        + between + #"\s+(?:is|ist|lautet|heißt|heisst|was|war)(?:\s*[:=]|\s)[\s*_]*"# + value
    /// "für Netflix", "of the shop account": a short phrase that names what the secret is for.
    nonisolated static let between = #"(?:\s+(?:für|fuer|fürs|von|vom|bei|beim|zu|zum|zur|des|der|die|das|dem|den|im|in|for|of|at|on|to|from|auf)(?:\s+[^\s:=]+){0,3}?)?"#
    /// The secret itself: one word, but not one that only says something about it ("Passwort ist abgelaufen"), not the
    /// marker that already replaced it and not the byline of an entry. Markdown emphasis around the label or the value
    /// ("**Passwort:** hunter22") is passed over.
    nonisolated static let value = #"(?![‹·*_])(?!(?:"# + ordinary + #")(?!\w))(\S+)"#
    nonisolated static let ordinary = "zu|nicht|not|too|falsch|wrong|abgelaufen|expired|korrekt|correct|richtig|geändert|changed|gespeichert|stored|saved"
        + "|sicher|safe|secure|unsicher|insecure|weak|schwach|stark|strong|neu|new|leer|empty|jetzt|now|noch|still|a|an|the|ein|eine|einen"
        + "|der|die|das|dein|deine|mein|meine|my|your|da|there|hier|here|bekannt|unbekannt|vergessen|forgotten|ungültig|invalid|gültig|valid"
        + "|required|erforderlich|nötig|needed|im|in|on|auf|siehe|see|bitte|please|steht|liegt|und|and|oder|or|per|via|wie|like"
        + "|zurückgesetzt|reset|gesperrt|locked|geheim|secret|privat|private|is|ist|was|war|nur|only|immer|always|also|auch|wird|will"
        + "|muss|must|should|soll|sollte|kann|can|ändern|change|vergeben|set|gesetzt|missing|fehlt|unknown|unklar|unclear|optional|gleich|same"
    /// Forms of keys and tokens that are secret wherever they stand, web addresses included.
    nonisolated static let formats = [#"-----BEGIN [A-Z ]*(?:PRIVATE KEY|CERTIFICATE)-----"#,
                                      #"\bgh[pousr]_[A-Za-z0-9]{20,}"#, #"\bgithub_pat_[A-Za-z0-9_]{20,}"#, #"\bAKIA[0-9A-Z]{16}\b"#,
                                      #"\bxox[abposr]-[A-Za-z0-9-]{10,}"#, #"\bAIza[0-9A-Za-z_-]{30,}"#, #"\b\d{8,10}:AA[A-Za-z0-9_-]{30,}"#,
                                      #"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"#,
                                      #"\b(?:sk|pk|rk)_(?:live|test)_[A-Za-z0-9]{16,}"#]
    /// Keys like "sk-ant-…": secret outside paths and web addresses, unless made of words ("sk-learn-tutorial-for-…").
    nonisolated static let keys = #"\b(?:sk|pk|rk)-[A-Za-z0-9_-]{16,}"#
    /// Long runs: secret only outside paths and web addresses, and only when they look random.
    nonisolated static let runs = #"[A-Za-z0-9+/=_-]{40,}"#
    /// The pieces a run falls into: words (also inside "CamelCase"), runs of capitals, numbers.
    nonisolated static let piece = #"[A-Z]+(?=[A-Z][a-z])|[A-Z]?[a-z]+|[A-Z]+|[0-9]+"#

    /// The secret parts of a text, in order, overlapping ones joined.
    nonisolated static func ranges(in text: String) -> [Range<String.Index>] {
        let whole = NSRange(text.startIndex..., in: text)
        func matches(_ pattern: String) -> [NSTextCheckingResult] {
            (try? NSRegularExpression(pattern: pattern))?.matches(in: text, range: whole) ?? []
        }
        var found = [NSRange]()
        for pattern in [named, said] { found += matches(pattern).map { $0.range(at: 1) } }
        for pattern in formats { found += matches(pattern).map(\.range) }
        let checked: [(pattern: String, test: (String) -> Bool)] = [(keys, { !madeOfWords($0) }), (runs, looksRandom)]
        for (pattern, test) in checked {
            for match in matches(pattern) {
                guard let range = Range(match.range, in: text), !inAddress(range, of: text), test(String(text[range])) else { continue }
                found.append(match.range)
            }
        }
        var merged = [NSRange]()
        for range in found.filter({ $0.location != NSNotFound && $0.length > 0 }).sorted(by: { $0.location < $1.location }) {
            if let last = merged.last, range.location <= NSMaxRange(last) { merged[merged.count - 1] = NSUnionRange(last, range) } else { merged.append(range) }
        }
        return merged.compactMap { Range($0, in: text) }
    }

    /// The text with every secret part replaced by `marker`; everything else stays as it was.
    nonisolated static func redacted(_ text: String, marker: String) -> String {
        var result = text
        for range in ranges(in: text).reversed() { result.replaceSubrange(range, with: marker) }
        return result
    }

    /// Part of a web address ("https://…", "www.…") or a file path ("/Users/…", "~/…", "./…"): the whole word around
    /// the run tells.
    nonisolated static func inAddress(_ range: Range<String.Index>, of text: String) -> Bool {
        let before = text[..<range.lowerBound].reversed().prefix { !$0.isWhitespace }
        let after = text[range.upperBound...].prefix { !$0.isWhitespace }
        let word = String(before.reversed()) + text[range] + after
        if word.contains("://") { return true }
        let bare = word.drop { "([{<\"'`*„“‚‘«»".contains($0) }
        return ["/", "~/", "./", "../"].contains { bare.hasPrefix($0) } || bare.lowercased().hasPrefix("www.")
    }

    /// Random-looking: long hex, or letters and digits (or both cases) mixed in short pieces, not words. A run made of
    /// several parts that are mostly words ("Anschreiben_Firma_2026", "Documents/Bewerbungen") is a name or a path.
    nonisolated static func looksRandom(_ run: String) -> Bool {
        if madeOfWords(run) { return false }
        let parts = run.split { !($0.isASCII && ($0.isLetter || $0.isNumber)) }.map(String.init)
        let letters = run.filter { $0.isASCII && $0.isLetter }, digits = run.filter { $0.isASCII && $0.isNumber }
        if run.count >= 32, run.allSatisfy({ $0.isASCII && $0.isHexDigit }), !letters.isEmpty, !digits.isEmpty { return true }
        let upper = letters.contains { $0.isUppercase }, lower = letters.contains { $0.isLowercase }
        guard (upper && lower) || (!letters.isEmpty && !digits.isEmpty) else { return false }
        guard let pattern = try? NSRegularExpression(pattern: piece) else { return false }
        let pieces = parts.reduce(0) { $0 + pattern.numberOfMatches(in: $1, range: NSRange($1.startIndex..., in: $1)) }
        return pieces > 0 && Double(letters.count + digits.count) / Double(pieces) < 3.5
    }

    /// Four or more parts (between "/", "_", "-", …), at least half of them words or numbers: a name or a path.
    nonisolated static func madeOfWords(_ run: String) -> Bool {
        let parts = run.split { !($0.isASCII && ($0.isLetter || $0.isNumber)) }.map(String.init)
        let words = parts.filter { $0.count >= 2 && $0.range(of: #"^(?:[A-Z]?[a-z]+|[A-Z]+|[0-9]+)$"#, options: .regularExpression) != nil }
        return parts.count >= 4 && words.count * 2 >= parts.count
    }
}
