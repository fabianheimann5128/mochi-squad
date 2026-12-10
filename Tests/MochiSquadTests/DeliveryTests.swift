import Foundation
import Testing
@testable import MochiSquad

/// Routines and watchers deliver reliably and calmly: nothing is dropped for its age, nothing comes twice, the
/// night waits for the morning, a failure is told once, and a folder watch also looks into subfolders.
/// The tests are synchronous on the main actor, so the shared delivery marks are never used by two at once.
@MainActor @Suite struct DeliveryTests {
    private static let keys = ["routineRunsSeen", "routineRunsDelivered"]

    private func calendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar().date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func line(_ run: String, at date: Date, code: Int = 0, silent: Bool = false, manual: Bool = false,
                      extra: String = "") -> String {
        let stamp = ISO8601DateFormatter().string(from: date)
        return "{\"run\":\"\(run)\",\"routine\":\"r\(run)\",\"name\":\"Mochi\",\"start\":\"\(stamp)\",\"end\":\"\(stamp)\",\"code\":\(code),\"output\":\"out \(run)\""
            + (silent ? ",\"silent\":true" : "") + (manual ? ",\"manual\":true" : "") + extra + "}\n"
    }

    private func store(_ text: String, in home: URL) throws -> RoutineStore {
        let runs = home.appendingPathComponent("runs.jsonl")
        try text.write(to: runs, atomically: true, encoding: .utf8)
        return RoutineStore(file: home.appendingPathComponent("r.json"), runFile: runs)
    }

    private func home() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-delivery-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    @Test func resultsOlderThanADayStillArriveOnceWithTheirTime() throws {
        let home = try home()
        defer { try? FileManager.default.removeItem(at: home) }
        Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        defer { Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) } }
        // Something was delivered before: the mark is set.
        var store = try store(line("old", at: at(1, 9)), in: home)
        var got = [RoutineRun]()
        store.onFinished = { got.append($0) }
        store.deliverMissed(now: at(1, 9, 5), calendar: calendar())
        #expect(got.map(\.run) == ["old"])
        // Two days closed: the watcher's finding still arrives, once, with its time.
        let text = line("old", at: at(1, 9)) + line("price", at: at(1, 14))
        store = try self.store(text, in: home)
        got = []
        store.onFinished = { got.append($0) }
        store.deliverMissed(now: at(3, 10), calendar: calendar())
        #expect(got.map(\.run) == ["price"])
        let message = try #require(got.first).message(now: at(3, 10))
        #expect(message.hasSuffix(": out price") && message != "out price")
        // A fresh one has no time in front.
        #expect(try #require(got.first).message(now: at(1, 14, 10)) == "out price")
        store = try self.store(text, in: home)
        got = []
        store.onFinished = { got.append($0) }
        store.deliverMissed(now: at(3, 11), calendar: calendar())
        #expect(got.isEmpty)
    }

    @Test(.language(.en)) func manyWaitingResultsBecomeOneMessage() throws {
        let home = try home()
        defer { try? FileManager.default.removeItem(at: home) }
        Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        defer { Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) } }
        let text = (1...5).map { line("n\($0)", at: at(2, 9, $0)) }.joined() + line("bad", at: at(2, 9, 30), code: 1)
        let store = try store(text, in: home)
        var single = [String](), digests = [[RoutineRun]]()
        store.onFinished = { single.append($0.run ?? "") }
        store.onDigest = { digests.append($0) }
        store.deliverMissed(now: at(2, 10), calendar: calendar())
        #expect(single.isEmpty && digests.count == 1 && digests.first?.count == 6)
        let message = RoutineStore.digest(digests[0])
        #expect(message.hasPrefix("6 results") && message.contains("1 of them did not work") && message.contains("Mochi"))
        store.deliverMissed(now: at(2, 11), calendar: calendar())
        #expect(digests.count == 1)
    }

    @Test func nightResultsWaitForTheMorning() throws {
        let home = try home()
        defer { try? FileManager.default.removeItem(at: home) }
        Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        defer { Self.keys.forEach { UserDefaults.standard.removeObject(forKey: $0) } }
        #expect(RoutineStore.quiet(at(2, 23), calendar: calendar()) && RoutineStore.quiet(at(3, 6, 59), calendar: calendar()))
        #expect(!RoutineStore.quiet(at(3, 7), calendar: calendar()) && !RoutineStore.quiet(at(2, 21, 59), calendar: calendar()))
        // Before: something delivered in the evening.
        var text = line("evening", at: at(2, 20))
        var store = try store(text, in: home)
        var got = [String]()
        store.onFinished = { got.append($0.run ?? "") }
        store.deliverMissed(now: at(2, 20, 1), calendar: calendar())
        // At night: macOS's run waits, the user's own test run is answered, a quiet run needs no morning.
        text += line("night", at: at(2, 23)) + line("quiet", at: at(2, 23, 30), silent: true) + line("test", at: at(3, 1), manual: true)
        store = try self.store(text, in: home)
        got = []
        store.onFinished = { got.append($0.run ?? "") }
        store.deliverMissed(now: at(3, 1, 5), calendar: calendar())
        #expect(got == ["test"])
        // In the morning (the app's timer calls again): the night's result arrives, once.
        store.deliverMissed(now: at(3, 7, 5), calendar: calendar())
        #expect(got == ["test", "night"])
        store = try self.store(text, in: home)
        got = []
        store.onFinished = { got.append($0.run ?? "") }
        store.deliverMissed(now: at(3, 8), calendar: calendar())
        #expect(got.isEmpty)
    }

    @Test(.language(.en)) func aFailureIsToldOnceAndItsRecoveryToo() throws {
        func run(_ extra: String, code: Int = 1, silent: Bool = false) throws -> RoutineRun {
            let text = line("x", at: at(2, 10), code: code, silent: silent, extra: extra)
            return try JSONDecoder().decode(RoutineRun.self, from: Data(text.utf8))
        }
        let first = try run(",\"failure\":\"first\"")
        #expect(first.deliverable)
        let told = first.message(now: at(2, 10))
        #expect(told.hasPrefix("This did not work: out x") && told.contains("once it works again"))
        #expect(try !run(",\"repeated\":true").deliverable)
        #expect(try run(",\"failure\":\"again\"").message(now: at(2, 10)).hasPrefix("Still not working"))
        // The first run that works again is told, also when it had nothing new to say.
        let back = try run(",\"recovered\":true,\"seen\":\"Price 229 €\"", code: 0, silent: true)
        #expect(back.deliverable && back.message(now: at(2, 10)) == "Works again. Price 229 €")
        #expect(try !run("", code: 0, silent: true).deliverable)
        // A folder macOS keeps closed: the hint is the message.
        #expect(try run("", code: 77).message(now: at(2, 10)) == "out x")
    }

    @Test func aFolderWatchAlsoLooksIntoSubfoldersAndTheJobKnowsTheApp() throws {
        var routine = Routine(agent: Agent(name: "Mira", job: "", project: "/tmp/p"))
        routine.trigger = .folder
        routine.folder = "/tmp/in"
        routine.active = true
        let script = URL(fileURLWithPath: "/tmp/routine.py")
        let job = try #require(RoutineStore.job(routine, label: "test.routine.", script: script))
        #expect(job["WatchPaths"] as? [String] == ["/tmp/in"])
        #expect(job["StartInterval"] as? Int == RoutineStore.folderLook)
        // A test build is no app: routine.py gets no bundle id and starts nothing.
        let environment = try #require(job["EnvironmentVariables"] as? [String: String])
        #expect(environment["MOCHI_APP_BUNDLE"] == nil && environment["HOME"] != nil)
        routine.folder = nil
        #expect(RoutineStore.job(routine, label: "test.routine.", script: script) == nil)
        routine.trigger = .keyword
        #expect(RoutineStore.job(routine, label: "test.routine.", script: script) == nil)
    }
}
