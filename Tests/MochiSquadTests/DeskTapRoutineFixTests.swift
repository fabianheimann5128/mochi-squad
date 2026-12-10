import Combine
import Foundation
import Testing
@testable import MochiSquad

/// Desk taps after AirPods, feedback for a routine tap, "Show the screen" without Screen Recording, and running
/// routine runs that can be stopped (audit of 10 December 2026, findings 17 to 20). Nothing here opens the microphone.
@MainActor @Suite(.serialized, .language(.en)) struct DeskTapRoutineFixTests {
    private func store(_ routines: [Routine]) throws -> (RoutineStore, URL) {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-desk-fix-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        try JSONFile.save(routines, to: home.appendingPathComponent("routines.json"))
        return (RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl")), home)
    }

    private func routine(_ task: String, active: Bool = true, sleeping: Bool? = nil) -> Routine {
        var routine = Routine(agent: Agent(name: "Mochi", job: "", project: "/tmp"))
        routine.task = task
        routine.active = active
        routine.sleeping = sleeping
        return routine
    }

    // MARK: 17 – AirPods

    @Test func anotherMicrophonePausesAndTheBuiltInOneResumes() {
        #expect(DeskTapCenter.pause(for: BuiltInAudio.Device(name: "AirPods Pro", builtIn: false)) == .pausedForOtherMicrophone("AirPods Pro"))
        #expect(DeskTapCenter.pause(for: BuiltInAudio.Device(name: "MacBook Pro Microphone", builtIn: true)) == nil)
        #expect(DeskTapCenter.pause(for: nil) == nil)
        // A change of the input brings desk taps back from the AirPods pause, and also re-checks while listening.
        #expect(DeskTapCenter.restartsOnInputChange(.pausedForOtherMicrophone("AirPods"), wanted: true, dictating: false))
        #expect(DeskTapCenter.restartsOnInputChange(.listening, wanted: true, dictating: false))
        #expect(DeskTapCenter.restartsOnInputChange(.blocked("x"), wanted: true, dictating: false))
        // Not when switched off, while dictating (dictation hands the microphone back itself) or when off.
        #expect(!DeskTapCenter.restartsOnInputChange(.pausedForOtherMicrophone("AirPods"), wanted: false, dictating: false))
        #expect(!DeskTapCenter.restartsOnInputChange(.pausedForOtherMicrophone("AirPods"), wanted: true, dictating: true))
        #expect(!DeskTapCenter.restartsOnInputChange(.pausedForDictation, wanted: true, dictating: false))
        #expect(!DeskTapCenter.restartsOnInputChange(.off, wanted: true, dictating: false))
    }

    @Test(arguments: [Language.en, .de]) func thePauseIsOneShortLineNamingTheMicrophone(_ language: Language) {
        L10n.$scoped.withValue(language) {
            let line = DeskTapSection.otherMicrophoneLine("AirPods Pro")
            #expect(line.contains("AirPods Pro"))
            #expect(!line.contains("\n"))
            #expect(line.count < 80)
        }
    }

    // MARK: 18 – a routine tap

    @Test func aTapOnAGoneRoutineSaysSo() throws {
        let (routines, home) = try store([])
        defer { try? FileManager.default.removeItem(at: home) }
        let center = DeskTapCenter.shared
        center.startRoutine("gone1234", in: routines)
        #expect(center.notice?.contains("no longer exists") == true)
        #expect(routines.testing.isEmpty)
    }

    @Test func aPausedRoutineDoesNotRunAndTheTapSaysWhy() throws {
        let paused = routine("Read the news", active: false)
        let archived = routine("Tidy up", sleeping: true)
        let (routines, home) = try store([paused, archived])
        defer { try? FileManager.default.removeItem(at: home) }
        let center = DeskTapCenter.shared
        center.startRoutine(paused.id, in: routines)
        #expect(center.notice?.contains("Read the news") == true)
        #expect(center.notice?.contains("paused") == true)
        center.startRoutine(archived.id, in: routines)
        #expect(center.notice?.contains("Tidy up") == true)
        #expect(routines.testing.isEmpty)
    }

    // MARK: 20 – "Show the screen" without Screen Recording

    @Test func showTheScreenWithoutPermissionAttachesNothingAndSaysHow() async throws {
        let center = DeskTapCenter.shared
        let before = DeskTapCenter.screenAccess
        DeskTapCenter.screenAccess = { false }
        defer { DeskTapCenter.screenAccess = before }
        var attached = [URL]()
        let watch = center.attachRequest.sink { attached.append($0) }
        defer { watch.cancel() }
        center.run(DeskTapAction(kind: .look))
        #expect(center.notice == DeskTapCenter.screenMessage)
        try await Task.sleep(for: .milliseconds(300))
        #expect(attached.isEmpty)
    }

    // MARK: Waking the closed app for a routine result leaves the microphone off

    @Test func aBackgroundLaunchResumesDeskTapsOnlyWhenTheAppComesToTheFront() {
        // Started in the background (open -g): nothing at launch, once when the user brings the app to the front.
        var background = DeskTapLaunch()
        let atLaunch = background.launched(active: false), first = background.becameActive(), second = background.becameActive()
        #expect(!atLaunch && first && !second)
        // A normal launch in front: at once, and not again when the app becomes active.
        var normal = DeskTapLaunch()
        let inFront = normal.launched(active: true), later = normal.becameActive()
        #expect(inFront && !later)
    }

    // MARK: 19 – running routines can be stopped

    @Test func aRunningRunIsListedAndCanBeStopped() async throws {
        let item = routine("Write the report")
        let (routines, home) = try store([item])
        defer { try? FileManager.default.removeItem(at: home) }
        let locks = home.appendingPathComponent("locks", isDirectory: true)
        try FileManager.default.createDirectory(at: locks, withIntermediateDirectories: true)
        let lockFile = locks.appendingPathComponent(item.id + ".lock")

        // Nothing holds the lock: nothing runs, nothing to stop.
        #expect(routines.runningNow(folder: locks).isEmpty)
        #expect(!routines.stopRun(item, folder: locks))

        // A stand-in for the helper: a process whose id is in the lock, which is held (as routine.py holds it).
        let worker = Process()
        worker.executableURL = URL(fileURLWithPath: "/bin/sleep")
        worker.arguments = ["30"]
        try worker.run()
        defer { if worker.isRunning { worker.terminate() } }
        try "\(worker.processIdentifier)".write(to: lockFile, atomically: false, encoding: .utf8)
        let handle = open(lockFile.path, O_RDONLY)
        #expect(handle >= 0)
        defer { close(handle) }
        #expect(flock(handle, LOCK_EX | LOCK_NB) == 0)

        #expect(RoutineStore.runningProcess(item.id, folder: locks) == worker.processIdentifier)
        #expect(routines.runningNow(folder: locks).map(\.id) == [item.id])
        #expect(routines.stopRun(item, folder: locks))
        // The stop is marked as the user's, so the helper does not take it for an interruption.
        #expect(FileManager.default.fileExists(atPath: RoutineStore.stopMarker(item.id, folder: locks).path))
        let deadline = Date().addingTimeInterval(5)
        while worker.isRunning, Date() < deadline { try await Task.sleep(for: .milliseconds(50)) }
        #expect(!worker.isRunning)
        #expect(worker.terminationReason == .uncaughtSignal && worker.terminationStatus == SIGTERM)
    }

    @Test func aLockWithoutAProcessIdStopsNothing() throws {
        let item = routine("Old helper")
        let (routines, home) = try store([item])
        defer { try? FileManager.default.removeItem(at: home) }
        let locks = home.appendingPathComponent("locks", isDirectory: true)
        try FileManager.default.createDirectory(at: locks, withIntermediateDirectories: true)
        let lockFile = locks.appendingPathComponent(item.id + ".lock")
        try "".write(to: lockFile, atomically: false, encoding: .utf8)
        let handle = open(lockFile.path, O_RDONLY)
        defer { close(handle) }
        #expect(flock(handle, LOCK_EX | LOCK_NB) == 0)
        // Still shown as running, but there is no process to stop.
        #expect(routines.runningNow(folder: locks).count == 1)
        #expect(RoutineStore.runningProcess(item.id, folder: locks) == nil)
        #expect(!routines.stopRun(item, folder: locks))
        #expect(!FileManager.default.fileExists(atPath: RoutineStore.stopMarker(item.id, folder: locks).path))
    }

    @Test func anInterruptedRunIsNotReportedAsAFailure() throws {
        let line = #"{"routine":"a1","start":"2026-12-10T10:00:00Z","end":"2026-12-10T10:01:00Z","code":143,"interrupted":true,"output":"Interrupted."}"#
        let run = try JSONDecoder().decode(RoutineRun.self, from: Data(line.utf8))
        #expect(run.interrupted == true && run.stopped == nil)
        #expect(!run.deliverable)
    }

    /// Mochi's picture of recent runs uses the same failure rule as pulse.py: stopped, interrupted, skipped and
    /// repeated runs are no failures.
    @Test func onlyRealNewFailuresCountAsFailed() throws {
        func run(_ extra: String) throws -> RoutineRun {
            try JSONDecoder().decode(RoutineRun.self, from: Data(#"{"routine":"a1","start":"2026-12-10T10:00:00Z""#.utf8 + Data(extra.utf8) + Data("}".utf8)))
        }
        #expect(try run(#","code":1"#).failed)
        #expect(try !run(#","code":0"#).failed)
        #expect(try !run(#","code":75"#).failed)
        #expect(try !run("").failed)
        #expect(try !run(#","code":143,"stopped":true"#).failed)
        #expect(try !run(#","code":143,"interrupted":true"#).failed)
        #expect(try !run(#","code":1,"repeated":true"#).failed)
    }

    /// A changed launchd job is not reloaded while a run of the routine is going (bootout would end it with SIGTERM):
    /// nothing is written until the run is over, then the job is set up.
    @Test func aChangedJobWaitsForTheRunningRun() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-reload-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: home) }
        let locks = home.appendingPathComponent("locks", isDirectory: true)
        let agents = home.appendingPathComponent("LaunchAgents", isDirectory: true)
        let scripts = home.appendingPathComponent("scripts", isDirectory: true)
        for folder in [locks, agents, scripts] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        try "".write(to: scripts.appendingPathComponent("routine.py"), atomically: true, encoding: .utf8)
        var calls = [[String]]()
        RoutineStore.launchctlStandIn = { calls.append($0); return true }
        defer { RoutineStore.launchctlStandIn = nil }

        let mochi = Agent(name: "Mochi", job: "", project: "/tmp")
        var item = Routine(agent: mochi)
        item.task = "Write the report"
        item.active = true
        item.hour = 9
        try JSONFile.save([item], to: home.appendingPathComponent("routines.json"))
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"),
                                    locks: locks, launchAgents: agents)
        let label = (Bundle.main.bundleIdentifier ?? "mochisquad") + ".routine."
        let plist = agents.appendingPathComponent(label + item.id + ".plist")
        // The job macOS has now, from before the change, and a run of it holding the lock.
        try Data("old".utf8).write(to: plist)
        let lockFile = locks.appendingPathComponent(item.id + ".lock")
        try "\(getpid())".write(to: lockFile, atomically: false, encoding: .utf8)
        let handle = open(lockFile.path, O_RDONLY)
        #expect(handle >= 0)
        #expect(flock(handle, LOCK_EX | LOCK_NB) == 0)

        // The job changed (here: its time), for example after an update or a language switch.
        AppPaths.$scopedScriptFolder.withValue(scripts) { routines.installAll() }
        await routines.settled(item.id)
        #expect(routines.pendingReload == [item.id])
        #expect(try Data(contentsOf: plist) == Data("old".utf8))
        #expect(calls.isEmpty)

        // Still running: the reader leaves it waiting.
        AppPaths.$scopedScriptFolder.withValue(scripts) { routines.readRuns() }
        #expect(routines.pendingReload == [item.id])

        // The run is over: the new job is written and loaded.
        close(handle)
        AppPaths.$scopedScriptFolder.withValue(scripts) { routines.readRuns() }
        await routines.settled(item.id)
        #expect(routines.pendingReload.isEmpty)
        #expect(try Data(contentsOf: plist) != Data("old".utf8))
        #expect(calls.contains { $0.first == "bootout" } && calls.contains { $0.first == "bootstrap" })
    }

    @Test func aStoppedRunIsNotReportedAsAFailure() throws {
        let line = #"{"routine":"a1","start":"2026-12-10T10:00:00Z","end":"2026-12-10T10:01:00Z","code":143,"stopped":true,"output":"Stopped by you."}"#
        let run = try JSONDecoder().decode(RoutineRun.self, from: Data(line.utf8))
        #expect(!run.deliverable)
    }
}
