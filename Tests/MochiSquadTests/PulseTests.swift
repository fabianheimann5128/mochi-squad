import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The app's side of the pulse: suggestions that wait, and what the user's answers do to them.
@MainActor @Suite struct PulseTests {
    private func folder(with ideas: [Idea]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("pulse-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let lines = try ideas.map { String(decoding: try JSONEncoder().encode($0), as: UTF8.self) }.joined(separator: "\n") + "\n"
        try lines.write(to: folder.appendingPathComponent("suggestions.jsonl"), atomically: true, encoding: .utf8)
        return folder
    }

    private func idea(_ id: String, at date: Date) -> Idea {
        Idea(id: id, time: Timestamp.string(date), text: "Die Tests sind rot. Soll Otto sie reparieren?", task: "Repair the tests",
             agent: "o1", agentName: "Otto", project: "/tmp/shop")
    }

    @Test func answersDecideWhatWaits() throws {
        let now = Date()
        let folder = try folder(with: [idea("idea-a", at: now), idea("idea-b", at: now), idea("idea-old", at: now.addingTimeInterval(-3 * 86_400))])
        let pulse = Pulse(folder: folder)
        pulse.reload(now: now)
        #expect(pulse.ideas.map(\.id) == ["idea-a", "idea-b"])

        #expect(pulse.answer("idea-a", .no, now: now)?.id == "idea-a")
        #expect(pulse.answer("idea-b", .later, now: now) != nil)
        #expect(pulse.ideas.isEmpty)
        // An answered suggestion cannot be answered twice.
        #expect(pulse.answer("idea-a", .yes, now: now) == nil)

        // "Later" brings it back after three hours.
        pulse.reload(now: now.addingTimeInterval(Pulse.snooze + 1))
        #expect(pulse.ideas.map(\.id) == ["idea-b"])

        // The "no" is kept for the pulse job, with the suggestion's words.
        let data = try Data(contentsOf: folder.appendingPathComponent("suggestion-answers.json"))
        let saved = try JSONDecoder().decode([String: Pulse.Record].self, from: data)
        #expect(saved["idea-a"]?.answer == "no")
        #expect(saved["idea-a"]?.text.contains("Tests") == true)
        #expect(saved["idea-a"]?.project == "/tmp/shop")
    }

    @Test func aSuggestionTravelsAsAnIdeaWithThreeAnswers() throws {
        let approval = Pulse.approval(idea("idea-c", at: Date()), coordinator: "Mochi", avatar: "x")
        #expect(approval.isIdea)
        // The phone shows the task word for word, not only the question.
        #expect(approval.context.contains("Repair the tests"))
        #expect(approval.options.map(\.key) == ["yes", "later", "no"])
        // No allow/deny marks: no iPhone, also an older one, offers "Do it" on a shortened notification.
        #expect(approval.allowOption == nil && approval.denyOption == nil)
        let back = try JSONDecoder().decode(Approval.self, from: JSONEncoder().encode(approval))
        #expect(back.isIdea)
    }

    @Test func anAnswerThatCannotBeSavedStartsNothing() throws {
        let now = Date()
        let folder = try folder(with: [idea("idea-e", at: now)])
        let pulse = Pulse(folder: folder)
        pulse.reload(now: now)
        // A folder nobody may write to: saving fails.
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path) }
        #expect(pulse.answer("idea-e", .yes, now: now) == nil)
        #expect(pulse.ideas.map(\.id) == ["idea-e"])
    }

    @Test func signalsAreKeptOnlyWhileThePulseIsOn() throws {
        let folder = try folder(with: [])
        let pulse = Pulse(folder: folder)
        let signal = Pulse.Signal(id: "wait:1", kind: "waiting", text: "secret question", project: "/tmp/shop")
        var config = Pulse.Config(enabled: true, project: "/tmp/shop", provider: "claude", owner: "Alex", language: "de", agent: nil, team: [])
        _ = pulse.refresh(config: config, signals: [signal])
        let file = folder.appendingPathComponent("pulse-signals.json")
        #expect(try String(contentsOf: file, encoding: .utf8).contains("secret question"))
        config.enabled = false
        _ = pulse.refresh(config: config, signals: [signal])
        #expect(try String(contentsOf: file, encoding: .utf8) == "[]")
    }

    @Test func newSuggestionsAreDeliveredOnce() throws {
        let folder = try folder(with: [idea("idea-d", at: Date())])
        let pulse = Pulse(folder: folder)
        let config = Pulse.Config(enabled: false, project: "/tmp/shop", provider: "claude", owner: "Alex", language: "de", agent: nil, team: [])
        let first = pulse.refresh(config: config, signals: [])
        let second = pulse.refresh(config: config, signals: [])
        #expect(first.map(\.id).contains("idea-d") || UserDefaults.standard.stringArray(forKey: "ideasDelivered")?.contains("idea-d") == true)
        #expect(second.isEmpty)
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("pulse.json").path))
    }
}
