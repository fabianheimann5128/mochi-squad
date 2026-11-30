import AppKit
import Darwin
import Foundation
import SwiftUI
import Testing
@testable import MochiSquad

/// Performance measurements, run by tools/bench.sh only: MOCHI_BENCH=1 and a temporary home whose path contains
/// "mochi-bench-home" (with stand-in clients in its ~/.local/bin). In any other run the suite is skipped, so nothing
/// here ever touches the real home. Results go to MOCHI_BENCH_OUT as JSON lines.
enum Bench {
    static let on: Bool = {
        let env = ProcessInfo.processInfo.environment
        return env["MOCHI_BENCH"] == "1" && NSHomeDirectory().contains("mochi-bench-home")
            && FileManager.default.homeDirectoryForCurrentUser.path.contains("mochi-bench-home")
    }()
    static var home: URL { FileManager.default.homeDirectoryForCurrentUser }
    static var squad: URL { home.appendingPathComponent("Squad", isDirectory: true) }

    static func report(_ name: String, _ values: [String: Any]) {
        // Numbers with at most two decimals, as JSON numbers.
        var row = values.mapValues { value -> Any in
            if let number = value as? Double { return NSDecimalNumber(string: String(format: "%.2f", number)) }
            return value
        }
        row["bench"] = name
        guard let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]),
              let line = String(data: data, encoding: .utf8) else { return }
        print(line)
        if let out = ProcessInfo.processInfo.environment["MOCHI_BENCH_OUT"], let handle = FileHandle(forWritingAtPath: out) {
            handle.seekToEndOfFile()
            handle.write(Data((line + "\n").utf8))
            try? handle.close()
        }
    }

    static func ms(_ duration: Duration) -> Double {
        let parts = duration.components
        return (Double(parts.seconds) * 1000 + Double(parts.attoseconds) / 1e15).rounded(toPlaces: 1)
    }

    /// CPU seconds of this process (user + system).
    static func cpu() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func seconds(_ t: timeval) -> Double { Double(t.tv_sec) + Double(t.tv_usec) / 1e6 }
        return seconds(usage.ru_utime) + seconds(usage.ru_stime)
    }

    /// Physical footprint in MiB.
    static func footprint() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return result == KERN_SUCCESS ? (Double(info.phys_footprint) / 1_048_576).rounded(toPlaces: 1) : -1
    }

    static func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2].rounded(toPlaces: 1) }
    /// The 95th percentile by the nearest-rank rule (ceil(0.95 · n)-th value): of 20 values the 19th, not the largest.
    static func p95(_ values: [Double]) -> Double {
        let rank = max(1, Int((Double(values.count) * 0.95).rounded(.up)))
        return values.sorted()[min(values.count, rank) - 1].rounded(toPlaces: 1)
    }

    /// The app's data for a set-up squad: settings, four agents (the coordinator among them).
    @MainActor static func prepareData() {
        AppPaths.scriptFolder = ProcessInfo.processInfo.environment["MOCHI_SCRIPTS"].map { URL(fileURLWithPath: $0, isDirectory: true) }
        try? FileManager.default.createDirectory(at: squad, withIntermediateDirectories: true)
        var settings = AppSettings()
        settings.ownerName = "Probe"
        settings.onboarded = true
        settings.projects = [squad.path]
        try? JSONFile.save(settings, to: AppPaths.file("settings.json"))
        let agents = AgentStore(file: AppPaths.file("agents.json"))
        if agents.agents.isEmpty {
            agents.ensureCoordinator(in: squad, name: "Mochi", provider: .claude)
            for name in ["Nora", "Theo", "Lina"] { agents.save(Agent(name: name, job: "Test", project: squad.path)) }
            agents.flush()
        }
        UserDefaults.standard.set(true, forKey: TourStep.doneKey)
        UserDefaults.standard.set(true, forKey: TourStep.welcomeKey)
    }

    /// The window content as the app builds it, offscreen.
    @MainActor static func host(width: CGFloat = 1300, height: CGFloat = 820) -> (NSWindow, NSHostingView<AnyView>) {
        let state = AppState.shared
        let root = AnyView(RootView()
            .environmentObject(state.settings).environmentObject(state.agents).environmentObject(state.routines)
            .environmentObject(state.team).environmentObject(state.transcripts).environmentObject(state.chats)
            .environmentObject(state.skills).environmentObject(state.limits).environmentObject(state.memory)
            .environmentObject(state.navigation).environmentObject(state.manager).environmentObject(state.messengers))
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: width, height: height), styleMask: [.titled, .resizable],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let view = NSHostingView(rootView: root)
        view.frame = NSRect(x: 0, y: 0, width: width, height: height)
        window.contentView = view
        window.orderBack(nil)
        return (window, view)
    }

    /// A Claude history line.
    static func line(_ role: String, _ text: String, at date: Date = Date()) -> String {
        let stamp = ISO8601DateFormatter().string(from: date)
        let row: [String: Any] = role == "user"
            ? ["type": "user", "timestamp": stamp, "message": ["content": text]]
            : ["type": "assistant", "timestamp": stamp, "message": ["model": "claude-x", "content": [["type": "text", "text": text]]]]
        let data = try! JSONSerialization.data(withJSONObject: row)
        return String(data: data, encoding: .utf8)! + "\n"
    }

    static func journal(_ name: String) -> URL {
        let folder = home.appendingPathComponent(".claude/projects/bench", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(name + ".jsonl")
    }

    static func append(_ text: String, to file: URL) {
        if !FileManager.default.fileExists(atPath: file.path) { FileManager.default.createFile(atPath: file.path, contents: nil) }
        let handle = try! FileHandle(forWritingTo: file)
        handle.seekToEndOfFile()
        handle.write(Data(text.utf8))
        try? handle.close()
    }
}

extension Double {
    func rounded(toPlaces places: Int) -> Double { (self * pow(10, Double(places))).rounded() / pow(10, Double(places)) }
}

@MainActor @Suite(.serialized, .enabled(if: Bench.on)) struct PerformanceBenchmarks {
    /// (a) From the first access of the app state to the first laid-out window with the squad open.
    @Test func coldStart() async throws {
        let clock = ContinuousClock()
        // AppKit and SwiftUI start once per process whatever the app shows: measured apart with a plain view.
        let warmStart = clock.now
        _ = NSApplication.shared
        let plain = NSHostingView(rootView: Text("Mochi"))
        plain.frame = NSRect(x: 0, y: 0, width: 200, height: 50)
        plain.layoutSubtreeIfNeeded()
        let warm = clock.now - warmStart
        let start = clock.now
        Bench.prepareData()
        let prepared = clock.now
        _ = AppState.shared
        let state = clock.now
        let (window, view) = Bench.host()
        view.layoutSubtreeIfNeeded()
        view.display()
        let firstLayout = clock.now
        // Until the workspace has opened the squad (its coordinator is selected).
        let deadline = clock.now.advanced(by: .seconds(10))
        while AppState.shared.navigation.selection == nil, clock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
            view.layoutSubtreeIfNeeded()
        }
        let ready = clock.now
        // The same window once more: what the views cost by themselves, once the process has drawn them before.
        let againStart = clock.now
        let (second, secondView) = Bench.host()
        secondView.layoutSubtreeIfNeeded()
        secondView.display()
        let again = clock.now - againStart
        second.orderOut(nil)
        Bench.report("coldStart", ["secondWindowMs": Bench.ms(again),"appStateMs": Bench.ms(state - prepared), "firstLayoutMs": Bench.ms(firstLayout - state),
                                   "squadOpenMs": Bench.ms(ready - state), "prepareMs": Bench.ms(prepared - start), "frameworkWarmupMs": Bench.ms(warm),
                                   "footprintMiB": Bench.footprint()])
        window.orderOut(nil)
    }

    /// (b) A reply written into the history until its bubble is in the transcript, the way an open chat reads it:
    /// HistoryWatch → history.py → TranscriptStore. The stand-in client "answers" at once.
    @Test func sendToBubble() async throws {
        Bench.prepareData()
        let file = Bench.journal(UUID().uuidString.lowercased())
        Bench.append(Bench.line("user", "Hallo") + Bench.line("assistant", "Hallo zurück"), to: file)
        let store = TranscriptStore()
        let owner = UUID()
        store.reset(owner: owner)
        await store.load(file.path, provider: .claude, owner: owner)
        let watch = HistoryWatch()
        watch.watch(file.path) { Task { @MainActor in await store.load(file.path, provider: .claude, owner: owner) } }
        let clock = ContinuousClock()
        var times = [Double]()
        var timeouts = 0
        for round in 0..<20 {
            let answer = "Antwort \(round)"
            let start = clock.now
            Bench.append(Bench.line("user", "Frage \(round)") + Bench.line("assistant", answer), to: file)
            let deadline = clock.now.advanced(by: .seconds(5))
            while store.lastLine?.text != answer, clock.now < deadline { try await Task.sleep(for: .milliseconds(1)) }
            // Only an answer that really showed is a measurement; a round that ran into the limit is counted apart.
            if store.lastLine?.text == answer { times.append(Bench.ms(clock.now - start)) } else { timeouts += 1 }
            try await Task.sleep(for: .milliseconds(150))
        }
        watch.stop()
        #expect(timeouts == 0, "\(timeouts) of 20 answers never showed")
        guard !times.isEmpty else { return }
        Bench.report("sendToBubble", ["medianMs": Bench.median(times), "p95Ms": Bench.p95(times), "minMs": times.min() ?? 0,
                                      "rounds": times.count, "timeouts": timeouts])
    }

    /// (d) A chat with 5,000 messages, 200 of them naming files: reading, preparing the bubbles, drawing the list.
    @Test func longChat() async throws {
        Bench.prepareData()
        let files = Bench.squad.appendingPathComponent("renders", isDirectory: true)
        try FileManager.default.createDirectory(at: files, withIntermediateDirectories: true)
        var text = ""
        for index in 0..<2500 {
            text += Bench.line("user", "Bitte Abschnitt \(index) prüfen.", at: Date(timeIntervalSinceNow: Double(index - 2500) * 60))
            if index % 12 == 0, index / 12 < 200 {
                let name = "renders/bild-\(index).png"
                try Data("x".utf8).write(to: Bench.squad.appendingPathComponent(name))
                text += Bench.line("assistant", "Fertig, siehe `\(name)`.\n\nNoch ein Absatz mit **Markdown** und einer Liste:\n- eins\n- zwei")
            } else {
                text += Bench.line("assistant", "Erledigt. Der Abschnitt \(index) ist geprüft.\n\nZweiter Absatz.")
            }
        }
        let file = Bench.journal("long-" + UUID().uuidString.lowercased())
        try Data(text.utf8).write(to: file)
        let clock = ContinuousClock()
        let before = Bench.footprint()
        let store = TranscriptStore(pageSize: 5000)
        let owner = UUID()
        store.reset(owner: owner)
        let readStart = clock.now
        await store.load(file.path, provider: .claude, owner: owner)
        let read = clock.now - readStart
        let lines = (0..<5000).map { ChatLine(id: $0, role: $0 % 2 == 0 ? "user" : "assistant", text: $0 % 2 == 0 ? "Frage" : "Antwort mit `renders/bild-0.png`.\n\nZweiter Absatz.", timestamp: "2026-11-30T08:00:00Z") }
        let makeStart = clock.now
        let made = Bubble.make(from: lines)
        let make = clock.now - makeStart
        let afterLoad = Bench.footprint()
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 900, height: 760), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let list = TranscriptList(agentName: "Nora", peers: [:], loadEarlier: nil) { EmptyView() }
            .environmentObject(store)
            .environment(\.projectFolder, Bench.squad)
            .frame(width: 900, height: 760).background(Desk.canvas)
        let view = NSHostingView(rootView: list)
        view.frame = NSRect(x: 0, y: 0, width: 900, height: 760)
        window.contentView = view
        window.orderBack(nil)
        let drawStart = clock.now
        view.layoutSubtreeIfNeeded()
        view.display()
        let draw = clock.now - drawStart
        // Previews of the visible answers settle.
        try await Task.sleep(for: .seconds(2))
        let redrawStart = clock.now
        view.layoutSubtreeIfNeeded()
        view.display()
        let redraw = clock.now - redrawStart
        Bench.report("longChat", ["bubbles": store.bubbles.count, "readMs": Bench.ms(read), "bubbleMake5000Ms": Bench.ms(make),
                                  "firstDrawMs": Bench.ms(draw), "redrawMs": Bench.ms(redraw), "footprintBeforeMiB": before,
                                  "footprintLoadedMiB": afterLoad, "footprintDrawnMiB": Bench.footprint(), "made": made.count])
        window.orderOut(nil)
    }

    /// (c) Idle: the squad open with its coordinator's chat and four agents, no session working, for 60 seconds.
    @Test func idleCPU() async throws {
        Bench.prepareData()
        let state = AppState.shared
        let (window, view) = Bench.host()
        view.layoutSubtreeIfNeeded()
        state.manager.start()
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(10))
        while state.navigation.selection == nil, clock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        try await Task.sleep(for: .seconds(5))
        let seconds = Double(ProcessInfo.processInfo.environment["MOCHI_BENCH_IDLE"] ?? "60") ?? 60
        let calls = PythonTool.calls
        let cpu = Bench.cpu(), start = clock.now
        try await Task.sleep(for: .seconds(seconds))
        let spent = Bench.cpu() - cpu, wall = Bench.ms(clock.now - start) / 1000
        Bench.report("idleCPU", ["seconds": wall.rounded(toPlaces: 1), "cpuPercent": (100 * spent / wall).rounded(toPlaces: 2),
                                 "helperRuns": PythonTool.calls - calls, "footprintMiB": Bench.footprint()])
        state.manager.shutdown()
        window.orderOut(nil)
    }
}
