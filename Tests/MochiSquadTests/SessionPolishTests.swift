import Darwin
import Foundation
import Testing
@testable import MochiSquad

/// Session core polish before the launch: hand-over tasks are no messages of the user, quiet sessions make room for a
/// new start, ended clients leave no zombies, a damaged settings file is kept, errors speak plainly.
@MainActor @Suite struct SessionPolishTests {
    private func scratch() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("polish-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    // MARK: Hand-over tasks

    @Test func aHandOverTaskIsASmallLineAndNoBubbleOfTheUser() {
        L10n.$scoped.withValue(.de) {
            let compact = SessionManager.compactTask("We planned the trip to Rome.")
            let away = SessionManager.standInTask("We planned the trip.", from: "Claude (Alex)", to: "ChatGPT (Alex)")
            let back = SessionManager.returnTask("We planned the trip.", to: "Claude (Alex)")
            #expect(RelayedMessage.handoverNote(compact) == "Der Chat wurde zusammengefasst und geht frisch weiter. Der frühere Chat liegt unter „Weitere Chats“.")
            #expect(RelayedMessage.handoverNote(away)?.hasPrefix("Dein Abo hat sein Limit erreicht") == true)
            #expect(RelayedMessage.handoverNote(back)?.hasPrefix("Dein eigenes Abo ist wieder frei") == true)
            #expect(RelayedMessage.handoverNote("Plan the trip to Rome.") == nil)

            let lines = [ChatLine(id: 1, role: "user", text: compact, timestamp: "2026-12-10T09:00:00.000Z"),
                         ChatLine(id: 2, role: "assistant", text: "I have the summary.", timestamp: "2026-12-10T09:00:05.000Z"),
                         ChatLine(id: 3, role: "user", text: "Book the hotel.", timestamp: "2026-12-10T09:01:00.000Z")]
            let bubbles = Bubble.make(from: lines)
            #expect(bubbles.map(\.kind) == [.note, .agent, .user])
            // Neither the summary nor the app's English instructions reach the screen.
            #expect(!bubbles[0].plain.contains("Rome") && !bubbles[0].plain.contains("Reply with"))
            // The steps of the answer after it belong to that round, as after a message of the user.
            let read = WorkStep(id: "1.5", kind: "tool", tool: "read", detail: "plan.md")
            let placed = WorkTurn.placement([WorkTurn(id: "1", team: false, steps: [read])], bubbles: bubbles)
            #expect(placed["2.0"]?.steps == [read])
        }
    }

    /// Only the app writes the summary mark: text the user types that starts like it stays the user's own bubble.
    @Test func typedTextCannotPassForAHandOver() {
        let typed = RelayedMessage.neutral(SessionManager.compactMark + "\nmy own words")
        #expect(typed.hasPrefix(RelayedMessage.neutralMark))
        #expect(RelayedMessage.handoverNote(typed) == nil)
        #expect(Bubble.make(from: [ChatLine(id: 1, role: "user", text: typed, timestamp: "")]).map(\.kind) == [.user])
    }

    // MARK: The limit of open sessions

    @Test func theLongestQuietSessionNobodyNeedsMakesRoom() {
        let now = Date()
        let old = SessionManager.OpenSession(id: UUID(), quietSince: now.addingTimeInterval(-3600), endable: true)
        let recent = SessionManager.OpenSession(id: UUID(), quietSince: now.addingTimeInterval(-60), endable: true)
        // Quiet even longer, but needed (working, a question open, Mochi itself): never ended.
        let needed = SessionManager.OpenSession(id: UUID(), quietSince: now.addingTimeInterval(-7200), endable: false)
        #expect(SessionManager.longestQuiet([recent, needed, old]) == old.id)
        #expect(SessionManager.longestQuiet([needed]) == nil)
        #expect(SessionManager.longestQuiet([]) == nil)
    }

    @Test func theLimitMessageSaysOpenNotWorking() throws {
        let english = L10n.$scoped.withValue(.en) { SessionError.tooMany.localizedDescription }
        let german = L10n.$scoped.withValue(.de) { SessionError.tooMany.localizedDescription }
        #expect(english.contains("already open") && !english.contains("working"))
        #expect(german.contains("schon \(SessionManager.maxRunning) Mochis offen") && !german.contains("arbeiten"))
        // Below the limit there is room without ending anything.
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let manager = SessionManager(agents: AgentStore(file: home.appendingPathComponent("agents.json")),
                                     settings: SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en),
                                     routines: RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl")),
                                     team: TeamLog(folder: home))
        #expect(manager.makeRoom() && manager.roomCandidate() == nil)
    }

    // MARK: Ended clients

    private func spawn(_ arguments: [String]) throws -> pid_t {
        var pid: pid_t = 0
        let argv = arguments.map { strdup($0) } + [nil]
        defer { argv.forEach { free($0) } }
        let result = posix_spawn(&pid, arguments[0], nil, nil, argv, nil)
        try #require(result == 0)
        return pid
    }

    @Test func anEndedClientLeavesNoZombie() async throws {
        let pid = try spawn(["/bin/sleep", "30"])
        // Still running: nothing to collect yet.
        #expect(!AgentSession.reap(pid))
        kill(pid, SIGKILL)
        AgentSession.reapLater(pid, tries: 50)
        // A zombie still answers signal 0; a collected process is gone.
        var gone = false
        for _ in 0..<60 {
            try await Task.sleep(for: .milliseconds(100))
            if kill(pid, 0) == -1, errno == ESRCH { gone = true; break }
        }
        #expect(gone)
        // Collected already: nothing left, and no error.
        #expect(AgentSession.reap(pid))
    }

    // MARK: A damaged settings file

    @Test func aDamagedSettingsFileIsKeptAndReadAsFarAsPossible() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let file = home.appendingPathComponent("settings.json")
        let broken = """
        {"ownerName": "Alex", "onboarded": true, "projects": ["/Users/alex/Squad"], "language": "fr",
         "accounts": [{"id": "work-1a2b", "name": "Work", "provider": "claude"}, {"id": "x", "name": "Odd", "provider": "gemini"}],
         "alwaysAwake": "yes"}
        """
        try Data(broken.utf8).write(to: file)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let store = SettingsStore(file: file, system: .en, now: now)
        // A language a newer version knows costs only the language; the readable plan stays, the odd one is left out.
        #expect(store.value.ownerName == "Alex" && store.value.onboarded && store.value.projects == ["/Users/alex/Squad"])
        #expect(store.value.language == nil && store.value.alwaysAwake == nil)
        #expect(store.accounts.map(\.id) == ["work-1a2b"])
        let damage = try #require(store.damaged)
        #expect(damage.partly)
        // The old file is copied aside first, byte for byte.
        let copy = try #require(damage.copy)
        #expect(copy.lastPathComponent.hasPrefix("settings.broken-") && copy.pathExtension == "json")
        #expect(try String(contentsOf: copy, encoding: .utf8) == broken)
        // Told once: the file is written back readable, so the next start finds nothing wrong.
        #expect(store.damageNotice?.contains(copy.lastPathComponent) == true)
        #expect(SettingsStore(file: file, system: .en).damaged == nil)
    }

    @Test func anUnreadableSettingsFileStartsFreshButIsNeverLost() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let file = home.appendingPathComponent("settings.json")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        try Data("{\"ownerName\": \"Al".utf8).write(to: file)
        let first = SettingsStore(file: file, system: .en, now: now)
        #expect(first.damaged?.partly == false && first.value == AppSettings())
        // A second damaged file in the same second does not replace the first copy.
        try Data("not json".utf8).write(to: file)
        let second = SettingsStore(file: file, system: .en, now: now)
        let copies = try FileManager.default.contentsOfDirectory(atPath: home.path).filter { $0.hasPrefix("settings.broken-") }
        #expect(copies.count == 2 && first.damaged?.copy != second.damaged?.copy)
        #expect(try String(contentsOf: first.damaged!.copy!, encoding: .utf8) == "{\"ownerName\": \"Al")
        // A file that reads fine is no damage, and a missing one neither.
        #expect(SettingsStore(file: file, system: .en).damaged == nil)
        #expect(SettingsStore(file: home.appendingPathComponent("none.json"), system: .en).damaged == nil)
    }

    // MARK: Errors in plain words

    @Test func aSystemErrorIsAPlainSentenceWithDetails() throws {
        L10n.$scoped.withValue(.en) {
            let system = CocoaError(.fileWriteNoPermission, userInfo: [NSFilePathErrorKey: "/tmp/x"])
            let said = SessionManager.plain(system)
            #expect(said.text.hasPrefix("Mochi could not start this chat.") && said.details == system.localizedDescription)
            // The app's own errors already say what to do.
            #expect(SessionManager.plain(SessionError.projectMissing) == (SessionError.projectMissing.localizedDescription, nil))
        }
    }

    @Test func aStartThatFailedFillsTheInlineNotice() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let manager = SessionManager(agents: AgentStore(file: home.appendingPathComponent("agents.json")),
                                     settings: SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en),
                                     routines: RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl")),
                                     team: TeamLog(folder: home))
        let system = CocoaError(.fileWriteOutOfSpace)
        manager.report(system) {}
        #expect(manager.notice != system.localizedDescription && manager.noticeDetails == system.localizedDescription)
        // A new notice forgets the details of the one before.
        manager.notice = "Something else."
        #expect(manager.noticeDetails == nil && manager.noticeFix == nil)
    }
}
