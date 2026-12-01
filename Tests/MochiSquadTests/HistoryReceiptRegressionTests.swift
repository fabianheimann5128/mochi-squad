import Foundation
import Testing
@testable import MochiSquad

/// From the 0.3.3 review: receipts, queued messages, outbox targets and persistence. Stubs only, no client runs.
@MainActor @Suite(.serialized) struct HistoryReceiptRegressionTests {
    @Test func twoCompleteTasksWithDifferentEndingsNeedSeparateReceipts() {
        let introduction = String(repeating: "Gemeinsamer Absatz. ", count: 40)
        #expect(!ChatOutbox.matches(introduction + "Nord", introduction + "Sued"))
        // A history that shortened the message still counts.
        #expect(ChatOutbox.matches(introduction + "Nord", String(introduction.prefix(300))))
    }

    @Test func oldTimestampsAroundMidnightKeepTheirOriginalInstants() {
        let before = "2026-09-18T21:59:00Z"
        let after = "2026-09-18T22:01:00Z"
        let lines = [
            ChatLine(id: 1, role: "user", text: "vorher", timestamp: before),
            ChatLine(id: 2, role: "user", text: "nachher", timestamp: after),
            ChatLine(id: 3, role: "user", text: "ohne Zeitpunkt", timestamp: "")
        ]
        let bubbles = Bubble.make(from: lines)
        #expect(bubbles.map(\.read) == [Timestamp.date(before), Timestamp.date(after), nil])
    }

    @Test func knownReceiptSurvivesIndependentAgents() {
        let owner = UUID(), colleague = UUID(), start = Date()
        let outbox = ChatOutbox()
        outbox.add("Bitte prüfen", agent: owner, now: start) { _ in true }
        outbox.add("Bitte prüfen", agent: colleague, now: start) { _ in true }
        outbox.settle(agent: owner, now: start, running: true) { _ in true }
        #expect(outbox.entries(for: owner).isEmpty)
        #expect(outbox.entries(for: colleague).count == 1)
    }

    /// Two equal messages and one history line: only one of them is confirmed.
    @Test func oneHistoryLineConfirmsOneMessage() {
        let nora = UUID(), start = Date()
        let outbox = ChatOutbox()
        outbox.add("Bitte prüfen", agent: nora, now: start) { _ in true }
        outbox.add("Bitte prüfen", agent: nora, now: start) { _ in true }
        outbox.settle(agent: nora, now: start, running: true) { entry, taken in taken.contains(7) ? nil : 7 }
        #expect(outbox.entries(for: nora).count == 1)
    }

    /// A queued message shows when it was queued, not "read".
    @Test func aQueuedMessageIsNotRead() {
        let bubbles = Bubble.make(from: [ChatLine(id: 1, role: "user", text: "später", timestamp: "2026-11-29T08:00:00Z", queued: true)])
        #expect(bubbles.first?.queued == true)
        // Copy and forward take the whole answer, not one paragraph.
        let answer = Bubble.make(from: [ChatLine(id: 2, role: "assistant", text: "Erster Absatz.\n\nZweiter Absatz.", timestamp: "")])
        #expect(answer.count == 2 && answer.allSatisfy { $0.message == "Erster Absatz.\n\nZweiter Absatz." })
    }

    /// "Delivered" only after the Return went in; a session that ended in between leaves the message to send again.
    @Test func deliveredOnlyAfterTheReturn() {
        let nora = UUID()
        let outbox = ChatOutbox(confirms: true)
        let entry = outbox.add("Hallo", agent: nora) { _ in true }
        #expect(entry.state == .typed)
        outbox.submitted(entry.id, true)
        #expect(outbox.entries(for: nora).first?.state == .delivered)
        let second = outbox.add("Noch was", agent: nora) { _ in true }
        outbox.submitted(second.id, false)
        #expect(outbox.entries(for: nora).last?.state == .failed && outbox.entries(for: nora).last?.reason == .ended)
    }

    /// A message bound to session A is not delivered to session B of the same agent.
    @Test func aMessageForAnotherSessionIsNotDelivered() {
        let nora = UUID()
        let outbox = ChatOutbox()
        let a = ChatOutbox.Target(session: UUID(), project: "/p", account: nil, provider: "claude")
        let b = ChatOutbox.Target(session: UUID(), project: "/p", account: nil, provider: "claude")
        var live = a
        outbox.stale = { entry in entry.target.map { !SessionManager.sameTarget($0, live) } ?? false }
        var received = [String]()
        outbox.add("für A", agent: nora, target: a) { _ in false }
        live = b
        outbox.pump { received.append($0.text); return true }
        #expect(received.isEmpty)
        #expect(outbox.entries(for: nora).first?.state == .failed)
        #expect(outbox.entries(for: nora).first?.reason == .otherSession)
        #expect(!SessionManager.sameTarget(a, ChatOutbox.Target(session: a.session, project: "/q", account: nil, provider: "claude")))
    }

    /// Quitting the app keeps open messages: after the next launch they are shown, never delivered on their own.
    @Test func openMessagesSurviveARestart() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("outbox-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let nora = UUID(), theo = UUID()
        do {
            let outbox = ChatOutbox(file: file)
            outbox.add("wartet", agent: nora) { _ in false }
            outbox.add("zugestellt", agent: theo) { _ in true }
        }
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)
        let again = ChatOutbox(file: file)
        #expect(again.entries(for: nora).map(\.state) == [.failed])
        #expect(again.entries(for: nora).first?.reason == .quit)
        #expect(again.entries(for: theo).map(\.state) == [.unconfirmed])
    }
}

/// Switching chats: a read scheduled for the previous chat never lands in the next one.
@MainActor @Suite(.serialized) struct ChatSwitchTests {
    @Test func aScheduledReadIsCancelledWhenWatchingStops() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("watch-\(UUID().uuidString).jsonl")
        try Data("a\n".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let watch = HistoryWatch()
        // A pause long enough that the read is certainly still waiting when the chat switches (the 15 ms of the app
        // made the old version of this test depend on the machine's load).
        watch.settleDelay = .milliseconds(500)
        var reads = 0
        watch.watch(file.path) { reads += 1 }
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("b\n".utf8))
        try handle.close()
        // The event arrives, its read is scheduled; then another chat opens.
        let deadline = Date().addingTimeInterval(3)
        while !watch.scheduled, Date() < deadline { try await Task.sleep(for: .milliseconds(5)) }
        #expect(watch.scheduled)
        let atStop = reads
        watch.stop()
        try await Task.sleep(for: .milliseconds(800))
        #expect(reads == atStop)
    }

    @Test func aScheduledReadRunsWhileStillWatching() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("watch-\(UUID().uuidString).jsonl")
        try Data("a\n".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let watch = HistoryWatch()
        defer { watch.stop() }
        var reads = 0
        watch.watch(file.path) { reads += 1 }
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("b\n".utf8))
        try handle.close()
        // Generous: under the load of the full run the file event can take seconds (it once missed a 3 s bound).
        let deadline = Date().addingTimeInterval(20)
        while reads == 0, Date() < deadline { try await Task.sleep(for: .milliseconds(10)) }
        #expect(reads == 1)
    }

    @Test func aReadForAnotherChatIsNotApplied() async {
        let store = TranscriptStore()
        let shown = UUID(), previous = UUID()
        store.reset(owner: shown)
        await store.load("/nonexistent/previous.jsonl", provider: .claude, owner: previous)
        #expect(store.path == nil && store.owner == shown && store.bubbles.isEmpty)
    }
}

/// Each chat view owns its history store; the panel finds only the one on screen.
@MainActor @Suite struct TranscriptHubTests {
    @Test func thePanelSeesOnlyTheChatOnScreen() {
        let hub = TranscriptHub()
        let a = TranscriptStore(), b = TranscriptStore()
        let nora = UUID(), theo = UUID()
        hub.show(a, for: nora)
        #expect(hub.store(for: nora) === a && hub.store(for: theo) == nil)
        hub.show(b, for: theo)
        #expect(hub.store(for: nora) == nil && hub.store(for: theo) === b)
    }
}

@Suite struct FastTimestampTests {
    @Test func theHandParserAgreesWithTheFormatter() {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        for stamp in ["2026-11-30T08:00:00.123Z", "2024-02-29T23:59:59.5Z", "1999-12-31T00:00:00.000Z"] {
            #expect(Timestamp.fast(stamp) == formatter.date(from: stamp))
        }
        #expect(Timestamp.fast("2026-11-30T08:00:00Z") == ISO8601DateFormatter().date(from: "2026-11-30T08:00:00Z"))
        #expect(Timestamp.fast("2026-11-30T09:00:00+01:00") == ISO8601DateFormatter().date(from: "2026-11-30T08:00:00Z"))
        #expect(Timestamp.fast("2026-13-30T08:00:00Z") == nil && Timestamp.fast("gestern") == nil)
        #expect(Timestamp.date("2026-11-30T08:00:00Z") != nil)
    }
}

/// The history helper that stays running answers reads and refuses paths outside the client folders.
@Suite(.serialized) struct HelperServerTests {
    @Test func aRunningHelperAnswersAndRefuses() async throws {
        // The repository's scripts for this test's task only: the shared folder of AppPaths stays untouched, so a
        // suite running beside it never finds it changed or reset (finding C26).
        let scripts = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("scripts", isDirectory: true)
        try await AppPaths.$scopedScriptFolder.withValue(scripts) {
            let server = HelperServer(script: "history")
            let empty = try #require(await server.request(["thread", "40"]))
            let page = try JSONDecoder().decode(ChatPage.self, from: empty)
            #expect(page.messages.isEmpty)
            // Outside the client folders: an error answer, and the helper keeps running for the next request.
            let refused = try #require(await server.request(["read", "/etc/hosts.jsonl", "claude", "0", "40"]))
            #expect(String(decoding: refused, as: UTF8.self) == "null")
            #expect(await server.request(["thread", "40"]) != nil)
            #expect(server.starts == 1)
        }
    }
}
