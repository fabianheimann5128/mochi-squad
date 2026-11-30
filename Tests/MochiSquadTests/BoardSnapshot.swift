import AppKit
import SwiftUI
import Testing
@testable import MochiSquad

/// Pictures of the sample boards (MOCHI_SHOTS=<folder> swift test --filter BoardSnapshot).
@MainActor
struct BoardSnapshot {
    @Test func render() throws {
        guard let out = ProcessInfo.processInfo.environment["MOCHI_SHOTS"] else { return }
        L10n.language = .de
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("boards-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        for (name, json) in [("b1-mindmap", BoardSamples.mindmap), ("b2-ringe", BoardSamples.rings), ("b3-ablauf", BoardSamples.flow),
                             ("b4-schritte", BoardSamples.steps), ("b5-dashboard", BoardSamples.dashboard), ("b6-leer", #"{"title":"Neu","nodes":[]}"#)] {
            let file = home.appendingPathComponent(name + BoardDoc.suffix)
            try Data(json.utf8).write(to: file)
            let size = CGSize(width: 1000, height: 680)
            let host = NSHostingView(rootView: BoardCanvas(model: BoardModel(file: file), artist: "Mochi", avatar: "mochi:0.2.1.2:FFFFFF")
                .frame(width: size.width, height: size.height).preferredColorScheme(.dark))
            host.frame = CGRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentView = host
            window.appearance = NSAppearance(named: .darkAqua)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(1.4))
            let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
            host.cacheDisplay(in: host.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out).appendingPathComponent(name + ".png"))
            window.contentView = nil
        }
        // Whiteboard mode: the squad chat on the left, the board on the right.
        let squad = home.appendingPathComponent("Squad", isDirectory: true)
        try FileManager.default.createDirectory(at: squad, withIntermediateDirectories: true)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .de)
        _ = settings.addProject(squad)
        var lead = Agent(name: "Mochi", job: "", project: squad.path, isCoordinator: true)
        lead.avatar = "mochi:0.2.1.2:FFFFFF"
        agents.save(lead)
        let team = TeamLog(folder: home)
        team.append(TeamLine(kind: .user, text: "Lass uns Whiteboard-Modus. Mach mir eine Marketingstrategie für das Café Nordlicht."), project: squad.path)
        team.append(TeamLine(kind: .agent, from: "Mochi", agent: lead.id, text: "Gern! Ich habe die Strategie als Mindmap aufgezeichnet: Zielgruppe, Kanäle, Angebote und woran wir den Erfolg messen. Was davon sollen wir vertiefen?"), project: squad.path)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        let board = try BoardDoc.create(in: squad, title: "Marketingstrategie Café Nordlicht")
        try Data(BoardSamples.mindmap.utf8).write(to: board)
        let nav = Navigation()
        nav.board = BoardItem(file: board)
        let size = CGSize(width: 1500, height: 860)
        let view = BoardSplit(nav: nav, item: BoardItem(file: board)) { TeamChat(project: squad, showRail: .constant(false)) }
            .environmentObject(agents).environmentObject(settings).environmentObject(team).environmentObject(manager).environmentObject(nav)
            .frame(width: size.width, height: size.height).background(Desk.canvas).preferredColorScheme(.dark)
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.appearance = NSAppearance(named: .darkAqua)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(2))
        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out).appendingPathComponent("b7-whiteboard-modus.png"))
        window.contentView = nil
    }
}
