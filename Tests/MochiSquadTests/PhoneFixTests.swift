import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The iPhone ↔ Mac link after the review of 28 November: the Mac's inbox per pairing and message id, squad-bound
/// messages and routines, complete decisions before quick actions, and what the phone is offered.
/// Everything runs on temporary folders, without a network, a session or a scheduled job.
@MainActor @Suite struct PhoneFixTests {
    final class Sent { var messages = [LinkMessage]() }

    struct World {
        let home: URL
        let settings: SettingsStore
        let agents: AgentStore
        let routines: RoutineStore
        let team: TeamLog
        let manager: SessionManager
        let hub: MessengerHub
        let sent: Sent
        let shop: URL
        var inbox: URL { home.appendingPathComponent("phone-inbox.json") }

        var receipts: [LinkMessage] { sent.messages.filter { if case .receipt = $0 { return true }; return false } }
        var notices: [String] {
            sent.messages.compactMap { if case .chat(let line) = $0, line.kind == .notice { return line.text }; return nil }
        }
    }

    /// A squad "Shop" under its own folder, a paired phone, no coordinator unless asked for (so nothing is started).
    private func world(routines list: [Routine] = [], coordinator: Bool = false, folder: String = "A") throws -> World {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent("mochi-phonefix-" + UUID().uuidString)
        let shop = home.appendingPathComponent(folder).appendingPathComponent("Shop", isDirectory: true)
        try fm.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        settings.value.onboarded = true
        _ = settings.addProject(shop)
        settings.messengers.project = shop.path
        settings.messengers.phone = .init(mac: UUID(), device: "Test iPhone")
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        if coordinator { agents.save(Agent(name: "Mochi", job: "", project: shop.path, isCoordinator: true)) }
        let routineFile = home.appendingPathComponent("routines.json")
        try JSONFile.save(list, to: routineFile)
        let routines = RoutineStore(file: routineFile, runFile: home.appendingPathComponent("runs.jsonl"))
        let team = TeamLog(folder: home)
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        let hub = MessengerHub(manager: manager, settings: settings, team: team, phoneInbox: home.appendingPathComponent("phone-inbox.json"))
        hub.routines = routines
        let sent = Sent()
        hub.phone.onSend = { sent.messages.append($0) }
        return World(home: home, settings: settings, agents: agents, routines: routines, team: team, manager: manager, hub: hub,
                     sent: sent, shop: shop)
    }

    private func frame(_ message: LinkMessage) -> Frame { Frame(from: .phone, message: message) }

    // MARK: 14, 17, 36, 61 · the inbox

    /// A copy of a message (its receipt got lost, the phone sent it again) is confirmed with the state it has and
    /// handed on once, also after the Mac restarted; a squad chat line of another squad gets no receipt.
    @Test func aCopyIsConfirmedWithItsStateAndHandledOnceAcrossARestart() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let link = PhoneLink(settings: w.settings, secrets: .init(read: { _ in nil }, save: { _, _ in true }, delete: { _ in }),
                             useCloud: false, inbox: w.inbox)
        var handled = [UUID]()
        link.onMessage = { handled.append($0.id) }
        var sent = [LinkMessage]()
        link.onSend = { sent.append($0) }
        let line = ChatLine(kind: .user, from: "", text: "#report today")
        link.handle(frame(.chat(line)))
        link.handle(frame(.chat(line)))
        #expect(handled == [line.id])
        #expect(sent == [.receipt(chat: line.id, read: false), .receipt(chat: line.id, read: false)])
        // Taken up: "read", and a copy now says "read" too.
        link.mark(line.id, .handed)
        link.handle(frame(.chat(line)))
        #expect(sent.suffix(2) == [.receipt(chat: line.id, read: true), .receipt(chat: line.id, read: true)])
        // A line of the squad chat the phone never sent (another squad's broadcast) gets nothing.
        let before = sent.count
        link.mark(UUID(), .handed)
        #expect(sent.count == before)

        // The Mac restarts: the inbox on disk still knows the message.
        let again = PhoneLink(settings: w.settings, secrets: .init(read: { _ in nil }, save: { _, _ in true }, delete: { _ in }),
                              useCloud: false, inbox: w.inbox)
        var after = [UUID]()
        again.onMessage = { after.append($0.id) }
        var copies = [LinkMessage]()
        again.onSend = { copies.append($0) }
        again.handle(frame(.chat(line)))
        #expect(after.isEmpty && copies == [.receipt(chat: line.id, read: true)])
        // More than 500 other messages do not make it forget (the old set in memory was emptied then).
        for _ in 0..<600 { again.handle(frame(.chat(ChatLine(kind: .user, from: "", text: "x")))) }
        again.handle(frame(.chat(line)))
        #expect(!after.contains(line.id) && copies.last == .receipt(chat: line.id, read: true))
        // A newly paired phone starts with an empty inbox.
        w.settings.messengers.phone = .init(mac: UUID(), device: "Other iPhone")
        again.handle(frame(.chat(line)))
        #expect(after.last == line.id)
    }

    /// A message that waited when the Mac quit (logged in the squad chat, queue in memory gone) is handed on after
    /// the start instead of being refused as known; one that is too old by then is not started, and the phone hears so.
    @Test func whatWaitedWhenTheMacQuitIsHandedOnAfterTheStart() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let young = ChatLine(kind: .user, from: "", text: "Please check the shop", squad: SquadID.of(path: w.shop.path))
        w.hub.phone.handle(frame(.chat(young)))
        // In the squad chat once, still only "received": no coordinator took it up.
        #expect(w.team.recent(project: w.shop.path).filter { $0.id == young.id }.count == 1)
        #expect(w.hub.phone.inbox.state(of: young.id, pairing: w.settings.messengers.phone!.mac.uuidString) == .received)
        let relayedBefore = w.team.recent(project: w.shop.path).count
        // In the same run it is on its way already: a resume does not take it up a second time (finding I01).
        w.hub.resumePhoneMessages()
        #expect(w.team.recent(project: w.shop.path).count == relayedBefore)
        // The start after a restart (a new hub on the same inbox): the young message goes to the squad again (here: "no
        // coordinator yet"), without a second line in the squad chat.
        let restarted = MessengerHub(manager: w.manager, settings: w.settings, team: w.team, phoneInbox: w.inbox)
        restarted.routines = w.routines
        var sent = [LinkMessage]()
        restarted.phone.onSend = { sent.append($0) }
        restarted.resumePhoneMessages(only: [young.id])
        let lines = w.team.recent(project: w.shop.path)
        #expect(lines.filter { $0.id == young.id }.count == 1)
        #expect(lines.count == relayedBefore + 1 && lines.last?.kind == .notice)
        // Hours later it is not started any more: marked as failed, and the phone is told.
        let later = MessengerHub(manager: w.manager, settings: w.settings, team: w.team, phoneInbox: w.inbox)
        later.phone.onSend = { sent.append($0) }
        sent = []
        later.resumePhoneMessages(now: Date().addingTimeInterval(2 * 3600))
        #expect(later.phone.inbox.state(of: young.id, pairing: w.settings.messengers.phone!.mac.uuidString) == .failed)
        #expect(sent.contains { if case .chat(let line) = $0 { return line.text.contains("Please check the shop") }; return false })
        #expect(sent.contains(.receipt(chat: young.id, read: false, failed: true)))
    }

    /// B06, Mac side: a message that announced a file and was still waiting for it when the Mac quit goes on after
    /// the start with the file attached, once the phone has sent it again, not as bare text.
    @Test func aMessageWaitingForItsFileWhenTheMacQuitGoesOnWithTheFile() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let squad = SquadID.of(path: w.shop.path)
        let line = ChatLine(kind: .user, from: "", text: "Hier die Rechnung", squad: squad, files: ["rechnung.pdf"])
        w.hub.phone.handle(frame(.chat(line)))
        #expect(!w.team.recent(project: w.shop.path).contains { $0.id == line.id })
        let restarted = MessengerHub(manager: w.manager, settings: w.settings, team: w.team, phoneInbox: w.inbox)
        restarted.routines = w.routines
        restarted.resumePhoneMessages(only: [line.id])
        // Not handed on without the file …
        #expect(!w.team.recent(project: w.shop.path).contains { $0.id == line.id })
        // … and with it once the phone sends it again.
        for piece in try #require(FilePart.pieces(of: Data("%PDF-1.4 test".utf8), name: "rechnung.pdf", kind: .document, chat: line.id, squad: squad)) {
            restarted.phone.handle(frame(.file(piece)))
        }
        #expect(w.team.recent(project: w.shop.path).contains { $0.id == line.id && $0.text.contains("rechnung.pdf") })
    }

    // MARK: 15 · messages bound to their squad

    @Test(.language(.en)) func aMessageWrittenToAnotherSquadIsNotPassedOn() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        // Written while the phone showed /…/B/Shop; the Mac is in /…/A/Shop now: same name, another squad.
        let other = w.home.appendingPathComponent("B/Shop").path
        let line = ChatLine(kind: .user, from: "", text: "Deploy the shop", squad: SquadID.of(path: other))
        w.hub.phone.handle(frame(.chat(line)))
        #expect(!w.team.recent(project: w.shop.path).contains { $0.id == line.id })
        #expect(w.receipts.last == .receipt(chat: line.id, read: false, refused: true))
        #expect(w.notices.contains { $0.contains("another squad") })
        // A copy stays refused, and an older phone's line without a squad still reaches the current squad.
        w.hub.phone.handle(frame(.chat(line)))
        #expect(w.receipts.last == .receipt(chat: line.id, read: false, refused: true))
        let old = ChatLine(kind: .user, from: "", text: "Hello")
        w.hub.phone.handle(frame(.chat(old)))
        #expect(w.team.recent(project: w.shop.path).contains { $0.id == old.id })
    }

    // MARK: 16, 64 · routines from the phone

    @Test(.language(.en)) func aRoutineForASquadOfTheSameNameOrWithTooLongATaskIsNotSaved() throws {
        let w = try world(coordinator: true)
        defer { try? FileManager.default.removeItem(at: w.home) }
        let other = SquadID.of(path: w.home.appendingPathComponent("B/Shop").path)
        // The folder name matches, the squad does not.
        w.hub.phone.handle(frame(.saveRoutine(task: "Report", hour: 8, minute: 0, days: [], squad: "Shop", squadID: other)))
        #expect(w.routines.routines.isEmpty && w.notices.last?.contains("another squad") == true)
        // The whole task or nothing: one character over the limit is refused, not cut.
        let long = String(repeating: "a", count: TeamSnapshot.maxRoutineTask) + "!"
        w.hub.phone.handle(frame(.saveRoutine(task: long, hour: 8, minute: 0, days: [], squad: "Shop", squadID: SquadID.of(path: w.shop.path))))
        #expect(w.routines.routines.isEmpty && w.notices.last?.contains("\(TeamSnapshot.maxRoutineTask) characters") == true)
        // An older phone that names only another folder is refused as before.
        w.hub.phone.handle(frame(.saveRoutine(task: "Report", hour: 8, minute: 0, days: [], squad: "Blog")))
        #expect(w.routines.routines.isEmpty)
    }

    // MARK: 39 · nothing of archived agents

    @Test(.language(.en)) func thePhoneIsOfferedNoRoutinesOfArchivedOrSleepingAgents() throws {
        var mira = Agent(name: "Mira", job: "", project: "")
        var otto = Agent(name: "Otto", job: "", project: "")
        func routine(_ agent: Agent, sleeping: Bool? = nil) -> Routine {
            var routine = Routine(agent: agent)
            routine.active = true; routine.sleeping = sleeping; routine.task = "Check"
            return routine
        }
        let w0 = try world()
        defer { try? FileManager.default.removeItem(at: w0.home) }
        mira = Agent(name: "Mira", job: "", project: w0.shop.path)
        otto = Agent(name: "Otto", job: "", project: w0.shop.path)
        var archived = Agent(name: "Ada", job: "", project: w0.shop.path)
        archived.archived = true
        let list = [routine(mira), routine(otto, sleeping: true), routine(archived)]
        try JSONFile.save(list, to: w0.home.appendingPathComponent("routines.json"))
        let store = RoutineStore(file: w0.home.appendingPathComponent("routines.json"), runFile: w0.home.appendingPathComponent("runs.jsonl"))
        for agent in [mira, otto, archived] { w0.agents.save(agent) }
        w0.hub.routines = store
        #expect(w0.hub.phoneRoutines(in: w0.shop).map(\.agentID) == [mira.id])
        // An old list on the phone still shows the archived one: starting it is refused before anything runs.
        w0.hub.phone.handle(frame(.startRoutine(list[2].id)))
        #expect(w0.notices.last?.contains("no longer be started") == true && store.testing.isEmpty)
    }

    // MARK: 11, 12, 13, 65 · decisions the phone shows whole

    @Test func aSuggestionTravelsWholeAndWithoutQuickActionMarks() {
        let text = String(repeating: "Why it helps. ", count: 28)
        let task = String(repeating: "Step. ", count: 333) + "Last step: run the tests."
        let idea = Idea(id: "idea-x", time: Timestamp.string(Date()), text: text, task: task, agent: UUID().uuidString, agentName: "Otto",
                        project: "/tmp/A/Shop")
        let approval = Pulse.approval(idea, coordinator: "Mochi", avatar: "x")
        // Everything "Do it" hands over is on the phone, up to the last step.
        #expect(approval.context.contains(Pulse.handover(idea)) && approval.context.hasSuffix("Last step: run the tests."))
        #expect(approval.complete && approval.options.map(\.key) == ["yes", "later", "no"])
        // No marks an older iPhone could turn into "Do it" on a notification that shows 300 characters.
        #expect(approval.options.allSatisfy { $0.allow == nil })
        // A task too long to travel whole is not offered for "Do it" at all.
        let huge = Idea(id: "idea-y", time: idea.time, text: text, task: String(repeating: "a", count: Approval.maxContext),
                        agent: idea.agent, agentName: "Otto", project: idea.project)
        #expect(Pulse.approval(huge, coordinator: "Mochi", avatar: "x").options.map(\.key) == ["later", "no"])
    }

    @Test func quickActionsOnlyForShortEverydayApprovals() {
        let agent = Agent(name: "Otto", job: "", project: "/tmp/A/Shop")
        let options = [ClientPrompt.Option(key: "1", label: "Yes"), .init(key: "2", label: "Yes, and don't ask again for npm commands"),
                       .init(key: "3", label: "No, and tell Claude what to do differently (esc)")]
        let short = MessengerHub.approval(ClientPrompt(context: ["Bash command", "npm test"], options: options),
                                          agent: agent, session: UUID(), since: nil)
        #expect(short.allowOption?.key == "1" && short.denyOption?.key == "3" && short.complete)
        // A plan of many lines: the notification would end after a few, so the marks stay off; the card shows it all.
        let plan = (1...12).map { "step \($0): check part \($0) of the shop" }
        let long = MessengerHub.approval(ClientPrompt(context: ["Bash command"] + plan, options: options), agent: agent, session: UUID(), since: nil)
        #expect(long.allowOption == nil && long.denyOption == nil && long.complete && long.context.contains("step 12"))
        // The folder question carries the whole path and its kind, so the phone words it itself and two "Shop"s differ.
        let trust = ClientPrompt(context: ["Do you trust the files in this folder?", "/tmp/A/Shop"],
                                 options: [.init(key: "1", label: "Yes, I trust this folder"), .init(key: "2", label: "No, exit")])
        let folder = MessengerHub.approval(trust, agent: agent, session: UUID(), since: nil)
        #expect(folder.folder == "/tmp/A/Shop" && folder.kind == "folder")
    }
}
