import Foundation
import UniformTypeIdentifiers

/// Files an agent names in its answer, so the chat can show them: `![…](path)`, `[…](path)`, `` `path` `` or a plain
/// path. The text comes from a model and is not trustworthy; a candidate becomes a file only through `resolve`, which
/// checks that it exists, lies in the squad folder or the session's own folder and not in a protected or locked folder.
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
    /// The only types "Open" hands to the default app: passive media and documents. Web pages, SVG, scripts, links,
    /// archives and anything unknown are shown in Finder instead, since their default app may run or load content
    /// the preview never did.
    static let passiveTypes: Set = ["png", "jpg", "jpeg", "gif", "webp", "heic", "heif", "tiff", "bmp", "mp4", "mov", "m4v",
                                    "mp3", "wav", "m4a", "aac", "aiff", "aif", "pdf", "csv", "tsv", "xlsx", "md", "markdown", "txt",
                                    "log", "json", "yaml", "yml", "toml", "srt", "vtt", "docx", "pptx", "key", "pages", "numbers", "epub"]
    static func mayOpen(_ file: URL) -> Bool {
        let ext = file.pathExtension.lowercased()
        guard passiveTypes.contains(ext), !runnableTypes.contains(ext) else { return false }
        let values = try? file.resourceValues(forKeys: [.isAliasFileKey, .isSymbolicLinkKey, .isRegularFileKey, .contentTypeKey])
        guard values?.isAliasFile != true, values?.isSymbolicLink != true else { return false }
        if values?.isRegularFile == false { return false }
        // The content type the system assigns must agree with the extension (a package or a bundle does not).
        if let type = values?.contentType, let expected = UTType(filenameExtension: ext), !type.conforms(to: expected) { return false }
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
                                 ".pypirc", ".git-credentials", ".azure", ".vault-token", ".cargo/credentials", ".cargo/credentials.toml",
                                 ".zsh_history", ".zsh_sessions", ".bash_history", ".bash_sessions", ".python_history", ".node_repl_history",
                                 ".psql_history", ".mysql_history", ".sqlite_history",
                                 ".codex", ".claude", ".claude.json", "Library/Keychains", "Library/Application Support",
                                 "Library/Cookies", "Library/Mail", "Library/Messages", "Library/Safari", "Library/Containers", "Library/Group Containers"]
    /// Folder names that are refused anywhere in a path, inside a project too: client settings, credentials, git internals.
    static let protectedNames: Set = [".ssh", ".aws", ".gnupg", ".codex", ".claude", ".docker", ".kube", ".git", "Keychains"]

    /// The file a candidate names, or nil. Relative paths are looked up in `bases` (the squad folder first, then the
    /// session's own folder) and must stay inside the base they were found in; absolute and `~` paths must name the
    /// file clearly and, after resolving links, lie inside one of the bases too: an answer cannot pull in a file from
    /// another squad or anywhere else on the Mac. In every case the file must exist, be a regular file and lie
    /// outside the protected folders and the dynamic locks (`locks`: Mochi Memory, the Obsidian vault, client
    /// folders the user moved). A squad on an external volume works the same way: the chosen squad is the boundary.
    static func resolve(_ candidate: String, bases: [URL], home: URL = FileManager.default.homeDirectoryForCurrentUser,
                        locks: [URL]? = nil) -> URL? {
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
        var options = [(file: URL, within: [URL])]()
        if path.hasPrefix("/") {
            options.append((URL(fileURLWithPath: path), bases))
        } else {
            options = bases.map { ($0.appendingPathComponent(path), [$0]) }
        }
        let locks = locks ?? PreviewLocks.current
        for (file, within) in options {
            let real = file.standardizedFileURL.resolvingSymlinksInPath()
            guard let base = within.first(where: { Attachments.inside(real, $0) }) else { continue }
            guard allowed(real, home: home, base: base, locks: locks) else { continue }
            let values = try? real.resourceValues(forKeys: [.isRegularFileKey, .isAliasFileKey])
            if values?.isRegularFile == true, values?.isAliasFile != true { return real }
        }
        return nil
    }

    /// Outside every protected folder and lock (all links already resolved). `base` is the folder the file was
    /// found in: protected names count below it, and a lock that holds the base itself (a squad inside the Obsidian
    /// vault) does not refuse its files, as the launcher gives that squad no vault rule either. Mochi Memory and the
    /// client folders are refused even then.
    static func allowed(_ file: URL, home: URL, base: URL? = nil, locks: [URL] = []) -> Bool {
        let homePath = home.standardizedFileURL.resolvingSymlinksInPath().path
        let path = file.standardizedFileURL.resolvingSymlinksInPath().path
        if path.hasPrefix(homePath + "/") {
            let inner = String(path.dropFirst(homePath.count + 1))
            if protectedPaths.contains(where: { inner == $0 || inner.hasPrefix($0 + "/") }) { return false }
        }
        let basePath = base.map { $0.standardizedFileURL.resolvingSymlinksInPath().path }
        let inner = basePath.map { path.hasPrefix($0 + "/") ? String(path.dropFirst($0.count + 1)) : path } ?? path
        if inner.split(separator: "/").contains(where: { protectedNames.contains(String($0)) }) { return false }
        for lock in locks {
            let locked = lock.standardizedFileURL.resolvingSymlinksInPath().path
            guard path == locked || path.hasPrefix(locked + "/") else { continue }
            if let basePath, basePath == locked || basePath.hasPrefix(locked + "/"), !PreviewLocks.always(lock) { continue }
            return false
        }
        return true
    }

    /// The files of a message, resolved: existing and allowed, without duplicates, at most `limit`.
    static func files(in text: String, bases: [URL], home: URL = FileManager.default.homeDirectoryForCurrentUser, locks: [URL]? = nil) -> [URL] {
        files(for: candidates(in: text), bases: bases, home: home, locks: locks)
    }

    /// At most this many candidates are checked on disk per message, found or not.
    static let maxChecks = 40

    static func files(for candidates: [String], bases: [URL], home: URL = FileManager.default.homeDirectoryForCurrentUser,
                      locks: [URL]? = nil) -> [URL] {
        var seen = Set<String>(), result = [URL]()
        let locks = locks ?? PreviewLocks.current
        for candidate in candidates.prefix(maxChecks) {
            guard let file = resolve(candidate, bases: bases, home: home, locks: locks), seen.insert(file.path).inserted else { continue }
            result.append(file)
            if result.count == limit { break }
        }
        return result
    }
}

/// Folders the launcher locks for restricted agents beyond the fixed list (launcher.locked_paths and vault_rules):
/// Mochi Memory, the Obsidian vault it lies in and client folders the user moved (CLAUDE_CONFIG_DIR, CODEX_HOME).
/// File previews honour the same locks; the app sets them at launch and whenever the memory folder changes.
enum PreviewLocks {
    private final class Box: @unchecked Sendable {
        let lock = NSLock()
        var always = [URL](), vaults = [URL]()
    }
    private static let box = Box()

    /// Every locked folder.
    static var current: [URL] { box.lock.withLock { box.always + box.vaults } }

    /// A lock that holds even for a squad inside it (memory and client folders; not the vault).
    static func always(_ folder: URL) -> Bool {
        let path = folder.standardizedFileURL.resolvingSymlinksInPath().path
        return box.lock.withLock { box.always.contains { $0.standardizedFileURL.resolvingSymlinksInPath().path == path } }
    }

    /// The locks for a memory folder and an environment, without touching the stored ones.
    static func locks(memory: URL, environment: [String: String] = ProcessInfo.processInfo.environment,
                      home: URL = FileManager.default.homeDirectoryForCurrentUser) -> (always: [URL], vaults: [URL]) {
        var always = [memory, memory.resolvingSymlinksInPath()]
        let standard = [home.appendingPathComponent(".claude").path, home.appendingPathComponent(".codex").path]
        for key in ["CLAUDE_CONFIG_DIR", "CODEX_HOME"] {
            if let value = environment[key], value.hasPrefix("/"), !standard.contains(value) { always.append(URL(fileURLWithPath: value, isDirectory: true)) }
        }
        let vaults = Obsidian.vault(containing: memory).map { [$0] } ?? []
        var seen = Set<String>()
        return (always.filter { seen.insert($0.path).inserted }, vaults)
    }

    /// Stores the locks for the memory folder. Off the main thread: finding the vault looks at every parent folder.
    static func update(memory: URL) {
        Task.detached(priority: .utility) {
            let found = locks(memory: memory)
            box.lock.withLock { box.always = found.always; box.vaults = found.vaults }
            PreviewCache.shared.forgetResolved()
        }
    }

    /// For tests.
    static func set(always: [URL], vaults: [URL]) { box.lock.withLock { box.always = always; box.vaults = vaults } }
}
