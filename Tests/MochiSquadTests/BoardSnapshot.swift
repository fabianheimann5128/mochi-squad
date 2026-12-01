import AppKit
import SwiftUI
import Testing
@testable import MochiSquad

/// Pictures of the sample boards (MOCHI_SHOTS=<folder> swift test --filter BoardSnapshot). Without the folder the test is
/// reported as skipped; with it, every picture is also checked: right size, and really drawn (not one flat colour).
@MainActor
struct BoardSnapshot {
    static let folder = ProcessInfo.processInfo.environment["MOCHI_SHOTS"]

    private func shoot(_ view: some View, size: CGSize, name: String) throws {
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height).preferredColorScheme(.dark))
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.appearance = NSAppearance(named: .darkAqua)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(1.4))
        let rep = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        window.contentView = nil
        #expect(CGFloat(rep.pixelsWide) >= size.width && CGFloat(rep.pixelsHigh) >= size.height, "\(name)")
        // Drawn: a grid of samples shows many colours, not an empty frame.
        var colours = Set<String>()
        for x in stride(from: 0, to: rep.pixelsWide, by: max(1, rep.pixelsWide / 60)) {
            for y in stride(from: 0, to: rep.pixelsHigh, by: max(1, rep.pixelsHigh / 60)) {
                if let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) {
                    colours.insert("\(Int(c.redComponent * 31))-\(Int(c.greenComponent * 31))-\(Int(c.blueComponent * 31))")
                }
            }
        }
        #expect(colours.count >= 8, "\(name): only \(colours.count) colours")
        let png = try #require(rep.representation(using: .png, properties: [:]))
        try png.write(to: URL(fileURLWithPath: try #require(Self.folder)).appendingPathComponent(name + ".png"))
    }

    @Test(.enabled(if: folder != nil, "Set MOCHI_SHOTS to a folder to render the board pictures"))
    func render() throws {
        L10n.language = .de
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("boards-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        func board(_ name: String, _ json: String) throws -> BoardModel {
            let file = home.appendingPathComponent(name + BoardDoc.suffix)
            try Data(json.utf8).write(to: file)
            return BoardModel(file: file)
        }
        for (name, json) in [("b1-mindmap", BoardSamples.mindmap), ("b2-ringe", BoardSamples.rings), ("b3-ablauf", BoardSamples.flow),
                             ("b4-schritte", BoardSamples.steps), ("b5-dashboard", BoardSamples.dashboard), ("b6-leer", #"{"title":"Neu","nodes":[]}"#),
                             ("b8-spalten-diagramme", BoardSamples.columnsWithCharts)] {
            try shoot(BoardCanvas(model: try board(name, json), artist: "Mochi", avatar: "mochi:0.2.1.2:FFFFFF"), size: CGSize(width: 1000, height: 680), name: name)
        }
        // The narrowest board: every tool still there (the rarer ones in a menu).
        try shoot(BoardCanvas(model: try board("b9-schmal", BoardSamples.mindmap), artist: "Mochi"), size: CGSize(width: BoardLayout.minBoard, height: 600), name: "b9-schmal")
        // A damaged file: said plainly, nothing to edit.
        try shoot(BoardCanvas(model: try board("b11-defekt", #"{"title":"Plan","nodes":[{"id""#), artist: "Mochi"), size: CGSize(width: 700, height: 500), name: "b11-defekt")

        // Whiteboard mode: the squad chat on the left, the board on the right; in a narrow window, one above the other.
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
        let file = try BoardDoc.create(in: squad, title: "Marketingstrategie Café Nordlicht")
        try Data(BoardSamples.mindmap.utf8).write(to: file)
        let nav = Navigation()
        nav.board = BoardItem(file: file)
        for (name, size) in [("b7-whiteboard-modus", CGSize(width: 1500, height: 860)), ("b10-whiteboard-schmal", CGSize(width: 640 - IconRail.width, height: 760)),
                             ("b12-whiteboard-nebeneinander-knapp", CGSize(width: BoardLayout.sideBySide, height: 760))] {
            let view = BoardSplit(nav: nav, item: BoardItem(file: file)) { TeamChat(project: squad, showRail: .constant(false)) }
                .environmentObject(agents).environmentObject(settings).environmentObject(team).environmentObject(manager).environmentObject(nav)
                .background(Desk.canvas)
            try shoot(view, size: size, name: name)
        }
    }
}
