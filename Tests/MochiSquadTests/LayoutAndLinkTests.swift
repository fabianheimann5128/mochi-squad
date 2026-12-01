import Foundation
import SwiftUI
import Testing
@testable import MochiSquad

/// 01.12.2026: WhatsApp turned the helper away as too old; the border to the whiteboard stops where the chat's top line
/// is still whole; the chat list only gets narrower; the WhatsApp helper asks for the current version.
@MainActor @Suite struct LayoutAndLinkTests {
    @Test func whatsAppSaysSoWhenItIsTurnedAwayAsTooOld() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("wa-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let link = WhatsAppLink(settings: settings, seen: home.appendingPathComponent("seen.json"))
        link.handle(["error": "outdated"])
        guard case .failed(let why) = link.state else { Issue.record("expected a failure"); return }
        #expect(why.contains("WhatsApp"))
        // Other errors (a send that failed) do not end the link.
        let other = WhatsAppLink(settings: settings, seen: home.appendingPathComponent("seen2.json"))
        other.handle(["error": "send_failed"])
        #expect(other.state == .off)
    }

    @Test func theWhatsAppHelperAsksForTheCurrentVersion() throws {
        let bridge = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scripts/whatsapp/bridge.mjs")
        let text = try String(contentsOf: bridge, encoding: .utf8)
        #expect(text.contains("fetchLatestWaWebVersion") && text.contains("...(version ? { version } : {})"))
        #expect(text.contains("code === 405") && text.contains("error: 'outdated'"))
    }

    @Test func theBorderStopsWhereTheChatsTopLineIsWhole() {
        // A wide header asks for more room than the usual minimum: the board may not take it.
        #expect(BoardSplit<EmptyView>.clamp(900, total: 1000, chat: 420) == CGFloat(571))
        #expect(BoardSplit<EmptyView>.clamp(900, total: 1000) == 1000 - BoardLayout.minChat - 9)
        #expect(BoardSplit<EmptyView>.clamp(10, total: 1000, chat: 420) == BoardLayout.minBoard)
    }

    @Test func theChatListOnlyGetsNarrower() {
        let most = Desk.railWidth(1600)
        #expect(Workspace.listColumn(0, window: 1600) == most)
        #expect(Workspace.listColumn(9999, window: 1600) == most)
        #expect(Workspace.listColumn(100, window: 1600) == Workspace.narrowestList)
        #expect(Workspace.listColumn(260, window: 1600) == 260)
    }
}
