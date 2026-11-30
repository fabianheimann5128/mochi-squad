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
    }
}
