import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The Mac side of the Astra findings for the iPhone link: files that came with a message survive a restart of the
/// Mac, and the receipt waits until the announced files are there (B06); a finished file lands in a folder of its
/// own inside the app's files folder, whatever its name (B04).
@MainActor @Suite struct PhoneAstraTests {
    private func link(_ home: URL) -> (PhoneLink, () -> [LinkMessage]) {
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        settings.messengers.phone = .init(mac: UUID(uuidString: "00000000-0000-0000-0000-0000000000AA")!, device: "Test iPhone")
        final class Sent { var messages = [LinkMessage]() }
        let sent = Sent()
        let link = PhoneLink(settings: settings, secrets: .init(read: { _ in nil }, save: { _, _ in true }, delete: { _ in }),
                             useCloud: false, inbox: home.appendingPathComponent("phone-inbox.json"))
        link.onSend = { sent.messages.append($0) }
        return (link, { sent.messages })
    }

    private func home() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-astra-phone-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func frame(_ message: LinkMessage) -> Frame { Frame(from: .phone, message: message) }
    private func photo(_ size: Int) -> Data { Data((0..<size).map { UInt8(truncatingIfNeeded: $0 &* 13) }) }
    private func receipts(_ messages: [LinkMessage], for id: UUID) -> Int {
        messages.filter { if case .receipt(let chat, _, _, _) = $0 { return chat == id }; return false }.count
    }

    @Test func theReceiptWaitsForTheFilesAndTheyOutliveARestart() throws {
        let home = try home()
        defer { try? FileManager.default.removeItem(at: home) }
        let line = ChatLine(kind: .user, from: "", text: "Bitte eintragen", files: ["Budget Q4.pdf"])
        let pieces = try #require(FilePart.pieces(of: photo(FilePart.pieceSize + 10), name: "Budget Q4.pdf", kind: .document, chat: line.id, squad: nil))
        var (mac, sent) = link(home)
        var handed = [UUID]()
        mac.onMessage = { handed.append($0.id) }
        mac.handle(frame(.file(pieces[0])))
        mac.handle(frame(.chat(line)))
        // Noted, but not confirmed while a file is missing: the phone keeps it and sends it again if need be.
        #expect(receipts(sent(), for: line.id) == 0 && handed.isEmpty)
        mac.handle(frame(.file(pieces[1])))
        #expect(receipts(sent(), for: line.id) == 1 && handed == [line.id])

        // A restart before the hub took the files: they are still known, and the inbox still knows the names.
        let second = ChatLine(kind: .user, from: "", text: "Noch eins", files: ["a.jpg"])
        for piece in try #require(FilePart.pieces(of: photo(100), name: "a.jpg", kind: .photo, chat: second.id, squad: nil)) {
            mac.handle(frame(.file(piece)))
        }
        mac.handle(frame(.chat(second)))
        (mac, sent) = link(home)
        let files = mac.takeUploads(for: second.id)
        #expect(files.count == 1 && (try? Data(contentsOf: files[0])) == photo(100))
        #expect(sent().isEmpty)
    }

    @Test func aMessageNotedBeforeARestartIsHandedOnWithItsFilesWhenThePhoneSendsItAgain() throws {
        let home = try home()
        defer { try? FileManager.default.removeItem(at: home) }
        let line = ChatLine(kind: .user, from: "", text: "Rechnung", files: ["r.jpg"])
        var (mac, sent) = link(home)
        mac.handle(frame(.chat(line)))
        #expect(receipts(sent(), for: line.id) == 0)
        let noted = try #require(mac.unfinished().first { $0.id == line.id })
        #expect(noted.files == ["r.jpg"] && mac.resumable(noted)?.files == ["r.jpg"] && mac.resumable(noted)?.text == "Rechnung")
        // The Mac restarts; the phone, without a receipt, sends the files and the line again.
        (mac, sent) = link(home)
        var handed = [UUID]()
        mac.onMessage = { handed.append($0.id) }
        for piece in try #require(FilePart.pieces(of: photo(300), name: "r.jpg", kind: .photo, chat: line.id, squad: nil)) {
            mac.handle(frame(.file(piece)))
        }
        mac.handle(frame(.chat(line)))
        #expect(handed == [line.id] && receipts(sent(), for: line.id) == 1)
        #expect(mac.takeUploads(for: line.id).count == 1)
        // A further copy is only confirmed.
        mac.handle(frame(.chat(line)))
        #expect(handed == [line.id] && receipts(sent(), for: line.id) == 2)
    }

    @Test func aFinishedFileStaysInsideTheFilesFolder() throws {
        let home = try home()
        defer { try? FileManager.default.removeItem(at: home) }
        let (mac, _) = link(home)
        let line = ChatLine(kind: .user, from: "", text: "x", files: ["Budget Q4.txt"])
        for piece in try #require(FilePart.pieces(of: photo(50), name: "Budget:Q4.txt", kind: .document, chat: line.id, squad: nil)) {
            mac.handle(frame(.file(piece)))
        }
        let files = mac.takeUploads(for: line.id)
        let root = home.appendingPathComponent("Phone files").standardizedFileURL.path + "/"
        #expect(files.count == 1 && files[0].lastPathComponent == "BudgetQ4.txt" && files[0].standardizedFileURL.path.hasPrefix(root))
    }
}
