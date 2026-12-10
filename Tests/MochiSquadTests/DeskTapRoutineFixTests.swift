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
    }

    @Test func aStoppedRunIsNotReportedAsAFailure() throws {
        let line = #"{"routine":"a1","start":"2026-12-10T10:00:00Z","end":"2026-12-10T10:01:00Z","code":143,"stopped":true,"output":"Stopped by you."}"#
        let run = try JSONDecoder().decode(RoutineRun.self, from: Data(line.utf8))
        #expect(!run.deliverable)
    }
}
