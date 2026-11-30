import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Photos and files between phone and Mac (0.3.4): a message waits for the photos it announced, they land in the
/// squad's attachments, and a file goes to the phone only if a coordinator answer of this squad named it and it lies
/// in the squad's folder. No real link, no real phone.
@MainActor @Suite struct PhoneFileTests {
    final class Sent { var messages = [LinkMessage]() }

    struct World {
        let home: URL
        let shop: URL
        let settings: SettingsStore
        let agents: AgentStore
        let team: TeamLog
        let hub: MessengerHub
        let sent: Sent
        var files: [FilePart] { sent.messages.compactMap { if case .file(let part) = $0 { return part }; return nil } }
        var notices: [String] { sent.messages.compactMap { if case .chat(let line) = $0, line.kind == .notice { return line.text }; return nil } }
    }

    private func world() throws -> World {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent("mochi-phonefiles-" + UUID().uuidString)
        let shop = home.appendingPathComponent("Shop", isDirectory: true)
        try fm.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        settings.value.onboarded = true
        _ = settings.addProject(shop)
        settings.messengers.project = shop.path
        settings.messengers.phone = .init(mac: UUID(), device: "Test iPhone")
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let team = TeamLog(folder: home)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        let hub = MessengerHub(manager: manager, settings: settings, team: team, phoneInbox: home.appendingPathComponent("phone-inbox.json"))
        let sent = Sent()
        hub.phone.onSend = { sent.messages.append($0) }
        return World(home: home, shop: shop, settings: settings, agents: agents, team: team, hub: hub, sent: sent)
    }

    private func frame(_ message: LinkMessage) -> Frame { Frame(from: .phone, message: message) }
    private func photo(_ size: Int = FilePart.pieceSize + 500) -> Data { Data((0..<size).map { UInt8(truncatingIfNeeded: $0) }) }

    @Test func aMessageWaitsForItsPhotosAndTheyLandInTheSquad() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let link = w.hub.phone
        var handed = [PhoneLine]()
        link.onMessage = { handed.append($0) }
        let line = ChatLine(kind: .user, from: "", text: "Trag diese Rechnung ein", files: ["Rechnung.jpg"])
        let pieces = try #require(FilePart.pieces(of: photo(), name: "Rechnung.jpg", kind: .photo, chat: line.id, squad: nil))
        // The line comes first: it waits.
        link.handle(frame(.chat(line)))
        #expect(handed.isEmpty)
        link.handle(frame(.file(pieces[1])))
        #expect(handed.isEmpty)
        link.handle(frame(.file(pieces[0])))
        #expect(handed.map(\.id) == [line.id])
        let files = link.takeUploads(for: line.id)
        #expect(files.count == 1 && (try? Data(contentsOf: files[0])) == photo())
        // Handed over once.
        #expect(link.takeUploads(for: line.id).isEmpty)
    }

    @Test func photosAreCopiedIntoTheSquadsAttachments() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let line = ChatLine(kind: .user, from: "", text: "", files: ["Heizung.jpg"])
        for piece in try #require(FilePart.pieces(of: photo(), name: "Heizung.jpg", kind: .photo, chat: line.id, squad: nil)) {
            w.hub.phone.handle(frame(.file(piece)))
        }
        w.hub.phone.handle(frame(.chat(line)))
        let staged = w.shop.appendingPathComponent(Attachments.folder).appendingPathComponent("Heizung.jpg")
        #expect(FileManager.default.fileExists(atPath: staged.path))
        // The app's own copy is gone after staging.
        let own = w.home.appendingPathComponent("Phone files").appendingPathComponent("Heizung.jpg")
        #expect(!FileManager.default.fileExists(atPath: own.path))
    }

    @Test func piecesForAnotherSquadOrResultsFromThePhoneAreIgnored() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let link = w.hub.phone
        link.handle(frame(.hello(device: "Test iPhone", app: "1", binds: true)))
        let chat = UUID()
        let foreign = try #require(FilePart.pieces(of: photo(100), name: "a.jpg", kind: .photo, chat: chat, squad: "other-squad"))
        foreign.forEach { link.handle(frame(.file($0))) }
        #expect(link.takeUploads(for: chat).isEmpty)
        let result = try #require(FilePart.pieces(of: photo(100), name: "b.jpg", kind: .result, chat: chat, squad: SquadID.of(path: w.shop.path)))
        result.forEach { link.handle(frame(.file($0))) }
        #expect(link.takeUploads(for: chat).isEmpty)
    }

    @Test func onlyAFileTheCoordinatorNamedInTheSquadGoesToThePhone() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let coordinator = Agent(name: "Mochi", job: "", project: w.shop.path, isCoordinator: true)
        w.agents.save(coordinator)
        let report = w.shop.appendingPathComponent("report.pdf")
        try photo(2000).write(to: report)
        let answer = TeamLine(kind: .agent, from: "Mochi", agent: coordinator.id, text: "Fertig: `report.pdf` und `/etc/hosts`")
        w.team.append(answer, project: w.shop.path)
        let op = UUID()
        w.hub.phone.handle(frame(.fetchFile(line: answer.id, name: "report.pdf", op: op)))
        #expect(w.files.count == 1 && w.files[0].kind == .result && w.files[0].chat == answer.id && w.files[0].name == "report.pdf")
        // The same request again: nothing is sent twice.
        w.hub.phone.handle(frame(.fetchFile(line: answer.id, name: "report.pdf", op: op)))
        #expect(w.files.count == 1)
        // A path outside the squad, a name the answer never had, a line that is not the coordinator's: refused.
        w.hub.phone.handle(frame(.fetchFile(line: answer.id, name: "hosts", op: UUID())))
        w.hub.phone.handle(frame(.fetchFile(line: answer.id, name: "secret.pdf", op: UUID())))
        let own = TeamLine(kind: .user, text: "`report.pdf`")
        w.team.append(own, project: w.shop.path)
        w.hub.phone.handle(frame(.fetchFile(line: own.id, name: "report.pdf", op: UUID())))
        #expect(w.files.count == 1 && w.notices.count == 3)
    }
}
