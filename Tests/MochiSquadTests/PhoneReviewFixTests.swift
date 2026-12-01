import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The Mac's part of the iPhone fixes after the review of 29 November (I01, I02, I04, I05, I08, I09, I11, I13, I15,
/// I17, I18). Temporary folders, made-up messages and squads only: no session, no client, no routine runs.
@MainActor @Suite struct PhoneReviewFixTests {
    final class Sent { var messages = [LinkMessage]() }

    @MainActor struct World {
        let home: URL
        let settings: SettingsStore
        let team: TeamLog
        let manager: SessionManager
        let hub: MessengerHub
        let sent: Sent
        let shop: URL
        var inbox: URL { home.appendingPathComponent("phone-inbox.json") }
        var pairing: String { settings.messengers.phone!.mac.uuidString }
        var notices: [PhoneLine] { sent.messages.compactMap { if case .chat(let line) = $0, line.kind == .notice { return line }; return nil } }
        var receipts: [LinkMessage] { sent.messages.filter { if case .receipt = $0 { return true }; return false } }
    }

    private func world(inbox: URL? = nil, coordinator: Bool = false) throws -> World {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent("mochi-phonereview-" + UUID().uuidString)
        let shop = home.appendingPathComponent("A").appendingPathComponent("Shop", isDirectory: true)
        try fm.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        settings.value.onboarded = true
        _ = settings.addProject(shop)
        settings.messengers.project = shop.path
        settings.messengers.phone = .init(mac: UUID(), device: "Test iPhone")
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        if coordinator { agents.save(Agent(name: "Mochi", job: "", project: shop.path, isCoordinator: true)) }
        let routineFile = home.appendingPathComponent("routines.json")
        try JSONFile.save([Routine](), to: routineFile)
        let routines = RoutineStore(file: routineFile, runFile: home.appendingPathComponent("runs.jsonl"))
        let team = TeamLog(folder: home)
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        let hub = MessengerHub(manager: manager, settings: settings, team: team, phoneInbox: inbox ?? home.appendingPathComponent("phone-inbox.json"))
        hub.routines = routines
        let sent = Sent()
        hub.phone.onSend = { sent.messages.append($0) }
        return World(home: home, settings: settings, team: team, manager: manager, hub: hub, sent: sent, shop: shop)
    }

    private func frame(_ message: LinkMessage) -> Frame { Frame(from: .phone, message: message) }

    // MARK: I01 · a message that arrives right after the start

    /// The auditor's case: the link opens, a message arrives within the three seconds and waits (busy coordinator);
    /// the resume must not take it up a second time.
    @Test func aMessageArrivingRightAfterTheStartIsNotResumedASecondTime() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let squad = SquadID.of(path: w.shop.path)
        // What waited from before: noted on disk, then the Mac "restarts" (a new hub on the same inbox).
        let old = PhoneLine(kind: .user, from: "", text: "Old task", squad: squad)
        #expect(w.hub.phone.inbox.receive(old, pairing: w.pairing))
        let restarted = MessengerHub(manager: w.manager, settings: w.settings, team: w.team, phoneInbox: w.inbox)
        var sent = [LinkMessage]()
        restarted.phone.onSend = { sent.append($0) }
        let backlog = Set(restarted.phone.unfinished().map(\.id))
        #expect(backlog == [old.id])
        // Within the three seconds: a new message arrives and is handled in this run.
        let fresh = PhoneLine(kind: .user, from: "", text: "New task", squad: squad)
        restarted.phone.handle(frame(.chat(fresh)))
        #expect(restarted.phone.unfinished().map(\.id).contains(fresh.id))
        let before = w.team.recent(project: w.shop.path).filter { $0.text.contains("no coordinator") || $0.kind == .notice }.count
        restarted.resumePhoneMessages(only: backlog)
        // Only the old one was taken up again (one more "no coordinator" notice), the new one not a second time.
        let after = w.team.recent(project: w.shop.path).filter { $0.text.contains("no coordinator") || $0.kind == .notice }.count
        #expect(after == before + 1)
        #expect(w.team.recent(project: w.shop.path).filter { $0.id == fresh.id }.count == 1)
        // Without a backlog filter the arrival set still keeps the new one out.
        let again = w.team.recent(project: w.shop.path).count
        restarted.resumePhoneMessages()
        #expect(w.team.recent(project: w.shop.path).count == again + 1)  // the old one once more (no coordinator), not the new one
    }

    // MARK: I02 · nothing confirmed that is not on disk

    @Test func aMessageThatCannotBeSavedIsNeitherConfirmedNorHandledOn() throws {
        // The inbox's folder is a plain file: nothing can be written there.
        let blocker = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-blocker-" + UUID().uuidString)
        try Data("x".utf8).write(to: blocker)
        defer { try? FileManager.default.removeItem(at: blocker) }
        let w = try world(inbox: blocker.appendingPathComponent("phone-inbox.json"))
        defer { try? FileManager.default.removeItem(at: w.home) }
        var handled = [UUID]()
        w.hub.phone.onMessage = { handled.append($0.id) }
        let line = PhoneLine(kind: .user, from: "", text: "Deploy", squad: SquadID.of(path: w.shop.path))
        w.hub.phone.handle(frame(.chat(line)))
        #expect(handled.isEmpty && w.receipts.isEmpty)
        #expect(w.notices.last?.word == NoticeWord(.notSaved))
        // Not even memory pretends to have it: a copy later is a new attempt.
        #expect(w.hub.phone.inbox.state(of: line.id, pairing: w.pairing) == nil)
        // A fresh inbox on the same path has nothing either.
        #expect(PhoneInbox(file: blocker.appendingPathComponent("phone-inbox.json")).state(of: line.id, pairing: w.pairing) == nil)
    }

    // MARK: I08, I17 · states on disk

    @Test func aPassedMessageIsNeverResumedAndWaitingOnesAreNeverDropped() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-inbox-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: home) }
        let file = home.appendingPathComponent("phone-inbox.json")
        let inbox = PhoneInbox(file: file)
        let line = PhoneLine(kind: .user, from: "", text: "#report")
        #expect(inbox.receive(line, pairing: "p"))
        #expect(inbox.update(line.id, to: .passed, pairing: "p"))
        // In the session or the routine is starting: not "waiting" any more, also not after a restart.
        let again = PhoneInbox(file: file)
        #expect(again.state(of: line.id, pairing: "p") == .passed && again.unfinished(pairing: "p").isEmpty)
        #expect(!again.update(line.id, to: .received, pairing: "p"))
        #expect(again.update(line.id, to: .handed, pairing: "p"))
        // Above the limit the oldest settled entries go; one that still waits stays, however old within the week.
        let now = Date()
        let waiting = PhoneInbox.Entry(id: UUID(), state: .received, time: now.addingTimeInterval(-86_400), text: "x", squad: nil)
        let settled = (0..<PhoneInbox.maxEntries).map { PhoneInbox.Entry(id: UUID(), state: .handed, time: now.addingTimeInterval(Double($0)), text: nil, squad: nil) }
        let pruned = PhoneInbox.pruned(.init(pairing: "p", entries: [waiting] + settled + [waiting].map { _ in
            PhoneInbox.Entry(id: UUID(), state: .handed, time: now, text: nil, squad: nil) }), now: now)
        #expect(pruned.entries.count == PhoneInbox.maxEntries && pruned.entries.contains(waiting))
        // Older than the week: settled ones leave.
        let old = PhoneInbox.Entry(id: UUID(), state: .failed, time: now.addingTimeInterval(-PhoneInbox.keep - 1), text: nil, squad: nil)
        #expect(PhoneInbox.pruned(.init(pairing: "p", entries: [old]), now: now).entries.isEmpty)
    }

    // MARK: I09 · "not passed on", and receipts again on a new connection

    @Test func aFailedMessageSaysSoAndReceiptsAreSentAgainOnHello() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let line = PhoneLine(kind: .user, from: "", text: "Report", squad: SquadID.of(path: w.shop.path))
        w.hub.phone.handle(frame(.chat(line)))
        w.hub.phone.mark(line.id, .failed)
        #expect(w.receipts.last == .receipt(chat: line.id, read: false, failed: true))
        // A copy gets the same.
        w.hub.phone.handle(frame(.chat(line)))
        #expect(w.receipts.last == .receipt(chat: line.id, read: false, failed: true))
        // The phone connects again: the latest state of its recent messages comes once more (a lost receipt).
        let read = PhoneLine(kind: .user, from: "", text: "Status", squad: line.squad)
        w.hub.phone.handle(frame(.chat(read)))
        w.hub.phone.mark(read.id, .handed)
        w.sent.messages = []
        w.hub.phone.handle(frame(.hello(device: "Test iPhone", app: "1.0", binds: true)))
        #expect(w.receipts.contains(.receipt(chat: line.id, read: false, failed: true)))
        #expect(w.receipts.contains(.receipt(chat: read.id, read: true)))
    }

    // MARK: I11 · a newer phone's message without a squad

    @Test func aBindingPhonesMessageWithoutASquadIsNotPassedOn() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        // An older phone (no "binds" in its hello): its line without a squad reaches the current squad, as before.
        let old = PhoneLine(kind: .user, from: "", text: "Hello")
        w.hub.phone.handle(frame(.chat(old)))
        #expect(w.team.recent(project: w.shop.path).contains { $0.id == old.id })
        // A newer phone said it binds every message: one without a squad was written before it knew the target.
        w.hub.phone.handle(frame(.hello(device: "Test iPhone", app: "1.0", binds: true)))
        let unbound = PhoneLine(kind: .user, from: "", text: "Deploy")
        w.hub.phone.handle(frame(.chat(unbound)))
        #expect(!w.team.recent(project: w.shop.path).contains { $0.id == unbound.id })
        #expect(w.receipts.last == .receipt(chat: unbound.id, read: false, refused: true))
        #expect(w.notices.last?.word == NoticeWord(.unbound))
        // And its routine without a squad id is not saved either (a squad with a coordinator; nothing is started).
        let r = try world(coordinator: true)
        defer { try? FileManager.default.removeItem(at: r.home) }
        r.hub.phone.handle(frame(.hello(device: "Test iPhone", app: "1.0", binds: true)))
        r.hub.phone.handle(frame(.saveRoutine(task: "Report", hour: 8, minute: 0, days: [], squad: "Shop")))
        #expect(r.notices.last?.word == NoticeWord(.routineNotSavedOtherSquad) && r.hub.routines?.routines.isEmpty == true)
    }

    // MARK: I15 · an answer that was not taken

    @Test func anAnswerThatWasNotTakenIsNamedWithTheNextList() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        w.hub.phone.handle(frame(.answer(approval: "gone", option: "1")))
        #expect(w.notices.last?.word == NoticeWord(.questionNotOpen))
        #expect(w.sent.messages.contains(.approvals([], refused: ["gone"])))
    }

    // MARK: I04 · a question without its beginning

    @Test func aQuestionWhoseStartScrolledAwayIsAnsweredOnTheMacOnly() {
        // The auditor's harmless plan: twelve check lines above the answers, no frame above them.
        let plan = (1...12).map { "check \($0): look at part \($0)" }
        let options = ["❯ 1. Yes", "2. No, and tell Claude what to do differently (esc)"]
        let cut = TerminalPromptScanner.parse(["Bash command"] + plan + ["", "Do you want to proceed?"] + options)
        #expect(cut?.complete == false)
        // With the frame's top on the screen and everything below it kept: complete.
        let whole = TerminalPromptScanner.parse(["Earlier output", "─────────", "Bash command", "", "npm test", "Run the tests", "",
                                                 "Do you want to proceed?"] + options)
        #expect(whole?.complete == true && whole?.context == ["Bash command", "npm test", "Run the tests", "Do you want to proceed?"])
        // A frame's top that the trimming emptied is passed as a start.
        let boxed = TerminalPromptScanner.parse(["Earlier output", "", "Bash command", "npm test", "Do you want to proceed?"] + options, starts: [1])
        #expect(boxed?.complete == true && boxed?.context.first == "Bash command")
        // On the phone: shortened, no quick actions, and an answer from it is refused.
        let agent = Agent(name: "Otto", job: "", project: "/tmp/A/Shop")
        let approval = MessengerHub.approval(cut!, agent: agent, session: UUID(), since: nil)
        #expect(!approval.complete && approval.allowOption == nil)
        let fine = MessengerHub.approval(whole!, agent: agent, session: UUID(), since: nil)
        #expect(fine.complete)
        // A known question in plain words (the trust question) needs no beginning of the console, only its folder.
        let trust = ClientPrompt(context: ["/tmp/A/Shop", "Do you trust the files in this folder?"],
                                 options: [.init(key: "1", label: "Yes, I trust this folder"), .init(key: "2", label: "No, exit")], complete: false)
        #expect(MessengerHub.approval(trust, agent: agent, session: UUID(), since: nil).complete)
        let nameless = ClientPrompt(context: ["Do you trust the files in this folder?"],
                                    options: [.init(key: "1", label: "Yes, I trust this folder"), .init(key: "2", label: "No, exit")])
        #expect(!MessengerHub.approval(nameless, agent: agent, session: UUID(), since: nil).complete)
    }

    // MARK: I05 · the folder decision

    @Test func aFolderQuestionHasNoLockScreenAnswersAndCarriesItsWholePath() {
        let agent = Agent(name: "Luna", job: "", project: "/tmp/A/Shop")
        func ask(_ path: String) -> ClientPrompt {
            ClientPrompt(context: [path, "Do you trust the files in this folder?"],
                         options: [.init(key: "1", label: "Yes, I trust this folder"), .init(key: "2", label: "No, exit")])
        }
        let a = MessengerHub.approval(ask("/tmp/A/Shop"), agent: agent, session: UUID(), since: nil)
        let b = MessengerHub.approval(ask("/tmp/B/Shop"), agent: agent, session: UUID(), since: nil)
        #expect(a.allowOption == nil && a.denyOption == nil && b.allowOption == nil)
        #expect(a.folder == "/tmp/A/Shop" && b.folder == "/tmp/B/Shop" && a.id != b.id)
    }

    // MARK: I13 · the Mac card's wording

    @Test func aLastingPermissionKeepsTheProgramsWordsOnTheMac() {
        #expect(PromptCard.wording("Yes, allow all future runs of this check") == ("Yes, allow all future runs of this check", nil))
        #expect(PromptCard.wording("Yes, allow all edits during this session (shift+tab)").title == PromptWording.answer(.allowForSession, t))
    }

    // MARK: I18 · notices the phone words itself

    @Test(.language(.en)) func noticesForThePhoneCarryTheirKey() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let other = PhoneLine(kind: .user, from: "", text: "Deploy", squad: SquadID.of(path: "/tmp/B/Shop"))
        w.hub.phone.handle(frame(.chat(other)))
        let notice = try #require(w.notices.last)
        #expect(notice.word == NoticeWord(.otherSquad, ["Shop"]))
        #expect(notice.shown { _, de in de }.contains("anderen Squad") && notice.text.contains("another squad"))
        // A suggestion answered from the phone: the squad chat line carries the key, the history passes it on.
        w.team.notice(NoticeWord(.ideaLater, ["", "phone"]), project: w.shop.path)
        let line = try #require(w.team.recent(project: w.shop.path).last)
        #expect(line.text == "💡 Later (from the iPhone): the suggestion comes back in three hours." && line.word?.notice == .ideaLater)
        // Old squad chat lines without a key still read.
        let decoded = try JSONFile.decoder.decode(TeamLine.self, from: Data(#"{"id":"9A6B1C52-4D3E-4F5A-8B7C-1D2E3F4A5B6C","kind":"notice","from":"","text":"x","date":"2026-11-29T10:00:00Z"}"#.utf8))
        #expect(decoded.word == nil)
        // The suggestion's frame travels as parts; the handover text stays the same for the agent.
        let idea = Idea(id: "idea-z", time: Timestamp.string(Date()), text: "Why", task: "Run the tests.", agent: UUID().uuidString,
                        agentName: "Otto", project: "/tmp/A/Shop")
        let approval = Pulse.approval(idea, coordinator: "Mochi", avatar: "")
        #expect(approval.ideaParts?.task == "Run the tests." && approval.context.hasSuffix(Pulse.handover(idea)))
        #expect(approval.shownContext { _, de in de }.contains("Auftrag an Otto:\nRun the tests."))
    }
}
