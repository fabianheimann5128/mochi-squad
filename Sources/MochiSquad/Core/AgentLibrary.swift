import Foundation

/// What an agent made: the files it created or changed in its squad's folder, found in its own chat histories
/// (Claude Code's Write/Edit calls, Codex's patches). Files a command wrote (a script, a converter) are not seen.
/// Only files that still exist inside the squad, newest first;
/// the app's own folders (dot folders such as .mochi-squad, .claude, .git) stay out.
enum AgentLibrary {
    struct Item: Identifiable, Hashable, Sendable {
        let url: URL
        let modified: Date
        var id: URL { url }
    }

    /// The most a single history is read, and the most files listed.
    static let readLimit = 40_000_000
    static let listLimit = 200

    private static let claudeTools: Set<String> = ["Write", "Edit", "MultiEdit", "NotebookEdit"]
    nonisolated(unsafe) private static let patch = try! NSRegularExpression(pattern: #"\*\*\* (?:Add|Update) File: (.+?)(?:\\n|\n|"|$)"#)
    nonisolated(unsafe) private static let moved = try! NSRegularExpression(pattern: #"\*\*\* Move to: (.+?)(?:\\n|\n|"|$)"#)

    /// The paths one history names as written, in order (may repeat, may be relative to the squad).
    nonisolated static func paths(inHistory text: String) -> [String] {
        var found = [String]()
        text.enumerateLines { line, _ in
            // Claude Code: an assistant message with tool calls that carry a file path.
            if line.contains("\"tool_use\""), line.contains("file_path"),
               let data = line.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = object["message"] as? [String: Any], let content = message["content"] as? [[String: Any]] {
                for part in content where part["type"] as? String == "tool_use" {
                    guard let name = part["name"] as? String, claudeTools.contains(name),
                          let input = part["input"] as? [String: Any] else { continue }
                    if let path = (input["file_path"] ?? input["notebook_path"]) as? String { found.append(path) }
                }
            }
            // Codex: the patch text, plain or inside JSON (where its line breaks are written as \n).
            if line.contains("*** ") {
                let range = NSRange(line.startIndex..., in: line)
                for expression in [patch, moved] {
                    for match in expression.matches(in: line, range: range) {
                        if let r = Range(match.range(at: 1), in: line) { found.append(String(line[r]).trimmingCharacters(in: .whitespaces)) }
                    }
                }
            }
        }
        return found
    }

    /// The library of an agent: its histories read (each up to `readLimit`), the files kept that lie in the squad.
    nonisolated static func items(histories: [String], project: URL) -> [Item] {
        let root = project.standardizedFileURL.resolvingSymlinksInPath()
        let fm = FileManager.default
        var seen = Set<String>(), items = [Item]()
        for history in histories {
            // A very long history is read from its end: the newest work is what the library is for.
            guard let handle = FileHandle(forReadingAtPath: history) else { continue }
            let size = (try? handle.seekToEnd()) ?? 0
            try? handle.seek(toOffset: size > UInt64(readLimit) ? size - UInt64(readLimit) : 0)
            guard let data = try? handle.read(upToCount: readLimit) else { try? handle.close(); continue }
            try? handle.close()
            for path in paths(inHistory: String(decoding: data, as: UTF8.self)) {
                let url = (path.hasPrefix("/") ? URL(fileURLWithPath: path) : root.appendingPathComponent(path))
                    .standardizedFileURL.resolvingSymlinksInPath()
                guard seen.insert(url.path).inserted, inside(url, root) else { continue }
                let relative = url.path.dropFirst(root.path.count + 1)
                // The app's and the clients' own folders are no work results.
                if relative.split(separator: "/").contains(where: { $0.hasPrefix(".") }) { continue }
                var directory: ObjCBool = false
                guard fm.fileExists(atPath: url.path, isDirectory: &directory), !directory.boolValue else { continue }
                let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                items.append(Item(url: url, modified: modified))
            }
        }
        return Array(items.sorted { $0.modified > $1.modified }.prefix(listLimit))
    }

    nonisolated static func inside(_ url: URL, _ root: URL) -> Bool { url.path.hasPrefix(root.path + "/") }
}
