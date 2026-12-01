import Foundation
import Testing
@testable import MochiSquad

/// The owner's first real use (29 November 2026): a message typed while the agent worked vanished for a minute, and the
/// chat showed only three dots. Nothing here starts a client: deliveries are stubs, histories are fixtures.
@MainActor @Suite(.serialized) struct FeedbackTests {
    private let nora = UUID()

    // MARK: Messages typed while the agent works

    /// What happened: AgentChat's composer pasted the text into the busy client (Claude Code and Codex queue typed
    /// input), cleared the field, and the chat had nothing to show until the client wrote the message into its history
    /// at its next step. Now the message is on screen from the first moment and stays until the history has it.
    @Test func messageSentWhileWorkingShowsAtOnceAndStaysUntilTheHistoryHasIt() {
        let outbox = ChatOutbox()
        let sent = Date()
        let entry = outbox.add("Schau auch auf tagesschau.de", agent: nora, now: sent) { _ in true }
        #expect(entry.state == .delivered)
        #expect(outbox.entries(for: nora).map(\.text) == ["Schau auch auf tagesschau.de"])
        // The client has not written it yet: it stays, however often the chat looks.
        for _ in 0..<5 { outbox.settle(agent: nora, now: sent.addingTimeInterval(60), running: true) { _ in false } }
        #expect(outbox.entries(for: nora).count == 1)
        // Now the history shows it: the history's own bubble takes over.
        outbox.settle(agent: nora, now: sent.addingTimeInterval(61), running: true) { ChatOutbox.matches($0.text, "Schau auch auf tagesschau.de") }
        #expect(outbox.entries(for: nora).isEmpty)
    }

    @Test func aBlockedInputWaitsAndKeepsTheOrder() {
        let outbox = ChatOutbox()
        final class Input { var free = false; var received = [String]() }
        let input = Input()
        let deliver: (ChatOutbox.Entry) -> Bool? = { entry in
            guard input.free else { return false }
            input.received.append(entry.text)
            return true
        }
        outbox.add("eins", agent: nora, deliver: deliver)
        outbox.add("zwei", agent: nora, deliver: deliver)
        #expect(outbox.entries(for: nora).map(\.state) == [.waiting, .waiting])
        // Another agent's message is not held up by Nora's question card.
        let other = UUID()
        outbox.add("andere", agent: other) { _ in true }
        #expect(outbox.entries(for: other).first?.state == .delivered)
        input.free = true
        outbox.pump(deliver: deliver)
        #expect(input.received == ["eins", "zwei"])
        #expect(outbox.entries(for: nora).map(\.state) == [.delivered, .delivered])
    }

    @Test func aMessageNeverVanishesWhenTheSessionEnds() {
        let outbox = ChatOutbox()
        outbox.add("wartet", agent: nora) { _ in false }
        outbox.settle(agent: nora, running: false) { _ in false }
        #expect(outbox.entries(for: nora).first?.state == .failed)
        // No session at all: marked as not delivered, never dropped.
        outbox.add("ohne Sitzung", agent: nora) { _ in nil }
        #expect(outbox.entries(for: nora).map(\.state) == [.failed, .failed])
        // A delivered one whose session ended and whose history never showed it is kept, as unconfirmed, with its text.
        let start = Date()
        outbox.add("zugestellt", agent: nora, now: start) { _ in true }
        outbox.settle(agent: nora, now: start.addingTimeInterval(10), running: false) { _ in false }
        #expect(outbox.entries(for: nora).first { $0.text == "zugestellt" }?.state == .delivered)
        outbox.settle(agent: nora, now: start.addingTimeInterval(ChatOutbox.afterEnd + 1), running: false) { _ in false }
        #expect(outbox.entries(for: nora).first { $0.text == "zugestellt" }?.state == .unconfirmed)
        #expect(outbox.entries(for: nora).count == 3)
    }

    @Test func managerPostsTheUsersMessageWithoutHoldingIt() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("feedback-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let manager = SessionManager(agents: AgentStore(file: home.appendingPathComponent("agents.json")),
                                     settings: SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en),
                                     routines: RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl")),
                                     team: TeamLog(folder: home))
        // Without a running session the message is shown as not delivered rather than lost.
        let entry = manager.post("Hallo Nora", to: nora)
        #expect(entry.state == .failed)
        #expect(manager.outbox.entries(for: nora).count == 1)
        // Relayed squad messages are still held while an agent works; the user's own direct messages are not.
        #expect(SessionManager.shouldHold(working: true, waited: 0))
    }

    @Test func historyMatchIgnoresSpacingAndTheWordJoiner() {
        #expect(ChatOutbox.matches(RelayedMessage.neutralMark + "Team chat · x", "Team chat · x"))
        #expect(ChatOutbox.matches("Zeile eins\nZeile zwei", "Zeile eins Zeile zwei"))
        #expect(!ChatOutbox.matches("ok", "ok danke"))
        #expect(!ChatOutbox.matches("", "x"))
        let long = String(repeating: "Quelle prüfen. ", count: 20)
        #expect(ChatOutbox.matches(long, String(long.prefix(150))))
    }

    // MARK: Steps while the agent works

    private func step(_ id: String, _ kind: String, _ tool: String = "", _ detail: String = "") -> WorkStep {
        WorkStep(id: id, kind: kind, tool: tool, detail: detail)
    }

    @Test func stepsAreGroupedByTurnAndCountOnce() {
        var turns = WorkTurn.add([step("0", "turn", "", "Recherchiere"), step("10.0", "tool", "read", "BRIEFING.md")], to: [])
        // The next read brings the same step again and a new one: it continues the round.
        turns = WorkTurn.add([step("10.0", "tool", "read", "BRIEFING.md"), step("20.0", "tool", "web", "Haushalt")], to: turns)
        #expect(turns.count == 1)
        #expect(turns[0].steps.map(\.id) == ["10.0", "20.0"])
        turns = WorkTurn.add([step("30", "turn", "", "Team chat · Alex: hi"), step("40.0", "tool", "run", "ls")], to: turns)
        #expect(turns.count == 2 && turns[1].team)
        // A reading that began mid-round has a round without a known start.
        #expect(WorkTurn.add([step("5.0", "thought", "thought", "Planning")], to: []).first?.id == "")
    }

    @Test func finishedStepsGoUnderTheLastAnswerOfTheirRound() {
        let lines = [ChatLine(id: 0, role: "user", text: "Recherchiere", timestamp: ""),
                     ChatLine(id: 100, role: "assistant", text: "Verstanden.\n\nFertig: storyboard.md", timestamp: ""),
                     ChatLine(id: 300, role: "user", text: "Danke", timestamp: "")]
        let bubbles = Bubble.make(from: lines)
        let turns = WorkTurn.add([step("0", "turn"), step("50.0", "tool", "read", "a.md"), step("300", "turn")], to: [])
        let placed = WorkTurn.placement(turns, bubbles: bubbles)
        #expect(placed.keys.sorted() == ["100.1"])
        #expect(placed["100.1"]?.steps.count == 1)
    }

    @Test func stepsReadInPlainLanguage() {
        let before = L10n.language
        L10n.language = .de
        defer { L10n.language = before }
        #expect(step("1", "tool", "read", "BRIEFING.md").label == "liest BRIEFING.md")
        #expect(step("1", "tool", "web", "EU AI Act").label == "sucht im Web: EU AI Act")
        #expect(step("1", "tool", "write", "storyboard.md").label == "schreibt storyboard.md")
        #expect(step("1", "tool", "run", "npm test").label == "npm test")
        #expect(step("1", "tool", "plan").label == "plant die nächsten Schritte")
        #expect(step("1", "thought", "thought", "Planning").label == "Planning")
    }

    @Test func pageWithStepsDecodes() throws {
        let json = #"{"messages":[],"position":10,"older":false,"usage":{},"steps":[{"id":"0","kind":"turn","tool":"","detail":"x"}]}"#
        let page = try JSONDecoder().decode(ChatPage.self, from: Data(json.utf8))
        #expect(page.steps?.first?.isTurn == true)
        let old = #"{"messages":[],"position":10,"older":false,"usage":{}}"#
        #expect(try JSONDecoder().decode(ChatPage.self, from: Data(old.utf8)).steps == nil)
    }
}

/// Dictation (29 November 2026): words appeared twice in the field, the language followed the interface, and the
/// recogniser knew none of the squad's names. No audio is recorded here: the recogniser's callbacks are fed by hand.
@MainActor struct DictationTests {
    /// The callbacks of a long dictation with the older recogniser: partial results that grow and get revised, a final
    /// result, the next segment after a restart, and a second final. Every word is in the field exactly once.
    @Test func partialAndFinalResultsNeverDuplicate() {
        var text = DictationText("Notiz:")
        for partial in ["Hallo", "Hallo Nora", "Hallo Nora wie", "Hallo Nora, wie geht"] { text.legacy(partial) }
        #expect(text.text == "Notiz: Hallo Nora, wie geht")
        // The final result replaces the live part; before, it was taken as new speech and appended a second time.
        text.final("Hallo Nora, wie geht's?")
        #expect(text.text == "Notiz: Hallo Nora, wie geht's?")
        // Restart: the next segment brings only what is new.
        for partial in ["Bitte", "Bitte prüfe", "Bitte prüfe die Quellen"] { text.legacy(partial) }
        text.final("Bitte prüfe die Quellen.")
        #expect(text.text == "Notiz: Hallo Nora, wie geht's? Bitte prüfe die Quellen.")
        // A segment that breaks off keeps what it heard, once.
        text.legacy("Und dann")
        text.keepLive()
        text.keepLive()
        #expect(text.text == "Notiz: Hallo Nora, wie geht's? Bitte prüfe die Quellen. Und dann")
    }

    @Test func aStartOverInsideTheSegmentKeepsTheEarlierWords() {
        var text = DictationText("")
        text.legacy("Zuerst möchte ich sagen dass der Squad gut läuft")
        text.legacy("und dann")
        text.legacy("und dann noch etwas")
        #expect(text.text == "Zuerst möchte ich sagen dass der Squad gut läuft und dann noch etwas")
    }

    /// The speech analyzer: volatile results replace each other, finished ones are appended once.
    @Test func analyzerResultsReplaceTheLivePart() {
        var text = DictationText("")
        text.volatile("Hallo")
        text.volatile("Hallo Nora")
        text.final("Hallo Nora.")
        text.volatile("Wie")
        text.volatile("Wie geht's")
        #expect(text.text == "Hallo Nora. Wie geht's")
        text.final("Wie geht's?")
        #expect(text.text == "Hallo Nora. Wie geht's?")
    }

    @Test func typingWhileDictatingKeepsTheUsersText() {
        var text = DictationText("")
        text.volatile("Hallo Nora")
        // The user fixed something before the live words: they stay live and are updated, not added again.
        text.edited("Hi Hallo Nora", restart: false)
        text.volatile("Hallo Nora wie")
        #expect(text.text == "Hi Hallo Nora wie")
        // The user changed the live words themselves: the rest of that stretch is skipped, the next one counts.
        text.edited("Hi Hallo Lena", restart: false)
        text.volatile("Hallo Nora wie geht")
        text.final("Hallo Nora, wie geht's?")
        #expect(text.text == "Hi Hallo Lena")
        text.volatile("Danke")
        #expect(text.text == "Hi Hallo Lena Danke")
        // The older recogniser starts a fresh segment after an edit, so nothing is skipped.
        var legacy = DictationText("")
        legacy.legacy("Hallo Nora")
        legacy.edited("Hallo Lena", restart: true)
        legacy.legacy("wie geht's")
        #expect(legacy.text == "Hallo Lena wie geht's")
    }

    @Test func dictationLanguageIsIndependentOfTheInterface() {
        #expect(DictationSetup.locale(nil, interface: .en).identifier == "en_US")
        #expect(DictationSetup.locale(nil, interface: .de).identifier == "de_DE")
        #expect(DictationSetup.locale("de", interface: .en).identifier == "de_DE")
        #expect(DictationSetup.locale("en", interface: .de).identifier == "en_US")
        #expect(DictationSetup.locale("fr", interface: .de).identifier == "de_DE")
    }

    @Test func theNewerRecogniserOnlyWhereItCanWork() {
        #expect(DictationSetup.engine(analyzerOS: true, analyzerAvailable: true, languageSupported: true) == .analyzer)
        #expect(DictationSetup.engine(analyzerOS: false, analyzerAvailable: true, languageSupported: true) == .legacy)
        #expect(DictationSetup.engine(analyzerOS: true, analyzerAvailable: false, languageSupported: true) == .legacy)
        #expect(DictationSetup.engine(analyzerOS: true, analyzerAvailable: true, languageSupported: false) == .legacy)
    }

    @Test func vocabularyNamesTheSquadFirst() {
        let nora = Agent(name: "Nora", job: "", project: "/u/Lagebild")
        let karo = Agent(name: "Karo", job: "", project: "/u/Website")
        var gone = Agent(name: "Alt", job: "", project: "/u/Lagebild")
        gone.archived = true
        let words = DictationSetup.vocabulary(agents: [nora, karo, gone], project: "/u/Lagebild",
                                              squads: ["/u/Lagebild", "/u/Website"], coordinator: "Mochi")
        #expect(Array(words.prefix(4)) == ["Nora", "Mochi", "Lagebild", "Website"])
        #expect(!words.contains("Karo") && !words.contains("Alt"))
        #expect(words.contains("Claude Code") && words.contains("WhatsApp") && words.contains("Mochi Squad"))
        // "Mochi" as coordinator and as a fixed term counts once.
        #expect(words.filter { $0 == "Mochi" }.count == 1)
    }
}

/// Responsiveness: a stub client writes its history file; the chat must hear of it at once, not at its next look.
@MainActor @Suite(.serialized) struct LatencyTests {
    @Test func historyWriteIsSeenAtOnce() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("latency-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("stub.jsonl")
        try Data("{\"type\":\"user\"}\n".utf8).write(to: file)
        let watch = HistoryWatch()
        var heard = [Date]()
        watch.watch(file.path) { heard.append(Date()) }
        var signals = [TimeInterval](), deliveries = [TimeInterval]()
        for round in 0..<3 {
            let count = heard.count
            let written = Date()
            // The stub client: one answer block, appended like Claude Code does.
            let handle = try FileHandle(forWritingTo: file)
            try handle.seekToEnd()
            try handle.write(contentsOf: Data("{\"type\":\"assistant\",\"n\":\(round)}\n".utf8))
            try handle.close()
            // Each round waits for its own read, however busy the main actor is, so a slow round never shifts the next.
            let end = Date().addingTimeInterval(60)
            while heard.count == count, Date() < end { try await Task.sleep(for: .milliseconds(10)) }
            try #require(heard.count == count + 1, "round \(round) was never read")
            let signal = try #require(watch.lastSignal)
            signals.append(signal.timeIntervalSince(written))
            deliveries.append(heard[count].timeIntervalSince(signal))
        }
        // Before, the chat looked every two seconds (one on average); now the write is signalled within a fraction
        // of a second. The signal is stamped off the main actor, so this bound holds in the full run too.
        #expect(signals.sorted()[1] < 0.5, "signal \(signals)")
        // How long the main actor took to pass the signal on depends on the other suites sharing it; it is reported
        // (long outliers by name), not judged here. PerformanceBenchmarks measures it on a quiet main actor.
        print("history watch signal (ms):", signals.map { Int($0 * 1000) }, "main-actor hand-over (ms):", deliveries.map { Int($0 * 1000) })
        if let slow = deliveries.max(), slow > 1 { print("history watch: slow main-actor hand-over of \(Int(slow * 1000)) ms") }
        watch.stop()
    }

    @Test func aBurstOfWritesIsReadOnce() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("burst-" + UUID().uuidString + ".jsonl")
        try Data().write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let watch = HistoryWatch()
        var count = 0
        watch.watch(file.path) { count += 1 }
        let handle = try FileHandle(forWritingTo: file)
        for line in 0..<5 { try handle.write(contentsOf: Data("{\"n\":\(line)}\n".utf8)) }
        try handle.close()
        try await Task.sleep(for: .milliseconds(400))
        #expect(count == 1)
        watch.stop()
    }

    @Test func latencyStagesAreLoggedOncePerMessage() {
        let agent = UUID(), start = Date()
        Latency.sent(agent, at: start)
        #expect(abs((Latency.mark("handed", agent, at: start.addingTimeInterval(0.1)) ?? 0) - 0.1) < 0.001)
        #expect(Latency.mark("handed", agent, at: start.addingTimeInterval(0.2)) == nil)
        #expect(abs((Latency.mark("answer", agent, at: start.addingTimeInterval(3)) ?? 0) - 3) < 0.001)
        #expect(Latency.mark("answer", agent) == nil)
    }
}
