import Foundation
import Testing
@testable import MochiSquad

/// Addresses and paths in answers become links; headings keep their level.
struct ChatLinkTests {
    private func links(_ markdown: String) -> [String] {
        TextRow.rich(markdown).runs.compactMap { $0.link?.absoluteString }
    }

    @Test func bareAndLocalAddressesBecomeLinks() {
        #expect(links("Läuft auf http://127.0.0.1:4173/ jetzt.") == ["http://127.0.0.1:4173/"])
        #expect(links("Öffne localhost:3000/admin, bitte.") == ["http://localhost:3000/admin"])
        #expect(links("Siehe https://www.hostinger.com/de.") == ["https://www.hostinger.com/de"])
        #expect(links("Mail an a@b.de und 1/2.5 Liter") == ["mailto:a@b.de"])
    }

    @Test func pathsBecomeFileLinksNotCode() throws {
        let text = TextRow.rich("Die Datei `site/index.html` und ~/Desktop/shot.png")
        let found = text.runs.compactMap(\.link)
        #expect(found.compactMap(FileLink.path(of:)) == ["site/index.html", "~/Desktop/shot.png"])
        #expect(text.runs.allSatisfy { $0.inlinePresentationIntent?.contains(.code) != true })
        // Ordinary code stays code.
        let code = TextRow.rich("Starte `npm run dev`")
        #expect(code.runs.contains { $0.inlinePresentationIntent?.contains(.code) == true } && code.runs.allSatisfy { $0.link == nil })
    }

    @Test func headingsKeepTheirLevel() {
        let rows = TextRow.rows("# Eins\n## Zwei\ntext")
        #expect(rows.map(\.heading) == [1, 2, nil])
        #expect(String(rows[1].text.characters) == "Zwei")
    }
}
