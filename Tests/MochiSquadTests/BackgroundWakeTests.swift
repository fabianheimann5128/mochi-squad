import Foundation
import Testing
@testable import MochiSquad

/// The closed app that scripts/routine.py starts in the background for a result tells it and quits again, unless
/// the user or something running needs it; results held through the night reach the user in the morning.
/// Synchronous on the main actor, like DeliveryTests, so the shared delivery marks are never used by two at once.
@MainActor @Suite struct BackgroundWakeTests {
    @Test func onlyALaunchWithTheArgumentInTheBackgroundIsAWake() {
        #expect(BackgroundWake.woken(arguments: ["/Applications/Mochi Squad.app/Contents/MacOS/MochiSquad", "--background-wake"], active: false))
        // A normal start by the user, or a start that came to the front at once.
        #expect(!BackgroundWake.woken(arguments: ["/Applications/Mochi Squad.app/Contents/MacOS/MochiSquad"], active: false))
        #expect(!BackgroundWake.woken(arguments: ["MochiSquad", "--background-wake"], active: true))
    }

    @Test func theAppQuitsOnlyWhenNothingNeedsIt() {
        let calm = BackgroundWake.Situation()
        #expect(BackgroundWake.shouldQuit(woken: true, calm))
        // Started by the user: never.
        #expect(!BackgroundWake.shouldQuit(woken: false, calm))
        var front = calm; front.broughtToFront = true
        var sessions = calm; sessions.sessionsOpen = true
        var messengers = calm; messengers.messengersSetUp = true
        var dialog = calm; dialog.dialogOpen = true
        for situation in [front, sessions, messengers, dialog] {
            #expect(!BackgroundWake.shouldQuit(woken: true, situation))
        }
    }

    @Test func itWaitsForWhatIsOnItsWayButNotForever() {
        // A moment for messages that are about to go out, even when nothing is on its way yet.
        #expect(!BackgroundWake.delivered(inFlight: 0, waited: 1))
        #expect(BackgroundWake.delivered(inFlight: 0, waited: BackgroundWake.settle))
        // A notification or a phone message still on its way: wait, at most `patience`.
        #expect(!BackgroundWake.delivered(inFlight: 2, waited: 10))
        #expect(BackgroundWake.delivered(inFlight: 2, waited: BackgroundWake.patience))
        #expect(BackgroundWake.patience <= 20)
    }

    @Test func nightResultsAreHeldAndTheMorningTellsThem() throws {
        let keys = ["routineRunsSeen", "routineRunsDelivered"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        defer { keys.forEach { UserDefaults.standard.removeObject(forKey: $0) } }
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-wake-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let at = { (day: Int, hour: Int) in calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))! }
        let stamp = ISO8601DateFormatter().string(from: at(2, 23))
        let runs = home.appendingPathComponent("runs.jsonl")
        try "{\"run\":\"night\",\"routine\":\"r1\",\"name\":\"Mochi\",\"start\":\"\(stamp)\",\"end\":\"\(stamp)\",\"code\":0,\"output\":\"Price 189\"}\n"
            .write(to: runs, atomically: true, encoding: .utf8)
        let store = RoutineStore(file: home.appendingPathComponent("r.json"), runFile: runs)
        var got = [String]()
        store.onFinished = { got.append($0.run ?? "") }
        // Woken at night: nothing is told, and the app knows it holds a result (it leaves the note for the morning).
        store.deliverMissed(now: at(3, 1), calendar: calendar)
        #expect(got.isEmpty && store.holding)
        // Woken by the morning job at 7: told once, nothing held any more.
        store.deliverMissed(now: at(3, 7), calendar: calendar)
        #expect(got == ["night"] && !store.holding)
    }

    @Test func theMorningJobStartsRoutinePyAtSevenForAnInstalledAppOnly() throws {
        let script = URL(fileURLWithPath: "/tmp/routine.py")
        // A test build is no app: routine.py could not start it, so there is no morning job.
        #expect(RoutineStore.morningJob(label: "test.morning", script: script) == nil)
        let app = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-wake-\(UUID().uuidString)/Squad.app")
        let contents = app.appendingPathComponent("Contents")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: app.deletingLastPathComponent()) }
        let info: [String: Any] = ["CFBundleIdentifier": "com.example.squad", "CFBundlePackageType": "APPL"]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0).write(to: contents.appendingPathComponent("Info.plist"))
        let bundle = try #require(Bundle(url: app))
        let job = try #require(RoutineStore.morningJob(label: "test.morning", script: script, bundle: bundle))
        #expect(job["Label"] as? String == "test.morning")
        #expect((job["ProgramArguments"] as? [String])?.suffix(3) == ["-B", "/tmp/routine.py", "--morning"])
        #expect(job["StartCalendarInterval"] as? [[String: Int]] == [["Hour": RoutineStore.quietUntil, "Minute": 0]])
        let environment = try #require(job["EnvironmentVariables"] as? [String: String])
        #expect(environment["MOCHI_APP_BUNDLE"] == "com.example.squad" && environment["HOME"] == AppPaths.home.path)
    }

    @Test func theAppAndRoutinePyAgreeOnTheArgumentAndTheMorningNote() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("scripts/routine.py"), encoding: .utf8)
        #expect(source.contains("WAKE_ARGUMENT = \"\(BackgroundWake.argument)\""))
        #expect(source.contains("MORNING_MARKER = \"\(RoutineStore.morningMarker(in: root).lastPathComponent)\""))
        #expect(source.contains("QUIET_FROM, QUIET_UNTIL = \(RoutineStore.quietFrom), \(RoutineStore.quietUntil)"))
    }
}
