import Compression
import Foundation

/// The first rows and columns of a table file, for the preview in the chat: CSV and TSV, and the first sheet of an
/// Excel workbook (XLSX). Read with Foundation and the system's Compression library, without further dependencies.
struct TablePreview: Equatable {
    var rows: [[String]]
    /// The file has more rows or columns than shown.
    var more: Bool

    static let maxRows = 20, maxColumns = 8
    /// Characters of one cell that are kept; the grid shows three lines of a cell at most anyway.
    static let maxCell = 500
    /// Bytes read from a CSV file at most; enough for the first rows of any sensible table.
    static let maxBytes = 256 * 1024

    static func load(_ file: URL) -> TablePreview? {
        switch file.pathExtension.lowercased() {
        case "csv", "tsv":
            guard let (handle, _) = AppPaths.openRegular(file.path) else { return nil }
            defer { try? handle.close() }
            guard let data = try? handle.read(upToCount: maxBytes), !data.isEmpty else { return nil }
            // A cut in the middle of a UTF-8 character must not make the whole text unreadable.
            let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            return csv(text, separator: file.pathExtension.lowercased() == "tsv" ? "\t" : nil, truncated: data.count == maxBytes)
        case "xlsx":
            return xlsx(file)
        default:
            return nil
        }
    }

    // MARK: CSV

    /// Parses CSV with quoted fields ("a, b", doubled quotes, line breaks inside quotes). Without a given separator
    /// the first line decides between comma, semicolon (German Excel) and tab.
    static func csv(_ text: String, separator: Character? = nil, truncated: Bool = false) -> TablePreview {
        let body = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        let sep = separator ?? guessSeparator(body)
        var rows = [[String]](), row = [String](), field = "", quoted = false, more = truncated
        var chars = body.makeIterator(), pending: Character? = nil
        func endRow() {
            row.append(field); field = ""
            if !(row.count == 1 && row[0].isEmpty) {
                if row.count > maxColumns { more = true }
                rows.append(Array(row.prefix(maxColumns)))
            }
            row = []
        }
        while let c = pending ?? chars.next() {
            pending = nil
            if rows.count > maxRows { break }
            if quoted {
                if c == "\"" {
                    let next = chars.next()
                    if next == "\"" { field.append("\"") } else { quoted = false; pending = next }
                } else { field.append(c) }
            } else if c == "\"" && field.isEmpty {
                quoted = true
            } else if c == sep {
                row.append(field); field = ""
            } else if c == "\n" || c == "\r\n" || c == "\r" {
                endRow()
            } else {
                field.append(c)
            }
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        if rows.count > maxRows { rows = Array(rows.prefix(maxRows)); more = true }
        return TablePreview(rows: rows, more: more)
    }

    /// The separator of the header row: the candidate that occurs most often outside quotes. Quoted titles such as
    /// "Stadt, Land, Region" do not count, and a lone CR ends the row as the parser does. When the header is
    /// ambiguous, the next rows break the tie: the separator that splits them into the same number of fields wins.
    static func guessSeparator(_ text: String) -> Character {
        let candidates: [Character] = [",", ";", "\t"]
        var rows = [[Character: Int]](), counts = [Character: Int](), quoted = false
        for c in text {
            if rows.count == 5 { break }
            if c == "\"" { quoted.toggle() }
            else if !quoted, c == "\n" || c == "\r\n" || c == "\r" { rows.append(counts); counts = [:] }
            else if !quoted, candidates.contains(c) { counts[c, default: 0] += 1 }
        }
        if rows.count < 5 { rows.append(counts) }
        let header = rows[0]
        let best = candidates.map { ($0, header[$0] ?? 0) }.filter { $0.1 > 0 }
        guard let top = best.map(\.1).max() else { return "," }
        let tied = best.filter { $0.1 == top }.map(\.0)
        if tied.count == 1 { return tied[0] }
        // Several with the same count in the header: the one the following rows agree with.
        let rest = rows.dropFirst().filter { !$0.isEmpty }
        return tied.first { sep in !rest.isEmpty && rest.allSatisfy { ($0[sep] ?? 0) == top } } ?? tied[0]
    }

    // MARK: XLSX

    /// The first sheet of a workbook: shared strings, inline strings and numbers. Formulas show their cached value.
    static func xlsx(_ file: URL) -> TablePreview? {
        guard let zip = ZipReader(file) else { return nil }
        let strings = zip.data("xl/sharedStrings.xml").map(SharedStrings.parse) ?? []
        guard let sheet = zip.data(firstSheet(zip) ?? "xl/worksheets/sheet1.xml") ?? zip.data("xl/worksheets/sheet1.xml") else { return nil }
        return SheetCells.parse(sheet, strings: strings)
    }

    /// Path of the first sheet as the workbook lists it (workbook.xml and its relations).
    static func firstSheet(_ zip: ZipReader) -> String? {
        guard let workbook = zip.data("xl/workbook.xml"), let rels = zip.data("xl/_rels/workbook.xml.rels") else { return nil }
        let first = XMLAttributes.first(in: workbook, element: "sheet")
        guard let id = first?["r:id"] ?? first?.first(where: { $0.key.hasSuffix(":id") })?.value else { return nil }
        for rel in XMLAttributes.all(in: rels, element: "Relationship") where rel["Id"] == id {
            guard var target = rel["Target"] else { return nil }
            if target.hasPrefix("/") { target.removeFirst() } else { target = "xl/" + target }
            return target.contains("..") ? nil : target
        }
        return nil
    }

    /// Excel's last column, XFD.
    static let lastColumn = 16_384

    /// "B12" → column 1 (zero-based). nil for anything that is not a valid cell reference: no letters, more than
    /// three letters, a column past XFD or no row number after the letters. A damaged workbook never makes the
    /// arithmetic overflow.
    static func column(of reference: String) -> Int? {
        var value = 0, letters = 0, digits = 0
        for scalar in reference.unicodeScalars {
            if digits == 0, (65...90).contains(scalar.value) || (97...122).contains(scalar.value) {
                letters += 1
                guard letters <= 3 else { return nil }
                value = value * 26 + Int((scalar.value & 0xDF) - 64)
            } else if (48...57).contains(scalar.value), letters > 0 {
                digits += 1
                guard digits <= 7 else { return nil }
            } else {
                return nil
            }
        }
        guard letters > 0, digits > 0, value <= lastColumn else { return nil }
        return value - 1
    }
}

/// Attributes of elements in a small XML document.
enum XMLAttributes {
    private final class Collector: NSObject, XMLParserDelegate {
        let element: String
        var found = [[String: String]]()
        var stopAfterFirst = false
        init(_ element: String) { self.element = element }
        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
            guard name == element || qualifiedName == element else { return }
            found.append(attributes)
            if stopAfterFirst { parser.abortParsing() }
        }
    }
    static func all(in data: Data, element: String) -> [[String: String]] {
        let collector = Collector(element), parser = XMLParser(data: data)
        parser.delegate = collector
        parser.parse()
        return collector.found
    }
    static func first(in data: Data, element: String) -> [String: String]? {
        let collector = Collector(element), parser = XMLParser(data: data)
        collector.stopAfterFirst = true
        parser.delegate = collector
        parser.parse()
        return collector.found.first
    }
}

/// xl/sharedStrings.xml: one entry per <si>, the text of all its <t> joined (rich text has several).
private final class SharedStrings: NSObject, XMLParserDelegate {
    var strings = [String](), current = "", inText = false, inItem = false
    static func parse(_ data: Data) -> [String] {
        let reader = SharedStrings(), parser = XMLParser(data: data)
        parser.delegate = reader
        parser.parse()
        return reader.strings
    }
    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        if name == "si" { inItem = true; current = "" } else if name == "t" && inItem { inText = true }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { if inText { current += string } }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        if name == "t" { inText = false } else if name == "si" { strings.append(current); inItem = false }
    }
}

/// The cells of a worksheet, as far as the preview shows them.
private final class SheetCells: NSObject, XMLParserDelegate {
    let strings: [String]
    var rows = [[String]](), row = [String](), more = false
    var column = 0, type = "", value = "", inValue = false, inRow = false
    init(_ strings: [String]) { self.strings = strings }

    static func parse(_ data: Data, strings: [String]) -> TablePreview {
        let reader = SheetCells(strings), parser = XMLParser(data: data)
        parser.delegate = reader
        parser.parse()
        // Trailing empty columns (from formatting only) are not shown.
        let width = reader.rows.map { $0.lastIndex { !$0.isEmpty }.map { $0 + 1 } ?? 0 }.max() ?? 0
        return TablePreview(rows: reader.rows.map { Array($0.prefix(width)) }, more: reader.more)
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        switch name {
        case "row":
            if rows.count == TablePreview.maxRows { more = true; parser.abortParsing(); return }
            inRow = true; row = []
        case "c":
            column = attributes["r"].flatMap(TablePreview.column) ?? row.count
            type = attributes["t"] ?? ""; value = ""
        case "v", "t":
            inValue = true
        default: break
        }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { if inValue { value += string } }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "v", "t": inValue = false
        case "c":
            guard inRow else { return }
            if column >= TablePreview.maxColumns { more = true; return }
            var shown = String(value.prefix(TablePreview.maxCell))
            if type == "s", let index = Int(value), strings.indices.contains(index) { shown = String(strings[index].prefix(TablePreview.maxCell)) }
            else if type == "b" { shown = value == "1" ? "TRUE" : "FALSE" }
            while row.count < column { row.append("") }
            if row.count == column { row.append(shown) }
        case "row":
            rows.append(row); inRow = false
        default: break
        }
    }
}

/// Reads single entries of a zip file (as an XLSX workbook is one): the central directory at the end tells where
/// each entry lies; entries are stored or deflated. Entries larger than `maxEntry` are refused.
struct ZipReader {
    static let maxEntry = 32 * 1024 * 1024
    static let maxFile = 200 * 1024 * 1024
    private let bytes: Data
    private var entries = [String: (offset: Int, method: UInt16, packed: Int, size: Int)]()

    init?(_ file: URL) {
        guard let (handle, info) = AppPaths.openRegular(file.path), info.st_size <= Self.maxFile,
              let data = try? handle.read(upToCount: Self.maxFile + 1), data.count <= Self.maxFile else { return nil }
        try? handle.close()
        self.init(data: data)
    }

    init?(data: Data) {
        bytes = data
        // End of central directory: signature 0x06054b50, within the last 64 KB (comment) of the file.
        let count = data.count
        guard count >= 22 else { return nil }
        var end = -1
        for at in stride(from: count - 22, through: max(0, count - 22 - 65_535), by: -1) where u32(at) == 0x0605_4b50 { end = at; break }
        guard end >= 0 else { return nil }
        let total = Int(u16(end + 10))
        var at = Int(u32(end + 16))
        for _ in 0..<total {
            guard at + 46 <= count, u32(at) == 0x0201_4b50 else { return nil }
            let method = u16(at + 10), packed = Int(u32(at + 20)), size = Int(u32(at + 24))
            let nameLength = Int(u16(at + 28)), extra = Int(u16(at + 30)), comment = Int(u16(at + 32)), local = Int(u32(at + 42))
            guard at + 46 + nameLength <= count else { return nil }
            let name = String(decoding: data[data.startIndex + at + 46 ..< data.startIndex + at + 46 + nameLength], as: UTF8.self)
            entries[name] = (local, method, packed, size)
            at += 46 + nameLength + extra + comment
        }
    }

    var names: [String] { Array(entries.keys) }

    func data(_ name: String) -> Data? {
        guard let entry = entries[name], entry.size <= Self.maxEntry, entry.packed <= Self.maxEntry else { return nil }
        let local = entry.offset
        guard local + 30 <= bytes.count, u32(local) == 0x0403_4b50 else { return nil }
        let start = local + 30 + Int(u16(local + 26)) + Int(u16(local + 28))
        guard start + entry.packed <= bytes.count else { return nil }
        let packed = bytes[bytes.startIndex + start ..< bytes.startIndex + start + entry.packed]
        switch entry.method {
        case 0: return Data(packed)
        case 8: return Self.inflate(Data(packed), size: entry.size)
        default: return nil
        }
    }

    /// Raw DEFLATE (what zip uses; COMPRESSION_ZLIB is exactly that, without a zlib header).
    static func inflate(_ packed: Data, size: Int) -> Data? {
        guard size > 0 else { return Data() }
        var output = Data(count: size)
        let written = output.withUnsafeMutableBytes { (target: UnsafeMutableRawBufferPointer) -> Int in
            packed.withUnsafeBytes { (source: UnsafeRawBufferPointer) -> Int in
                guard let to = target.bindMemory(to: UInt8.self).baseAddress, let from = source.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                return compression_decode_buffer(to, size, from, packed.count, nil, COMPRESSION_ZLIB)
            }
        }
        return written == size ? output : nil
    }

    private func u16(_ at: Int) -> UInt16 {
        let i = bytes.startIndex + at
        return UInt16(bytes[i]) | UInt16(bytes[i + 1]) << 8
    }
    private func u32(_ at: Int) -> UInt32 {
        let i = bytes.startIndex + at
        return UInt32(bytes[i]) | UInt32(bytes[i + 1]) << 8 | UInt32(bytes[i + 2]) << 16 | UInt32(bytes[i + 3]) << 24
    }
}
