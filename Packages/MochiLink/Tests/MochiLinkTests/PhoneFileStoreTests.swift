import Foundation
import Testing
@testable import MochiLink

/// Files of the phone on disk: what waits to reach the Mac (B06, B15, B28, B54) and what was fetched from it (B61).
@Suite struct PhoneFileStoreTests {
    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("phonefiles-" + UUID().uuidString, isDirectory: true)
    }
    private func bytes(_ count: Int, _ seed: UInt8 = 3) -> Data { Data((0..<count).map { UInt8(truncatingIfNeeded: $0 &* 7 &+ Int(seed)) }) }

    @Test func filesOfAMessageSurviveARestartAndComeBackAsTheSamePieces() throws {
        let root = folder(), line = UUID()
        let photo = bytes(FilePart.pieceSize + 99)
        let items = try #require(PendingFiles(folder: root).keep([("Rechnung.jpg", .photo, photo)], line: line, squad: "s1", pairing: "A"))
        #expect(items.map(\.name) == ["Rechnung.jpg"])
        // A new instance, as after a restart of the app.
        let later = PendingFiles(folder: root)
        let pieces = try #require(later.pieces(for: line, pairing: "A"))
        #expect(pieces.count == 2 && pieces.allSatisfy { $0.valid && $0.chat == line && $0.squad == "s1" && $0.transfer == items[0].transfer })
        let assembler = FileAssembler(folder: folder())
        _ = assembler.add(pieces[0])
        guard case .finished(let done) = assembler.add(pieces[1]) else { Issue.record("not finished"); return }
        #expect(try Data(contentsOf: done.file) == photo)
        #expect(later.names(for: line, pairing: "A") == ["Rechnung.jpg"])
    }

    @Test func incompleteOrForeignFilesAreNoneAtAll() throws {
        let root = folder(), line = UUID()
        let store = PendingFiles(folder: root)
        let items = try #require(store.keep([("a.pdf", .document, bytes(500)), ("b.jpg", .photo, bytes(600, 9))], line: line, squad: nil, pairing: "A"))
        // Another pairing does not get them.
        #expect(store.pieces(for: line, pairing: "B") == nil && store.names(for: line, pairing: "B").isEmpty)
        // One file damaged: nothing, rather than the message with a part of its files.
        try bytes(500, 1).write(to: root.appendingPathComponent(line.uuidString).appendingPathComponent(items[1].transfer.uuidString))
        #expect(store.pieces(for: line, pairing: "A") == nil)
        try FileManager.default.removeItem(at: root.appendingPathComponent(line.uuidString).appendingPathComponent(items[0].transfer.uuidString))
        #expect(store.pieces(for: line, pairing: "A") == nil)
    }

    @Test func sentAgainAsANewMessageTheFilesMoveWithNewTransfers() throws {
        let root = folder(), old = UUID(), new = UUID()
        let store = PendingFiles(folder: root)
        let items = try #require(store.keep([("a.pdf", .document, bytes(500))], line: old, squad: "s1", pairing: "A"))
        let moved = try #require(store.move(from: old, to: new, pairing: "A", squad: "s2"))
        #expect(moved.map(\.name) == ["a.pdf"] && moved[0].transfer != items[0].transfer)
        #expect(store.pieces(for: old, pairing: "A") == nil)
        let pieces = try #require(store.pieces(for: new, pairing: "A"))
        #expect(pieces.count == 1 && pieces[0].chat == new && pieces[0].squad == "s2")
        #expect(store.move(from: old, to: UUID(), pairing: "A", squad: nil) == nil)
    }

    @Test func discardedConfirmedAndForeignFilesLeave() throws {
        let root = folder()
        let store = PendingFiles(folder: root)
        let a = UUID(), b = UUID(), c = UUID()
        _ = store.keep([("a", .document, bytes(10))], line: a, squad: nil, pairing: "A")
        _ = store.keep([("b", .document, bytes(10))], line: b, squad: nil, pairing: "A")
        _ = store.keep([("c", .document, bytes(10))], line: c, squad: nil, pairing: "B")
        store.retain([a, c], pairing: "A")
        #expect(store.has(a, pairing: "A") && !store.has(b, pairing: "A") && !store.has(c, pairing: "B"))
        store.remove(a)
        #expect(!store.has(a, pairing: "A"))
        _ = store.keep([("d", .document, bytes(10))], line: b, squad: nil, pairing: "A")
        store.removeAll()
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    @Test func fetchedFilesAreKnownAfterARestartAndForgottenWhenGone() throws {
        let root = folder()
        try FileManager.default.createDirectory(at: root.appendingPathComponent("box"), withIntermediateDirectories: true)
        let file = root.appendingPathComponent("box/report.pdf")
        try bytes(20).write(to: file)
        FetchedFiles(folder: root).note(file, for: "line|report.pdf", pairing: "A")
        // Outside the folder: never noted.
        FetchedFiles(folder: root).note(URL(fileURLWithPath: "/etc/hosts"), for: "x", pairing: "A")
        let later = FetchedFiles(folder: root)
        #expect(later.all(pairing: "A").mapValues(\.standardizedFileURL) == ["line|report.pdf": file.standardizedFileURL])
        try FileManager.default.removeItem(at: file)
        #expect(FetchedFiles(folder: root).all(pairing: "A").isEmpty)
        // Another pairing finds nothing, and the files of the previous one leave the folder (B15).
        try bytes(20).write(to: file)
        FetchedFiles(folder: root).note(file, for: "k", pairing: "A")
        #expect(FetchedFiles(folder: root).all(pairing: "B").isEmpty && !FileManager.default.fileExists(atPath: file.path))
        try FileManager.default.createDirectory(at: root.appendingPathComponent("box"), withIntermediateDirectories: true)
        try bytes(20).write(to: file)
        let shelf = FetchedFiles(folder: root)
        shelf.note(file, for: "k", pairing: "A")
        shelf.removeAll()
        #expect(!FileManager.default.fileExists(atPath: file.path) && shelf.all(pairing: "A").isEmpty)
    }
}
