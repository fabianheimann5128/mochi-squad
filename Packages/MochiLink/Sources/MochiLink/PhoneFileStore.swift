import Foundation

/// The files of the user's messages that have not reached the Mac yet, on disk and bound to the pairing and the
/// message they were sent with (finding B06): a restart of the app no longer leaves a message that names files
/// without them. Each message has a folder named by its id; each file in it is named by its transfer id (never by the
/// user's name for it), beside a small list that says what the files are. A message whose files are not all there any
/// more, or no longer match their digest, has none (`pieces` is nil) rather than a part of them.
public final class PendingFiles: @unchecked Sendable {
    public struct Item: Codable, Equatable, Sendable {
        public let transfer: UUID
        public let name: String
        public let kind: FilePart.Kind
        public let size: Int
        public let digest: String
    }

    struct Manifest: Codable, Equatable {
        var pairing: String
        var squad: String?
        var items: [Item]
    }

    private let folder: URL
    private let lock = NSLock()

    public init(folder: URL) {
        self.folder = folder
    }

    private func box(_ line: UUID) -> URL { folder.appendingPathComponent(line.uuidString, isDirectory: true) }
    private func list(_ line: UUID) -> URL { box(line).appendingPathComponent("files.json") }

    private static var protection: Data.WritingOptions {
        #if os(iOS)
        return [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        #else
        return [.atomic]
        #endif
    }

    /// Keeps the files of message `line`. Nil if they could not all be written: then nothing of them is kept.
    public func keep(_ files: [(name: String, kind: FilePart.Kind, data: Data)], line: UUID, squad: String?, pairing: String) -> [Item]? {
        lock.lock(); defer { lock.unlock() }
        let manager = FileManager.default
        let target = box(line)
        try? manager.removeItem(at: target)
        do {
            try manager.createDirectory(at: target, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            var items = [Item]()
            for file in files {
                guard !file.data.isEmpty, file.data.count <= FilePart.maxSize else { continue }
                let item = Item(transfer: UUID(), name: FilePart.safeName(file.name), kind: file.kind, size: file.data.count,
                                digest: FilePart.digest(of: file.data))
                try file.data.write(to: target.appendingPathComponent(item.transfer.uuidString), options: Self.protection)
                items.append(item)
            }
            try JSONEncoder().encode(Manifest(pairing: pairing, squad: squad, items: items)).write(to: list(line), options: Self.protection)
            return items
        } catch {
            try? manager.removeItem(at: target)
            return nil
        }
    }

    private func manifest(_ line: UUID, pairing: String) -> Manifest? {
        guard let data = try? Data(contentsOf: list(line)), let saved = try? JSONDecoder().decode(Manifest.self, from: data),
              saved.pairing == pairing else { return nil }
        return saved
    }

    /// The names of the files kept for this message (empty: none, or of another pairing).
    public func names(for line: UUID, pairing: String) -> [String] {
        lock.lock(); defer { lock.unlock() }
        return manifest(line, pairing: pairing)?.items.map(\.name) ?? []
    }

    /// Whether files are kept for this message of this pairing.
    public func has(_ line: UUID, pairing: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return manifest(line, pairing: pairing).map { !$0.items.isEmpty } ?? false
    }

    /// The pieces of the message's files, cut again from what is on disk, with the same transfer ids as before (the
    /// Mac then knows a copy). `squad` nil: the one they were kept with. Nil if any file is missing or damaged, or
    /// they belong to another pairing.
    public func pieces(for line: UUID, pairing: String, squad: String? = nil) -> [FilePart]? {
        lock.lock(); defer { lock.unlock() }
        guard let saved = manifest(line, pairing: pairing) else { return nil }
        var all = [FilePart]()
        for item in saved.items {
            guard let data = try? Data(contentsOf: box(line).appendingPathComponent(item.transfer.uuidString)),
                  data.count == item.size, FilePart.digest(of: data) == item.digest,
                  let parts = FilePart.pieces(of: data, name: item.name, kind: item.kind, chat: line, squad: squad ?? saved.squad,
                                              transfer: item.transfer) else { return nil }
            all += parts
        }
        return all
    }

    /// The same files for a new message (sent again as a new one): they move over with new transfer ids, so the Mac
    /// does not take them for copies of the old ones. Nil if the old message has none (complete) any more.
    public func move(from old: UUID, to new: UUID, pairing: String, squad: String?) -> [Item]? {
        lock.lock(); defer { lock.unlock() }
        guard let saved = manifest(old, pairing: pairing), !saved.items.isEmpty else { return nil }
        let manager = FileManager.default
        let target = box(new)
        try? manager.removeItem(at: target)
        do {
            try manager.createDirectory(at: target, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            var items = [Item]()
            for item in saved.items {
                let source = box(old).appendingPathComponent(item.transfer.uuidString)
                guard let data = try? Data(contentsOf: source), data.count == item.size, FilePart.digest(of: data) == item.digest else {
                    try? manager.removeItem(at: target)
                    return nil
                }
                let moved = Item(transfer: UUID(), name: item.name, kind: item.kind, size: item.size, digest: item.digest)
                try manager.copyItem(at: source, to: target.appendingPathComponent(moved.transfer.uuidString))
                items.append(moved)
            }
            try JSONEncoder().encode(Manifest(pairing: pairing, squad: squad, items: items)).write(to: list(new), options: Self.protection)
            try? manager.removeItem(at: box(old))
            return items
        } catch {
            try? manager.removeItem(at: target)
            return nil
        }
    }

    /// The message reached the Mac, or was thrown away: its files go.
    public func remove(_ line: UUID) {
        lock.lock(); defer { lock.unlock() }
        try? FileManager.default.removeItem(at: box(line))
    }

    /// Keeps only the files of these messages of this pairing; everything else (other messages, another pairing,
    /// anything unknown in the folder) goes.
    public func retain(_ lines: Set<UUID>, pairing: String) {
        lock.lock(); defer { lock.unlock() }
        guard let items = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return }
        for item in items {
            if let line = UUID(uuidString: item.lastPathComponent), lines.contains(line), manifest(line, pairing: pairing) != nil { continue }
            try? FileManager.default.removeItem(at: item)
        }
    }

    /// Everything goes (another pairing).
    public func removeAll() {
        lock.lock(); defer { lock.unlock() }
        try? FileManager.default.removeItem(at: folder)
    }
}

/// Which files fetched from the Mac lie where on this phone (finding B61): kept on disk with the pairing they belong
/// to, so a restart does not fetch the same file again. A file that is no longer there is forgotten when asked for.
public final class FetchedFiles: @unchecked Sendable {
    struct Saved: Codable { var pairing: String; var files: [String: String] }

    private let folder: URL
    private let index: URL
    private let lock = NSLock()
    private var saved: Saved?

    public init(folder: URL) {
        self.folder = folder
        index = folder.appendingPathComponent(".fetched.json")
    }

    private func load(_ pairing: String) -> Saved {
        if saved == nil, let data = try? Data(contentsOf: index) { saved = try? JSONDecoder().decode(Saved.self, from: data) }
        if saved?.pairing != pairing { saved = Saved(pairing: pairing, files: [:]) }
        return saved!
    }

    private func store(_ value: Saved) {
        saved = value
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try? JSONEncoder().encode(value).write(to: index, options: .atomic)
    }

    /// The files of this pairing that are still on disk, by their key; the others are forgotten. Files of another
    /// pairing, or files no list knows (an older version kept none), go from the folder now.
    public func all(pairing: String) -> [String: URL] {
        lock.lock(); defer { lock.unlock() }
        if saved == nil, let data = try? Data(contentsOf: index) { saved = try? JSONDecoder().decode(Saved.self, from: data) }
        if saved?.pairing != pairing {
            clear()
            store(Saved(pairing: pairing, files: [:]))
        }
        var value = load(pairing)
        var found = [String: URL]()
        for (key, path) in value.files {
            let url = folder.appendingPathComponent(path)
            if FilePart.isSafeName(url.lastPathComponent), url.standardizedFileURL.path.hasPrefix(folder.standardizedFileURL.path + "/"),
               FileManager.default.fileExists(atPath: url.path) {
                found[key] = url
            } else {
                value.files[key] = nil
            }
        }
        if value.files.count != load(pairing).files.count { store(value) }
        return found
    }

    /// Notes a file fetched for `key`; it must lie in the folder.
    public func note(_ file: URL, for key: String, pairing: String) {
        lock.lock(); defer { lock.unlock() }
        let root = folder.standardizedFileURL.path + "/"
        let path = file.standardizedFileURL.path
        guard path.hasPrefix(root) else { return }
        var value = load(pairing)
        value.files[key] = String(path.dropFirst(root.count))
        store(value)
    }

    /// Everything fetched goes, files and list (another pairing).
    public func removeAll() {
        lock.lock(); defer { lock.unlock() }
        clear()
    }

    private func clear() {
        saved = nil
        if let items = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
            items.forEach { try? FileManager.default.removeItem(at: $0) }
        }
    }
}
