import AppKit
import SwiftUI
import Testing
@testable import MochiSquad

/// Renders the marketplace pages to PNG for a look by eye. Runs only when MOCHI_SHOTS names a folder.
@MainActor @Suite struct MarketplaceSnapshot {
    @Test func render() throws {
        guard let out = ProcessInfo.processInfo.environment["MOCHI_SHOTS"] else { return }
        L10n.language = .de
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("shot-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .de)
        let team = TeamLog(folder: home)
        let nav = Navigation()
        let catalog = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("marketplace/drafts/squads.json")
        let squads = try #require(Marketplace.load(catalog))
        func save<V: View>(_ view: V, _ name: String, _ size: CGSize) {
            let host = NSHostingView(rootView: view.environmentObject(settings).environmentObject(agents).environmentObject(team).environmentObject(nav)
                .frame(width: size.width, height: size.height).preferredColorScheme(.dark))
            host.frame = CGRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentView = host
            window.appearance = NSAppearance(named: .darkAqua)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(1.6))
            let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
            host.cacheDisplay(in: host.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out).appendingPathComponent(name + ".png"))
        }
        let empty = home.appendingPathComponent("empty.json")
        try Data(#"{"version":1,"squads":[]}"#.utf8).write(to: empty)
        save(MarketplacePreview.home(empty, cache: home.appendingPathComponent("e.json")), "0-bald", CGSize(width: 1280, height: 1000))
        save(MarketplacePreview.home(catalog, cache: home.appendingPathComponent("m.json")), "1-start", CGSize(width: 1280, height: 1500))
        save(MarketplacePreview.page(squads[0]), "2-detail", CGSize(width: 1280, height: 2300))
        save(MarketplacePreview.add(squads[0]).background(Desk.dialog), "3-hinzufuegen", CGSize(width: 520, height: 560))
        save(MarketplacePreview.page(squads[2]), "4-detail-recherche", CGSize(width: 900, height: 2400))
        save(VStack(spacing: 40) { GoalPicker(compact: false) { _ in }; GoalPicker(compact: true) { _ in } }.padding(30).background(Desk.canvas),
             "5-ziele", CGSize(width: 760, height: 620))
        save(Glossary().background(Desk.dialog), "6-begriffe", CGSize(width: 520, height: 620))
        let memoryFolder = home.appendingPathComponent("Mochi Memory", isDirectory: true)
        for (name, text) in [("Brand Guide.txt", String(repeating: "Blau und Weiß. ", count: 2000)), ("Preise.txt", "Kaffee 3 Euro")] {
            let file = home.appendingPathComponent(name)
            try text.write(to: file, atomically: true, encoding: .utf8)
            try MemoryDocuments.add(file, memory: memoryFolder, project: nil)
        }
        let memory = MemoryStore(folder: memoryFolder)
        save(MemoryView(previewVault: URL(fileURLWithPath: "/tmp/Claude-Wissen")).environmentObject(memory).background(Desk.dialog),
             "7-memory", CGSize(width: 820, height: 760))
    }
}
