import AppKit
import Foundation
import SwiftUI
import Testing
@testable import MochiSquad

/// Review of 01.12.2026: the memory folder never overlaps a protected area (C10), the tour's main button is readable
/// (C28), and a tour started again first brings the coordinator into sight (C29).
struct GuardFixTests {
    private static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: C10

    @Test func memoryFolderChooserRefusesProtectedAreas() throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent("mochi-guard-" + UUID().uuidString, isDirectory: true).resolvingSymlinksInPath()
        defer { try? fm.removeItem(at: base) }
        let home = base.appendingPathComponent("home", isDirectory: true)
        let ssh = home.appendingPathComponent(".ssh", isDirectory: true)
        try fm.createDirectory(at: ssh, withIntermediateDirectories: true)
        let link = home.appendingPathComponent("Shortcut", isDirectory: true)
        try fm.createSymbolicLink(at: link, withDestinationURL: ssh)
        let moved = base.appendingPathComponent("claude-config", isDirectory: true)
        let environment = ["CLAUDE_CONFIG_DIR": moved.path]
        func refused(_ url: URL) -> Bool { MemoryView.protectedOverlap(url, homes: [home], environment: environment) }

        for folder in [ssh, ssh.appendingPathComponent("notes"), home, home.appendingPathComponent("Library"), URL(fileURLWithPath: "/"),
                       home.appendingPathComponent(".claude/memory"), home.appendingPathComponent("Library/Keychains"),
                       home.appendingPathComponent("Library/Application Support/Mochi Squad/memory"),
                       home.appendingPathComponent("Library/Caches/dev.mochisquad.app/outbox"),
                       link, link.appendingPathComponent("inner"), moved.appendingPathComponent("Mochi Memory"), base] {
            #expect(refused(folder), "\(folder.path)")
        }
        for folder in [home.appendingPathComponent("Mochi Memory"), home.appendingPathComponent("Documents/Notes/Mochi Memory"),
                       home.appendingPathComponent("Library/Mobile Documents/iCloud~md~obsidian/Notes/Mochi Memory"),
                       home.appendingPathComponent(".sshnotes")] {
            #expect(!refused(folder), "\(folder.path)")
        }
        #expect(!MemoryView.protectedNotice.isEmpty)
    }

    @Test func memoryViewChecksBeforeMovingOrConnecting() throws {
        let view = try Self.source("Sources/MochiSquad/UI/MemoryView.swift")
        let move = try #require(view.range(of: "private func move(to url: URL) -> Bool {"))
        let check = try #require(view.range(of: "guard !Self.protectedOverlap(url) else {"))
        let switchSetting = try #require(view.range(of: "settings.value.memoryFolder = url.path"))
        #expect(move.upperBound < check.lowerBound && check.upperBound < switchSetting.lowerBound)
        let create = try #require(view.range(of: "guard (try? FileManager.default.createDirectory(at: target"))
        let target = try #require(view.range(of: "guard !Self.protectedOverlap(target) else {"))
        #expect(target.upperBound < create.lowerBound)
    }

    // MARK: C28

    private static func luminance(_ color: Color) throws -> Double {
        let rgb = try #require(NSColor(color).usingColorSpace(.sRGB))
        func linear(_ c: CGFloat) -> Double { let v = Double(c); return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent) + 0.0722 * linear(rgb.blueComponent)
    }

    private static func contrast(_ a: Color, _ b: Color) throws -> Double {
        let (x, y) = (try luminance(a), try luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    @Test func tourButtonTextReachesAA() throws {
        #expect(try Self.contrast(Desk.onAccentFill, Desk.accentFill) >= 4.5)
        // The light blue stays for links and glows; white text on it would not pass.
        #expect(try Self.contrast(.white, Desk.accent) < 4.5)
        let tour = try Self.source("Sources/MochiSquad/UI/Tour.swift")
        #expect(tour.contains(".background(Desk.accentFill, in: Capsule())"))
        #expect(tour.contains(".foregroundStyle(Desk.onAccentFill)"))
        #expect(!tour.contains(".background(Desk.accent, in: Capsule())"))
    }

    // MARK: C29

    @Test func tourWaitsForTheCoordinatorAtItsStart() {
        let first = TourStep.coordinator
        #expect(!first.canShow(shown: false, anchored: false, pageOpen: false))
        #expect(!first.canShow(shown: false, anchored: true, pageOpen: true))
        #expect(first.canShow(shown: false, anchored: true, pageOpen: false))
        // After the wait, or once under way, it shows whatever the window holds.
        #expect(first.canShow(shown: true, anchored: false, pageOpen: true))
        #expect(TourStep.settings.canShow(shown: true, anchored: false, pageOpen: false))
        #expect(TourStep.start.canShow(shown: false, anchored: false, pageOpen: true))
        #expect(TourStep.anchorWait > 0 && TourStep.anchorWait <= 3)
    }

    @Test func everyTourStartGoesThroughThePreparation() throws {
        let workspace = try Self.source("Sources/MochiSquad/UI/Workspace.swift")
        // One place for every entry point: whatever sets nav.tour, the change prepares the window.
        #expect(workspace.contains(".onChange(of: nav.tour) { before, now in"))
        let prepare = try #require(workspace.range(of: "private func prepareTour() {"))
        let body = workspace[prepare.upperBound...].prefix(900)
        for part in ["showMemory = false", "showMarketplace = false", "nav.showSettings = false", "nav.showGlossary = false",
                     "showProcesses = false", "showConnectors = false", "showSkills = false", "nav.place = nil",
                     "nav.selection = .agent(lead.id)"] {
            #expect(body.contains(part), "\(part)")
        }
        #expect(workspace.contains("step.canShow(shown: tourShown, anchored: anchors[step] != nil, pageOpen: onPage || showProcesses)"))
        // The entry points: first launch and the coordinator's show_in_app (Workspace), Help (Sidebar), Settings ▸ General.
        #expect(workspace.contains("case .tour: nav.tour = .coordinator"))
        #expect(workspace.contains("nav.tour == nil { nav.tour = .coordinator }"))
        let sidebar = try Self.source("Sources/MochiSquad/UI/Sidebar.swift")
        #expect(sidebar.contains("private func startTour() { nav.tour = .coordinator }"))
        #expect(try Self.source("Sources/MochiSquad/UI/Onboarding.swift").contains("close(); nav.tour = .coordinator"))
        // The folded rail's Mochi is a place the tour can point at too.
        #expect(sidebar.contains(".tourAnchor(.coordinator)"))
    }
}
