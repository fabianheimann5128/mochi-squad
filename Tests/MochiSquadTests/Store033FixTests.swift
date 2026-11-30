import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The review of 30 November (iPhone 0.3.3 build 5), Mac side: what goes to the phone is bound to the pairing and the
/// squad it was made for, a routine request runs once across copies and restarts, and nothing runs whose state could
/// not be written. Temporary folders only; no network, no session, no routine helper.
@MainActor @Suite(.serialized) struct Store033FixTests {
    final class Sent { var messages = [LinkMessage]() }

    struct World {
        let home: URL
        let settings: SettingsStore
        let routines: RoutineStore
        let team: TeamLog
        let hub: MessengerHub
        let sent: Sent
        let shop: URL
        var receipts: [LinkMessage] { sent.messages.filter { if case .receipt = $0 { return true }; return false } }
        var notices: [String] {
            sent.messages.compactMap { if case .chat(let line) = $0, line.kind == .notice { return line.text }; return nil }
        }
    }

    /// A squad "Shop" with a coordinator and a paired phone. `inbox`: where the phone inbox is written (a path that
    /// cannot be written makes every note fail).
    private func world(inbox: URL? = nil, routines list: [Routine] = []) throws -> World {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent("mochi-store033-" + UUID().uuidString)
        let shop = home.appendingPathComponent("A/Shop", isDirectory: true)
        try fm.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        settings.value.onboarded = true
        _ = settings.addProject(shop)
        settings.messengers.project = shop.path
        settings.messengers.phone = .init(mac: UUID(), device: "Test iPhone")
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        agents.save(Agent(name: "Mochi", job: "", project: shop.path, isCoordinator: true))
        let routineFile = home.appendingPathComponent("routines.json")
        try JSONFile.save(list, to: routineFile)
        let routines = RoutineStore(file: routineFile, runFile: home.appendingPathComponent("runs.jsonl"))
        let team = TeamLog(folder: home)
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        let hub = MessengerHub(manager: manager, settings: settings, team: team,
                               phoneInbox: inbox ?? home.appendingPathComponent("phone-inbox.json"))
        hub.routines = routines
        let sent = Sent()
        hub.phone.onSend = { sent.messages.append($0) }
        return World(home: home, settings: settings, routines: routines, team: team, hub: hub, sent: sent, shop: shop)
    }

    private func frame(_ message: LinkMessage) -> Frame { Frame(from: .phone, message: message) }

    /// A file where the inbox's folder would have to be: nothing can be written there.
    private func blockedInbox(in home: URL) throws -> URL {
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let blocker = home.appendingPathComponent("blocker")
        try Data("x".utf8).write(to: blocker)
        return blocker.appendingPathComponent("phone-inbox.json")
    }

    // MARK: A · bound to the pairing and the squad

    /// A history put together for one squad is not sent once the Mac has switched squads while it waited.
    @Test func aHistoryMadeForOneSquadIsNotSentAfterASwitch() async throws {
        let settings = SettingsStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("s-\(UUID()).json"), system: .en)
        let link = PhoneLink(settings: settings, secrets: .init(read: { _ in nil }, save: { _, _ in true }, delete: { _ in }), useCloud: false,
                             inbox: FileManager.default.temporaryDirectory.appendingPathComponent("i-\(UUID()).json"))
        var squad = "squad-A"
        link.squad = { squad }
        var sent = [LinkMessage]()
        link.onSend = { sent.append($0) }
        let gate = AsyncStream<Void>.makeStream()
        link.history = {
            var waiting = gate.stream.makeAsyncIterator()
            _ = await waiting.next()
            return [PhoneLine(kind: .coordinator, from: "Mochi", text: "Answer for A")]
        }
        link.sendState()
        // The history waits (file names are looked up); the user switches to squad B meanwhile.
        try await Task.sleep(for: .milliseconds(50))
        squad = "squad-B"
        gate.continuation.yield()
        gate.continuation.finish()
        try await Task.sleep(for: .milliseconds(100))
        #expect(!sent.contains { if case .history = $0 { return true }; return false })
        // Asked again for the new squad, it goes.
        link.history = { [PhoneLine(kind: .coordinator, from: "Mochi", text: "Answer for B")] }
        link.sendState()
        try await Task.sleep(for: .milliseconds(100))
        #expect(sent.contains { if case .history(let lines) = $0 { return lines.first?.text == "Answer for B" }; return false })
    }

    /// The same for a new pairing: work made for the old link is dropped.
    @Test func aLineMadeForTheOldPairingIsNotSentToTheNewOne() {
        let settings = SettingsStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("s-\(UUID()).json"), system: .en)
        var vault = [String: String]()
        let link = PhoneLink(settings: settings, secrets: .init(read: { vault[$0] }, save: { vault[$1] = $0; return true }, delete: { vault[$0] = nil }),
                             useCloud: false, inbox: FileManager.default.temporaryDirectory.appendingPathComponent("i-\(UUID()).json"))
        defer { link.stop() }
        link.squad = { "squad-A" }
        var sent = [LinkMessage]()
        link.onSend = { sent.append($0) }
        link.beginPairing()
        let bound = link.binding
        // The user shows a new code (the work iPhone is paired anew) before the line goes out.
        link.beginPairing()
        #expect(!link.send(PhoneLine(kind: .coordinator, from: "Mochi", text: "old"), boundTo: bound))
        #expect(link.send(PhoneLine(kind: .coordinator, from: "Mochi", text: "new"), boundTo: link.binding))
        #expect(sent.compactMap { if case .chat(let line) = $0 { return line.text }; return nil } == ["new"])
    }

    // MARK: A · requests that run once

    /// The same start request twice (iCloud brought it again), and once more after a restart of the Mac: one start.
    @Test func aRoutineStartRequestRunsOnceAlsoAfterARestart() throws {
        var routine = Routine(agent: Agent(name: "Mochi", job: "", project: ""))
        routine.active = true; routine.task = "Check"
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        var starts = [String]()
        w.hub.phone.onStartRoutine = { id, _ in starts.append(id) }
        let op = UUID()
        #expect(w.hub.phone.handle(frame(.startRoutine("r1", op: op))))
        #expect(w.hub.phone.handle(frame(.startRoutine("r1", op: op))))
        #expect(starts == ["r1"])
        // The copy was answered with the state the request has, not run again.
        #expect(w.receipts.filter { if case .receipt(let id, _, _, _) = $0 { return id == op }; return false }.count == 2)
        // A restart: a new link with the same inbox file knows the request.
        let again = PhoneLink(settings: w.settings, useCloud: false, inbox: w.home.appendingPathComponent("phone-inbox.json"))
        var later = [String]()
        again.onStartRoutine = { id, _ in later.append(id) }
        again.handle(frame(.startRoutine("r1", op: op)))
        #expect(later.isEmpty)
    }

    /// A request that cannot be noted on disk is not started, not confirmed, and stays in iCloud (handle says false).
    @Test func aRequestThatCannotBeNotedDoesNotRun() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-store033-" + UUID().uuidString)
        let w = try world(inbox: try blockedInbox(in: home))
        defer { try? FileManager.default.removeItem(at: w.home); try? FileManager.default.removeItem(at: home) }
        var starts = 0
        w.hub.phone.onStartRoutine = { _, _ in starts += 1 }
        #expect(!w.hub.phone.handle(frame(.startRoutine("r1", op: UUID()))))
        #expect(starts == 0 && w.receipts.isEmpty)
        // A message from the phone alike: not taken, so iCloud keeps it for a later look.
        #expect(!w.hub.phone.handle(frame(.chat(PhoneLine(kind: .user, from: "", text: "Hello", squad: SquadID.of(path: w.shop.path))))))
    }

    /// A routine saved from the phone: the same request twice makes one routine, under an id made from the request.
    @Test func aRoutineSavedTwiceFromTheSameFormIsSavedOnce() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let op = UUID()
        let save = LinkMessage.saveRoutine(task: "Daily report", hour: 8, minute: 0, days: [2, 3, 4, 5, 6, 7], squad: "Shop",
                                           squadID: SquadID.of(path: w.shop.path), op: op)
        w.hub.phone.handle(frame(save))
        w.hub.phone.handle(frame(save))
        #expect(w.routines.routines.count == 1)
        #expect(w.routines.routines.first?.id == MessengerHub.routineID(for: op))
        #expect(w.routines.routines.first?.days == [2, 3, 4, 5, 6, 7])
        // Confirmed as done: the phone can tell "saved" from "on its way".
        #expect(w.receipts.contains(.receipt(chat: op, read: true)))
        // Read again after a restart (its record was not deleted in iCloud): still one routine.
        let restarted = try PhoneInboxReplay(w)
        restarted.hub.phone.handle(frame(save))
        #expect(w.routines.routines.count == 1)
    }

    /// The inbox writes "passed" only if it can: a failed write leaves memory as it was and says so.
    @Test func aStateThatCannotBeWrittenIsNotKept() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-store033-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: home) }
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let file = home.appendingPathComponent("inbox/phone-inbox.json")
        let inbox = PhoneInbox(file: file)
        let line = PhoneLine(kind: .user, from: "", text: "#report")
        #expect(inbox.receive(line, pairing: "p"))
        // The folder turns into something that cannot hold the file.
        try FileManager.default.removeItem(at: home.appendingPathComponent("inbox"))
        try Data("x".utf8).write(to: home.appendingPathComponent("inbox"))
        #expect(inbox.set(line.id, to: .passed, pairing: "p") == .notSaved)
        #expect(inbox.state(of: line.id, pairing: "p") == .received)
    }

    /// After a restart a noted request that never started is reported as not started; no message text is invented.
    @Test func aNotedRequestFromBeforeARestartIsReportedNotStarted() throws {
        let w = try world()
        defer { try? FileManager.default.removeItem(at: w.home) }
        let op = UUID()
        let pairing = w.settings.messengers.phone?.mac.uuidString ?? ""
        #expect(w.hub.phone.inbox.receive(operation: op, pairing: pairing))
        w.hub.resumePhoneMessages()
        #expect(w.receipts.contains(.receipt(chat: op, read: false, failed: true)))
        #expect(w.notices.isEmpty)
    }

    // MARK: Mac · installing next to an older copy

    /// An item that appeared at the target while the new copy was being made is checked before it goes to the Trash.
    @Test func aTargetThatAppearedDuringTheCopyIsCheckedFirst() throws {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent("mochi-move-" + UUID().uuidString)
        defer { try? fm.removeItem(at: home) }
        let source = home.appendingPathComponent("src/Mochi Squad.app")
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        let folder = home.appendingPathComponent("Applications")
        final class Racing: FileManager {
            var appear: URL?
            override func copyItem(at srcURL: URL, to dstURL: URL) throws {
                try super.copyItem(at: srcURL, to: dstURL)
                // Another installation writes the target meanwhile.
                if let appear { try createDirectory(at: appear, withIntermediateDirectories: true); self.appear = nil }
            }
        }
        let racing = Racing()
        racing.appear = folder.appendingPathComponent("Mochi Squad.app")
        struct Foreign: Error {}
        var checked = 0
        #expect(throws: Foreign.self) {
            try AppMover.install(source, into: folder, name: "Mochi Squad.app", fileManager: racing,
                                           check: { _ in checked += 1; throw Foreign() }, trash: { _ -> URL? in Issue.record("trashed unchecked"); return nil })
        }
        #expect(checked == 1)
        // What appeared is still there, and no half copy is left behind.
        #expect(fm.fileExists(atPath: folder.appendingPathComponent("Mochi Squad.app").path))
        #expect(try fm.contentsOfDirectory(atPath: folder.path) == ["Mochi Squad.app"])
    }
}

/// The hub of a world started anew on the same files (a restart of the Mac app).
@MainActor private struct PhoneInboxReplay {
    let hub: MessengerHub
    init(_ w: Store033FixTests.World) throws {
        let agents = AgentStore(file: w.home.appendingPathComponent("agents.json"))
        let manager = SessionManager(agents: agents, settings: w.settings, routines: w.routines, team: w.team)
        hub = MessengerHub(manager: manager, settings: w.settings, team: w.team, phoneInbox: w.home.appendingPathComponent("phone-inbox.json"))
        hub.routines = w.routines
    }
}
