import AppKit
import Foundation

/// The user's Obsidian, found without asking: Obsidian keeps the list of its vaults in its own settings file, so
/// "Connect to Obsidian" can put Mochi Memory straight into the vault the user works in.
enum Obsidian {
    struct Vault: Equatable, Identifiable {
        /// Canonical folder (links resolved), the same path the launcher compares with.
        let url: URL
        /// Open in Obsidian right now.
        let open: Bool
        /// When Obsidian last opened it.
        let used: Date
        /// Obsidian's own id for it: a link by id finds the right vault also when two have the same name.
        var key: String? = nil
        var id: String { url.path }
        var name: String { url.lastPathComponent }
    }

    /// Menu names: the folder name, and where two vaults share it, the folder they lie in as well.
    static func labels(_ vaults: [Vault]) -> [String] {
        let names = vaults.map(\.name)
        let first = vaults.map { vault in
            names.filter { $0 == vault.name }.count > 1 ? "\(vault.name) (\(vault.url.deletingLastPathComponent().lastPathComponent))" : vault.name
        }
        // Still the same (A/x/Notes and B/x/Notes): the whole path tells them apart.
        return zip(vaults, first).map { vault, label in
            first.filter { $0 == label }.count > 1 ? vault.url.path.replacingOccurrences(of: userHome.path, with: "~") : label
        }
    }

    /// The path with links resolved, as Python's os.path.realpath gives it; for a folder that does not exist yet,
    /// its nearest existing parent resolved and the rest added.
    static func canonical(_ url: URL) -> URL {
        let path = url.standardizedFileURL.path
        if let resolved = realpath(path, nil) {
            defer { free(resolved) }
            return URL(fileURLWithPath: String(cString: resolved), isDirectory: true)
        }
        let parent = url.standardizedFileURL.deletingLastPathComponent()
        guard parent.path != path else { return url.standardizedFileURL }
        return canonical(parent).appendingPathComponent(url.lastPathComponent, isDirectory: true)
    }

    /// Has a folder ".obsidian" (a file of that name is no vault, as for the launcher).
    static func hasMarker(_ folder: URL) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: folder.appendingPathComponent(".obsidian").path, isDirectory: &directory) && directory.boolValue
    }

    /// The squads (paths) that lie in the vault or are it. For them the switch about the other notes cannot hold:
    /// their agents work in the vault, so the launcher sets no rule for them, and the app says so.
    static func squads(_ paths: [String], inside vault: URL) -> [String] {
        let base = canonical(vault).path
        return paths.filter { path in
            let squad = canonical(URL(fileURLWithPath: path, isDirectory: true)).path
            return squad == base || squad.hasPrefix(base + "/")
        }
    }

    /// The account's real home folder: Obsidian keeps its list there even when the app runs with another HOME.
    static var userHome: URL {
        if let entry = getpwuid(getuid()), let dir = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    /// Name of the folder Mochi Memory gets inside a vault.
    static let memoryFolder = "Mochi Memory"

    static var installed: Bool { app != nil }
    static var app: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: "md.obsidian") }

    /// The vaults Obsidian knows that still exist, the open one first, then by last use. Never reads more than the
    /// limit: a huge copied list is not loaded at all. Meant to run off the main thread (it checks every folder).
    static func vaults(home: URL = Obsidian.userHome) -> [Vault] {
        let list = home.appendingPathComponent("Library/Application Support/obsidian/obsidian.json")
        guard let data = AppPaths.readSmallFile(list, limit: 1_000_000, follow: true) else { return [] }
        return vaults(from: data, home: home)
    }

    static func vaults(from data: Data, home: URL) -> [Vault] {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let entries = root["vaults"] as? [String: Any] else { return [] }
        var found = [Vault]()
        for (key, value) in entries.sorted(by: { $0.key < $1.key }) {
            guard let entry = value as? [String: Any], let path = entry["path"] as? String, path.hasPrefix("/") else { continue }
            let url = canonical(URL(fileURLWithPath: path, isDirectory: true))
            guard usable(url, home: home), !found.contains(where: { $0.url.path == url.path }) else { continue }
            let stamp = (entry["ts"] as? NSNumber)?.doubleValue ?? 0
            found.append(Vault(url: url, open: entry["open"] as? Bool == true, used: Date(timeIntervalSince1970: stamp / 1000), key: key))
        }
        return found.sorted { ($0.open ? 1 : 0, $0.used) > ($1.open ? 1 : 0, $1.used) }
    }

    /// A real vault folder, and not the home folder or something above it (that would hand far too much to agents
    /// that may read the notes). The same rule as memory.usable_vault, which decides at each start: a folder
    /// ".obsidian" inside, compared by canonical path.
    static func usable(_ url: URL, home: URL) -> Bool {
        let folder = canonical(url)
        var directory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &directory), directory.boolValue, hasMarker(folder) else { return false }
        let path = folder.path, homePath = canonical(home).path
        return path != homePath && !(homePath + "/").hasPrefix(path == "/" ? "/" : path + "/")
    }

    /// The vault a folder lies in, if any, by canonical path (as memory.vault_of): the nearest folder with
    /// ".obsidian" decides, and if that is the home folder or above it, there is none.
    static func vault(containing url: URL, home: URL = Obsidian.userHome) -> URL? {
        var folder = canonical(url)
        while true {
            if hasMarker(folder) { return usable(folder, home: home) ? folder : nil }
            if folder.path == "/" { return nil }
            folder = folder.deletingLastPathComponent()
        }
    }

    /// Shows a note or folder in Obsidian, named by vault and path inside it: a link by full path finds only the
    /// vault that is open right now, and a name may belong to two vaults, so Obsidian's id is used when known.
    /// Outside a vault, or without Obsidian, Finder shows it.
    static func show(_ target: URL, fallback: URL, known: [Vault] = []) {
        guard installed, let vault = vault(containing: target) else { NSWorkspace.shared.open(fallback); return }
        let base = vault.path, path = canonical(target).path
        var inside = path.hasPrefix(base + "/") ? String(path.dropFirst(base.count + 1)) : ""
        if inside.hasSuffix(".md") { inside.removeLast(3) }
        var components = URLComponents(string: "obsidian://open")!
        let name = known.first { $0.url.path == vault.path }?.key ?? vault.lastPathComponent
        components.queryItems = [URLQueryItem(name: "vault", value: name)]
            + (inside.isEmpty ? [] : [URLQueryItem(name: "file", value: inside)])
        if let url = components.url { NSWorkspace.shared.open(url) } else { NSWorkspace.shared.open(fallback) }
    }
}
