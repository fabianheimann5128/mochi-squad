import Foundation

/// The documentation of mochi-squad.com, bundled: the same Markdown sources the website builds its docs from
/// (copied by tools/sync-docs.sh from the website's docs-src), so the app and the website always say the same.
///
/// The sources use a small Markdown subset (see the website's build_docs.py): front matter (title, summary, app),
/// headings ## to #### with an optional {#anchor}, paragraphs, lists (two levels, also numbered), tables, fenced
/// code, notes (> [!NOTE], > [!TIP], > [!WARNING]) and inline **bold**, *italic*, `code`, <kbd>…</kbd> and links;
/// a link to another page is written as its file name ("routines.md#start-links").
struct DocPage: Identifiable, Equatable {
    let name: String
    let title: String
    let summary: String
    let version: String
    let body: String
    var id: String { name }

    enum Block: Equatable {
        case heading(level: Int, text: String, anchor: String)
        case paragraph(String)
        case list([Item])
        case table(header: [String], rows: [[String]])
        case code(String)
        case note(kind: String, text: String)
    }

    struct Item: Equatable {
        let text: String
        let level: Int
        /// "1." for a numbered item, nil for a bullet.
        let number: String?
    }

    /// A page from its source; nil without front matter and title.
    static func parse(name: String, source: String) -> DocPage? {
        let lines = source.components(separatedBy: "\n")
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else { return nil }
        var fields = [String: String]()
        for line in lines[1..<end] {
            guard let colon = line.firstIndex(of: ":") else { continue }
            fields[line[..<colon].trimmingCharacters(in: .whitespaces)] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        guard let title = fields["title"], !title.isEmpty else { return nil }
        return DocPage(name: name, title: title, summary: fields["summary"] ?? "", version: fields["app"] ?? "",
                       body: lines[(end + 1)...].joined(separator: "\n"))
    }

    var blocks: [Block] { Self.blocks(body) }

    /// The headings a page can jump to (## and ###), in order.
    var headings: [(text: String, anchor: String, level: Int)] {
        blocks.compactMap { if case let .heading(level, text, anchor) = $0, level <= 3 { return (text, anchor, level) }; return nil }
    }

    static func blocks(_ text: String) -> [Block] {
        var blocks = [Block](), paragraph = [String](), items = [Item](), quote = [String](), code: [String]? = nil
        func flush() {
            if !paragraph.isEmpty { blocks.append(.paragraph(paragraph.joined(separator: " "))); paragraph = [] }
            if !items.isEmpty { blocks.append(.list(items)); items = [] }
            if !quote.isEmpty {
                var kind = "NOTE", lines = quote
                if let first = lines.first, let match = first.range(of: #"^\[!([A-Z]+)\]\s*"#, options: .regularExpression) {
                    kind = String(first[match].dropFirst(2).prefix { $0 != "]" })
                    lines[0] = String(first[match.upperBound...])
                }
                blocks.append(.note(kind: kind, text: lines.filter { !$0.isEmpty }.joined(separator: " ")))
                quote = []
            }
        }
        let lines = text.components(separatedBy: "\n")
        var index = 0
        while index < lines.count {
            let raw = lines[index], line = raw.trimmingCharacters(in: .whitespaces)
            index += 1
            if var open = code {
                if line.hasPrefix("```") { blocks.append(.code(open.joined(separator: "\n"))); code = nil } else { open.append(raw); code = open }
                continue
            }
            if line.hasPrefix("```") { flush(); code = []; continue }
            if line.isEmpty { flush(); continue }
            if line.hasPrefix(">") {
                if !paragraph.isEmpty || !items.isEmpty { let kept = quote; quote = []; flush(); quote = kept }
                quote.append(String(line.dropFirst()).trimmingCharacters(in: .whitespaces))
                continue
            }
            if let level = ["#### ": 4, "### ": 3, "## ": 2].first(where: { line.hasPrefix($0.key) })?.value {
                flush()
                var heading = String(line.dropFirst(level + 1))
                var anchor: String
                if let match = heading.range(of: #"\s*\{#([a-z0-9-]+)\}\s*$"#, options: .regularExpression) {
                    anchor = String(heading[match]).trimmingCharacters(in: .whitespaces).dropFirst(2).dropLast().description
                    heading = String(heading[..<match.lowerBound])
                } else {
                    anchor = slug(heading)
                }
                blocks.append(.heading(level: level, text: heading, anchor: anchor))
                continue
            }
            if line.hasPrefix("|") {
                flush()
                var rows = [cells(line)]
                while index < lines.count, lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("|") {
                    rows.append(cells(lines[index].trimmingCharacters(in: .whitespaces))); index += 1
                }
                // The second line only separates the header ("|---|---|").
                let body = rows.dropFirst().filter { !$0.allSatisfy { $0.allSatisfy { "-: ".contains($0) } } }
                blocks.append(.table(header: rows[0], rows: Array(body)))
                continue
            }
            let indent = raw.prefix { $0 == " " }.count
            if line.hasPrefix("- ") || line.hasPrefix("* ") {
                if !paragraph.isEmpty { let kept = items; items = []; flush(); items = kept }
                items.append(Item(text: String(line.dropFirst(2)), level: indent >= 2 ? 1 : 0, number: nil))
                continue
            }
            if let match = line.range(of: #"^\d+\.\s"#, options: .regularExpression) {
                if !paragraph.isEmpty { let kept = items; items = []; flush(); items = kept }
                items.append(Item(text: String(line[match.upperBound...]), level: indent >= 2 ? 1 : 0,
                                  number: line[match].trimmingCharacters(in: .whitespaces)))
                continue
            }
            if !items.isEmpty, indent >= 2, let last = items.popLast() {
                // A wrapped list line continues the item above.
                items.append(Item(text: last.text + " " + line, level: last.level, number: last.number))
                continue
            }
            if !items.isEmpty { flush() }
            paragraph.append(line)
        }
        if let open = code { blocks.append(.code(open.joined(separator: "\n"))) }
        flush()
        return blocks
    }

    private static func cells(_ line: String) -> [String] {
        var inner = line
        if inner.hasPrefix("|") { inner.removeFirst() }
        if inner.hasSuffix("|") { inner.removeLast() }
        return inner.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// The anchor the website gives a heading without {#anchor} (build_docs.py slugify).
    static func slug(_ text: String) -> String {
        var text = text.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression).lowercased()
        text = text.replacingOccurrences(of: "’", with: "").replacingOccurrences(of: "'", with: "")
        text = String(text.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == "_" || $0 == "-" || CharacterSet.whitespaces.contains($0) }.map(Character.init))
        text = text.replacingOccurrences(of: #"[\s_]+"#, with: "-", options: .regularExpression)
        return text.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    /// One line of the sources as Markdown that Foundation reads: <kbd> becomes code, a link to another page a
    /// mochi-doc: link the docs page opens itself.
    static func inlineMarkdown(_ text: String) -> String {
        var text = text.replacingOccurrences(of: #"<kbd>(.+?)</kbd>"#, with: "`$1`", options: .regularExpression)
        text = text.replacingOccurrences(of: #"\]\(([a-z0-9-]+)\.md(#[a-z0-9-]+)?\)"#, with: "](mochi-doc:$1$2)", options: .regularExpression)
        return text
    }
}

/// All pages in the order of the website's side bar, in the app's language (German falls back to English page by page).
struct DocsLibrary {
    struct Part: Identifiable { let title: String; let pages: [String]; var id: String { title } }

    let parts: [Part]
    let pages: [String: DocPage]

    static let germanParts = ["Getting started": "Erste Schritte", "Guides": "Anleitungen", "Reference": "Nachschlagen", "Help": "Hilfe"]
    static var folder: URL? { Bundle.main.resourceURL?.appendingPathComponent("Docs", isDirectory: true) }

    static func load(from folder: URL?, german: Bool) -> DocsLibrary {
        guard let folder, let nav = try? String(contentsOf: folder.appendingPathComponent("nav.txt"), encoding: .utf8) else {
            return DocsLibrary(parts: [], pages: [:])
        }
        var parts = [(title: String, pages: [String])](), pages = [String: DocPage]()
        for raw in nav.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if line.hasPrefix("# ") {
                let title = String(line.dropFirst(2))
                parts.append((german ? germanParts[title] ?? title : title, []))
                continue
            }
            guard !parts.isEmpty, line.range(of: #"^[a-z0-9-]+$"#, options: .regularExpression) != nil else { continue }
            let localized = german ? folder.appendingPathComponent("de/\(line).md") : nil
            let file = localized.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil } ?? folder.appendingPathComponent("\(line).md")
            guard let source = try? String(contentsOf: file, encoding: .utf8), let page = DocPage.parse(name: line, source: source) else { continue }
            pages[line] = page
            parts[parts.count - 1].pages.append(line)
        }
        return DocsLibrary(parts: parts.map { Part(title: $0.title, pages: $0.pages) }, pages: pages)
    }

    var order: [String] { parts.flatMap(\.pages) }

    /// Pages whose title, summary or headings contain every word of the query; title hits first.
    func search(_ query: String) -> [(page: DocPage, anchor: String?, heading: String?)] {
        let words = query.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        func hit(_ text: String) -> Bool { let lower = text.lowercased(); return words.allSatisfy { lower.contains($0) } }
        var titles = [(page: DocPage, anchor: String?, heading: String?)](), rest = titles
        for name in order {
            guard let page = pages[name] else { continue }
            if hit(page.title) { titles.append((page, nil, nil)); continue }
            if hit(page.summary) { rest.append((page, nil, nil)) }
            for heading in page.headings where hit(heading.text) { rest.append((page, heading.anchor, heading.text)) }
        }
        return titles + rest
    }

    /// The page on the website, for "Open on the website".
    static func webURL(_ page: String, german: Bool, anchor: String? = nil) -> URL? {
        let base = page == "index" ? "" : page + "/"
        return URL(string: "https://mochi-squad.com/docs/" + (german ? "de/" : "") + base + (anchor.map { "#" + $0 } ?? ""))
    }
}
