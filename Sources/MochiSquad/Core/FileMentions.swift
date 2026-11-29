import Foundation

/// Files an agent names in its answer, so the chat can show them: `![…](path)`, `[…](path)`, `` `path` `` or a plain
/// path. The text comes from a model and is not trustworthy; a candidate becomes a file only through `resolve`, which
/// checks that it exists, lies in the user's home and not in a protected folder.
enum FileMentions {
    /// At most this many previews under one message.
    static let limit = 8

    /// What kind of preview a file gets.
    enum Kind: Equatable {
        case image, video, audio, pdf, table, text, other
    }

    static let imageTypes: Set = ["png", "jpg", "jpeg", "gif", "webp", "heic", "heif", "svg", "tiff", "bmp"]
    static let videoTypes: Set = ["mp4", "mov", "m4v"]
    static let audioTypes: Set = ["mp3", "wav", "m4a", "aac", "aiff", "aif"]
    static let tableTypes: Set = ["csv", "tsv", "xlsx"]
    static let textTypes: Set = ["md", "markdown", "txt", "log", "json", "yaml", "yml", "toml", "xml", "html", "css", "js", "ts",
                                 "tsx", "jsx", "py", "swift", "sh", "rb", "go", "rs", "java", "kt", "c", "h", "cpp", "m", "sql", "srt", "vtt"]
    /// Further extensions that count as a file in plain text (where no backticks or link mark the path).
    static let documentTypes: Set = ["pdf", "docx", "doc", "pptx", "key", "pages", "numbers", "xls", "zip", "psd", "ai", "fig", "epub"]
    static var knownTypes: Set<String> { imageTypes.union(videoTypes).union(audioTypes).union(tableTypes).union(textTypes).union(documentTypes) }

    static func kind(of file: URL) -> Kind {
        let ext = file.pathExtension.lowercased()
        if imageTypes.contains(ext) { return .image }
        if videoTypes.contains(ext) { return .video }
        if audioTypes.contains(ext) { return .audio }
        if ext == "pdf" { return .pdf }
        if tableTypes.contains(ext) { return .table }
        if textTypes.contains(ext) { return .text }
        return .other
    }

    /// Files that would run code when opened with their default app: these get "Show in Finder" and Quick Look only.
    static let runnableTypes: Set = ["app", "command", "tool", "sh", "zsh", "bash", "py", "rb", "pl", "js", "scpt", "applescript",
                                     "workflow", "terminal", "pkg", "mpkg", "dmg", "jar", "action", "osax", "prefPane", "webloc", "inetloc", "fileloc"]
    static func mayOpen(_ file: URL) -> Bool {
        if runnableTypes.contains(file.pathExtension.lowercased()) || runnableTypes.contains(file.pathExtension) { return false }
        return !FileManager.default.isExecutableFile(atPath: file.path)
    }

    // MARK: Finding candidates

    private static func regex(_ pattern: String) -> NSRegularExpression {
        (try? NSRegularExpression(pattern: pattern, options: [])) ?? NSRegularExpression()
    }
    /// `![alt](target)` and `[text](target)`; the target may be wrapped in `<…>` to allow spaces.
    private static let link = regex(#"!?\[[^\]\n]*\]\(\s*(<[^>\n]+>|[^)\s]+(?:\s+[^)\s"]+)*?)(?:\s+"[^"\n]*")?\s*\)"#)
    private static let code = regex(#"`([^`\n]{1,500})`"#)
    /// An absolute or home path in plain text; it may contain spaces and ends at the first known extension.
    private static let absolute: NSRegularExpression = {
        let types = knownTypes.sorted { $0.count > $1.count }.joined(separator: "|")
        return regex(#"(?<![\w/.~])((?:~/|/)[^\s/][^\n`"'<>|*()\[\]]*?\.(?i:"# + types + #"))(?![\w-])"#)
    }()
    /// A relative path or bare file name without spaces in plain text, with a known extension.
    private static let relative: NSRegularExpression = {
        let types = knownTypes.sorted { $0.count > $1.count }.joined(separator: "|")
        return regex(#"(?<![\w/.~@:-])((?:\.{0,2}/)?[\p{L}\p{N}_][\p{L}\p{N}_.+-]*(?:/[\p{L}\p{N}_.+-]+)*\.(?i:"# + types + #"))(?![\w/-])"#)
    }()

    /// Path candidates in the order they appear, without duplicates. Web links are left out.
    static func candidates(in text: String) -> [String] {
        guard text.contains(".") else { return [] }
        var found = [(Int, String)](), taken = [NSRange]()
        let whole = NSRange(text.startIndex..., in: text)
        func add(_ range: NSRange, _ value: String, cover: NSRange) {
            guard !taken.contains(where: { NSIntersectionRange($0, cover).length > 0 }) else { return }
            taken.append(cover)
            found.append((range.location, value))
        }
        for match in link.matches(in: text, range: whole) {
            guard let range = Range(match.range(at: 1), in: text) else { continue }
            var target = String(text[range])
            if target.hasPrefix("<"), target.hasSuffix(">") { target = String(target.dropFirst().dropLast()) }
            let lower = target.lowercased()
            if lower.hasPrefix("http:") || lower.hasPrefix("https:") || lower.hasPrefix("mailto:") || target.hasPrefix("#") { taken.append(match.range); continue }
            add(match.range, target, cover: match.range)
        }
        for match in code.matches(in: text, range: whole) {
            guard let range = Range(match.range(at: 1), in: text) else { continue }
            let inner = String(text[range]).trimmingCharacters(in: .whitespaces)
            if looksLikePath(inner) { add(match.range, inner, cover: match.range) } else { taken.append(match.range) }
        }
        // Plain paths only give way to links and code spans, not to each other: an absolute path with spaces that
        // turns out not to exist must not hide a file name later in the same sentence.
        let marked = taken
        for pattern in [absolute, relative] {
            for match in pattern.matches(in: text, range: whole) {
                let range = match.range(at: 1)
                guard let span = Range(range, in: text), !marked.contains(where: { NSIntersectionRange($0, range).length > 0 }) else { continue }
                let value = String(text[span])
                if !value.contains("://") { found.append((range.location, value)) }
            }
        }
        var seen = Set<String>()
        return found.sorted { $0.0 < $1.0 }.map(\.1).filter { seen.insert($0).inserted }
    }

    /// A code span counts when it looks like a file: a path with a slash, or a name with a short extension.
    static func looksLikePath(_ text: String) -> Bool {
        guard !text.isEmpty, !text.contains("://"), !text.hasPrefix("-"), text.count < 400 else { return false }
        let name = stripLocation(text)
        // Spaces are fine ("final cut/reel 2.mp4"): a command such as "open reel.mp4 -a X" names no existing file.
        let ext = (name as NSString).pathExtension
        return !ext.isEmpty && ext.count <= 8 && ext.allSatisfy { $0.isLetter || $0.isNumber }
    }

    /// "Sources/a.swift:12" or ":12:4" → "Sources/a.swift".
    static func stripLocation(_ text: String) -> String {
        guard let match = text.range(of: #":\d+(:\d+)?$"#, options: .regularExpression) else { return text }
        return String(text[..<match.lowerBound])
    }

    // MARK: Resolving

    /// Read lock of the launcher (scripts/launcher.py, SECRET_PATHS): credentials, other apps' data. Nothing below
    /// these folders in the home is ever previewed. A test keeps both lists the same.
    static let protectedPaths = [".ssh", ".aws", ".gnupg", ".config/gh", ".config/gcloud", ".config/op", ".docker", ".kube", ".netrc", ".npmrc",
                                 ".pypirc", ".git-credentials", ".codex", ".claude", ".claude.json", "Library/Keychains", "Library/Application Support",
                                 "Library/Cookies", "Library/Mail", "Library/Messages", "Library/Safari", "Library/Containers", "Library/Group Containers"]
    /// Folder names that are refused anywhere in a path, inside a project too: client settings, credentials, git internals.
    static let protectedNames: Set = [".ssh", ".aws", ".gnupg", ".codex", ".claude", ".docker", ".kube", ".git", "Keychains"]

    /// The file a candidate names, or nil. Relative paths are looked up in `bases` (the squad folder first, then the
    /// session's own folder) and must stay inside the base they were found in; absolute and `~` paths must name the
    /// file clearly. In every case the file must exist, be a regular file, lie inside `home` after resolving links and
    /// not inside a protected folder.
    static func resolve(_ candidate: String, bases: [URL], home: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL? {
        var path = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        if path.lowercased().hasPrefix("file://") {
            guard let url = URL(string: path), url.isFileURL else { return nil }
            path = url.path
        } else if path.contains("%"), let decoded = path.removingPercentEncoding {
            path = decoded
        }
        path = stripLocation(path)
        while let last = path.last, ".,;:!?".contains(last) { path.removeLast() }
        guard !path.isEmpty, !path.contains("\0") else { return nil }
        if path == "~" || path.hasPrefix("~/") { path = home.path + path.dropFirst() }
        var options = [(file: URL, within: URL?)]()
        if path.hasPrefix("/") {
            options.append((URL(fileURLWithPath: path), nil))
        } else {
            options = bases.map { ($0.appendingPathComponent(path), $0) }
        }
        for (file, within) in options {
            let real = file.standardizedFileURL.resolvingSymlinksInPath()
            if let within, !Attachments.inside(real, within) { continue }
            guard allowed(real, home: home) else { continue }
            let values = try? real.resourceValues(forKeys: [.isRegularFileKey])
            if values?.isRegularFile == true { return real }
        }
        return nil
    }

    /// Inside the home and outside every protected folder (all links already resolved).
    static func allowed(_ file: URL, home: URL) -> Bool {
        let base = home.standardizedFileURL.resolvingSymlinksInPath().path
        let path = file.standardizedFileURL.resolvingSymlinksInPath().path
        guard path.hasPrefix(base + "/") else { return false }
        let inner = String(path.dropFirst(base.count + 1))
        if protectedPaths.contains(where: { inner == $0 || inner.hasPrefix($0 + "/") }) { return false }
        return !inner.split(separator: "/").contains { protectedNames.contains(String($0)) }
    }

    /// The files of a message, resolved: existing and allowed, without duplicates, at most `limit`.
    static func files(in text: String, bases: [URL], home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        files(for: candidates(in: text), bases: bases, home: home)
    }

    static func files(for candidates: [String], bases: [URL], home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        var seen = Set<String>(), result = [URL]()
        for candidate in candidates {
            guard let file = resolve(candidate, bases: bases, home: home), seen.insert(file.path).inserted else { continue }
            result.append(file)
            if result.count == limit { break }
        }
        return result
    }
}
