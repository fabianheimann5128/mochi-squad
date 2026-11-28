import Foundation

/// What an agent is doing right now, in one plain sentence, read from the end of its history:
/// "Reads README.md", "Runs: npm test", "Searches the web: …", or the start of what it is writing.
enum Activity {
    /// How much of the history's end is read: enough for the last steps, cheap enough to read every few seconds.
    static let tail = 64 * 1024

    static func describe(historyPath: String?) -> String? {
        guard let historyPath, let handle = FileHandle(forReadingAtPath: historyPath) else { return nil }
        defer { try? handle.close() }
        let size = (try? handle.seekToEnd()) ?? 0
        try? handle.seek(toOffset: size > UInt64(tail) ? size - UInt64(tail) : 0)
        guard let data = try? handle.readToEnd() else { return nil }
        return describe(lines: String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init))
    }

    /// The newest step among the history lines (Claude Code and Codex), newest last.
    static func describe(lines: [String]) -> String? {
        for line in lines.reversed() {
            guard let data = line.data(using: .utf8),
                  let record = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { continue }
            if let step = claude(record) ?? codex(record) { return step }
        }
        return nil
    }

    private static func claude(_ record: [String: Any]) -> String? {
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

    private static func codex(_ record: [String: Any]) -> String? {
        guard let payload = record["payload"] as? [String: Any] else { return nil }
        switch payload["type"] as? String {
        case "function_call", "custom_tool_call":
            var input = [String: Any]()
            if let raw = payload["arguments"] as? String ?? payload["input"] as? String, let data = raw.data(using: .utf8) {
                input = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? ["command": raw]
            }
            if let parts = input["command"] as? [String] { input["command"] = parts.joined(separator: " ") }
            return tool(payload["name"] as? String ?? "", input: input)
        case "message":
            guard payload["role"] as? String == "assistant", let content = payload["content"] as? [[String: Any]] else { return nil }
            let text = content.compactMap { $0["text"] as? String }.joined(separator: " ")
            return firstWords(text).map { t("Writes: ", "Schreibt: ") + $0 }
        default:
            return nil
        }
    }

    /// One tool call in plain words.
    static func tool(_ name: String, input: [String: Any]) -> String {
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
            case "start_named_agent": return t("Hands out a task", "Verteilt einen Auftrag")
            case "create_agent": return t("Hires a new agent", "Stellt einen neuen Agenten an")
            default: return t("Looks at the squads", "Schaut sich die Squads an")
            }
        }
        if lower.contains("claude-in-chrome") { return t("Works in Chrome", "Arbeitet in Chrome") }
        if lower.contains("computer") { return t("Operates the Mac", "Bedient den Mac") }
        return t("Uses a tool", "Benutzt ein Werkzeug")
    }

    private static func firstWords(_ text: String) -> String? {
        let flat = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? ""
        return flat.isEmpty ? nil : short(flat, 80)
    }

    private static func short(_ text: String, _ limit: Int = 48) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        return flat.count > limit ? String(flat.prefix(limit - 1)) + "…" : flat
    }
}
