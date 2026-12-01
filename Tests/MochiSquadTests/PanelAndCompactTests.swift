import Foundation
import Testing
@testable import MochiSquad

/// 01.12.2026: the agent's column has two tabs; "kompakt" in the chat sums it up; the hint shows only near the limit.
@MainActor @Suite struct PanelAndCompactTests {
    @Test func theColumnHasActivityAndLibraryOnly() {
        #expect(PanelTab.allCases == [.activity, .library])
    }

    @Test func onlyAWholeCompactMessageIsTheCue() {
        for cue in ["kompakt", "Kompakt!", "/compact", "Fass den Chat zusammen.", "chat aufräumen", "Summarize the chat"] { #expect(CompactHint.isCue(cue)) }
        for text in ["zusammenfassen", "Fass den Bericht zusammen", "kompakt bitte den Ordner", "compact disc"] { #expect(!CompactHint.isCue(text)) }
    }

    @Test func theChatListIsWiderAndOnlyGetsNarrower() {
        #expect(Desk.railWidth(1200) >= 280 && Desk.railWidth(2400) == 360)
        #expect(Workspace.listColumn(100, window: 1600) == Workspace.narrowestList && Workspace.narrowestList == 240)
    }
}
