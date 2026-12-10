import CryptoKit
import Foundation

/// A skill: a folder with a SKILL.md that tells an agent how to do one kind of work, plus any files it refers to.
struct Skill: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var description: String
    /// The agents that get this skill; nil means every agent.
    var agents: [UUID]?
    /// Folder in Claude Code's or Codex's own skills the skill is linked to; nil for a skill the user added by hand.
    var source: String?
    /// Fingerprint of that folder when it was last copied: a different one means the skill changed there.
    var stamp: String?
    /// Changes with every copy into the library, so the agents' copy is renewed even when two sources look alike.
    var version: String?
    /// The user showed the agent this task once ("Show me"): when, so the skill says where it came from.
    var demonstrated: Date?
    /// Learned from the marketplace: the listing's id and the version that was learned.
    var market: String?
    var marketVersion: Int?
    /// SHA-256 of the SKILL.md as it was learned from the marketplace or an app, to tell whether the user changed it since.
    var marketHash: String?

    /// "Claude Code", "Codex", or nil for a skill added by hand.
    var origin: String? {
        guard let source else { return nil }
        return source.contains("/.claude/") ? "Claude Code" : "Codex"
    }
}

/// The skill library of Mochi Squad. Skills work the same for Claude Code and Codex agents: the app tells an agent
/// in its briefing which skills it has and where their files are, and the agent reads a skill when a task fits it.
///
/// Three places are involved:
/// - the library in the app data, where imported skills are kept (agents cannot read or change it);
/// - a copy in the shared area, which agents may read but sandboxed agents cannot write;
/// - skills.json, the list with the assignment to agents, read by the launcher for sessions and routines.
@MainActor final class SkillStore: ObservableObject {
    @Published private(set) var skills: [Skill]
    /// Linked skills the user took out; they stay out until the user brings them back.
    @Published private(set) var hidden: [String]
    private let index: URL
    private let library: URL
    private let mirror: URL
    private let hiddenFile: URL

    nonisolated static let maxBytes = 50 * 1024 * 1024
    nonisolated static let maxFiles = 2000

    enum Failure: LocalizedError {
        case noSkill, tooLarge, unreadable
        var errorDescription: String? {
            switch self {
            case .noSkill: return t("No skill found there. A skill is a folder (or .zip) with a SKILL.md file that starts with a name and a description.",
                                    "Dort wurde kein Skill gefunden. Ein Skill ist ein Ordner (oder .zip) mit einer Datei SKILL.md, die mit Name und Beschreibung beginnt.")
            case .tooLarge: return t("This skill is larger than 50 MB, has more than 2,000 files or folders nested too deeply.",
                                     "Dieser Skill ist größer als 50 MB, hat mehr als 2.000 Dateien oder zu tief verschachtelte Ordner.")
            case .unreadable: return t("The skill could not be copied.", "Der Skill konnte nicht kopiert werden.")
            }
        }
    }

    init(index: URL = AppPaths.file("skills.json"), library: URL = AppPaths.folder("skills"),
         mirror: URL = AppPaths.shared.appendingPathComponent("skills", isDirectory: true),
         hidden: URL = AppPaths.file("skills-hidden.json")) {
        self.index = index
        self.library = library
        self.mirror = mirror
        self.hiddenFile = hidden
        skills = JSONFile.load([Skill].self, from: index) ?? []
        self.hidden = JSONFile.load([String].self, from: hidden) ?? []
        // The shared copy lives in a cache folder macOS may clear: bring it back at every launch.
        publish()
    }

    /// Skills an agent has.
    func skills(for agent: Agent) -> [Skill] { skills.filter { $0.agents?.contains(agent.id) ?? true } }

    /// Name and description from the head of a SKILL.md ("---", "name: …", "description: …", "---").
    nonisolated static func parse(_ text: String) -> (name: String, description: String)? {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return nil }
        var fields = [String: String](), current: String?
        for line in lines[1..<end] {
            if let colon = line.firstIndex(of: ":"), line.first.map({ !$0.isWhitespace }) == true {
                let key = String(line[..<colon]).trimmingCharacters(in: .whitespaces).lowercased()
                fields[key] = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                current = key
            } else if let key = current {
                // A long description may continue on indented lines.
                fields[key] = ((fields[key] ?? "") + " " + line.trimmingCharacters(in: .whitespaces)).trimmingCharacters(in: .whitespaces)
            }
        }
        func clean(_ value: String?) -> String {
            var text = (value ?? "").trimmingCharacters(in: .whitespaces)
            if [">", "|", ">-", "|-"].contains(where: { text.hasPrefix($0 + " ") }) { text = String(text.drop { $0 != " " }).trimmingCharacters(in: .whitespaces) }
            if text.count >= 2, let first = text.first, first == text.last, "\"'".contains(first) { text = String(text.dropFirst().dropLast()) }
            return text
        }
        let name = clean(fields["name"])
        return name.isEmpty ? nil : (String(name.prefix(80)), String(clean(fields["description"]).prefix(600)))
    }

    /// Adds a skill from a folder with a SKILL.md, from a SKILL.md itself, or from a .zip / .skill archive.
    @discardableResult
    func add(from source: URL) throws -> Skill {
        let fm = FileManager.default
        var folder = source, scratch: URL?
        defer { if let scratch { try? fm.removeItem(at: scratch) } }
        if Self.isArchive(source) {
            let target = try Self.unpack(source)
            scratch = target
            folder = target
        } else if source.lastPathComponent.lowercased() == "skill.md" {
            folder = source.deletingLastPathComponent()
        }
        // An archive often holds the skill one level down, in a folder named after it.
        if !fm.fileExists(atPath: folder.appendingPathComponent("SKILL.md").path) {
            let inner = ((try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
                .filter { fm.fileExists(atPath: $0.appendingPathComponent("SKILL.md").path) }
            guard inner.count == 1 else { throw Failure.noSkill }
            folder = inner[0]
        }
        guard let head = Self.manifest(folder) else { throw Failure.noSkill }
        // A skill of the same name is replaced: importing again is how one updates it. Its assignment stays.
        let previous = skills.first { $0.name.caseInsensitiveCompare(head.name) == .orderedSame }
        let skill = try keep(folder, head: head, replacing: previous, source: nil, stamp: nil)
        save()
        return skill
    }

    /// A skill from the marketplace, for every agent. Learning the same listing again replaces it in place: found by
    /// the listing's id, never by its name, so a renamed listing does not leave its old skill behind and a skill the
    /// user wrote or showed is never overwritten.
    @discardableResult
    func learn(from folder: URL, market: String, version: Int) throws -> Skill {
        guard let head = Self.manifest(folder) else { throw Failure.noSkill }
        // Only the skill this listing made before is replaced. A skill of the user's own with the same name is another
        // skill and stays as it is.
        let previous = skills.first { $0.market == market }
        var skill = try keep(folder, head: head, replacing: previous, source: nil, stamp: nil)
        skill.market = market
        skill.marketVersion = version
        skill.marketHash = text(of: skill).map(Self.hash)
        skill.agents = nil
        if let position = skills.firstIndex(where: { $0.id == skill.id }) { skills[position] = skill }
        save()
        return skill
    }

    /// The version of a marketplace listing that was learned, or nil.
    func learned(_ market: String) -> Int? { skills.first { $0.market == market }?.marketVersion }

    /// True when the SKILL.md of a learned skill is no longer the one that was learned: the user changed it. Skills
    /// learned before the hash was kept are compared by their folder's fingerprint (sizes and dates) instead.
    func changedSinceLearned(_ skill: Skill) -> Bool {
        if let learned = skill.marketHash { return text(of: skill).map(Self.hash) != learned }
        return skill.stamp != Self.fingerprint(library.appendingPathComponent(skill.id))
    }

    nonisolated static func hash(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Where agents read a skill's file (the shared copy), for a cue that names it to a running session.
    func file(of skill: Skill) -> URL { mirror.appendingPathComponent(skill.id).appendingPathComponent("SKILL.md") }

    /// Adds a skill like `add(from:)`, with an archive unpacked off the main thread first (within the skill's
    /// limits), so the window stays usable while a large .zip is read.
    @discardableResult
    func importing(from source: URL) async throws -> Skill {
        guard Self.isArchive(source) else { return try add(from: source) }
        let folder = try await Task.detached(priority: .userInitiated) { try SkillStore.unpack(source) }.value
        defer { try? FileManager.default.removeItem(at: folder) }
        return try add(from: folder)
    }

    nonisolated static func isArchive(_ file: URL) -> Bool { ["zip", "skill"].contains(file.pathExtension.lowercased()) }

    /// Unpacks a skill archive into a new temporary folder. The archive's own list of entries is checked first
    /// (bytes, entries, depth, no paths that leave the folder); while it unpacks, the folder is watched and the unpacking
    /// stopped the moment it grows past the limits, so an archive whose list lies cannot fill the disk either.
    nonisolated static func unpack(_ archive: URL) throws -> URL {
        let fm = FileManager.default
        try checkArchive(archive)
        let target = fm.temporaryDirectory.appendingPathComponent("mochi-skill-" + UUID().uuidString, isDirectory: true)
        do {
            try fm.createDirectory(at: target, withIntermediateDirectories: true)
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            process.arguments = ["-x", "-k", archive.path, target.path]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            var over = false
            while process.isRunning {
                Thread.sleep(forTimeInterval: 0.05)
                if !fits(target) { over = true; process.terminate(); break }
            }
            process.waitUntilExit()
            guard !over, fits(target) else { throw Failure.tooLarge }
            guard process.terminationStatus == 0 else { throw Failure.unreadable }
            return target
        } catch {
            try? fm.removeItem(at: target)
            throw (error as? Failure) ?? Failure.unreadable
        }
    }

    /// Reads the central directory of a .zip (without unpacking anything) and refuses an archive that would be too
    /// large, hold too many entries, nest too deeply or write outside its folder.
    nonisolated static func checkArchive(_ archive: URL) throws {
        guard let handle = try? FileHandle(forReadingFrom: archive) else { throw Failure.unreadable }
        defer { try? handle.close() }
        guard let size = try? handle.seekToEnd(), size >= 22 else { throw Failure.unreadable }
        let tailLength = min(size, 65_557)
        try? handle.seek(toOffset: size - tailLength)
        guard let tail = try? handle.readToEnd() else { throw Failure.unreadable }
        let bytes = [UInt8](tail)
        func u16(_ b: [UInt8], _ i: Int) -> Int { Int(b[i]) | Int(b[i + 1]) << 8 }
        func u32(_ b: [UInt8], _ i: Int) -> Int { u16(b, i) | u16(b, i + 2) << 16 }
        // End of central directory: the last "PK\u{5}\u{6}".
        guard let end = stride(from: bytes.count - 22, through: 0, by: -1).first(where: {
            bytes[$0] == 0x50 && bytes[$0 + 1] == 0x4B && bytes[$0 + 2] == 0x05 && bytes[$0 + 3] == 0x06 }) else { throw Failure.unreadable }
        let entries = u16(bytes, end + 10), length = u32(bytes, end + 12), offset = u32(bytes, end + 16)
        // Zip64 (more than 65,535 entries or 4 GB) is far beyond a skill's limits.
        guard entries != 0xFFFF, length != 0xFFFF_FFFF, offset != 0xFFFF_FFFF else { throw Failure.tooLarge }
        guard entries <= maxFiles else { throw Failure.tooLarge }
        guard UInt64(offset) + UInt64(length) <= size, length <= 16 * 1024 * 1024 else { throw Failure.unreadable }
        try? handle.seek(toOffset: UInt64(offset))
        guard let data = try? handle.read(upToCount: length), data.count == length else { throw Failure.unreadable }
        let directory = [UInt8](data)
        var position = 0, total = 0
        for _ in 0..<entries {
            guard position + 46 <= directory.count, u32(directory, position) == 0x0201_4B50 else { throw Failure.unreadable }
            let unpacked = u32(directory, position + 24)
            let nameLength = u16(directory, position + 28), extra = u16(directory, position + 30), comment = u16(directory, position + 32)
            guard position + 46 + nameLength <= directory.count else { throw Failure.unreadable }
            let name = String(decoding: directory[(position + 46)..<(position + 46 + nameLength)], as: UTF8.self)
            guard unpacked != 0xFFFF_FFFF else { throw Failure.tooLarge }
            total += unpacked
            let parts = name.split(separator: "/", omittingEmptySubsequences: true)
            guard total <= maxBytes, parts.count <= maxDepth + 1 else { throw Failure.tooLarge }
            guard !name.hasPrefix("/"), !parts.contains("..") else { throw Failure.unreadable }
            position += 46 + nameLength + extra + comment
        }
    }

    /// How much of a SKILL.md is read to find its name and description. The rest of the file may be longer; it is
    /// copied with the skill like any other file, within the skill's size limit.
    static let maxManifest = 256 * 1024

    /// Name and description of the skill in `folder`, read from the head of its SKILL.md only. A SKILL.md that is a
    /// link counts only if it points to a regular file inside the skill's own folder.
    static func manifest(_ folder: URL) -> (name: String, description: String)? {
        let root = folder.resolvingSymlinksInPath()
        let file = root.appendingPathComponent("SKILL.md").resolvingSymlinksInPath()
        guard file.path.hasPrefix(root.path + "/"), let data = head(of: file, limit: maxManifest) else { return nil }
        return parse(String(decoding: data, as: UTF8.self))
    }

    /// The first `limit` bytes of a regular file, cut after the last complete line when the file is longer.
    static func head(of file: URL, limit: Int) -> Data? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
              attributes[.type] as? FileAttributeType == .typeRegular,
              let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        guard var data = try? handle.read(upToCount: limit) else { return nil }
        if data.count == limit, let newline = data.lastIndex(of: 0x0A) { data = data.prefix(upTo: newline) }
        return data
    }
    /// Copies a skill folder into the library and puts it in the list in place of `previous`. A replaced skill keeps
    /// its id, so the path in the briefing of a running agent stays valid; the new content is swapped in at once.
    private func keep(_ folder: URL, head: (name: String, description: String), replacing previous: Skill?,
                      source: String?, stamp: String?) throws -> Skill {
        let fm = FileManager.default
        let root = folder.resolvingSymlinksInPath()
        // Never a whole home folder or anything above it, whatever a link points at.
        let home = fm.homeDirectoryForCurrentUser.resolvingSymlinksInPath().path
        guard root.path != "/", !(home + "/").hasPrefix(root.path + "/") else { throw Failure.unreadable }
        guard Self.fits(root) else { throw Failure.tooLarge }
        let slug = String(head.name.lowercased().unicodeScalars.map { CharacterSet.alphanumerics.contains($0) && $0.isASCII ? Character($0) : "-" })
            .split(separator: "-").joined(separator: "-")
        let id = previous?.id ?? String((slug.isEmpty ? "skill" : slug).prefix(40)) + "-" + String(UUID().uuidString.prefix(4)).lowercased()
        try? fm.createDirectory(at: library, withIntermediateDirectories: true)
        let staging = library.appendingPathComponent(".incoming-" + UUID().uuidString, isDirectory: true)
        do {
            try Self.copyResolved(root, to: staging, root: root)
            // What was copied must still be a valid skill (a manifest link may have pointed elsewhere).
            guard Self.manifest(staging) != nil else { throw Failure.noSkill }
            try Self.swap(staging, into: library.appendingPathComponent(id, isDirectory: true))
        } catch {
            try? fm.removeItem(at: staging)
            throw (error as? Failure) ?? Failure.unreadable
        }
        let skill = Skill(id: id, name: head.name, description: head.description, agents: previous?.agents, source: source,
                          stamp: stamp ?? Self.fingerprint(library.appendingPathComponent(id)), version: UUID().uuidString)
        if let position = skills.firstIndex(where: { $0.id == previous?.id }) { skills[position] = skill } else { skills.append(skill) }
        return skill
    }

    /// What a copy may still take: bytes and entries, the same limits as for the whole skill.
    struct Budget {
        var bytes = SkillStore.maxBytes
        var entries = SkillStore.maxFiles
    }

    /// Deepest folder level that is copied; a deeper skill is refused as a whole instead of copied in part.
    nonisolated static let maxDepth = 32

    /// Copies a folder as plain files and folders. Links are followed only when they lead to something inside the
    /// skill's own folder (`root`); everything else they point at is left out, and so is a link back into a folder
    /// that is being copied (a loop). Whatever links bring in counts against the same `budget`.
    static func copyResolved(_ source: URL, to target: URL, root: URL) throws {
        var budget = Budget()
        try copyResolved(source, to: target, root: root, budget: &budget, path: [], depth: 0)
    }

    private static func copyResolved(_ source: URL, to target: URL, root: URL, budget: inout Budget,
                                     path: Set<String>, depth: Int) throws {
        let fm = FileManager.default
        guard depth <= maxDepth else { throw Failure.tooLarge }
        let here = source.resolvingSymlinksInPath().path
        var path = path
        path.insert(here)
        try fm.createDirectory(at: target, withIntermediateDirectories: true)
        for item in try fm.contentsOfDirectory(at: source, includingPropertiesForKeys: [.isSymbolicLinkKey]) {
            var real = item
            if (try? item.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true {
                real = item.resolvingSymlinksInPath()
                guard real.path.hasPrefix(root.path + "/") || real.path == root.path else { continue }
            }
            let values = try? real.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .fileSizeKey])
            let destination = target.appendingPathComponent(item.lastPathComponent)
            if values?.isDirectory == true {
                if path.contains(real.resolvingSymlinksInPath().path) { continue }
                budget.entries -= 1
                guard budget.entries >= 0 else { throw Failure.tooLarge }
                try copyResolved(real, to: destination, root: root, budget: &budget, path: path, depth: depth + 1)
            } else if values?.isRegularFile == true {
                budget.entries -= 1
                budget.bytes -= values?.fileSize ?? 0
                guard budget.entries >= 0, budget.bytes >= 0 else { throw Failure.tooLarge }
                try fm.copyItem(at: real, to: destination)
            }
        }
    }

    /// Puts `fresh` in the place of `target`. Both folders are exchanged in one step where the file system allows it,
    /// so a reader always finds a complete folder; otherwise two renames follow each other at once.
    static func swap(_ fresh: URL, into target: URL) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: target.path) {
            if renamex_np(fresh.path, target.path, UInt32(RENAME_SWAP)) == 0 {
                // `fresh` now holds the old folder.
                try? fm.removeItem(at: fresh)
                return
            }
            let old = target.deletingLastPathComponent().appendingPathComponent(".old-" + UUID().uuidString)
            try fm.moveItem(at: target, to: old)
            do { try fm.moveItem(at: fresh, to: target) } catch { try? fm.moveItem(at: old, to: target); throw error }
            try? fm.removeItem(at: old)
        } else {
            try fm.moveItem(at: fresh, to: target)
        }
    }

    /// The places where Claude Code and Codex keep the user's own skills, in this order.
    static let clientFolders = [".claude/skills", ".codex/skills", ".agents/skills"]

    /// Links every skill the user already has in Claude Code or Codex, so agents of both kinds can use it, and
    /// keeps the links current: a skill changed there is copied again, one deleted there goes away here too.
    /// Skills the user took out stay out. Cheap when nothing changed: only file sizes and dates are compared.
    ///
    /// A name has one skill. The first source wins (Claude Code before Codex); if it cannot be copied, the next
    /// source of that name is used, and what was linked before stays with its assignment until one succeeds. A
    /// source folder that still exists but cannot be read right now (half saved, being reinstalled) keeps its skill.
    func sync(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        let fm = FileManager.default
        var changed = false, seen = Set<String>(), settled = Set<String>()
        var order = [String](), candidates = [String: [(folder: URL, head: (name: String, description: String))]]()
        for path in Self.clientFolders {
            let root = home.appendingPathComponent(path, isDirectory: true)
            for folder in ((try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []).sorted(by: { $0.path < $1.path }) {
                var isFolder: ObjCBool = false
                guard fm.fileExists(atPath: folder.path, isDirectory: &isFolder), isFolder.boolValue else { continue }
                guard let head = Self.manifest(folder) else {
                    if let linked = skills.first(where: { $0.source == folder.path }) {
                        seen.insert(folder.path)
                        settled.insert(linked.name.lowercased())
                    }
                    continue
                }
                let name = head.name.lowercased()
                if candidates[name] == nil { order.append(name) }
                candidates[name, default: []].append((folder, head))
            }
        }
        for name in order where !settled.contains(name) {
            for (folder, head) in candidates[name] ?? [] {
                let source = folder.path
                if hidden.contains(source) { seen.insert(source); break }
                let linked = skills.first { $0.source == source }
                let copied = linked.map { fm.fileExists(atPath: library.appendingPathComponent($0.id + "/SKILL.md").path) } ?? false
                guard let stamp = Self.fingerprint(folder, limit: Self.maxFiles) else {
                    // Too many files to look at: what was linked from here stays, otherwise the next source is tried.
                    if copied { seen.insert(source); break }
                    continue
                }
                if let linked, linked.stamp == stamp, copied { seen.insert(source); break }
                // Linked before; otherwise a skill of the same name (from another source, or taken over by hand
                // earlier) is replaced and keeps its assignment.
                let previous = linked ?? skills.first { $0.name.caseInsensitiveCompare(head.name) == .orderedSame }
                if (try? keep(folder, head: head, replacing: previous, source: source, stamp: stamp)) != nil {
                    seen.insert(source)
                    changed = true
                    break
                }
                // Not copied: the working copy linked from here stays until the source can be copied again.
                if copied { seen.insert(source); break }
            }
        }
        // Linked skills whose folder is gone, or that the user took out.
        for skill in skills where skill.source.map({ !seen.contains($0) || hidden.contains($0) }) == true {
            try? fm.removeItem(at: library.appendingPathComponent(skill.id))
            skills.removeAll { $0.id == skill.id }
            changed = true
        }
        if changed { save() } else { publish() }
    }

    /// Hidden skills whose folder still holds a valid skill and could come back.
    func restorable(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> Int {
        hidden.filter { Self.manifest(URL(fileURLWithPath: $0)) != nil }.count
    }

    /// Takes a linked skill out; it does not come back by itself. A skill added by hand is simply removed.
    func hide(_ skill: Skill) {
        if let source = skill.source, !hidden.contains(source) {
            hidden.append(source)
            SaveGuard.save(t("skills", "Skills"), file: hiddenFile) { [hidden, hiddenFile] in try JSONFile.save(hidden, to: hiddenFile) }
        }
        remove(skill)
    }

    /// Brings back every linked skill the user took out.
    func showHidden(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        hidden = []
        SaveGuard.save(t("skills", "Skills"), file: hiddenFile) { [hiddenFile] in try JSONFile.save([String](), to: hiddenFile) }
        sync(home: home)
    }

    /// Paths, sizes and dates of the files in a skill folder, hashed. Contents are not read.
    static func fingerprint(_ folder: URL) -> String { fingerprint(folder, limit: Int.max) ?? "" }

    /// nil when the folder holds more than `limit` items: the walk stops early instead of reading a huge tree.
    /// Links inside the folder count with where they point and what they point at.
    static func fingerprint(_ folder: URL, limit: Int) -> String? {
        let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey, .isSymbolicLinkKey]
        var lines = [String]()
        var count = 0
        let base = folder.resolvingSymlinksInPath().path
        let walker = FileManager.default.enumerator(at: URL(fileURLWithPath: base), includingPropertiesForKeys: keys)
        func describe(_ values: URLResourceValues?) -> String {
            "\(values?.fileSize ?? 0)|\(values?.contentModificationDate?.timeIntervalSince1970 ?? 0)"
        }
        while let item = walker?.nextObject() as? URL {
            count += 1
            if count > limit { return nil }
            guard let values = try? item.resourceValues(forKeys: Set(keys)) else { continue }
            let relative = String(item.path.dropFirst(base.count))
            if values.isSymbolicLink == true {
                let target = (try? FileManager.default.destinationOfSymbolicLink(atPath: item.path)) ?? ""
                let real = item.resolvingSymlinksInPath()
                let inside = real.path.hasPrefix(base + "/")
                let pointed = inside ? try? real.resourceValues(forKeys: Set(keys)) : nil
                lines.append("\(relative)|link|\(target)|\(describe(pointed))")
            } else if values.isRegularFile == true {
                lines.append("\(relative)|\(describe(values))")
            }
        }
        let digest = SHA256.hash(data: Data(lines.sorted().joined(separator: "\n").utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    func remove(_ skill: Skill) {
        try? FileManager.default.removeItem(at: library.appendingPathComponent(skill.id))
        skills.removeAll { $0.id == skill.id }
        save()
    }

    /// A skill an agent wrote after the user showed it a task: kept like an added one, for that agent only, with the
    /// day it was shown. `replacing`: the skill this same "Show me" made before (a correction the user took); only a
    /// skill this agent was shown and that is the user's own is ever replaced. A name another skill has already
    /// (another agent's, a linked one) gets a number, so no skill is taken over.
    @discardableResult
    func adoptDemonstrated(_ text: String, agent: UUID, replacing previous: Skill? = nil, on day: Date = Date()) throws -> Skill {
        if let previous, let stored = skills.first(where: { $0.id == previous.id }), stored.source == nil, stored.demonstrated != nil,
           stored.agents?.contains(agent) == true {
            var named = text
            if let head = Self.parse(text), head.name.caseInsensitiveCompare(previous.name) != .orderedSame,
               skills.contains(where: { $0.id != previous.id && $0.name.caseInsensitiveCompare(head.name) == .orderedSame }) {
                named = Self.renamed(text, to: previous.name)
            }
            guard var kept = rewrite(previous, text: named) else { throw Failure.unreadable }
            if let position = skills.firstIndex(where: { $0.id == kept.id }) {
                skills[position].demonstrated = day
                kept = skills[position]
                save()
            }
            return kept
        }
        var text = text
        if let head = Self.parse(text) {
            var name = head.name, number = 2
            while skills.contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) || hidden.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                name = "\(head.name) (\(number))"
                number += 1
            }
            if name != head.name { text = Self.renamed(text, to: name) }
        }
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent("mochi-skill-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: folder) }
        try text.write(to: folder.appendingPathComponent("SKILL.md"), atomically: true, encoding: .utf8)
        let skill = try add(from: folder)
        guard let position = skills.firstIndex(where: { $0.id == skill.id }) else { return skill }
        skills[position].demonstrated = day
        // Shown to one agent: it is that agent's, until the user gives it to others.
        if skills[position].agents == nil || skills[position].agents?.isEmpty == true { skills[position].agents = [agent] }
        else if !(skills[position].agents ?? []).contains(agent) { skills[position].agents?.append(agent) }
        save()
        return skills[position]
    }

    /// The SKILL.md of a skill in the library, to read it in the app.
    func text(of skill: Skill) -> String? {
        AppPaths.readSmallFile(library.appendingPathComponent(skill.id).appendingPathComponent("SKILL.md"), limit: 200_000)
            .flatMap { String(data: $0, encoding: .utf8) }
    }

    /// Writes a changed SKILL.md of a skill the user owns (not one linked from Claude Code or Codex, which belongs to
    /// that folder): the name and description follow its head, and the agents' copy is renewed.
    @discardableResult
    func rewrite(_ skill: Skill, text: String) -> Skill? {
        guard skill.source == nil, let head = Self.parse(text), let position = skills.firstIndex(where: { $0.id == skill.id }) else { return nil }
        let file = library.appendingPathComponent(skill.id).appendingPathComponent("SKILL.md")
        do { try JSONFile.write(Data(text.utf8), to: file) } catch { return nil }
        skills[position].name = head.name
        skills[position].description = head.description
        skills[position].version = UUID().uuidString
        save()
        return skills[position]
    }

    /// A new name for a skill the user owns, written into its head as well. Not a name another skill has.
    @discardableResult
    func rename(_ skill: Skill, to name: String) -> Skill? {
        let clean = name.components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty, let text = text(of: skill),
              !skills.contains(where: { $0.id != skill.id && $0.name.caseInsensitiveCompare(clean) == .orderedSame }) else { return nil }
        return rewrite(skill, text: Self.renamed(text, to: clean))
    }

    /// The SKILL.md with another name in its head.
    nonisolated static func renamed(_ text: String, to name: String) -> String {
        var lines = text.components(separatedBy: "\n")
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return text }
        let entry = "name: " + String(name.prefix(80))
        if let line = lines[1..<end].firstIndex(where: { $0.lowercased().hasPrefix("name:") }) { lines[line] = entry } else { lines.insert(entry, at: 1) }
        return lines.joined(separator: "\n")
    }

    /// nil gives the skill to every agent, a list only to those agents.
    func assign(_ skill: Skill, to agents: [UUID]?) {
        guard let position = skills.firstIndex(where: { $0.id == skill.id }) else { return }
        skills[position].agents = agents
        save()
    }

    private func save() {
        SaveGuard.save(t("skills", "Skills"), file: index) { [skills, index] in try JSONFile.save(skills, to: index) }
        publish()
    }

    /// Brings the copy agents read from in line with the library: missing or changed skills are copied (swapped in
    /// at once, under the same path), removed ones deleted. A marker file holds the version each copy shows.
    private func publish() {
        let fm = FileManager.default
        try? fm.createDirectory(at: mirror, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o755])
        let wanted = Set(skills.map(\.id))
        for name in (try? fm.contentsOfDirectory(atPath: mirror.path)) ?? [] where !wanted.contains(name) {
            try? fm.removeItem(at: mirror.appendingPathComponent(name))
        }
        for skill in skills {
            let copy = mirror.appendingPathComponent(skill.id, isDirectory: true)
            let marker = copy.appendingPathComponent(".mochi-version")
            let version = skill.version ?? skill.stamp ?? skill.id
            if fm.fileExists(atPath: copy.appendingPathComponent("SKILL.md").path),
               (try? String(contentsOf: marker, encoding: .utf8)) == version { continue }
            let staging = mirror.appendingPathComponent(".incoming-" + UUID().uuidString, isDirectory: true)
            do {
                try fm.copyItem(at: library.appendingPathComponent(skill.id), to: staging)
                try Data(version.utf8).write(to: staging.appendingPathComponent(".mochi-version"))
                try Self.swap(staging, into: copy)
            } catch {
                try? fm.removeItem(at: staging)
            }
        }
    }

    /// Size and number of files, stopping at the limits. Links count with what they point at.
    nonisolated private static func fits(_ folder: URL) -> Bool {
        guard let walker = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey]) else { return false }
        var bytes = 0, files = 0
        for case let item as URL in walker {
            files += 1
            bytes += (try? item.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            if bytes > maxBytes || files > maxFiles { return false }
        }
        return true
    }
}
