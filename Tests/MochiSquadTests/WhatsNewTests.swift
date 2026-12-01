import Foundation
import Testing
@testable import MochiSquad

/// What's New: one short sentence closed, short points open, never one block of text.
@MainActor @Suite struct WhatsNewTests {
    @Test func entriesKeepTheirIndentedPoints() {
        let parts = WhatsNew.entries("# What's new\n\n## Next version\n\n- **A.** One.\n  - first\n  - second\n- **B.** Two.\n\n## 0.3.2\n- C")
        #expect(parts.map(\.title) == ["Next version", "0.3.2"])
        #expect(parts[0].items.map(\.line) == ["**A.** One.", "**B.** Two."] && parts[0].items[0].children == ["first", "second"])
        #expect(WhatsNew.label("0.3.2") == "Version 0.3.2" && WhatsNew.label("Next version") == "Next version")
    }

    @Test func theSummaryIsTheFirstSentenceAndTheRestBecomesPoints() {
        let parts = WhatsNew.split("Your memory is a page: notes in folders. Rename a note and links follow. \"Today\" opens the daily note.")
        #expect(parts.summary == "Your memory is a page: notes in folders.")
        #expect(WhatsNew.points(parts.rest) == ["Rename a note and links follow.", "\"Today\" opens the daily note."])
    }

    @Test func abbreviationsBracketsAndQuotesDoNotEndASentence() {
        #expect(WhatsNew.points("Drop files (PDF. Word) here, z. B. Fotos. Then „Fertig. Los“ sends. Done.")
                == ["Drop files (PDF. Word) here, z. B. Fotos.", "Then „Fertig. Los“ sends.", "Done."])
        #expect(WhatsNew.points("") == [])
    }

    @Test func aLongFirstSentenceIsCutAtAWord() {
        let long = String(repeating: "word ", count: 50) + "end. Next."
        let parts = WhatsNew.split(long)
        #expect(parts.summary.hasSuffix(" …") && parts.summary.count <= 145 && parts.rest.hasSuffix("end. Next."))
    }
}
