import Foundation

/// What an agent is doing right now, in one plain sentence, read from the end of its history:
/// "Reads README.md", "Runs: npm test", "Searches the web: …", or the start of what it is writing.
enum Activity {
    /// How much of the history's end is read: enough for the last steps, cheap enough to read every few seconds.
    static let tail = 64 * 1024

    private static let lock = NSLock()
    /// What identifies one state of a file: which file it is (a file replaced under the same name is another one),
    /// its size and its change time to the nanosecond.
    struct Stamp: Equatable {
        let device: Int64, inode: UInt64, size: Int64, seconds: Int, nanoseconds: Int
        init(_ info: stat) {
            device = Int64(info.st_dev); inode = UInt64(info.st_ino); size = Int64(info.st_size)
            seconds = info.st_mtimespec.tv_sec; nanoseconds = info.st_mtimespec.tv_nsec
        }
    }
    /// The last answer per history file with the state it was read in: an unchanged file is not read again.
    nonisolated(unsafe) private static var cache = [String: (stamp: Stamp, step: String?)]()

    /// Reads only a regular file that really is a client history (AgentSession.isJournal), at most `tail` bytes,
    /// and only when it changed since the last read. Meant to run off the main thread.
    nonisolated static func describe(historyPath: String?) -> String? {
        guard let historyPath, AgentSession.isJournal(historyPath) else { return nil }
        return describe(file: historyPath)
    }

    /// The same for a path already known to be a history. A pipe or device left at that path is opened without
    /// waiting and then refused, as is a file of another user.
    nonisolated static func describe(file path: String) -> String? {
        guard let (handle, info) = AppPaths.openRegular(path), info.st_uid == getuid() else { return nil }
        let stamp = Stamp(info), size = Int64(info.st_size)
        lock.lock()
        let known = cache[path]
        lock.unlock()
        if let known, known.stamp == stamp { return known.step }
        guard (try? handle.seek(toOffset: UInt64(max(0, size - Int64(tail))))) != nil,
              let data = try? handle.read(upToCount: tail) else { return nil }
        let step = describe(lines: String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init))
        lock.lock()
        cache[path] = (stamp, step)
        if cache.count > 64 { cache.removeAll() }
        lock.unlock()
        return step
    }

    /// The newest step among the history lines (Claude Code and Codex), newest last.
    nonisolated static func describe(lines: [String]) -> String? {
        for line in lines.reversed() {
            guard let data = line.data(using: .utf8),
                  let record = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { continue }
            if let step = claude(record) ?? codex(record) { return step }
        }
        return nil
    }

    nonisolated private static func claude(_ record: [String: Any]) -> String? {
        guard record["type"] as? String == "assistant", let message = record["message"] as? [String: Any],
              let content = message["content"] as? [[String: Any]] else { return nil }
        for part in content.reversed() {
            switch part["type"] as? String {
            case "tool_use":
                return tool(part["name"] as? String ?? "", input: part["input"] as? [String: Any] ?? [:])
            case "text":
                if let text = part["text"] as? String, let start = firstWords(text) { return t("Writes: ", "Schreibt: ") + start }
            default: continue
            }
        }
        return nil
    }

    nonisolated private static func codex(_ record: [String: Any]) -> String? {
        guard let payload = record["payload"] as? [String: Any] else { return nil }
        // Newer Codex reports finished steps as events (the forms scripts/history.py reads as well).
        if record["type"] as? String == "event_msg" {
            switch payload["type"] as? String {
            case "agent_message":
                return (payload["message"] as? String).flatMap(firstWords).map { t("Writes: ", "Schreibt: ") + $0 }
            case "item_completed":
                let item = payload["item"] as? [String: Any] ?? [:]
                if item["type"] as? String == "CommandExecution" {
                    return tool("shell", input: ["command": command(item["command"] ?? item["cmd"]) as Any])
                }
                if item["type"] as? String == "AgentMessage" {
                    let text = (item["text"] as? String) ?? ((item["content"] as? [[String: Any]])?.compactMap { $0["text"] as? String }.joined(separator: " "))
                    return text.flatMap(firstWords).map { t("Writes: ", "Schreibt: ") + $0 }
                }
                return nil
            default: return nil
            }
        }
        switch payload["type"] as? String {
        case "function_call", "custom_tool_call":
            var input = [String: Any]()
            if let raw = payload["arguments"] as? String ?? payload["input"] as? String, let data = raw.data(using: .utf8) {
                input = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? ["command": raw]
            }
            input["command"] = command(input["command"] ?? input["cmd"])
            return tool(payload["name"] as? String ?? "", input: input)
        case "message":
            guard payload["role"] as? String == "assistant", let content = payload["content"] as? [[String: Any]] else { return nil }
            let text = content.compactMap { $0["text"] as? String }.joined(separator: " ")
            return firstWords(text).map { t("Writes: ", "Schreibt: ") + $0 }
        default:
            return nil
        }
    }

    /// A command as text, whether given as one string or as its parts (["bash", "-lc", "npm test"] shows the last).
    nonisolated private static func command(_ value: Any?) -> String? {
        if let text = value as? String { return text }
        if let parts = value as? [String] { return parts.count > 2 && ["bash", "sh", "zsh"].contains(parts[0]) ? parts.last : parts.joined(separator: " ") }
        return nil
    }

    /// One tool call in plain words.
    nonisolated static func tool(_ name: String, input: [String: Any]) -> String {
        let file = (input["file_path"] as? String ?? input["path"] as? String).map { URL(fileURLWithPath: $0).lastPathComponent }
        let lower = name.lowercased()
        switch name {
        case "Read": return file.map { t("Reads \($0)", "Liest \($0)") } ?? t("Reads a file", "Liest eine Datei")
        case "Edit", "MultiEdit", "Write", "NotebookEdit": return file.map { t("Works on \($0)", "Bearbeitet \($0)") } ?? t("Changes a file", "Ändert eine Datei")
        case "Grep", "Glob", "LS": return t("Looks through the folder", "Sieht sich im Ordner um")
        case "WebSearch": return (input["query"] as? String).map { t("Searches the web: \(short($0))", "Sucht im Web: \(short($0))") } ?? t("Searches the web", "Sucht im Web")
        case "WebFetch": return (input["url"] as? String).flatMap { URL(string: $0)?.host }.map { t("Reads \($0)", "Liest \($0)") } ?? t("Reads a web page", "Liest eine Webseite")
        case "Task", "Agent": return t("Hands a part of the work to a helper", "Gibt einen Teil der Arbeit an einen Helfer")
        case "TodoWrite": return t("Plans the next steps", "Plant die nächsten Schritte")
        default: break
        }
        if lower == "bash" || lower == "shell" || lower == "exec_command" || lower.hasSuffix("shell") {
            return (input["command"] as? String).map { t("Runs: \(short($0))", "Führt aus: \(short($0))") } ?? t("Runs a command", "Führt einen Befehl aus")
        }
        if lower.contains("apply_patch") { return t("Changes files", "Ändert Dateien") }
        if lower.hasPrefix("mcp__mochi__") {
            switch String(name.dropFirst("mcp__mochi__".count)) {
            case "start_helper":
                return (input["role"] as? String).map { t("Starts a helper: \(short($0))", "Startet einen Helfer: \(short($0))") } ?? t("Starts a helper", "Startet einen Helfer")
            case "start_named_agent": return t("Hands out a task", "Verteilt einen Auftrag")
            case "create_agent": return t("Sets up a permanent agent", "Legt einen festen Agenten an")
            case "propose_watcher": return t("Proposes a watcher", "Schlägt einen Beobachter vor")
            case "show_in_app": return t("Shows you a place in the app", "Zeigt dir eine Stelle in der App")
            case "propose_setting": return t("Suggests a change", "Schlägt eine Änderung vor")
            case "applications_overview": return t("Looks at your applications", "Schaut in deine Bewerbungen")
            case "finance_overview": return t("Looks at your finances", "Schaut in deine Finanzen")
            case "finance_search": return t("Searches your bookings", "Durchsucht deine Buchungen")
            case "finance_record": return t("Records a booking", "Trägt eine Buchung ein")
            case "applications_record": return t("Records an application", "Trägt eine Bewerbung ein")
            case "applications_plan": return t("Changes the sending plan", "Ändert den Versandplan")
            case "shopping_overview": return t("Looks at your shopping", "Schaut in dein Shopping")
            case "shopping_save_search": return t("Saves the options", "Speichert die Optionen")
            case "shopping_watch": return t("Updates your watchlist", "Aktualisiert deine Merkliste")
            default: return t("Looks at what is running", "Schaut nach, was gerade läuft")
            }
        }
        if lower.contains("claude-in-chrome") { return t("Works in Chrome", "Arbeitet in Chrome") }
        if lower.contains("computer") { return t("Operates the Mac", "Bedient den Mac") }
        return t("Uses a tool", "Benutzt ein Werkzeug")
    }

    nonisolated private static func firstWords(_ text: String) -> String? {
        let flat = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? ""
        return flat.isEmpty ? nil : short(flat, 80)
    }

    nonisolated private static func short(_ text: String, _ limit: Int = 48) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        return flat.count > limit ? String(flat.prefix(limit - 1)) + "…" : flat
    }
}
