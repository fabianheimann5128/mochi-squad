import Foundation
import Testing
@testable import MochiSquad

/// The documentation page: the website's own Markdown, read and laid out in the app.
@MainActor @Suite struct DocsTests {
    private var bundled: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Docs", isDirectory: true)
    }

    @Test func aPageReadsItsFrontMatterAndBlocks() throws {
        let source = """
        ---
        title: Routines
        summary: Tasks at set times.
        app: 0.3.2
        ---

        Intro with **bold** and a [link](chat.md#start).

        ## Start links {#start-links}

        1. First
        2. Second
          - nested
        - plain

        | Setting | What |
        |---|---|
        | **A** | does a |

        > [!WARNING]
        > Careful here.

        ```
        code line
        ```
        ### Plain heading, with comma
        """
        let page = try #require(DocPage.parse(name: "routines", source: source))
        #expect(page.title == "Routines" && page.summary == "Tasks at set times." && page.version == "0.3.2")
        let blocks = page.blocks
        #expect(blocks.count == 7)
        #expect(blocks[0] == .paragraph("Intro with **bold** and a [link](chat.md#start)."))
        #expect(blocks[1] == .heading(level: 2, text: "Start links", anchor: "start-links"))
        #expect(blocks[2] == .list([.init(text: "First", level: 0, number: "1."), .init(text: "Second", level: 0, number: "2."),
                                    .init(text: "nested", level: 1, number: nil), .init(text: "plain", level: 0, number: nil)]))
        #expect(blocks[3] == .table(header: ["Setting", "What"], rows: [["**A**", "does a"]]))
        #expect(blocks[4] == .note(kind: "WARNING", text: "Careful here."))
        #expect(blocks[5] == .code("code line"))
        #expect(blocks[6] == .heading(level: 3, text: "Plain heading, with comma", anchor: "plain-heading-with-comma"))
        #expect(DocPage.parse(name: "x", source: "no front matter") == nil)
    }

    @Test func linksAndKeysBecomeWhatTheAppOpens() {
        #expect(DocPage.inlineMarkdown("See [Chat](chat.md#start) and <kbd>⌘</kbd> or [web](https://x.y)")
                == "See [Chat](mochi-doc:chat#start) and `⌘` or [web](https://x.y)")
        #expect(DocPage.slug("What’s new? Don't panic") == "whats-new-dont-panic")
        #expect(DocsLibrary.webURL("memory", german: true, anchor: "how-it-works")?.absoluteString == "https://mochi-squad.com/docs/de/memory/#how-it-works")
    }

    @Test func everyBundledPageLoadsAndEveryLinkLeadsToAPage() throws {
        for german in [false, true] {
            let library = DocsLibrary.load(from: bundled, german: german)
            #expect(library.parts.count >= 4 && library.order.count >= 40)
            for name in library.order {
                let page = try #require(library.pages[name])
                let anchors = Set(page.blocks.compactMap { if case let .heading(_, _, anchor) = $0 { return anchor }; return nil })
                #expect(!anchors.contains(""), "empty anchor on \(name)")
                let text = page.body
                let links = text.matches(of: #/\]\(([a-z0-9-]+)\.md(?:#[a-z0-9-]+)?\)/#).map { String($0.output.1) }
                for link in links { #expect(FileManager.default.fileExists(atPath: bundled.appendingPathComponent(link + ".md").path), "\(name) links to \(link)") }
            }
            #expect(!library.search(german ? "Routine" : "Routines").isEmpty)
        }
        // German part titles, as on the website.
        #expect(DocsLibrary.load(from: bundled, german: true).parts.first?.title == "Erste Schritte")
    }

    @Test func everyGlossaryWordIsShortHasStepsAndKnownNeighbours() {
        let keys = Set(Glossary.entries.map(\.key))
        #expect(keys.count == Glossary.entries.count)
        for entry in Glossary.entries {
            #expect(entry.text.count < 220, "\(entry.word) is too long")
            #expect(!entry.steps.isEmpty && entry.steps.allSatisfy { $0.count < 140 }, "\(entry.word) steps")
            #expect(entry.related.allSatisfy { keys.contains($0) && $0 != entry.key }, "\(entry.word) related")
        }
    }
}
