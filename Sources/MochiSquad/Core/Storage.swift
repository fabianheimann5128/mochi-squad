import Foundation
import os

/// Where Mochi Squad keeps its data on the user's Mac.
enum AppPaths {
    static let appName = "Mochi Squad"

    /// The home folder of this app instance: everything it keeps (its data, the shared area, its launchd jobs and the
    /// HOME its jobs get) lives under this one folder. A copy started with another home (CFFIXED_USER_HOME or HOME, as
    /// test copies are) stays there completely, instead of writing its jobs into the real ~/Library/LaunchAgents with
    /// the real home, where they would run on the real user's data. For a normal start it is the user's home.
    static let home: URL = home(environment: ProcessInfo.processInfo.environment,
                                fallback: FileManager.default.homeDirectoryForCurrentUser)

    /// The rule of `home`: CFFIXED_USER_HOME, then HOME, when set to an absolute path; otherwise `fallback`.
    static func home(environment: [String: String], fallback: URL) -> URL {
        for key in ["CFFIXED_USER_HOME", "HOME"] {
            if let value = environment[key], value.hasPrefix("/"), value.count > 1 {
                return URL(fileURLWithPath: value, isDirectory: true).standardizedFileURL
            }
        }
        return fallback
    }

    /// Where launchd jobs of this app instance are written (~/Library/LaunchAgents of `home`).
    static var launchAgents: URL { home.appendingPathComponent("Library/LaunchAgents", isDirectory: true) }

    /// ~/Library/Application Support/Mochi Squad (readable by the user only).
    static let support: URL = directory(home
        .appendingPathComponent("Library/Application Support", isDirectory: true)
        .appendingPathComponent(appName, isDirectory: true))

    static func file(_ name: String) -> URL { support.appendingPathComponent(name) }
    /// Client folder of an extra subscription (like common.account_home): Codex for ChatGPT plans, Claude for Claude plans.
    /// Only for valid ids (like common.ACCOUNT_ID); anything else could lead out of the folder.
    /// Like common.checked_account_home, every step below the app data that exists (accounts, the program, the plan)
    /// must be a real folder, not a link: otherwise reading a catalog or removing a plan could reach another place.
    static func accountHome(_ id: String, provider: Provider = .codex, root: URL? = nil) -> URL? {
        guard id.range(of: "^[a-z0-9][a-z0-9-]{0,39}$", options: .regularExpression) != nil else { return nil }
        var step = root ?? support
        for part in ["accounts", provider.rawValue, id] {
            step = step.appendingPathComponent(part, isDirectory: true)
            var info = stat()
            if lstat(step.path, &info) != 0 {
                // A missing step is fine (nothing there to reach); anything else unreadable is not.
                if errno == ENOENT { continue }
                return nil
            }
            if (info.st_mode & S_IFMT) != S_IFDIR { return nil }
        }
        return step
    }
    static func folder(_ name: String) -> URL { directory(support.appendingPathComponent(name, isDirectory: true)) }

    /// Launch data per session. Inside the app data, which agents may neither read nor write.
    static var sessions: URL { folder("sessions") }
    /// Area outside the app data without spaces in its path: the post tool and one outbox per session.
    static let shared: URL = directory(home
        .appendingPathComponent("Library/Caches/dev.mochisquad.app", isDirectory: true))
    static var outboxes: URL { directory(shared.appendingPathComponent("outbox", isDirectory: true)) }
    static var postTool: URL { shared.appendingPathComponent("bin/post") }

    /// At launch: remove leftovers of crashed sessions and provide the post tool from the app bundle.
    static func prepareRuntime() {
        let fm = FileManager.default
        for folder in [sessions, outboxes] {
            for item in (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] { try? fm.removeItem(at: item) }
        }
        guard let source = script("post") else { return }
        directory(postTool.deletingLastPathComponent())
        try? fm.removeItem(at: postTool)
        try? fm.copyItem(at: source, to: postTool)
        try? fm.setAttributes([.posixPermissions: 0o500], ofItemAtPath: postTool.path)
    }

    /// Reads a small regular file. Links (unless `follow`), pipes and oversized files are refused; never more than
    /// `limit` bytes are read, even from a file that grows meanwhile.
    static func readSmallFile(_ url: URL, limit: Int = 64_000, follow: Bool = false) -> Data? {
        guard let (handle, info) = openRegular(url.path, follow: follow), Int64(info.st_size) <= Int64(limit),
              let data = try? handle.read(upToCount: limit + 1) ?? Data(), data.count <= limit else { return nil }
        return data
    }

    /// Opens a file for reading only if it is a regular file. Opened without waiting (a pipe without a writer would
    /// block an ordinary open), then checked on the opened file itself, so a file swapped in meanwhile is not read.
    static func openRegular(_ path: String, follow: Bool = false) -> (FileHandle, stat)? {
        let descriptor = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC | (follow ? 0 : O_NOFOLLOW))
        guard descriptor >= 0 else { return nil }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        var info = stat()
        guard fstat(descriptor, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return nil }
        // Regular files ignore the flag; cleared anyway so reads behave as usual.
        _ = fcntl(descriptor, F_SETFL, fcntl(descriptor, F_GETFL) & ~O_NONBLOCK)
        return (handle, info)
    }

    /// Python helper in the app bundle (Contents/Resources/*.py). Tests and benchmarks run without a bundle and point
    /// `scriptFolder` at the repository's scripts folder; the app never sets it.
    static func script(_ name: String) -> URL? {
        if let folder = scopedScriptFolder ?? scriptFolder { return folder.appendingPathComponent(name + ".py") }
        return Bundle.main.url(forResource: name, withExtension: "py")
    }
    nonisolated(unsafe) static var scriptFolder: URL?
    /// The scripts folder for one task only (`AppPaths.$scopedScriptFolder.withValue`): tests run in parallel, and one
    /// test's folder, set and reset across its awaits, must not reach another's.
    @TaskLocal static var scopedScriptFolder: URL?
    /// The Python of the Xcode command line tools. Other paths are deliberately not used.
    static let python = URL(fileURLWithPath: "/usr/bin/python3")
    /// Whether the command line tools are installed. Runs a process and waits for it: never call it on the main
    /// thread or while SwiftUI builds a view (it once crashed the first setup window). Once found, the answer is kept.
    nonisolated static var pythonAvailable: Bool {
        if toolsFound.withLock({ $0 }) { return true }
        let found = checkTools()
        if found { toolsFound.withLock { $0 = true } }
        return found
    }
    private static let toolsFound = OSAllocatedUnfairLock(initialState: false)

    private static func checkTools() -> Bool {
        let tools = Process()
        tools.executableURL = URL(fileURLWithPath: "/usr/bin/xcode-select")
        tools.arguments = ["-p"]
        tools.standardOutput = FileHandle.nullDevice
        tools.standardError = FileHandle.nullDevice
        guard (try? tools.run()) != nil else { return false }
        tools.waitUntilExit()
        return tools.terminationStatus == 0
    }

    /// Environment for helpers: the interface language decides which messages they return.
    static func helperEnvironment(_ base: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        base.merging(["MOCHI_LANG": L10n.language.rawValue]) { $1 }
    }

    /// Creates the folder readable by the user only; an existing one with wider rights is set to 0700 as well.
    @discardableResult
    static func directory(_ url: URL) -> URL {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var info = stat()
        if lstat(url.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFDIR, info.st_mode & 0o077 != 0 { _ = chmod(url.path, 0o700) }
        return url
    }
}

/// Read JSON files and write them atomically, readable by the user only.
enum JSONFile {
    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    static func load<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    static func save<T: Encodable>(_ value: T, to url: URL) throws {
        try write(try encoder.encode(value), to: url)
    }

    /// Writes atomically; the file is readable by the user only from the start.
    static func write(_ data: Data, to url: URL) throws {
        let fm = FileManager.default
        let temp = url.deletingLastPathComponent().appendingPathComponent("." + url.lastPathComponent + "." + UUID().uuidString)
        guard fm.createFile(atPath: temp.path, contents: data, attributes: [.posixPermissions: 0o600]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        do {
            if fm.fileExists(atPath: url.path) { _ = try fm.replaceItemAt(url, withItemAt: temp) } else { try fm.moveItem(at: temp, to: url) }
        } catch {
            try? fm.removeItem(at: temp)
            throw error
        }
        // Replacing may keep the old file's wider rights (0644 from an older version): set them again.
        _ = chmod(url.path, 0o600)
    }
}

/// Saves on behalf of the stores and tells the user when writing fails. The change stays in memory; every later
/// save and a periodic retry try again, and the warning comes back only for a new failure.
@MainActor enum SaveGuard {
    /// Shows the message to the user; set by the app at launch.
    static var report: (String) -> Void = { _ in }
    private static var failing = [String: () throws -> Void]()
    /// Writes that failed and wait for the next retry (for tests).
    static var pending: Int { failing.count }

    /// `file` names the target: each file keeps its own retry, so a store that writes two files (skills: the list
    /// and the hidden ones) never has one write's success drop the other's pending retry.
    static func save(_ what: String, file: URL? = nil, _ write: @escaping () throws -> Void) {
        let key = file.map { "\(what)|\($0.path)" } ?? what
        do {
            try write()
            failing[key] = nil
        } catch {
            let known = failing.keys.contains { $0 == what || $0.hasPrefix(what + "|") }
            failing[key] = write
            if !known {
                report(t("Mochi Squad could not save your \(what). The change is kept only until you quit. Check free disk space and the permissions of the app data folder; Mochi Squad keeps trying.",
                         "Mochi Squad konnte deine \(what) nicht speichern. Die Änderung gilt nur, bis du die App beendest. Prüfe den freien Speicherplatz und die Rechte des App-Datenordners; Mochi Squad versucht es weiter."))
            }
        }
    }

    /// Tries the failed writes again. True while something is still unsaved.
    @discardableResult
    static func retry() -> Bool {
        for (what, write) in failing where (try? write()) != nil { failing[what] = nil }
        return !failing.isEmpty
    }
}

/// Bundles quick changes into one write (e.g. while typing).
@MainActor final class Debouncer {
    private var task: Task<Void, Never>?
    private let delay: Duration
    init(delay: Duration = .milliseconds(400)) { self.delay = delay }
    func run(_ action: @escaping @MainActor () -> Void) {
        task?.cancel()
        task = Task { [delay] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            action()
        }
    }
    func flush(_ action: @MainActor () -> Void) {
        task?.cancel()
        task = nil
        action()
    }
}
