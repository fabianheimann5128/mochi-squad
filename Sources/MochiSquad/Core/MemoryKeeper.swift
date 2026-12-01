import CryptoKit
import Foundation

/// Keeps watch over the memory vault now that agents write it directly (01.12.2026):
/// - before a note changes (an agent, Obsidian, the user), the version before is kept, the newest 30 per note, so any
///   change can be taken back from the note itself;
/// - a line that newly appears and looks like a password, key or token is replaced by a short notice: the memory is
///   shared by every agent of every squad and never keeps such things (as MemoryStore.remember always refused them).
/// Notes seen for the first time are only noted, never changed.
@MainActor final class MemoryKeeper: ObservableObject {
    static let shared = MemoryKeeper(history: AppPaths.folder("memory-history"))

    struct Notice: Identifiable, Equatable {
        let id = UUID()
        let note: String
        let date: Date
    }

    struct Version: Identifiable, Equatable {
        let url: URL
        let date: Date
        var id: URL { url }
    }

    /// Lines taken out lately, newest first (shown on the memory page).
    @Published private(set) var removed = [Notice]()

    static let keep = 30
    static let redaction = "‹" + t("Mochi removed a line here that looked like a password or key.",
                                   "Mochi hat hier eine Zeile entfernt, die wie ein Passwort oder Schlüssel aussah.") + "›"

    private let history: URL
    private var folder: URL?
    private var known = [String: (modified: Date, text: String)]()
    private var watching: Task<Void, Never>?

    init(history: URL) { self.history = history }

    /// Watches this vault (the one in use); called again when the memory moves.
    func watch(_ folder: URL) {
        let root = folder.resolvingSymlinksInPath()
        guard root != self.folder else { return }
        self.folder = root
        known = [:]
        watching?.cancel()
        watching = Task { [weak self] in
            while !Task.isCancelled {
                self?.look()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    /// One look at every note: changed ones are kept and checked.
    func look() {
        guard let folder else { return }
        var seen = Set<String>()
        for url in MemoryStore.markdown(in: folder) {
            let path = url.path
            seen.insert(path)
            guard let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate else { continue }
            if let before = known[path], before.modified == modified { continue }
            guard let data = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) else { continue }
            let text = String(decoding: data, as: UTF8.self)
            guard let before = known[path] else { known[path] = (modified, text); continue }
            guard before.text != text else { known[path] = (modified, text); continue }
            keepVersion(before.text, of: url, root: folder)
            let checked = Self.withoutSecrets(text, before: before.text)
            if checked != text, (try? Data(checked.utf8).write(to: url, options: .atomic)) != nil {
                let name = url.deletingPathExtension().lastPathComponent
                removed.insert(Notice(note: name, date: Date()), at: 0)
                removed = Array(removed.prefix(20))
                let now = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? modified
                known[path] = (now, checked)
            } else {
                known[path] = (modified, text)
            }
        }
        known = known.filter { seen.contains($0.key) }
    }

    /// Lines that are new against `before` and look secret, replaced by the notice; everything else as it was.
    static func withoutSecrets(_ text: String, before: String) -> String {
        var old = [Substring: Int]()
        for line in before.split(separator: "\n", omittingEmptySubsequences: false) { old[line, default: 0] += 1 }
        var changed = false
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { line -> String in
            if let count = old[line], count > 0 { old[line] = count - 1; return String(line) }
            guard MemoryStore.looksSecret(String(line)) else { return String(line) }
            changed = true
            let indent = line.prefix { $0 == " " || $0 == "\t" }
            let bullet = line.dropFirst(indent.count).hasPrefix("- ") ? "- " : ""
            return String(indent) + bullet + redaction
        }
        return changed ? lines.joined(separator: "\n") : text
    }

    // MARK: Versions

    private func place(of url: URL, root: URL) -> URL {
        let relative = url.standardizedFileURL.path.replacingOccurrences(of: root.standardizedFileURL.path + "/", with: "")
        let key = SHA256.hash(data: Data((root.path + "|" + relative).utf8)).prefix(10).map { String(format: "%02x", $0) }.joined()
        return history.appendingPathComponent(key, isDirectory: true)
    }

    /// At most one version a minute per note: typing (saved every few seconds) does not fill the list.
    static let spacing: TimeInterval = 60

    private func keepVersion(_ text: String, of url: URL, root: URL, always: Bool = false) {
        let place = place(of: url, root: root)
        if !always, let newest = versions(in: place).first, Date().timeIntervalSince(newest.date) < Self.spacing { return }
        try? FileManager.default.createDirectory(at: place, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let stamp = Date().formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true).timeSeparator(.omitted))
            .replacingOccurrences(of: ":", with: "")
        try? Data(text.utf8).write(to: place.appendingPathComponent(stamp + ".md"), options: .atomic)
        let all = versions(in: place)
        for old in all.dropFirst(Self.keep) { try? FileManager.default.removeItem(at: old.url) }
    }

    private func versions(in place: URL) -> [Version] {
        ((try? FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: [.creationDateKey])) ?? [])
            .filter { $0.pathExtension == "md" }
            .map { Version(url: $0, date: (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast) }
            .sorted { $0.date > $1.date }
    }

    /// The kept versions of a note, newest first.
    func versions(of url: URL) -> [Version] {
        guard let folder else { return [] }
        return versions(in: place(of: url, root: folder))
    }

    /// Puts a kept version back; what is there now is kept as a version first, so this can be undone too.
    func restore(_ version: Version, to url: URL) throws {
        guard let folder, let data = AppPaths.readSmallFile(version.url, limit: VaultFile.maxNote) else { throw Vault.Failure.notFound }
        if let current = AppPaths.readSmallFile(url, limit: VaultFile.maxNote) { keepVersion(String(decoding: current, as: UTF8.self), of: url, root: folder, always: true) }
        try data.write(to: url, options: .atomic)
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date()
        known[url.path] = (modified, String(decoding: data, as: UTF8.self))
    }
}
