import AppKit
import SwiftUI
import Testing
@testable import MochiSquad

/// Pictures of a chat answer (MOCHI_SHOTS=<folder> swift test --filter ChatSnapshot): typography, links, paths and file
/// previews as the chat draws them. Without the folder the test is reported as skipped.
@MainActor
struct ChatSnapshot {
    static let folder = ProcessInfo.processInfo.environment["MOCHI_SHOTS"]

    private func shoot(_ view: some View, size: CGSize, name: String) async throws {
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height, alignment: .topLeading)
            .background(Desk.canvas).preferredColorScheme(.dark))
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.appearance = NSAppearance(named: .darkAqua)
        host.layoutSubtreeIfNeeded()
        // Asleep, not in a nested run loop: the previews' tasks need the main actor free to finish.
        try await Task.sleep(for: .seconds(4))
        host.layoutSubtreeIfNeeded()
        let rep = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        window.contentView = nil
        let png = try #require(rep.representation(using: .png, properties: [:]))
        try png.write(to: URL(fileURLWithPath: try #require(Self.folder)).appendingPathComponent(name + ".png"))
    }

    static let answer = """
    ## Die Seite steht

    Ich habe die Startseite für **NoMoneyNoHoney** gebaut und lokal gestartet. Du kannst sie hier ansehen: http://127.0.0.1:4173/ – oder als [Vorschau im Browser](http://localhost:4173/preview).

    Die wichtigsten Dateien:

    - `site/index.html` – der Aufbau der Seite
    - `site/styles/main.css` – Farben, Schrift und Abstände
    - Der Screenshot liegt unter `shots/hero.png`

    ### Was noch fehlt

    1. Die Texte für den Abschnitt „Team“ kommen noch von dir.
    2. Für die Domain brauche ich deine Zugangsdaten bei Hostinger, siehe https://www.hostinger.com/de.

    Sag mir einfach, ob dir die Richtung gefällt.
    """

    @Test(.enabled(if: folder != nil, "Set MOCHI_SHOTS to a folder to render the chat pictures"))
    func render() async throws {
        L10n.language = .de
        let squad = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("chat-" + UUID().uuidString, isDirectory: true)
        let shots = squad.appendingPathComponent("shots", isDirectory: true)
        try FileManager.default.createDirectory(at: shots, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: squad) }
        try Self.picture(CGSize(width: 1600, height: 1000)).write(to: shots.appendingPathComponent("hero.png"))

        let lines = [ChatLine(id: 1, role: "user", text: "Bau mir die Startseite für NoMoneyNoHoney und zeig sie mir.", timestamp: ""),
                     ChatLine(id: 2, role: "assistant", text: Self.answer, timestamp: "")]
        let bubbles = Bubble.make(from: lines)
        let chat = VStack(alignment: .leading, spacing: 0) {
            ForEach(bubbles) { bubble in
                BubbleView(bubble: bubble, avatar: nil).padding(.top, bubble.gap)
            }
        }
        .frame(maxWidth: 960, alignment: .leading).padding(.horizontal, 24).padding(.vertical, 18).frame(maxWidth: .infinity)
        .environment(\.projectFolder, squad).environment(\.fileActionsShown, true)
        try await shoot(chat, size: CGSize(width: 1100, height: 1180), name: (ProcessInfo.processInfo.environment["MOCHI_SHOT_NAME"] ?? "chat"))
    }

    /// A warm gradient as a stand-in screenshot.
    static func picture(_ size: CGSize) throws -> Data {
        let image = NSImage(size: size)
        image.lockFocus()
        NSGradient(starting: NSColor(red: 0.95, green: 0.65, blue: 0.25, alpha: 1), ending: NSColor(red: 0.55, green: 0.25, blue: 0.1, alpha: 1))?
            .draw(in: CGRect(origin: .zero, size: size), angle: -60)
        NSString(string: "NoMoneyNoHoney").draw(at: CGPoint(x: 120, y: 520),
                                                withAttributes: [.font: NSFont.systemFont(ofSize: 150, weight: .black), .foregroundColor: NSColor.black])
        image.unlockFocus()
        let rep = try #require(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        return try #require(rep.representation(using: .png, properties: [:]))
    }
}
