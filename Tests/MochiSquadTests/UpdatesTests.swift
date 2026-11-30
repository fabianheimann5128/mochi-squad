import Testing
@testable import MochiSquad

@MainActor
struct UpdatesTests {
    @Test func comparesVersionsAsNumbers() {
        #expect(Updates.newer("1.10", than: "1.9"))
        #expect(Updates.newer("2.0", than: "1.99.9"))
        #expect(!Updates.newer("1.4", than: "1.4"))
        #expect(!Updates.newer("1.3.9", than: "1.4"))
    }

    @Test func releaseNotesBecomePlainLines() {
        let html = "<h2>1.5</h2><ul><li>Ein <b>Whiteboard</b> &amp; mehr</li><li>Neue Mochis</li><li>x</li></ul>"
        #expect(Updates.lines(fromHTML: html) == ["Ein Whiteboard & mehr", "Neue Mochis"])
        #expect(Updates.lines(fromHTML: "<p>Schneller.</p><p>Ruhiger.</p>") == ["Schneller.", "Ruhiger."])
        #expect(Updates.lines(fromHTML: nil).isEmpty)
        let many = (1...9).map { "<li>Punkt \($0)</li>" }.joined()
        #expect(Updates.lines(fromHTML: many).count == 4)
    }

    @Test func testCopiesNeverLookButCanPretend() {
        let plain = Updates(arguments: [], bundle: .main)
        #expect(!plain.available)
        #expect(!plain.waiting)
        let demo = Updates(arguments: ["-MochiDemoUpdate"], bundle: .main)
        #expect(demo.available && demo.waiting && demo.version == "9.9")
        demo.later()
        #expect(demo.waiting, "No keeps the badge")
        #expect(!demo.showSheet)
    }
}
