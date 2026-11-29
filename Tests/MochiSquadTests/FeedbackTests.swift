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
        // A delivered one whose session ended goes only after a while, when the history is final.
        let start = Date()
        outbox.add("zugestellt", agent: nora, now: start) { _ in true }
        outbox.settle(agent: nora, now: start.addingTimeInterval(10), running: false) { _ in false }
        #expect(outbox.entries(for: nora).contains { $0.text == "zugestellt" })
        outbox.settle(agent: nora, now: start.addingTimeInterval(ChatOutbox.afterEnd + 1), running: false) { _ in false }
        #expect(!outbox.entries(for: nora).contains { $0.text == "zugestellt" })
        #expect(outbox.entries(for: nora).count == 2)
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
        #expect(step("1", "tool", "run", "npm test").label == "führt Befehl aus: npm test")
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
