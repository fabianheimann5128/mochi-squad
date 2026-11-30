import AppKit
import Foundation
import PDFKit
import Testing
@testable import MochiSquad

/// Documents dropped into Mochi Memory (0.3.4): read as text, kept as notes the launcher understands, listed per topic,
/// moved along with the memory. Everything in scratch folders.
@MainActor @Suite struct MemoryDocumentTests {
    private func scratch() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("docs-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    @Test func textWordAndRtfAreRead() throws {
        let home = try scratch()
        let text = home.appendingPathComponent("notes.txt")
        try "Tone: friendly\r\n\r\n\r\nColours: blue".write(to: text, atomically: true, encoding: .utf8)
        #expect(try MemoryDocuments.text(of: text) == "Tone: friendly\n\nColours: blue")
        let rich = NSAttributedString(string: "Brand voice: calm and clear.")
        let docx = home.appendingPathComponent("brand.docx")
        try rich.data(from: NSRange(location: 0, length: rich.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.officeOpenXML]).write(to: docx)
        #expect(try MemoryDocuments.text(of: docx).contains("Brand voice: calm and clear."))
        let rtf = home.appendingPathComponent("brand.rtf")
        try rich.data(from: NSRange(location: 0, length: rich.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]).write(to: rtf)
        #expect(try MemoryDocuments.text(of: rtf).contains("calm and clear"))
    }

    @Test func unreadableFilesSayWhy() throws {
        let home = try scratch()
        let app = home.appendingPathComponent("tool.app.zip")
        try Data([1, 2, 3]).write(to: app)
        #expect(throws: MemoryDocuments.Failure.self) { try MemoryDocuments.text(of: app) }
        let empty = home.appendingPathComponent("empty.txt")
        try Data().write(to: empty)
        #expect(throws: MemoryDocuments.Failure.self) { try MemoryDocuments.text(of: empty) }
        // A PDF without text (a scan) has nothing to give.
        let pdf = home.appendingPathComponent("scan.pdf")
        let document = PDFDocument()
        document.insert(PDFPage(), at: 0)
        document.write(to: pdf)
        #expect(throws: MemoryDocuments.Failure.self) { try MemoryDocuments.text(of: pdf) }
    }

    @Test func documentsAreKeptPerTopicAndNeverOverwritten() throws {
        let home = try scratch()
        let memory = home.appendingPathComponent("Mochi Memory", isDirectory: true)
        let file = home.appendingPathComponent("Brand: Guide.md")
        try "# Guide\nBlue".write(to: file, atomically: true, encoding: .utf8)
        let first = try MemoryDocuments.add(file, memory: memory, project: nil)
        let second = try MemoryDocuments.add(file, memory: memory, project: nil)
        #expect(first != second && first.path.contains("/Unterlagen/About me/"))
        try MemoryDocuments.add(file, memory: memory, project: "/tmp/shop \"x\"")
        #expect(MemoryDocuments.list(memory: memory, project: nil).count == 2)
        let shop = MemoryDocuments.list(memory: memory, project: "/tmp/shop \"x\"")
        #expect(shop.count == 1 && shop[0].source == "Brand: Guide.md")
        // The properties are the ones scripts/memory.py reads (mochi, source, project as a quoted string).
        let head = MemoryDocuments.properties(try String(contentsOf: shop[0].url, encoding: .utf8))
        #expect(head["mochi"] == "document" && head["project"] == "/tmp/shop \"x\"")
        // Documents are no notes with facts.
        let store = MemoryStore(folder: memory)
        #expect(store.notes.isEmpty)
    }

    @Test func documentsMoveWithTheMemory() throws {
        let home = try scratch()
        let old = home.appendingPathComponent("old", isDirectory: true), new = home.appendingPathComponent("new", isDirectory: true)
        let file = home.appendingPathComponent("a.txt")
        try "A".write(to: file, atomically: true, encoding: .utf8)
        try MemoryDocuments.add(file, memory: old, project: nil)
        try MemoryDocuments.add(file, memory: new, project: nil)
        #expect(MemoryDocuments.moveAll(from: old, to: new).isEmpty)
        #expect(MemoryDocuments.list(memory: new, project: nil).count == 2)
        #expect(!FileManager.default.fileExists(atPath: old.appendingPathComponent("Unterlagen").path))
    }
}
