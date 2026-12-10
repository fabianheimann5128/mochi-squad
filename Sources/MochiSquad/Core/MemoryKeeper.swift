import CoreServices
import CryptoKit
import Foundation
import os

/// Keeps watch over the memory vault now that agents write it directly (01.12.2026):
/// - before a note changes (an agent, Obsidian, the user), the version before is kept, the newest 30 per note, so any
///   change can be taken back from the note itself;
/// - in a line that newly appears, whatever looks like a password, key or token is replaced by a short marker (the rest
///   of the line stays): the memory is shared by every agent of every squad and never keeps such things (as
///   MemoryStore.remember always refused them).
/// The notes already there when the watch begins (the first look after the app starts or the memory moves) are only
/// noted, never changed. A note that appears after that is new: every line of it is checked.
///
/// The work runs off the main thread. Between changes it costs next to nothing: the file system says when something
/// in the vault changed (with a slow look now and then in case it missed something), a look compares only file dates
/// and sizes, and a note is read only when it changed. No note texts are held in memory; the text a note had when last
/// seen lies on disk beside its versions, so a change can be compared line by line however large the vault is.
@MainActor final class MemoryKeeper: ObservableObject {
    static let shared = MemoryKeeper(history: AppPaths.folder("memory-history"))

    struct Notice: Identifiable, Equatable {
        let id = UUID()
        let note: String
        let date: Date
        /// Taken out of a note that had just appeared (there is no version before it).
        var new = false
    }

    struct Version: Identifiable, Equatable {
        let url: URL
        let date: Date
        var id: URL { url }
    }

    enum Failure: LocalizedError {
        case backup
        var errorDescription: String? {
            t("The current version could not be kept first, so nothing was put back.",
              "Die aktuelle Fassung ließ sich nicht zuerst sichern, deshalb wurde nichts zurückgeholt.")
        }
    }

    /// Notes that secrets were taken out of lately, newest first (shown on the memory page).
    @Published private(set) var removed = [Notice]()

    nonisolated static let keep = 30
    /// What stands where a secret was taken out of a line.
    nonisolated static let redaction = "‹" + t("removed: looked like a password", "entfernt: sah aus wie ein Passwort") + "›"
    /// At most one version a minute per note while the same one keeps writing it: typing (saved every few seconds)
    /// does not fill the list. When someone else writes the note (an agent after the user, or the other way round), the
    /// text before is always kept.
    nonisolated static let spacing: TimeInterval = 60

    /// Who changed a note: the user in the app, or anyone else (an agent, Obsidian, another app).
    enum Writer: Sendable { case user, other }

    private let history: URL
    private let worker: Worker
    /// The notes the app saved for the user, with the state of the file right after: a change that leaves a note in
    /// that state was the user's. Shared with the worker without waiting for it, so a look never misses a save.
    private let saves: UserSaves
    private var folder: URL?
    private var watching: Task<Void, Never>?
    /// Kept versions being moved after the app moved notes; a look waits for it.
    private var migrating: Task<Void, Never>?

    init(history: URL) {
        self.history = history
        let saves = UserSaves()
        self.saves = saves
        worker = Worker(history: history, saves: saves)
    }

    /// The app just saved this note for the user (the editor, a rename fixing links): the next change found there is
    /// the user's, not an agent's.
    func saved(_ url: URL) {
        if let stamp = NoteStamp(url) { saves.add(url.standardizedFileURL.path, stamp) }
    }

    /// The vault to keep (the one in use), without watching it yet: the next look is its first, which only notes.
    func use(_ folder: URL) {
        let root = folder.resolvingSymlinksInPath()
        guard root != self.folder else { return }
        self.folder = root
        watching?.cancel()
        watching = nil
    }

    /// Watches this vault (the one in use); called again when the memory moves.
    func watch(_ folder: URL) {
        let root = folder.resolvingSymlinksInPath()
        guard root != self.folder || watching == nil else { return }
        use(root)
        watching = Task { [weak self] in
            let events = FolderEvents(root)
            defer { events?.stop() }
            while !Task.isCancelled {
                guard let keeper = self else { return }
                await keeper.look()
                // Until the file system says something changed; a slow look regardless, in case it missed something
                // (and every three seconds where there are no events to be had).
                let slow: TimeInterval = events == nil ? 3 : 30, since = Date()
                while !Task.isCancelled, !(events?.take() ?? false), Date().timeIntervalSince(since) < slow {
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        }
    }

    /// One look at every note (off the main thread): changed ones are kept and checked.
    func look() async {
        guard let folder else { return }
        await migrating?.value
        let found = await worker.look(root: folder)
        guard folder == self.folder, !found.isEmpty else { return }
        for item in found { removed.insert(Notice(note: item.name, date: Date(), new: item.new), at: 0) }
        removed = Array(removed.prefix(20))
    }

    /// In lines that are new against `before`, what looks secret is replaced by the marker; everything else as it was.
    nonisolated static func withoutSecrets(_ text: String, before: String) -> String {
        var old = [Substring: Int]()
        for line in before.split(separator: "\n", omittingEmptySubsequences: false) { old[line, default: 0] += 1 }
        var changed = false
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { line -> String in
            if let count = old[line], count > 0 { old[line] = count - 1; return String(line) }
            let checked = SecretFilter.redacted(String(line), marker: redaction)
            if checked != line { changed = true }
            return checked
        }
        return changed ? lines.joined(separator: "\n") : text
    }

    // MARK: Versions

    private func relative(_ url: URL, root: URL) -> String {
        url.standardizedFileURL.path.replacingOccurrences(of: root.standardizedFileURL.path + "/", with: "")
    }

    /// The kept versions of a note, newest first.
    func versions(of url: URL) -> [Version] {
        guard let folder else { return [] }
        return Self.versions(in: Self.place(of: relative(url, root: folder), root: folder, history: history))
    }

    /// Puts a kept version back; what is there now is kept as a version first, so this can be undone too. When that
    /// cannot be kept, nothing is put back (`Failure.backup`).
    func restore(_ version: Version, to url: URL) async throws {
        guard let folder else { throw Vault.Failure.notFound }
        await migrating?.value
        try await worker.restore(version.url, to: relative(url, root: folder), root: folder)
    }

    /// The app moved these notes (Vault.move): their versions go with them, so the history follows its note.
    func moved(_ pairs: [(from: URL, to: URL)]) {
        guard let folder, !pairs.isEmpty else { return }
        let paths = pairs.map { (from: relative($0.from, root: folder), to: relative($0.to, root: folder)) }
        let previous = migrating
        migrating = Task { [worker] in
            await previous?.value
            await worker.moved(paths, root: folder)
        }
    }

    /// The whole memory moved to another folder (MemoryStore.move): the versions of its notes go along. `paths` are
    /// inside the old and the new folder.
    func carried(_ paths: [(from: String, to: String)], from old: URL, to new: URL) {
        guard !paths.isEmpty else { return }
        let from = old.resolvingSymlinksInPath(), to = new.resolvingSymlinksInPath()
        let previous = migrating
        migrating = Task { [worker] in
            await previous?.value
            await worker.carried(paths, from: from, to: to)
        }
    }

    /// Waits for versions still being moved (for tests and callers that read versions right after a move).
    func settle() async { await migrating?.value }

    // MARK: Files (any thread)

    /// The folder of a note's versions (and its last seen text): one per note, named by the vault and the note's path.
    nonisolated static func place(of relative: String, root: URL, history: URL) -> URL {
        let key = SHA256.hash(data: Data((root.path + "|" + relative).utf8)).prefix(10).map { String(format: "%02x", $0) }.joined()
        return history.appendingPathComponent(key, isDirectory: true)
    }

    nonisolated static func versions(in place: URL) -> [Version] {
        ((try? FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: [.creationDateKey])) ?? [])
            .filter { $0.pathExtension == "md" }
            .map { Version(url: $0, date: (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast) }
            .sorted { $0.date > $1.date }
    }

    /// Keeps a version; throws when it could not be written (a restore must not go on without it).
    nonisolated static func keepVersion(_ text: String, in place: URL, always: Bool = false) throws {
        if !always, let newest = versions(in: place).first, Date().timeIntervalSince(newest.date) < spacing { return }
        let stamp = Date().formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true).timeSeparator(.omitted))
            .replacingOccurrences(of: ":", with: "")
        do {
            try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            try Data(text.utf8).write(to: place.appendingPathComponent(stamp + ".md"), options: .atomic)
        } catch { throw Failure.backup }
        prune(place)
    }

    enum Replaced { case done, changed, failed }

    /// Writes a note's checked text, but only while the file still holds what was read (`changed` otherwise): the
    /// check right before the write keeps a newer change from being replaced.
    nonisolated static func replace(_ url: URL, ifStill data: Data, with text: String) -> Replaced {
        guard AppPaths.readSmallFile(url, limit: VaultFile.maxNote) == data else { return .changed }
        return (try? Data(text.utf8).write(to: url, options: .atomic)) != nil ? .done : .failed
    }

    nonisolated static func prune(_ place: URL) {
        for old in versions(in: place).dropFirst(keep) { try? FileManager.default.removeItem(at: old.url) }
    }
}

/// What a look compares: a note counts as changed when any of these differs.
struct NoteStamp: Equatable, Sendable {
    var size: Int64
    var seconds: Int
    var nanoseconds: Int
    var inode: UInt64

    init?(_ url: URL) {
        var info = stat()
        guard lstat(url.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return nil }
        self.init(info)
    }

    init(_ info: stat) {
        size = Int64(info.st_size)
        seconds = info.st_mtimespec.tv_sec
        nanoseconds = info.st_mtimespec.tv_nsec
        inode = UInt64(info.st_ino)
    }

    var modified: Date { Date(timeIntervalSince1970: TimeInterval(seconds) + TimeInterval(nanoseconds) / 1e9) }
}

/// The notes the app saved for the user lately (path → state of the file right after), for any thread.
final class UserSaves: Sendable {
    private let saves = OSAllocatedUnfairLock(initialState: [String: NoteStamp]())

    func add(_ path: String, _ stamp: NoteStamp) {
        saves.withLock { saves in
            // Only the latest few matter: a look comes within seconds.
            if saves.count > 200 { saves.removeAll() }
            saves[path] = stamp
        }
    }

    /// Whether the note is in the state the app left it in for the user; asked once per change.
    func take(_ path: String, _ stamp: NoteStamp) -> Bool {
        saves.withLock { saves in
            guard saves[path] == stamp else { return false }
            saves[path] = nil
            return true
        }
    }
}

/// The keeper's work, off the main thread, one look at a time.
private actor Worker {
    struct Found: Sendable { let name: String; let new: Bool }

    private let history: URL
    private var root: URL?
    /// Path in the vault → its stamp when last seen. Small: no texts.
    private var stamps = [String: NoteStamp]()
    /// Path in the vault → who changed it last (since the app started).
    private var writers = [String: MemoryKeeper.Writer]()
    private let saves: UserSaves
    private var noted = false

    init(history: URL, saves: UserSaves) {
        self.history = history
        self.saves = saves
    }

    private func place(_ path: String, _ root: URL) -> URL { MemoryKeeper.place(of: path, root: root, history: history) }
    /// The text a note had when last seen (or written by the keeper).
    private func seen(_ path: String, _ root: URL) -> URL { place(path, root).appendingPathComponent("seen.txt") }

    func look(root: URL) -> [Found] {
        if root != self.root { self.root = root; stamps = [:]; writers = [:]; noted = false }
        var now = [String: NoteStamp]()
        for url in MemoryStore.markdown(in: root) {
            let path = url.standardizedFileURL.path.replacingOccurrences(of: root.standardizedFileURL.path + "/", with: "")
            if let stamp = NoteStamp(url) { now[path] = stamp }
        }
        // The first look: what is there is only noted.
        guard noted else {
            for (path, stamp) in now { note(path, stamp, root) }
            stamps = now
            noted = true
            return []
        }
        // A note that went while one with the same file appeared was moved or renamed (by Obsidian or an agent): it
        // keeps its versions and is not new.
        var gone = [UInt64: String]()
        for path in Set(stamps.keys).subtracting(now.keys) { if let stamp = stamps[path] { gone[stamp.inode] = path } }
        for path in Set(now.keys).subtracting(stamps.keys).sorted() {
            guard let stamp = now[path], let old = gone.removeValue(forKey: stamp.inode) else { continue }
            migrate(old, to: path, root)
            stamps[path] = stamps.removeValue(forKey: old)
            writers[path] = writers.removeValue(forKey: old)
        }
        for path in gone.values {
            stamps[path] = nil
            writers[path] = nil
            try? FileManager.default.removeItem(at: seen(path, root))
        }
        var found = [Found]()
        for (path, stamp) in now.sorted(by: { $0.key < $1.key }) where stamps[path] != stamp {
            if let item = check(path, stamp, new: stamps[path] == nil, root) { found.append(item) }
        }
        return found
    }

    /// A note as it is now becomes the one last seen, without a check (the first look).
    private func note(_ path: String, _ stamp: NoteStamp, _ root: URL) {
        let seen = seen(path, root)
        // Seen in this state before (an earlier run): nothing to read.
        if let last = NoteStamp(seen), last.size == stamp.size, abs(last.modified.timeIntervalSince(stamp.modified)) < 0.001 { return }
        guard let data = AppPaths.readSmallFile(root.appendingPathComponent(path), limit: VaultFile.maxNote) else { return }
        remember(path, String(decoding: data, as: UTF8.self), stamp, root)
    }

    /// One changed or new note: the version before is kept, what looks secret in new lines is taken out.
    private func check(_ path: String, _ stamp: NoteStamp, new: Bool, _ root: URL) -> Found? {
        let url = root.appendingPathComponent(path)
        // Too large to be a memory note: not the keeper's.
        guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { stamps[path] = stamp; return nil }
        let text = String(decoding: data, as: UTF8.self)
        let before: String
        if new {
            before = ""
        } else if let last = AppPaths.readSmallFile(seen(path, root), limit: VaultFile.maxNote) {
            before = String(decoding: last, as: UTF8.self)
        } else {
            // Its last text could not be kept: compared from here on.
            remember(path, text, stamp, root)
            return nil
        }
        guard new || before != text else { stamps[path] = stamp; return nil }
        // The spacing holds only while the same one goes on writing: when the writer changes (or is not known yet,
        // after the app started), what was there before is always kept, so nobody's text is lost to the other's.
        let writer: MemoryKeeper.Writer = saves.take(url.standardizedFileURL.path, stamp) ? .user : .other
        if !new { try? MemoryKeeper.keepVersion(before, in: place(path, root), always: writers[path] != writer) }
        writers[path] = writer
        let checked = MemoryKeeper.withoutSecrets(text, before: before)
        guard checked != text else { remember(path, text, stamp, root); return nil }
        // Only while the file is still what was read: a change since (an agent writing on) is never written over. It
        // stays unremembered, so the next look reads it again.
        guard NoteStamp(url) == stamp else { return nil }
        switch MemoryKeeper.replace(url, ifStill: data, with: checked) {
        case .changed: return nil
        case .failed: remember(path, text, stamp, root); return nil
        case .done: remember(path, checked, NoteStamp(url) ?? stamp, root)
        }
        return Found(name: url.deletingPathExtension().lastPathComponent, new: new)
    }

    /// The note's text and stamp as last seen; the text on disk, dated like the note (so the next run knows it).
    private func remember(_ path: String, _ text: String, _ stamp: NoteStamp, _ root: URL) {
        stamps[path] = stamp
        let place = place(path, root), seen = seen(path, root)
        try? FileManager.default.createDirectory(at: place, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        guard (try? Data(text.utf8).write(to: seen, options: .atomic)) != nil else { return }
        try? FileManager.default.setAttributes([.modificationDate: stamp.modified], ofItemAtPath: seen.path)
    }

    /// A note's versions and last text to its new path (joined with any left there by an earlier note of that name).
    private func migrate(_ old: String, to new: String, _ root: URL) {
        migrate(place(old, root), to: place(new, root))
    }

    /// The memory moved to another folder: the versions of its notes go to their new paths there.
    func carried(_ paths: [(from: String, to: String)], from old: URL, to new: URL) {
        for pair in paths { migrate(place(pair.from, old), to: place(pair.to, new)) }
    }

    private func migrate(_ from: URL, to: URL) {
        let fm = FileManager.default
        guard from != to, fm.fileExists(atPath: from.path) else { return }
        if !fm.fileExists(atPath: to.path) {
            try? fm.moveItem(at: from, to: to)
            return
        }
        for item in (try? fm.contentsOfDirectory(at: from, includingPropertiesForKeys: nil)) ?? [] {
            let target = to.appendingPathComponent(item.lastPathComponent)
            try? fm.removeItem(at: target)
            try? fm.moveItem(at: item, to: target)
        }
        try? fm.removeItem(at: from)
        MemoryKeeper.prune(to)
    }

    /// The app moved notes: their versions follow, and they are not taken for new ones.
    func moved(_ paths: [(from: String, to: String)], root: URL) {
        guard root == self.root else {
            for pair in paths { migrate(pair.from, to: pair.to, root) }
            return
        }
        for pair in paths {
            migrate(pair.from, to: pair.to, root)
            if let stamp = stamps.removeValue(forKey: pair.from) { stamps[pair.to] = stamp }
            if let writer = writers.removeValue(forKey: pair.from) { writers[pair.to] = writer }
        }
    }

    func restore(_ version: URL, to path: String, root: URL) throws {
        guard let data = AppPaths.readSmallFile(version, limit: VaultFile.maxNote) else { throw Vault.Failure.notFound }
        let url = root.appendingPathComponent(path)
        if NoteStamp(url) != nil {
            guard let current = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { throw Vault.Failure.tooLarge }
            try MemoryKeeper.keepVersion(String(decoding: current, as: UTF8.self), in: place(path, root), always: true)
        }
        do { try data.write(to: url, options: .atomic) } catch { throw Vault.Failure.unwritable }
        // Put back on purpose: not a change to check.
        if root == self.root, let stamp = NoteStamp(url) { remember(path, String(decoding: data, as: UTF8.self), stamp, root) }
    }
}

/// File system events for the vault (FSEvents). They only say that something below it changed, which is all the
/// keeper (and the memory page) needs to take its next look.
final class FolderEvents: @unchecked Sendable {
    private var stream: FSEventStreamRef?
    private let changed = OSAllocatedUnfairLock(initialState: false)

    init?(_ root: URL) {
        var context = FSEventStreamContext(version: 0, info: nil, retain: nil, release: nil, copyDescription: nil)
        context.info = Unmanaged.passUnretained(self).toOpaque()
        let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
            guard let info else { return }
            Unmanaged<FolderEvents>.fromOpaque(info).takeUnretainedValue().changed.withLock { $0 = true }
        }
        guard let stream = FSEventStreamCreate(kCFAllocatorDefault, callback, &context, [root.path] as CFArray,
                                               FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.5,
                                               FSEventStreamCreateFlags(kFSEventStreamCreateFlagNone)) else { return nil }
        FSEventStreamSetDispatchQueue(stream, DispatchQueue(label: "dev.mochisquad.memory-events", qos: .utility))
        guard FSEventStreamStart(stream) else {
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            return nil
        }
        self.stream = stream
    }

    /// Whether something changed since the last call.
    func take() -> Bool { changed.withLock { state in defer { state = false }; return state } }

    func stop() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    deinit { stop() }
}
