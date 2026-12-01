import Foundation
import Testing
@testable import MochiLink

/// Files between phone and Mac (0.3.4): cut into pieces that fit a sealed frame, put together again only when every
/// piece fits and the whole digest matches; nothing escapes the assembler's folder.
@Suite struct FileTransferTests {
    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("parts-" + UUID().uuidString, isDirectory: true)
    }

    private func bytes(_ count: Int) -> Data { Data((0..<count).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) }) }

    @Test func aFileTravelsInPiecesAndComesBackWhole() throws {
        let data = bytes(FilePart.pieceSize * 2 + 1234)
        let chat = UUID()
        let pieces = try #require(FilePart.pieces(of: data, name: "Rechnung.jpg", kind: .photo, chat: chat, squad: "s1"))
        #expect(pieces.count == 3 && pieces.allSatisfy(\.valid))
        let assembler = FileAssembler(folder: folder())
        // Out of order and one twice.
        #expect(assembler.add(pieces[2]) == .partial(received: 1, count: 3))
        #expect(assembler.add(pieces[2]) == .partial(received: 1, count: 3))
        #expect(assembler.add(pieces[0]) == .partial(received: 2, count: 3))
        guard case .finished(let done) = assembler.add(pieces[1]) else { Issue.record("not finished"); return }
        #expect(try Data(contentsOf: done.file) == data && done.name == "Rechnung.jpg" && done.chat == chat && done.squad == "s1")
        // A late copy does not start it again.
        #expect(assembler.add(pieces[0]) == .rejected)
    }

    @Test func everyPieceFitsASealedFrame() throws {
        let piece = try #require(FilePart.pieces(of: bytes(FilePart.pieceSize), name: "a.bin", kind: .document, chat: nil, squad: nil)?.first)
        let frame = Frame(from: .phone, message: .file(piece))
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        // JSON carries the bytes as base64 (4/3); the frame must stay well under the 1 MiB seal limit and iCloud's 900 KB.
        #expect(try encoder.encode(frame).count < 900_000)
    }

    @Test func namesNeverLeaveTheFolder() {
        #expect(FilePart.safeName("../../etc/passwd") == "passwd")
        #expect(FilePart.safeName("/Users/x/.ssh/id_rsa") == "id_rsa")
        #expect(FilePart.safeName("..") == "file")
        #expect(FilePart.safeName("a:b\u{0}c.png") == "abc.png")
        #expect(FilePart.safeName(String(repeating: "x", count: 500) + ".pdf").count == 120)
    }

    /// Finding B04: a name from the other side is checked when it is read, and again right before the file is written;
    /// the file lands in a folder of its own made by the assembler, never at a place the name chose.
    @Test func aDecodedNameIsCheckedLikeAMadeOneAndTheFileStaysInside() throws {
        let made = try #require(FilePart.pieces(of: bytes(10), name: "Budget:Q4.txt", kind: .document, chat: nil, squad: nil)?.first)
        #expect(made.name == "BudgetQ4.txt" && made.valid)
        let encoder = JSONEncoder(), decoder = JSONDecoder()
        // The same piece with the raw name, as another program could write it: not read at all.
        var json = try #require(try JSONSerialization.jsonObject(with: encoder.encode(made)) as? [String: Any])
        for bad in ["Budget:Q4.txt", "../escape.txt", "a/b.txt", "..", ".hidden", "", "x\u{0}y"] {
            json["name"] = bad
            let data = try JSONSerialization.data(withJSONObject: json)
            #expect(throws: (any Error).self) { try decoder.decode(FilePart.self, from: data) }
        }
        // A plain name still travels, decoder to file.
        json["name"] = "Budget Q4.txt"
        let plain = try decoder.decode(FilePart.self, from: JSONSerialization.data(withJSONObject: json))
        let root = folder()
        let assembler = FileAssembler(folder: root)
        guard case .finished(let done) = assembler.add(plain) else { Issue.record("not finished"); return }
        #expect(done.name == "Budget Q4.txt" && done.file.lastPathComponent == "Budget Q4.txt")
        #expect(done.file.deletingLastPathComponent().deletingLastPathComponent().standardizedFileURL == root.standardizedFileURL)
        #expect(UUID(uuidString: done.file.deletingLastPathComponent().lastPathComponent) != nil)
        #expect(try Data(contentsOf: done.file) == bytes(10))
        // Two files of the same name do not meet.
        let again = try #require(FilePart.pieces(of: bytes(11), name: "Budget Q4.txt", kind: .document, chat: nil, squad: nil)?.first)
        guard case .finished(let second) = assembler.add(again) else { Issue.record("not finished"); return }
        let first = try Data(contentsOf: done.file)
        #expect(second.file != done.file && first == bytes(10))
        // The last check before writing: a name that is not one safe file name gets no place.
        #expect(assembler.place("../x") == nil && assembler.place("a:b") == nil && assembler.place("ok.txt") != nil)
    }

    /// Finding B48: pieces of a file a previous run was putting together do not stay behind.
    @Test func leftoversOfAnEarlierRunAreClearedAtTheStart() throws {
        let root = folder()
        let pieces = try #require(FilePart.pieces(of: bytes(FilePart.pieceSize + 5), name: "a.bin", kind: .photo, chat: nil, squad: nil))
        #expect(FileAssembler(folder: root).add(pieces[0]) == .partial(received: 1, count: 2))
        let temp = root.appendingPathComponent(".part-" + pieces[0].transfer.uuidString)
        #expect(FileManager.default.fileExists(atPath: temp.path))
        let empty = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        let kept = root.appendingPathComponent("keep.txt")
        try Data([1]).write(to: kept)
        _ = FileAssembler(folder: root)
        #expect(!FileManager.default.fileExists(atPath: temp.path) && !FileManager.default.fileExists(atPath: empty.path))
        #expect(FileManager.default.fileExists(atPath: kept.path))
    }

    @Test func contradictingOrBrokenPiecesDropTheFile() throws {
        let data = bytes(FilePart.pieceSize + 10)
        let id = UUID()
        let pieces = try #require(FilePart.pieces(of: data, name: "a.pdf", kind: .scan, chat: nil, squad: nil, transfer: id))
        let assembler = FileAssembler(folder: folder())
        #expect(assembler.add(pieces[0]) == .partial(received: 1, count: 2))
        // The second piece claims another name: the whole file goes.
        let liar = FilePart(transfer: id, name: "b.pdf", kind: .scan, index: 1, count: 2, size: data.count, digest: pieces[1].digest,
                            data: pieces[1].data, chat: nil, squad: nil)
        #expect(assembler.add(liar) == .rejected)
        #expect(assembler.progress(of: id) == nil)
        // Right shape, wrong bytes: the digest refuses it.
        let other = UUID()
        let good = try #require(FilePart.pieces(of: data, name: "c.pdf", kind: .scan, chat: nil, squad: nil, transfer: other))
        var flipped = good[1].data
        flipped[0] ^= 0xFF
        let bad = FilePart(transfer: other, name: "c.pdf", kind: .scan, index: 1, count: 2, size: data.count, digest: good[1].digest,
                           data: flipped, chat: nil, squad: nil)
        _ = assembler.add(good[0])
        #expect(assembler.add(bad) == .rejected)
        // Malformed on its own: a size over the limit, a piece longer than allowed.
        let huge = FilePart(transfer: UUID(), name: "x", kind: .photo, index: 0, count: 1, size: FilePart.maxSize + 1,
                            digest: String(repeating: "a", count: 64), data: Data([1]), chat: nil, squad: nil)
        #expect(!huge.valid && assembler.add(huge) == .rejected)
    }

    @Test func tooLargeOrEmptyFilesDoNotTravel() {
        #expect(FilePart.pieces(of: Data(), name: "a", kind: .photo, chat: nil, squad: nil) == nil)
        #expect(FilePart.pieces(of: Data(count: FilePart.maxSize + 1), name: "a", kind: .photo, chat: nil, squad: nil) == nil)
    }

    @Test func onlyAFewFilesAreOpenAtOnceAndStaleOnesGo() throws {
        let assembler = FileAssembler(folder: folder(), maxOpen: 2, patience: 60)
        func first(_ name: String) throws -> FilePart {
            try #require(FilePart.pieces(of: bytes(FilePart.pieceSize + 1), name: name, kind: .photo, chat: nil, squad: nil)?.first)
        }
        let start = Date()
        #expect(assembler.add(try first("1"), now: start) != .rejected)
        #expect(assembler.add(try first("2"), now: start) != .rejected)
        #expect(assembler.add(try first("3"), now: start) == .rejected)
        // After the patience the stale ones are given up and room is free again.
        #expect(assembler.add(try first("4"), now: start.addingTimeInterval(120)) != .rejected)
    }

    @Test func theNewMessagesTravelAndCarryTheirOperation() throws {
        let op = UUID()
        let message = LinkMessage.fetchFile(line: UUID(), name: "reel.mp4", op: op)
        #expect(try JSONDecoder().decode(LinkMessage.self, from: JSONEncoder().encode(message)) == message)
        #expect(message.operation == op)
    }
}
