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
