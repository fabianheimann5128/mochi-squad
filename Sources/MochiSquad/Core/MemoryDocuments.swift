import AppKit
import Foundation
import PDFKit

/// Documents the user hands to Mochi Memory (a brand guide, a price list, notes as a PDF): the app reads their text
/// and keeps it as a Markdown note in "<memory>/Unterlagen/<topic>/". Agents never read that folder themselves; the
/// launcher puts the text into their briefing (scripts/memory.py, documents_for), shortened where it is long.
struct MemoryDocument: Identifiable, Equatable {
    let url: URL
    /// The name of the file the user dropped ("Brand Guide.pdf").
    let source: String
    let characters: Int
    let added: String
    var id: String { url.path }
}

enum MemoryDocuments {
    static let folderName = "Unterlagen"
    /// Largest file that is read at all.
    static let maxFileBytes = 50 * 1024 * 1024
    /// Text kept per document: well below what the launcher reads per note (512 KB).
    static let maxTextBytes = 400 * 1024
    /// What each agent sees of one document in its briefing (memory.DOC_CHARS).
    static let briefingCharacters = 12_000

    static let textTypes: Set<String> = ["txt", "text", "md", "markdown", "csv", "tsv", "json", "yaml", "yml", "xml", "log"]
    static let richTypes: Set<String> = ["docx", "doc", "rtf", "rtfd", "odt", "html", "htm", "webarchive"]
    static var accepted: Set<String> { textTypes.union(richTypes).union(["pdf"]) }

    enum Failure: LocalizedError {
        case unsupported(String), tooLarge(String), empty(String), unwritable
        var errorDescription: String? {
            switch self {
            case .unsupported(let name):
                return t("“\(name)” can't be read. Use PDF, Word, RTF, ODT, text, Markdown or CSV.",
                         "„\(name)“ lässt sich nicht lesen. Nimm PDF, Word, RTF, ODT, Text, Markdown oder CSV.")
            case .tooLarge(let name):
                return t("“\(name)” is larger than 50 MB.", "„\(name)“ ist größer als 50 MB.")
            case .empty(let name):
                return t("“\(name)” has no readable text (a scanned PDF, for example).",
                         "„\(name)“ enthält keinen lesbaren Text (zum Beispiel ein eingescanntes PDF).")
            case .unwritable:
                return t("The memory folder cannot be written.", "In den Gedächtnis-Ordner kann nicht geschrieben werden.")
            }
        }
    }

    /// "<memory>/Unterlagen/About me" or "<memory>/Unterlagen/<squad folder name>".
    static func folder(in memory: URL, project: String?) -> URL {
        let name = project.map { URL(fileURLWithPath: $0).lastPathComponent } ?? MemoryStore.profileTitle
        return memory.appendingPathComponent(folderName, isDirectory: true).appendingPathComponent(safe(name), isDirectory: true)
    }

    /// The text of a file, or a failure that says why not.
    static func text(of file: URL) throws -> String {
        let name = file.lastPathComponent
        let kind = file.pathExtension.lowercased()
        guard accepted.contains(kind) else { throw Failure.unsupported(name) }
        let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size <= maxFileBytes else { throw Failure.tooLarge(name) }
        var text: String?
        if kind == "pdf" {
            text = PDFDocument(url: file)?.string
        } else if richTypes.contains(kind) {
            text = (try? NSAttributedString(url: file, options: [:], documentAttributes: nil))?.string
        } else if let data = try? Data(contentsOf: file) {
            text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
        }
        let clean = tidy(text ?? "")
        guard !clean.isEmpty else { throw Failure.empty(name) }
        return clean
    }

    /// Line endings unified, runs of blank lines and trailing spaces gone, at most `maxTextBytes`.
    static func tidy(_ text: String) -> String {
        var lines = [String]()
        for raw in text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\u{0}", with: "").components(separatedBy: "\n") {
            let line = raw.replacingOccurrences(of: "\u{2028}", with: " ").trimmingCharacters(in: .whitespaces)
            if line.isEmpty, lines.last?.isEmpty ?? true { continue }
            lines.append(line)
        }
        var joined = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if joined.utf8.count > maxTextBytes {
            var cut = joined.utf8.prefix(maxTextBytes)
            while String(cut) == nil { cut = cut.dropLast() }
            joined = String(cut)! + "\n\n…"
        }
        return joined
    }

    /// Saves the text of `file` as a document note for the user (project nil) or a squad. Never overwrites a note.
    @discardableResult
    static func add(_ file: URL, memory: URL, project: String?, today: Date = Date()) throws -> URL {
        let body = try text(of: file)
        let target = folder(in: memory, project: project)
        do { try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true) } catch { throw Failure.unwritable }
        let stem = safe(file.deletingPathExtension().lastPathComponent)
        var url = target.appendingPathComponent(stem + ".md"), number = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = target.appendingPathComponent(stem + " \(number).md"); number += 1
        }
        let day = ISO8601DateFormatter.string(from: today, timeZone: .current, formatOptions: [.withFullDate])
        var head = ["---", "mochi: document", "source: " + quoted(file.lastPathComponent), "added: " + day]
        if let project { head.append("project: " + quoted(project)) }
        head += ["---", "", "# " + file.deletingPathExtension().lastPathComponent, ""]
        let data = Data((head.joined(separator: "\n") + "\n" + body + "\n").utf8)
        do { try data.write(to: url, options: .withoutOverwriting) } catch { throw Failure.unwritable }
        return url
    }

    /// The documents of the user (project nil) or a squad, newest first.
    static func list(memory: URL, project: String?) -> [MemoryDocument] {
        let folder = folder(in: memory, project: project)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "md" }.compactMap { url -> MemoryDocument? in
            guard let data = AppPaths.readSmallFile(url, limit: MemoryStore.maxNote), let text = String(data: data, encoding: .utf8) else { return nil }
            let head = properties(text)
            guard head["mochi"] == "document" else { return nil }
            // The scope stored in the note decides, not the folder: a squad whose folder is called "About me" shares
            // the profile's folder, and its documents never show (or get removed) as the user's own.
            if head["project"] != project { return nil }
            let body = text.components(separatedBy: "\n---\n").dropFirst().joined(separator: "\n---\n")
            return MemoryDocument(url: url, source: head["source"] ?? url.deletingPathExtension().lastPathComponent,
                                  characters: body.count, added: head["added"] ?? "")
        }.sorted { ($0.added, $0.source) > ($1.added, $1.source) }
    }

    /// Moves every document note from one memory folder to another (after the notes moved). A name taken in the
    /// target gets a number; a document that cannot move stays where it is. Returns the names that stayed.
    @discardableResult
    static func moveAll(from old: URL, to new: URL) -> [String] {
        let fm = FileManager.default
        let source = old.appendingPathComponent(folderName, isDirectory: true)
        // A linked documents folder is not followed (as in scripts/memory.py).
        let linked = (try? source.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink ?? false
        guard !linked, let topics = try? fm.contentsOfDirectory(at: source, includingPropertiesForKeys: nil) else { return [] }
        var stayed = [String]()
        for topic in topics where topic.hasDirectoryPath {
            let target = new.appendingPathComponent(folderName, isDirectory: true).appendingPathComponent(topic.lastPathComponent, isDirectory: true)
            for file in (try? fm.contentsOfDirectory(at: topic, includingPropertiesForKeys: nil)) ?? [] where file.pathExtension == "md" {
                let stem = file.deletingPathExtension().lastPathComponent
                var url = target.appendingPathComponent(file.lastPathComponent), number = 2
                while fm.fileExists(atPath: url.path) { url = target.appendingPathComponent(stem + " \(number).md"); number += 1 }
                do {
                    try fm.createDirectory(at: target, withIntermediateDirectories: true)
                    try fm.moveItem(at: file, to: url)
                } catch { stayed.append(file.lastPathComponent) }
            }
            if ((try? fm.contentsOfDirectory(atPath: topic.path)) ?? ["x"]).isEmpty { try? fm.removeItem(at: topic) }
        }
        if ((try? fm.contentsOfDirectory(atPath: source.path)) ?? ["x"]).isEmpty { try? fm.removeItem(at: source) }
        return stayed
    }

    /// Whether the documents of `old` can move to `new`: the target's documents folder and every topic folder that
    /// is needed are folders (or can be made there), never a file or a link in the way.
    static func canMove(from old: URL, to new: URL) -> Bool {
        let fm = FileManager.default
        let source = old.appendingPathComponent(folderName, isDirectory: true)
        let topics = ((try? fm.contentsOfDirectory(at: source, includingPropertiesForKeys: nil)) ?? []).filter {
            $0.hasDirectoryPath && ((try? fm.contentsOfDirectory(atPath: $0.path)) ?? []).contains { $0.hasSuffix(".md") }
        }
        guard !topics.isEmpty else { return true }
        func usable(_ url: URL) -> Bool {
            guard let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey, .isDirectoryKey]) else {
                // Not there yet: it is made inside a folder that can be written.
                return fm.isWritableFile(atPath: url.deletingLastPathComponent().path)
            }
            return values.isSymbolicLink != true && values.isDirectory == true && fm.isWritableFile(atPath: url.path)
        }
        let target = new.appendingPathComponent(folderName, isDirectory: true)
        guard usable(target) else { return false }
        guard fm.fileExists(atPath: target.path) else { return true }
        return topics.allSatisfy { usable(target.appendingPathComponent($0.lastPathComponent, isDirectory: true)) }
    }

    static func remove(_ document: MemoryDocument) throws {
        do { try FileManager.default.trashItem(at: document.url, resultingItemURL: nil) } catch { throw Failure.unwritable }
    }

    /// Simple "key: value" lines between the first two "---".
    static func properties(_ text: String) -> [String: String] {
        let lines = text.components(separatedBy: "\n")
        guard lines.first == "---", let end = lines.dropFirst().firstIndex(of: "---") else { return [:] }
        var props = [String: String]()
        for line in lines[1..<end] {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            var value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\""), value.hasSuffix("\""), value.count >= 2, let decoded = try? JSONDecoder().decode(String.self, from: Data(value.utf8)) {
                value = decoded
            }
            props[key] = value
        }
        return props
    }

    /// A JSON string is also a valid YAML string (quotes, backslashes and line breaks escaped).
    static func quoted(_ text: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        return (try? String(data: encoder.encode(text), encoding: .utf8)) ?? "\"\""
    }

    /// A file or folder name without path characters, at most 80 characters.
    static func safe(_ name: String) -> String {
        let cleaned = name.map { "/:\\".contains($0) || $0.isNewline ? "-" : $0 }.reduce(into: "") { $0.append($1) }
            .trimmingCharacters(in: CharacterSet(charactersIn: ". ").union(.whitespaces))
        return String((cleaned.isEmpty ? "Unterlage" : cleaned).prefix(80))
    }
}
