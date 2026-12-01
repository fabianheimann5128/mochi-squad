import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Telegram and WhatsApp beyond text (0.3.4): files only from the app's own folder, photos into the squad, each
/// question asked once, buttons and "1"/"2" stand for exactly what they were made for. No helper runs.
@MainActor @Suite struct MessengerExtrasTests {
    private func hub() throws -> (MessengerHub, URL, URL) {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-msgx-" + UUID().uuidString)
        let shop = home.appendingPathComponent("Shop", isDirectory: true)
        try FileManager.default.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        settings.value.onboarded = true
        _ = settings.addProject(shop)
        settings.messengers.project = shop.path
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let team = TeamLog(folder: home)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        return (MessengerHub(manager: manager, settings: settings, team: team, phoneInbox: home.appendingPathComponent("phone-inbox.json")), home, shop)
    }

    private func approval(_ id: String, quick: Bool = true) -> Approval {
        Approval(id: id, agent: "Otto", avatar: "", permission: true, context: "rm -rf build",
                 options: [.init(key: "1", title: "Erlauben", allow: quick ? true : nil), .init(key: "3", title: "Ablehnen", allow: quick ? false : nil)])
    }

    @Test func aFileEventCountsOnlyFromTheAppsOwnFolder() throws {
        let folder = try #require(MessengerFile.folder(base: FileManager.default.temporaryDirectory.appendingPathComponent("mx-" + UUID().uuidString)))
        #expect(folder.lastPathComponent == "Messenger files")
        #expect(MessengerFile(["kind": "photo", "path": "/etc/hosts", "name": "x"]) == nil)
        #expect(MessengerFile(["kind": "script", "path": "/tmp/a", "name": "x"]) == nil)
        let name = MessengerFile(kind: .document, url: URL(fileURLWithPath: "/tmp/a"), name: "../../evil.pdf", caption: "").name
        #expect(name == "evil.pdf")
    }

    @Test func tokensStandForWhatTheyWereMadeFor() {
        var actions = MessengerActions()
        let a = actions.token(for: .answer(approval: "q1", option: "1"), prefix: "a")
        let f = actions.token(for: .answer(approval: "q2", option: "1"), prefix: "f")
        #expect(a != f && a.utf8.count <= 64)
        #expect(actions.action(for: a) == .answer(approval: "q1", option: "1"))
        #expect(actions.action(for: "a:1") == nil)
        // Only the latest 200 are kept.
        for _ in 0..<210 { _ = actions.token(for: .answer(approval: "x", option: "1"), prefix: "a") }
        #expect(actions.action(for: a) == nil)
    }

    @Test func eachQuestionIsAskedOnceAndOnlyOnMessengersHeardFromRecently() throws {
        let (hub, home, _) = try hub()
        defer { try? FileManager.default.removeItem(at: home) }
        hub.askOnMessengers([approval("q1")])
        #expect(hub.actions.asked.isEmpty)
        hub.lastHeard["WhatsApp"] = Date()
        hub.askOnMessengers([approval("q1"), approval("q2", quick: false), approval("idea-1")])
        // Only the everyday question with a clear allow and no; not a careful one, not a suggestion.
        #expect(hub.actions.asked == ["q1"])
        #expect(hub.actions.numbered?.approval == "q1" && hub.actions.numbered?.allow == "1" && hub.actions.numbered?.deny == "3")
        #expect(hub.actions.queued.isEmpty)
        let before = hub.actions.numbered?.since
        hub.askOnMessengers([approval("q1")])
        #expect(hub.actions.numbered?.since == before)
        // Answered on the Mac meanwhile: forgotten.
        hub.askOnMessengers([])
        #expect(hub.actions.asked.isEmpty && hub.actions.numbered == nil && hub.actions.queued.isEmpty)
    }

    @Test func aOneAnswersTheWaitingQuestionOnlyOnce() throws {
        let (hub, home, _) = try hub()
        defer { try? FileManager.default.removeItem(at: home) }
        hub.actions.numbered = .init(approval: "q1", allow: "1", deny: "3")
        hub.receiveText("1", from: "WhatsApp")
        #expect(hub.actions.numbered == nil)
        // A second "1" is an ordinary message now, not an answer.
        hub.receiveText("1", from: "WhatsApp")
        #expect(hub.actions.numbered == nil)
    }

    @Test func aPhotoFromAMessengerLandsInTheSquadUnderItsName() throws {
        let (hub, home, shop) = try hub()
        defer { try? FileManager.default.removeItem(at: home) }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
        try Data([1, 2, 3]).write(to: temp)
        hub.receiveFile(MessengerFile(kind: .photo, url: temp, name: "Heizung.jpg", caption: "Was heißt das?"), from: "Telegram")
        #expect(FileManager.default.fileExists(atPath: shop.appendingPathComponent(Attachments.folder).appendingPathComponent("Heizung.jpg").path))
        #expect(!FileManager.default.fileExists(atPath: temp.path))
        #expect(hub.lastHeard["Telegram"] != nil)
    }

    @Test func voiceFailuresSayWhatToDoInOneSentence() {
        for failure in [VoiceNote.Failure.notAllowed, .notOnDevice, .unreadable, .empty] {
            #expect(!failure.reply.isEmpty && failure.reply.split(separator: ".").count <= 3)
        }
        #expect(VoiceNote.message("Schick mir die Rechnung").contains("Schick mir die Rechnung"))
    }

    @Test func anUnreadableVoiceFileIsSaidSoWithoutAsking() async throws {
        let junk = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".ogg")
        try Data("not audio".utf8).write(to: junk)
        let result = await VoiceNote.transcribe(junk, locale: Locale(identifier: "de_DE"), serverAllowed: false)
        #expect(result == .failure(.unreadable))
    }
}
