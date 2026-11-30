import Foundation
import Testing
@testable import MochiSquad

/// Synthetic files only (from the 0.3.3 review). The chosen squad is the boundary, also outside the home.
@Suite struct Media033RegressionTests {
    private func withFolders(_ check: (URL, URL, URL) throws -> Void) throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true).resolvingSymlinksInPath()
        let home = root.appendingPathComponent("Home", isDirectory: true)
        let squad = home.appendingPathComponent("Squad", isDirectory: true)
        let external = root.appendingPathComponent("SelectedSquad", isDirectory: true)
        defer { try? fm.removeItem(at: root) }
        for folder in [squad, external] { try fm.createDirectory(at: folder, withIntermediateDirectories: true) }
        try check(home, squad, external)
    }

    @Test func twoMentionsOfTheSameNormalDocumentMakeOneCard() throws {
        try withFolders { home, squad, _ in
            let file = squad.appendingPathComponent("Plan.md")
            try Data("Beispiel".utf8).write(to: file)
            let files = FileMentions.files(in: "Plan.md und [Plan](Plan.md)", bases: [squad], home: home, locks: [])
            #expect(files.map(\.lastPathComponent) == ["Plan.md"])
        }
    }

    @Test func normalHtmlIsDisplayedAsText() {
        #expect(FileMentions.kind(of: URL(fileURLWithPath: "/example/overview.html")) == .text)
    }

    @Test func aTableHeaderMayContainCommasInsideQuotes() {
        let text = "\"Stadt, Land, Region\";Umsatz\nHamburg;42"
        let preview = TablePreview.csv(text)
        #expect(preview.rows == [["Stadt, Land, Region", "Umsatz"], ["Hamburg", "42"]])
    }

    @Test func theChosenSquadCanBeOutsideTheHome() throws {
        try withFolders { home, _, external in
            let file = external.appendingPathComponent("Plan.md")
            try Data("Probe".utf8).write(to: file)
            let files = FileMentions.files(in: "Plan.md", bases: [external], home: home, locks: [])
            #expect(files.map(\.lastPathComponent) == ["Plan.md"])
        }
    }

    @Test func csvWithCarriageReturnRowsUsesTheHeaderDelimiter() {
        let preview = TablePreview.csv("Name;Kategorien\rA;\"rot,blau,grün,gelb\"")
        #expect(preview.rows == [["Name", "Kategorien"], ["A", "rot,blau,grün,gelb"]])
    }
}

@Suite struct SafeLinkTests {
    @Test func onlyWebAndMailLinksOpen() throws {
        for good in ["https://example.com/a", "http://example.com", "mailto:nora@example.com"] {
            #expect(SafeLinks.allowed(try #require(URL(string: good))))
        }
        for bad in ["file:///etc/passwd", "x-apple.systempreferences:com.apple.preference", "vscode://open", "ssh://host", "javascript:alert(1)", "https:///nohost"] {
            #expect(!SafeLinks.allowed(try #require(URL(string: bad))))
        }
    }
}
