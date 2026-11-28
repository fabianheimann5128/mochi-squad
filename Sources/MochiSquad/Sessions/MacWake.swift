import CryptoKit
import Foundation

/// Wakes a sleeping Mac a minute before its routines, so they run on time instead of when someone opens the lid.
/// macOS lets only root schedule wakes: a small helper (scripts/wake.sh) is installed once as a system job, with the
/// user's admin password in the macOS dialog. The app then only writes the wanted times into a file of its own; the
/// helper reads nothing but those times and schedules or cancels its own wakes with pmset.
enum MacWake {
    static let label = "dev.mochisquad.wake"
    static let daemon = URL(fileURLWithPath: "/Library/LaunchDaemons/\(label).plist")
    static let folder = URL(fileURLWithPath: "/Library/Application Support/Mochi Squad", isDirectory: true)
    static var timesFile: URL { AppPaths.file("wake-times") }
    private static let enabledKey = "wakeForRoutines"

    /// SHA-256 of scripts/wake.sh. Checked as root after copying, so a helper changed in the app's folder never runs.
    static let helperSHA256 = "30da6b6c58ba9222d8e371cdbc03a76396ca3867633eeca439f21232803dd4fa"

    static var installed: Bool {
        FileManager.default.fileExists(atPath: daemon.path) && FileManager.default.fileExists(atPath: folder.appendingPathComponent("wake.sh").path)
    }

    /// A helper of an earlier version is in place: it keeps working, but without the fixes of this one. Settings then
    /// offer to set it up again (with the admin password).
    static var outdated: Bool {
        guard installed, let data = FileManager.default.contents(atPath: folder.appendingPathComponent("wake.sh").path) else { return false }
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() != helperSHA256
    }
    static var enabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) && installed }

    /// The next wakes for these routines: a minute before each run at a fixed time, for the coming week.
    /// Routines every few hours or on a folder are left out; macOS runs those after the next wake anyway.
    static func times(for routines: [Routine], now: Date = Date(), calendar: Calendar = .current) -> [Int] {
        var result = Set<Int>()
        // A sleeping routine (its agent is in the archive) wakes nobody.
        for routine in routines where routine.awake && routine.kind == .time {
            for offset in 0...7 {
                guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                      let run = calendar.date(bySettingHour: routine.hour, minute: routine.minute, second: 0, of: day) else { continue }
                // Calendar: 1 = Sunday … 7 = Saturday; routines: 1 = Monday … 7 = Sunday.
                let weekday = (calendar.component(.weekday, from: run) + 5) % 7 + 1
                guard routine.days.isEmpty || routine.days.contains(weekday) else { continue }
                let wake = run.addingTimeInterval(-60)
                if wake.timeIntervalSince(now) > 30 { result.insert(Int(wake.timeIntervalSince1970)) }
            }
        }
        return Array(result.sorted().prefix(64))
    }

    /// Writes the wanted times (none while switched off). The helper notices the change by itself.
    static func update(_ routines: [Routine]) {
        let list = enabled ? times(for: routines) : []
        let text = list.map(String.init).joined(separator: "\n") + (list.isEmpty ? "" : "\n")
        guard (try? String(contentsOf: timesFile, encoding: .utf8)) != text else { return }
        try? text.write(to: timesFile, atomically: true, encoding: .utf8)
    }

    /// Switches waking on or off. Switching on installs the helper the first time, which asks for the admin password.
    @MainActor static func set(_ on: Bool, routines: [Routine]) async -> Bool {
        if on, !installed || outdated {
            guard await install() else { return false }
        }
        UserDefaults.standard.set(on, forKey: enabledKey)
        update(routines)
        return true
    }

    /// The commands that install the helper as root. Paths are quoted for the shell; the helper is copied to a
    /// folder only root can write, so nothing in the user's reach is ever run as root.
    static func installScript(helper: URL, times: URL) -> String {
        func quoted(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        let script = folder.appendingPathComponent("wake.sh").path
        let staged = folder.appendingPathComponent(".wake.sh.new").path
        let state = folder.appendingPathComponent("wake-state").path
        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": ["/bin/sh", script, times.path, state],
            "WatchPaths": [times.path],
            "StartInterval": 3600,
            "RunAtLoad": true,
        ]
        let data = (try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)) ?? Data()
        let xml = String(decoding: data, as: UTF8.self)
        return [
            "set -e",
            "mkdir -p \(quoted(folder.path))",
            "chown root:wheel \(quoted(folder.path))",
            "chmod 755 \(quoted(folder.path))",
            // Copied first to a root-owned temporary file and checked there: the running job never sees anything but
            // the known helper, which then replaces the old one in a single step.
            "install -o root -g wheel -m 755 \(quoted(helper.path)) \(quoted(staged))",
            "if [ \"$(/usr/bin/shasum -a 256 \(quoted(staged)) | /usr/bin/cut -d ' ' -f 1)\" != \(quoted(helperSHA256)) ]; then rm -f \(quoted(staged)); exit 1; fi",
            "mv -f \(quoted(staged)) \(quoted(script))",
            "printf '%s' \(quoted(xml)) > \(quoted(daemon.path))",
            "chown root:wheel \(quoted(daemon.path))",
            "chmod 644 \(quoted(daemon.path))",
            "launchctl bootout system/\(label) 2>/dev/null || true",
            "launchctl bootstrap system \(quoted(daemon.path)) || { rm -f \(quoted(daemon.path)); exit 1; }",
        ].joined(separator: "\n")
    }

    /// Runs the installation through macOS's own admin dialog. False if the user cancelled or it failed.
    private static func install() async -> Bool {
        guard let helper = Bundle.main.url(forResource: "wake", withExtension: "sh") else { return false }
        try? "".write(to: timesFile, atomically: true, encoding: .utf8)
        let shell = installScript(helper: helper, times: timesFile)
        let apple = "do shell script \"" + shell.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
            + "\" with prompt \"" + t("Mochi Squad wants to wake this Mac for your routines.", "Mochi Squad möchte diesen Mac für deine Routinen aufwecken.")
            + "\" with administrator privileges"
        return await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-e", apple]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do { try process.run() } catch { return false }
            process.waitUntilExit()
            return process.terminationStatus == 0
        }.value && installed
    }
}
