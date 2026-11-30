import Foundation

/// What an agent's program asks to do, in words for people who never used an AI agent before.
///
/// Claude Code and Codex ask for approval in their own technical shorthand ("Bash command", "rm -rf build",
/// "Yes, and don't ask again for rm commands in /Users/…"). This reads that screen and says in one line what will
/// happen ("Delete files: build"), whether it only reads, changes, deletes or goes online, and keeps the program's
/// own text for whoever wants the details. Unknown screens give nil; the card then shows the program's words.
struct ApprovalSummary: Equatable {
    enum Action: Equatable { case command, editFile, createFile, readFile, fetch, search, tool }

    /// What the step does to the Mac, from harmless to the one that deserves a second look.
    enum Effect: Int, Comparable {
        case reads, runs, changes, online, deletes, admin
        static func < (a: Effect, b: Effect) -> Bool { a.rawValue < b.rawValue }
    }

    let action: Action
    let effect: Effect
    /// "Nora wants to delete files"
    let headline: String
    /// What exactly: a file's name, a web address, a folder; nil when there is nothing short to name.
    let target: String?
    /// The calm sentence about what the step means for the user.
    let meaning: String
    /// The agent's own reason, where the program shows one (Claude Code writes it under the command).
    let reason: String?
    /// The command or address as the program shows it, for "Show details".
    let detail: String?

    var caution: Bool { effect >= .deletes }

    // MARK: Reading the program's screen

    static func make(_ context: [String], agent name: String) -> ApprovalSummary? {
        let lines = context.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard let head = lines.first else { return nil }
        let lower = head.lowercased()
        // The question line at the end ("Do you want to proceed?") is not part of what is done.
        let body = Array(lines.dropFirst()).filter { !isQuestion($0) }
        let question = lines.last(where: isQuestion)

        // Claude Code: "Bash command" / the command / its description.
        if lower == "bash command" || lower == "bash" {
            guard let line = body.first else { return nil }
            return command(line, reason: body.dropFirst().first, agent: name)
        }
        // Codex: "Would you like to run the following command?" / "$ rm -rf build" (and "Reason: …").
        if lower.contains("run the following command") || lower.hasPrefix("allow command") {
            let shown = body.first { $0.hasPrefix("$ ") } ?? body.first { !$0.lowercased().hasPrefix("reason:") }
            guard let shown else { return nil }
            let reason = body.first { $0.lowercased().hasPrefix("reason:") }.map { String($0.dropFirst(7)).trimmingCharacters(in: .whitespaces) }
            return command(shown.hasPrefix("$ ") ? String(shown.dropFirst(2)) : shown, reason: reason, agent: name)
        }
        // A file: Claude Code's "Edit file" / "Create file" / "Write" and Codex's "make the following edits".
        if ["edit file", "update", "edit", "write", "create file", "write file", "read file", "read"].contains(lower)
            || lower.contains("make the following edits") || lower.contains("apply this patch") {
            let creates = lower.contains("create") || lower == "write" || lower == "write file" || question?.lowercased().contains("create") == true
            let reads = lower.hasPrefix("read")
            let file = fileName(in: question) ?? body.lazy.compactMap { fileName(in: $0) }.first
            let action: Action = reads ? .readFile : creates ? .createFile : .editFile
            return ApprovalSummary(
                action: action, effect: reads ? .reads : .changes,
                headline: reads ? t("\(name) wants to read a file", "\(name) möchte eine Datei lesen")
                    : creates ? t("\(name) wants to create a file", "\(name) möchte eine Datei anlegen")
                    : t("\(name) wants to change a file", "\(name) möchte eine Datei ändern"),
                target: file,
                meaning: reads ? t("It only reads; nothing is changed.", "Dabei wird nur gelesen, nichts verändert.")
                    : creates ? t("A new file is saved in your squad's folder.", "Eine neue Datei wird im Ordner deines Squads gespeichert.")
                    : t("The file is changed. The details show exactly which lines.", "Die Datei wird geändert. Unter „Details“ siehst du genau, welche Zeilen."),
                reason: nil, detail: body.isEmpty ? nil : body.prefix(10).joined(separator: "\n"))
        }
        // Claude Code: "Fetch" / the address / "Claude wants to fetch content from example.com".
        if lower == "fetch" || lower == "web fetch" {
            let address = body.first { $0.contains("://") || $0.contains(".") } ?? body.first
            return ApprovalSummary(
                action: .fetch, effect: .online,
                headline: t("\(name) wants to open a web page", "\(name) möchte eine Webseite aufrufen"),
                target: address.flatMap(host) ?? address,
                meaning: t("It reads the page from the internet; nothing is sent or changed on your Mac.",
                           "Die Seite wird aus dem Internet gelesen; auf deinem Mac wird nichts verändert."),
                reason: nil, detail: address)
        }
        if lower == "web search" || lower == "search" {
            return ApprovalSummary(
                action: .search, effect: .online,
                headline: t("\(name) wants to search the web", "\(name) möchte im Internet suchen"),
                target: body.first.map { "„\(clip($0, 80))“" },
                meaning: t("Only a web search; nothing on your Mac is changed.", "Nur eine Suche im Internet; auf deinem Mac wird nichts verändert."),
                reason: nil, detail: body.first)
        }
        // A connected service (MCP): "Tool use" / "server - tool_name(arguments) (MCP)".
        if lower == "tool use" || body.first?.hasSuffix("(MCP)") == true {
            let call = body.first ?? head
            let (service, tool) = serviceAndTool(call)
            return ApprovalSummary(
                action: .tool, effect: toolEffect(tool),
                headline: t("\(name) wants to use \(service)", "\(name) möchte \(service) benutzen"),
                target: humanTool(tool),
                meaning: toolEffect(tool) == .reads
                    ? t("It only looks something up there.", "Dabei wird dort nur etwas nachgeschaut.")
                    : t("This may change something in \(service), for example send or save something.",
                        "Dabei kann sich in \(service) etwas ändern, zum Beispiel etwas gesendet oder gespeichert werden."),
                reason: nil, detail: call)
        }
        return nil
    }

    // MARK: Commands

    private static func command(_ line: String, reason: String?, agent name: String) -> ApprovalSummary {
        let steps = Self.steps(of: line)
        let read = steps.map(Self.read)
        // The step that matters most decides the card; "cd" and friends only lead the way.
        let main = read.max { $0.effect < $1.effect } ?? (t("run a command", "einen Befehl ausführen"), .runs, nil)
        let several = read.filter { $0.effect > .reads }.count > 1
        let headline: String
        switch main.effect {
        case .admin: headline = t("\(name) wants to run a command as administrator", "\(name) möchte einen Befehl als Administrator ausführen")
        default: headline = t("\(name) wants to \(main.what)", "\(name) möchte \(main.what)")
        }
        return ApprovalSummary(
            action: .command, effect: main.effect, headline: headline, target: main.target,
            meaning: meaning(main.effect, several: several),
            reason: reason.map { clip($0, 160) }, detail: line)
    }

    private static func meaning(_ effect: Effect, several: Bool) -> String {
        let more = several ? t(" The command does several steps; the details show all of them.", " Der Befehl macht mehrere Schritte; unter „Details“ stehen alle.") : ""
        switch effect {
        case .reads: return t("It only looks; nothing is changed.", "Dabei wird nur nachgeschaut, nichts verändert.") + more
        case .runs: return t("Allow it if it fits what you asked for.", "Erlaube es, wenn es zu deinem Auftrag passt.") + more
        case .changes: return t("Files in your squad's folder are changed.", "Dabei werden Dateien im Ordner deines Squads verändert.") + more
        case .online: return t("This goes online, for example to download or upload something.", "Dabei wird eine Verbindung ins Internet aufgebaut, zum Beispiel um etwas zu laden oder hochzuladen.") + more
        case .deletes: return t("Careful: files are deleted, and that usually cannot be undone. Only allow it if you expected it.",
                                "Achtung: Dabei werden Dateien gelöscht, das lässt sich meist nicht rückgängig machen. Erlaube es nur, wenn du damit gerechnet hast.") + more
        case .admin: return t("Careful: with administrator rights a command can change anything on your Mac. If you are unsure, deny it and ask in the chat.",
                              "Achtung: Mit Administratorrechten kann ein Befehl alles auf deinem Mac verändern. Wenn du unsicher bist, lehne ab und frag im Chat nach.") + more
        }
    }

    /// The single commands of a line: split at &&, ||, ;, | and line breaks, without leading variables like `FOO=1`.
    static func steps(of line: String) -> [[String]] {
        var parts = [String](), current = "", quote: Character?
        let chars = Array(line)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if let q = quote { if c == q { quote = nil }; current.append(c); i += 1; continue }
            if c == "\"" || c == "'" { quote = c; current.append(c); i += 1; continue }
            if c == ";" || c == "\n" || c == "|" || c == "&" {
                parts.append(current); current = ""
                while i + 1 < chars.count, chars[i + 1] == c { i += 1 }
                i += 1; continue
            }
            current.append(c); i += 1
        }
        parts.append(current)
        return parts.map { part in
            var words = part.split(whereSeparator: \.isWhitespace).map { String($0).trimmingCharacters(in: CharacterSet(charactersIn: "\"'()")) }
            while let first = words.first, first.contains("="), !first.hasPrefix("-") { words.removeFirst() }
            return words.filter { !$0.isEmpty }
        }.filter { !$0.isEmpty }
    }

    /// One command in plain words: what it does (after "wants to"), its effect and what it works on.
    static func read(_ words: [String]) -> (what: String, effect: Effect, target: String?) {
        var words = words
        if words.first == "sudo" {
            words.removeFirst()
            let inner = read(words)
            return (inner.what, .admin, inner.target)
        }
        if ["env", "command", "exec", "nohup", "time", "xargs"].contains(words.first ?? "") { words.removeFirst() }
        guard let tool = words.first.map({ URL(fileURLWithPath: $0).lastPathComponent }) else { return (t("run a command", "einen Befehl ausführen"), .runs, nil) }
        let args = Array(words.dropFirst())
        let files = args.filter { !$0.hasPrefix("-") }
        let target = files.last.map { shortPath($0) }
        let sub = files.first ?? ""
        switch tool {
        case "cd", "pwd", "echo", "printf", "true", "export", "set", "source", ".", "which", "type", "date", "sleep":
            return (t("look around in the folder", "sich im Ordner umsehen"), .reads, nil)
        case "ls", "find", "tree", "du", "df", "stat", "file", "mdls", "mdfind":
            return (t("look at the files in a folder", "sich die Dateien in einem Ordner ansehen"), .reads, target)
        case "cat", "head", "tail", "less", "more", "wc", "grep", "rg", "egrep", "diff", "cmp", "jq", "awk", "sort", "uniq", "cut", "strings", "md5", "shasum", "xxd", "ffprobe", "mediainfo", "exiftool":
            return (t("read files", "Dateien lesen"), .reads, target)
        case "sed", "perl":
            return args.contains(where: { $0.hasPrefix("-i") || $0 == "--in-place" })
                ? (t("change text in a file", "Text in einer Datei ändern"), .changes, target)
                : (t("read files", "Dateien lesen"), .reads, target)
        case "rm", "rmdir", "unlink", "trash", "shred", "srm":
            return (t("delete files", "Dateien löschen"), .deletes, files.map { shortPath($0) }.prefix(3).joined(separator: ", "))
        case "mv":
            return (t("move or rename files", "Dateien verschieben oder umbenennen"), .changes, target)
        case "cp", "rsync", "ditto":
            return args.contains("--delete") ? (t("copy files and delete others", "Dateien kopieren und andere löschen"), .deletes, target)
                : (t("copy files", "Dateien kopieren"), .changes, target)
        case "mkdir": return (t("create a folder", "einen Ordner anlegen"), .changes, target)
        case "touch", "tee": return (t("create a file", "eine Datei anlegen"), .changes, target)
        case "chmod", "chown", "chflags", "xattr": return (t("change who may use files", "Rechte von Dateien ändern"), .changes, target)
        case "ln": return (t("create a shortcut to a file", "eine Verknüpfung zu einer Datei anlegen"), .changes, target)
        case "zip", "tar", "gzip", "unzip", "gunzip", "7z", "xz":
            return ["unzip", "gunzip"].contains(tool) || args.contains(where: { $0.contains("x") && $0.hasPrefix("-") })
                ? (t("unpack an archive", "ein Archiv entpacken"), .changes, target)
                : (t("pack files into an archive", "Dateien in ein Archiv packen"), .changes, target)
        case "git":
            switch sub {
            case "status", "log", "diff", "show", "branch", "blame", "ls-files", "rev-parse", "remote", "describe":
                return (t("look at the project's history", "den Verlauf des Projekts ansehen"), .reads, nil)
            case "push": return (t("upload changes (Git push)", "Änderungen hochladen (Git push)"), .online, nil)
            case "clone", "pull", "fetch": return (t("download a project (Git)", "ein Projekt herunterladen (Git)"), .online, target)
            case "reset", "clean", "checkout", "restore", "rm", "stash":
                return args.contains("--hard") || sub == "clean" || sub == "rm"
                    ? (t("throw away changes (Git)", "Änderungen verwerfen (Git)"), .deletes, nil)
                    : (t("switch or restore files (Git)", "Dateien wechseln oder zurückholen (Git)"), .changes, nil)
            default: return (t("save changes in the project's history (Git)", "Änderungen im Verlauf speichern (Git)"), .changes, nil)
            }
        case "gh": return (t("work on GitHub", "auf GitHub arbeiten"), .online, nil)
        case "curl", "wget", "http", "https":
            let sends = args.contains { ["-d", "--data", "-F", "--form", "-T", "--upload-file", "--data-binary"].contains($0) || $0 == "POST" || $0 == "PUT" || $0 == "DELETE" }
            let address = args.first { $0.contains("://") }
            return sends ? (t("send data to a website", "Daten an eine Webseite senden"), .online, address.flatMap(host))
                : (t("download something from the internet", "etwas aus dem Internet laden"), .online, address.flatMap(host))
        case "yt-dlp", "youtube-dl": return (t("download a video from the internet", "ein Video aus dem Internet laden"), .online, nil)
        case "brew", "pip", "pip3", "pipx", "uv", "gem", "cargo", "port":
            return ["install", "add", "upgrade", "update"].contains(sub)
                ? (t("install a program", "ein Programm installieren"), .online, files.dropFirst().first)
                : ["uninstall", "remove"].contains(sub) ? (t("remove a program", "ein Programm entfernen"), .deletes, files.dropFirst().first)
                : (t("run a program", "ein Programm ausführen"), .runs, nil)
        case "npm", "pnpm", "yarn", "bun", "npx":
            return ["install", "i", "add", "ci", "update"].contains(sub)
                ? (t("install program parts for the project", "Programmteile für das Projekt installieren"), .online, nil)
                : (t("run one of the project's scripts", "ein Skript des Projekts ausführen"), .runs, sub.isEmpty ? nil : sub)
        case "python", "python3", "node", "ruby", "swift", "bash", "sh", "zsh", "deno", "php":
            return (t("run a script", "ein Skript ausführen"), .runs, target)
        case "osascript": return (t("control apps on your Mac with a script", "Apps auf deinem Mac per Skript steuern"), .changes, nil)
        case "ffmpeg": return (t("convert a video or audio file", "eine Video- oder Audiodatei umwandeln"), .changes, target)
        case "magick", "convert", "sips": return (t("convert an image", "ein Bild umwandeln"), .changes, target)
        case "open": return (t("open a file or app", "eine Datei oder App öffnen"), .runs, target)
        case "kill", "pkill", "killall": return (t("stop a running program", "ein laufendes Programm beenden"), .changes, nil)
        case "launchctl", "defaults", "networksetup", "systemsetup", "pmset", "csrutil", "spctl", "security":
            return (t("change a setting of your Mac", "eine Einstellung deines Macs ändern"), .admin, nil)
        case "make", "xcodebuild", "swiftc", "cmake", "go", "tsc", "vite":
            return (t("build the project", "das Projekt bauen"), .runs, nil)
        default:
            return (t("run the program “\(tool)”", "das Programm „\(tool)“ ausführen"), .runs, nil)
        }
    }

    // MARK: Answers

    /// The program's long answer in plain words, for the small line under the button. Nil: nothing to add.
    static func answerNote(_ label: String, agent name: String) -> String? {
        let lower = label.lowercased()
        if lower.hasPrefix("no, and tell") || lower.hasPrefix("no, and provide") {
            return t("Then write in the chat what \(name) should do instead.", "Schreib dann im Chat, was \(name) stattdessen tun soll.")
        }
        if lower.contains("don't ask again") || lower.contains("dont ask again") {
            if let range = label.range(of: #"for (.+?) commands"#, options: .regularExpression) {
                let word = label[range].dropFirst(4).dropLast(9).trimmingCharacters(in: .whitespaces)
                return t("From now on “\(word)” commands run without asking, in this folder.",
                         "Ab jetzt laufen „\(word)“-Befehle in diesem Ordner ohne Nachfrage.")
            }
            if lower.contains("this command") { return t("This exact command will not be asked about again.", "Genau dieser Befehl wird nicht mehr nachgefragt.") }
            if let range = label.range(of: #"for [a-z0-9.-]+\.[a-z]{2,}"#, options: [.regularExpression, .caseInsensitive]) {
                let site = label[range].dropFirst(4)
                return t("From now on \(site) can be opened without asking.", "Ab jetzt darf \(site) ohne Nachfrage aufgerufen werden.")
            }
            return t("The same step will not be asked about again.", "Derselbe Schritt wird nicht mehr nachgefragt.")
        }
        if lower.contains("during this session") || lower.contains("allow all edits") || lower.contains("auto-accept") {
            return t("Until this chat ends, further changes to files run without asking.", "Bis dieser Chat endet, laufen weitere Dateiänderungen ohne Nachfrage.")
        }
        return nil
    }

    // MARK: Helpers

    private static func isQuestion(_ line: String) -> Bool {
        let lower = line.lowercased()
        return lower.hasSuffix("?") && (lower.hasPrefix("do you want") || lower.hasPrefix("would you like") || lower.hasPrefix("allow "))
    }

    /// "Do you want to make this edit to Script.md?" → "Script.md"; a path → its last part.
    private static func fileName(in line: String?) -> String? {
        guard let line else { return nil }
        let cleaned = line.trimmingCharacters(in: CharacterSet(charactersIn: "?"))
        let words = cleaned.split(separator: " ").map(String.init)
        guard let word = words.last(where: { $0.contains(".") && !$0.hasSuffix(".") && $0.count < 120 && !$0.contains("://") }) else { return nil }
        return URL(fileURLWithPath: word.trimmingCharacters(in: CharacterSet(charactersIn: "\"'`()"))).lastPathComponent
    }

    private static func shortPath(_ path: String) -> String {
        let last = URL(fileURLWithPath: path).lastPathComponent
        return last.isEmpty || last == "/" ? path : last
    }

    private static func host(_ address: String) -> String? {
        URL(string: address.trimmingCharacters(in: CharacterSet(charactersIn: "\"'")))?.host.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 }
    }

    private static func clip(_ text: String, _ limit: Int) -> String {
        text.count <= limit ? text : String(text.prefix(limit - 1)) + "…"
    }

    /// "gmail - send_message(to: …) (MCP)" → ("Gmail", "send_message").
    private static func serviceAndTool(_ call: String) -> (String, String) {
        let plain = call.replacingOccurrences(of: "(MCP)", with: "").trimmingCharacters(in: .whitespaces)
        let parts = plain.components(separatedBy: " - ")
        let server = parts.count > 1 ? parts[0] : t("a connected service", "einen verbundenen Dienst")
        let tool = (parts.count > 1 ? parts[1] : plain).split(separator: "(").first.map(String.init) ?? plain
        let service = server.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
        return (parts.count > 1 ? service.prefix(1).uppercased() + service.dropFirst() : service, tool.trimmingCharacters(in: .whitespaces))
    }

    private static func humanTool(_ tool: String) -> String {
        let words = tool.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }

    private static func toolEffect(_ tool: String) -> Effect {
        let lower = tool.lowercased()
        let reading = ["get", "list", "read", "search", "find", "fetch", "query", "show", "view", "describe", "lookup", "check"]
        return reading.contains(where: { lower.hasPrefix($0) }) ? .reads : .changes
    }
}
