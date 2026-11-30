import AppKit
import SwiftUI
import Testing
@testable import MochiSquad

@MainActor
struct MochiKitTests {
    @Test func everyPartHasANameAndOldKeysStay() {
        #expect(MochiStudio.builds.count == MochiLook.Build.allCases.count)
        #expect(MochiStudio.tops.count == MochiLook.Top.allCases.count)
        #expect(MochiStudio.eyes.count == MochiLook.Eyes.allCases.count)
        #expect(MochiStudio.extras.count == MochiLook.Extra.allCases.count)
        #expect(Set(MochiLook.palette.map(\.hex)).count == MochiLook.palette.count)
        // A key saved before the kit grew means the same Mochi.
        let old = MochiLook(key: "mochi:2.11.5.4:FF7EB6")
        #expect(old.build == .chubby && old.top == .crown && old.eyes == .shiny && old.extra == .scarf && old.hex == "FF7EB6")
        let new = MochiLook(build: .mini, top: .wizard, eyes: .anime, extra: .pearls, hex: "8EE3C8")
        #expect(MochiLook(key: new.key) == new)
        #expect(MochiStudio.variety > 100_000)
    }

    /// MOCHI_SHOTS=<folder> swift test --filter MochiKitTests: every new part on a Mochi, and the studio.
    @Test func pictures() throws {
        guard let out = ProcessInfo.processInfo.environment["MOCHI_SHOTS"] else { return }
        L10n.language = .de
        func save<V: View>(_ view: V, _ name: String, _ size: CGSize) throws {
            let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height).preferredColorScheme(.dark))
            host.frame = CGRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentView = host
            window.appearance = NSAppearance(named: .darkAqua)
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.8))
            let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
            host.cacheDisplay(in: host.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out).appendingPathComponent(name + ".png"))
            window.contentView = nil
        }
        let colours = MochiLook.palette.map(\.hex)
        var looks = [(String, MochiLook)]()
        for (i, top) in MochiLook.Top.allCases.dropFirst(15).enumerated() { looks.append((MochiStudio.tops[top.rawValue], MochiLook(top: top, hex: colours[(i + 9) % colours.count]))) }
        for (i, eyes) in MochiLook.Eyes.allCases.dropFirst(8).enumerated() { looks.append((MochiStudio.eyes[eyes.rawValue], MochiLook(eyes: eyes, hex: colours[(i + 2) % colours.count]))) }
        for (i, extra) in MochiLook.Extra.allCases.dropFirst(8).enumerated() { looks.append((MochiStudio.extras[extra.rawValue], MochiLook(extra: extra, hex: colours[(i + 5) % colours.count]))) }
        for build in MochiLook.Build.allCases.dropFirst(4) { looks.append((MochiStudio.builds[build.rawValue], MochiLook(build: build, top: .cat, hex: "4C8DFF"))) }
        let grid = LazyVGrid(columns: Array(repeating: GridItem(.fixed(120)), count: 8), spacing: 14) {
            ForEach(Array(looks.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 6) {
                    MochiAvatar(key: item.1.key, size: 96)
                    Text(item.0).font(.system(size: 12)).foregroundStyle(Desk.dim)
                }
            }
        }.padding(24).background(Desk.canvas)
        try save(grid, "m1-neue-teile", CGSize(width: 1040, height: 520))
        var key = MochiLook(build: .classic, top: .wizard, eyes: .anime, extra: .pearls, hex: "C7B8FF").key
        try save(MochiStudio(key: Binding(get: { key }, set: { key = $0 })), "m2-studio", CGSize(width: 470, height: 470))
    }
}
