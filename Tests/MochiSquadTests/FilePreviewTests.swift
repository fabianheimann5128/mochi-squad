import Foundation
import Testing
@testable import MochiSquad

/// Files in agent answers (0.3.3): Nora made two reels and could only open them in QuickTime. The chat now finds the
/// paths an answer names and previews the files, but never anything outside the home or in a protected folder.
@Suite(.serialized) struct FilePreviewTests {
    /// A temporary home with a squad folder, a session folder and a protected folder.
    private struct Fixture {
        let root: URL, home: URL, squad: URL, session: URL
        init() throws {
            root = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-preview-" + UUID().uuidString, isDirectory: true)
                .resolvingSymlinksInPath()
            home = root.appendingPathComponent("home", isDirectory: true)
            squad = home.appendingPathComponent("Squad Reels", isDirectory: true)
            session = home.appendingPathComponent("Library/Caches/dev.mochisquad.app/outbox/abc", isDirectory: true)
            for folder in [squad.appendingPathComponent("renders/final cut"), session, home.appendingPathComponent(".ssh"),
                           home.appendingPathComponent("Library/Application Support/Other"), squad.appendingPathComponent(".claude")] {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            }
            for file in ["renders/reel-1.mp4", "renders/final cut/reel 2.mp4", "cover.png", "zahlen.csv", ".claude/settings.json"] {
                try Data("x".utf8).write(to: squad.appendingPathComponent(file))
            }
            try Data("x".utf8).write(to: session.appendingPathComponent("draft.png"))
            try Data("key".utf8).write(to: home.appendingPathComponent(".ssh/id.png"))
            try Data("x".utf8).write(to: home.appendingPathComponent("Library/Application Support/Other/a.png"))
            try Data("x".utf8).write(to: root.appendingPathComponent("outside.png"))
            try Data("x".utf8).write(to: home.appendingPathComponent("home-note.png"))
            try FileManager.default.createSymbolicLink(at: squad.appendingPathComponent("sneaky.png"), withDestinationURL: home.appendingPathComponent(".ssh/id.png"))
        }
        func files(_ text: String) -> [String] {
            FileMentions.files(in: text, bases: [squad, session], home: home).map { $0.path.replacingOccurrences(of: home.path + "/", with: "") }
        }
        func clean() { try? FileManager.default.removeItem(at: root) }
    }

    // MARK: Finding paths

    @Test func findsMarkdownImagesLinksCodeSpansAndPlainPaths() {
        let text = """
        Fertig! ![Cover](cover.png) und [die Tabelle](<daten/zahlen 2026.csv>). Das Reel liegt in `renders/reel-1.mp4`,
        die zweite Fassung unter /Users/nora/Mochi Squad/reel 2.mp4. Siehe auch notes.md und https://example.com/a.png.
        """
        let found = FileMentions.candidates(in: text)
        #expect(found.contains("cover.png"))
        #expect(found.contains("daten/zahlen 2026.csv"))
        #expect(found.contains("renders/reel-1.mp4"))
        #expect(found.contains("/Users/nora/Mochi Squad/reel 2.mp4"))
        #expect(found.contains("notes.md"))
        #expect(!found.contains { $0.contains("example.com") })
        // In order of appearance, without duplicates.
        #expect(found.first == "cover.png")
        #expect(FileMentions.candidates(in: "`a.png` und a.png") == ["a.png"])
    }

    @Test func ignoresWebLinksCommandsAndVersionNumbers() {
        #expect(FileMentions.candidates(in: "[Doku](https://docs.example.com/guide.pdf)").isEmpty)
        #expect(FileMentions.candidates(in: "Run `open reel.mp4 --background` then").isEmpty)
        #expect(FileMentions.candidates(in: "Version 0.3.3 ist da, e.g. ok").isEmpty)
        #expect(FileMentions.candidates(in: "Mail an nora@studio.de").isEmpty)
        #expect(FileMentions.stripLocation("Sources/App.swift:12:4") == "Sources/App.swift")
    }

    // MARK: Resolving

    @Test func resolvesRelativePathsInTheSquadThenTheSessionFolder() throws {
        let fixture = try Fixture()
        defer { fixture.clean() }
        #expect(fixture.files("Hier: `renders/reel-1.mp4` und ![](cover.png)") == ["Squad Reels/renders/reel-1.mp4", "Squad Reels/cover.png"])
        // Paths with spaces: in backticks, as a link in <…> or percent-encoded, and as a plain absolute path.
        #expect(fixture.files("`renders/final cut/reel 2.mp4`") == ["Squad Reels/renders/final cut/reel 2.mp4"])
        #expect(fixture.files("[Reel](<renders/final cut/reel 2.mp4>)") == ["Squad Reels/renders/final cut/reel 2.mp4"])
        #expect(fixture.files("[Reel](renders/final%20cut/reel%202.mp4)") == ["Squad Reels/renders/final cut/reel 2.mp4"])
        let absolute = fixture.squad.appendingPathComponent("renders/final cut/reel 2.mp4").path
        #expect(fixture.files("Liegt unter \(absolute).") == ["Squad Reels/renders/final cut/reel 2.mp4"])
        // The session's own folder is the second place.
        #expect(fixture.files("Entwurf: draft.png") == ["Library/Caches/dev.mochisquad.app/outbox/abc/draft.png"])
        // A file named twice shows once.
        #expect(fixture.files("cover.png, `cover.png`, ./cover.png") == ["Squad Reels/cover.png"])
    }

    @Test func missingFilesAreNotShown() throws {
        let fixture = try Fixture()
        defer { fixture.clean() }
        #expect(fixture.files("Ich rendere gleich `renders/reel-3.mp4` und lege bild.png ab.").isEmpty)
        #expect(fixture.files("`renders`").isEmpty)   // a folder is no file
    }

    @Test func nothingOutsideTheHomeOrInProtectedFolders() throws {
        let fixture = try Fixture()
        defer { fixture.clean() }
        #expect(fixture.files(fixture.root.appendingPathComponent("outside.png").path).isEmpty)
        #expect(fixture.files("`../../outside.png`").isEmpty)
        #expect(fixture.files("`" + fixture.home.appendingPathComponent(".ssh/id.png").path + "`").isEmpty)
        #expect(fixture.files("`~/.ssh/id.png`").isEmpty)
        #expect(fixture.files("`~/Library/Application Support/Other/a.png`").isEmpty)
        #expect(fixture.files("`.claude/settings.json`").isEmpty)
        // A link inside the squad pointing into a protected folder is followed and refused.
        #expect(fixture.files("![](sneaky.png)").isEmpty)
        // A relative path must stay in the folder it is looked up in.
        #expect(fixture.files("`../home-note.png`").isEmpty)
        #expect(fixture.files("`../Squad Reels/cover.png`") == ["Squad Reels/cover.png"])
        // ~ expands to the home given.
        #expect(fixture.files("`~/Squad Reels/cover.png`") == ["Squad Reels/cover.png"])
        // An absolute path must lie in the squad or the session folder: another file in the home is not shown.
        #expect(fixture.files(fixture.home.appendingPathComponent("home-note.png").path).isEmpty)
        #expect(fixture.files("`~/home-note.png`").isEmpty)
    }

    /// The launcher's dynamic locks hold for previews too: Mochi Memory, the Obsidian vault it lies in and moved
    /// client folders. A squad inside the vault still shows its own files, never the memory folder.
    @Test func dynamicLocksAreHonoured() throws {
        let fixture = try Fixture()
        defer { fixture.clean() }
        let memory = fixture.squad.appendingPathComponent("Mochi Memory", isDirectory: true)
        let client = fixture.squad.appendingPathComponent("client", isDirectory: true)
        for folder in [memory, client] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        try Data("x".utf8).write(to: memory.appendingPathComponent("profil.md"))
        try Data("x".utf8).write(to: client.appendingPathComponent("log.md"))
        let locks = PreviewLocks.locks(memory: memory, environment: ["CLAUDE_CONFIG_DIR": client.path], home: fixture.home)
        func files(_ text: String) -> [String] {
            FileMentions.files(in: text, bases: [fixture.squad], home: fixture.home, locks: locks.always + locks.vaults).map(\.lastPathComponent)
        }
        #expect(files("`Mochi Memory/profil.md`").isEmpty)
        #expect(files("`client/log.md`").isEmpty)
        #expect(files("cover.png") == ["cover.png"])
        // The squad lies in the vault: the vault lock does not hide the squad's files, the memory lock still holds.
        PreviewLocks.set(always: [memory], vaults: [fixture.home])
        defer { PreviewLocks.set(always: [], vaults: [])  }
        #expect(FileMentions.files(in: "cover.png `Mochi Memory/profil.md`", bases: [fixture.squad], home: fixture.home).map(\.lastPathComponent) == ["cover.png"])
        #expect(FileMentions.files(in: fixture.home.appendingPathComponent("home-note.png").path, bases: [fixture.home.appendingPathComponent("elsewhere")], home: fixture.home).isEmpty)
    }

    /// A card drawn for a file must not act on another file that later appears under the same name.
    @Test func aReplacedFileIsNoLongerTheCheckedOne() async throws {
        let fixture = try Fixture()
        defer { fixture.clean() }
        let cache = PreviewCache()
        let found = await cache.files(["cover.png"], bases: [fixture.squad])
        let cover = try #require(found.first)
        #expect(cache.verify(cover))
        let moved = fixture.squad.appendingPathComponent("old-cover.png")
        try FileManager.default.moveItem(at: cover, to: moved)
        try Data("other".utf8).write(to: cover)
        #expect(!cache.verify(cover))
        // The stale hit is gone: the next lookup checks the new file and remembers its identity.
        let again = await cache.files(["cover.png"], bases: [fixture.squad])
        #expect(again == [cover])
        #expect(cache.verify(cover))
        // A file never checked is never verified.
        #expect(!cache.verify(moved))
    }

    /// The preview's read lock is the launcher's: SECRET_PATHS in scripts/launcher.py and FileMentions.protectedPaths
    /// must name the same folders.
    @Test func protectedPathsMatchTheLauncher() throws {
        let launcher = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scripts/launcher.py")
        let source = try String(contentsOf: launcher, encoding: .utf8)
        let start = try #require(source.range(of: "SECRET_PATHS = ("))
        let end = try #require(source[start.upperBound...].range(of: ")\n"))
        let block = source[start.upperBound..<end.lowerBound]
        let regex = try NSRegularExpression(pattern: #""([^"]+)""#)
        let text = String(block)
        let names = regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range(at: 1), in: text).map { String(text[$0]) } }
        #expect(Set(names) == Set(FileMentions.protectedPaths))
        #expect(names.count == FileMentions.protectedPaths.count)
    }

    // MARK: Types

    @Test func typeDetection() {
        func kind(_ name: String) -> FileMentions.Kind { FileMentions.kind(of: URL(fileURLWithPath: "/x/" + name)) }
        #expect(kind("a.PNG") == .image && kind("b.heic") == .image && kind("c.svg") == .image && kind("d.webp") == .image)
        #expect(kind("reel.mp4") == .video && kind("clip.MOV") == .video && kind("x.m4v") == .video)
        #expect(kind("ton.mp3") == .audio && kind("ton.wav") == .audio && kind("ton.m4a") == .audio)
        #expect(kind("plan.pdf") == .pdf)
        #expect(kind("z.csv") == .table && kind("z.tsv") == .table && kind("z.xlsx") == .table)
        #expect(kind("README.md") == .text && kind("main.swift") == .text)
        #expect(kind("archiv.zip") == .other && kind("noext") == .other)
        #expect(!FileMentions.mayOpen(URL(fileURLWithPath: "/x/run.command")))
        #expect(!FileMentions.mayOpen(URL(fileURLWithPath: "/x/Tool.app")))
        #expect(FileMentions.mayOpen(URL(fileURLWithPath: "/x/reel.mp4")))
        // Web pages, SVG and unknown types go to Finder, not to their default app.
        #expect(!FileMentions.mayOpen(URL(fileURLWithPath: "/x/overview.html")))
        #expect(!FileMentions.mayOpen(URL(fileURLWithPath: "/x/logo.svg")))
        #expect(!FileMentions.mayOpen(URL(fileURLWithPath: "/x/archiv.zip")))
    }

    @Test func previewFrameKeepsReelsUpright() {
        let reel = previewFrame(CGSize(width: 1080, height: 1920))
        #expect(reel.height == 400 && reel.width == 225)
        let wide = previewFrame(CGSize(width: 1920, height: 1080))
        #expect(wide.width == 440 && wide.height < 300)
    }

    // MARK: Tables

    @Test func csvWithQuotesSemicolonsAndLimits() {
        let csv = "Name,Notiz,Zahl\n\"Reel 1\",\"Hook, stark\",12\n\"Reel \"\"2\"\"\",\"zwei\nZeilen\",7\n"
        let table = TablePreview.csv(csv)
        #expect(table.rows == [["Name", "Notiz", "Zahl"], ["Reel 1", "Hook, stark", "12"], ["Reel \"2\"", "zwei\nZeilen", "7"]])
        #expect(!table.more)
        // German Excel writes semicolons; a BOM and CRLF line ends are fine.
        #expect(TablePreview.csv("\u{FEFF}a;b\r\n1,5;2\r\n").rows == [["a", "b"], ["1,5", "2"]])
        #expect(TablePreview.csv("a\tb\n1\t2", separator: "\t").rows == [["a", "b"], ["1", "2"]])
        // At most 20 rows and 8 columns.
        let big = (0..<50).map { row in (0..<12).map { "\(row)-\($0)" }.joined(separator: ",") }.joined(separator: "\n")
        let cut = TablePreview.csv(big)
        #expect(cut.rows.count == 20 && cut.rows[0].count == 8 && cut.more)
    }

    @Test func xlsxFirstSheetWithSharedAndInlineStrings() throws {
        let data = try #require(Data(base64Encoded: Self.tinyWorkbook))
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-\(UUID().uuidString).xlsx")
        try data.write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let table = try #require(TablePreview.load(file))
        #expect(table.rows == [["Reel", "Views"], ["Hook A", "", "1200"], ["Inline", "TRUE"]])
        #expect(TablePreview.column(of: "A1") == 0 && TablePreview.column(of: "AB12") == 27)
        // Damaged references never overflow: Excel's last column XFD, nothing past it.
        #expect(TablePreview.column(of: "XFD1") == 16_383)
        #expect(TablePreview.column(of: "XFE1") == nil)
        #expect(TablePreview.column(of: String(repeating: "Z", count: 40) + "1") == nil)
        #expect(TablePreview.column(of: "A") == nil && TablePreview.column(of: "12") == nil && TablePreview.column(of: "A1B") == nil)
        // Not a zip: no table (the preview falls back to the system thumbnail).
        try Data("no zip".utf8).write(to: file)
        #expect(TablePreview.load(file) == nil)
    }

    // MARK: Markdown tables

    @Test func markdownTablesBecomeTableRows() {
        let rows = TextRow.rows("Ergebnis:\n| Reel | Views |\n|---|---:|\n| `l57` | 1,2 Mio |\n| l58 \\| B |\nDanach Text.")
        #expect(rows.count == 3)
        let table = rows[1].table
        #expect(table?.count == 3)
        #expect(table.map { $0.map { $0.map { String($0.characters) } } } == [["Reel", "Views"], ["l57", "1,2 Mio"], ["l58 | B", ""]])
        // A huge table is cut to a bounded window and says so.
        let wide = "| " + (0..<32).map { "K\($0)" }.joined(separator: " | ") + " |\n|" + String(repeating: "---|", count: 32) + "\n"
            + (0..<200).map { "| \($0) |" }.joined(separator: "\n")
        let cut = TextRow.table(wide.components(separatedBy: "\n"))
        #expect(cut?.count == TextRow.maxRows + 2 && cut?.allSatisfy { $0.count == TextRow.maxColumns } == true)
        // Without the separator line it stays text.
        #expect(TextRow.rows("| a | b |\n| c | d |").first?.table == nil)
    }

    @Test func mentionsSitOnTheLastBubbleOfAnAnswer() {
        let line = ChatLine(id: 1, role: "assistant", text: "Fertig.\n\nDas Reel: `renders/reel-1.mp4`\n\nViel Spaß!", timestamp: "")
        let bubbles = Bubble.make(from: [line])
        #expect(bubbles.count == 3)
        #expect(bubbles.last?.mentions == ["renders/reel-1.mp4"])
        #expect(bubbles.dropLast().allSatisfy { $0.mentions.isEmpty })
    }

    static let tinyWorkbook = "UEsDBBQAAAAIADKLfV3muHRrXAAAAGIAAAATAAAAW0NvbnRlbnRfVHlwZXNdLnhtbBXMTQqAIBBA4auE+xxr0SJKL9EFRKYfylGcIer22fLxwZvcE6/mxsJHoll12ihnp+XNyE0V4lntInkE4LBj9KxTRqqyphK91CwbZB9OvyH0xgwQEgmStPI/FNgPUEsDBBQAAAAIADKLfV1aOXyBnwAAAPgAAAAPAAAAeGwvd29ya2Jvb2sueG1sjY85EoMwDEWv4tEBMKRIwRjTpEmbGzggYg/eRnKW48cDoU+l5Y/e11fjJ3jxQmKX4gBd08Ko1TvRek9pFVWMPIAtJfdS8mQxGG5SxliVJVEwpY70kJwJzcwWsQQvT217lsG4CDuhp38YaVnchJc0PQPGskMIvSn1NbYuM2i1OfCvimgCDnBD9AxiW13nGgIE9a42dJ07kFrJ40oewfQXUEsDBBQAAAAIADKLfV1Lp5wQmAAAAAQBAAAaAAAAeGwvX3JlbHMvd29ya2Jvb2sueG1sLnJlbHONzzsOgzAMBuCrRD4Ahg4dKgJLF9aqF4iCIQjyUOy+bt9MVZE6dPTvX5/ltn/6Td0p8xKDhqaqoe/aC21GSsBuSaxKI7AGJ5JOiGwdecNVTBTKZorZGyljnjEZu5qZ8FDXR8zfBuxNNYwa8jA2oK6vRP/YcZoWS+dob56C/DiBj5hXdkRSUJNnEg2fiHE0YqpiAnYt7v7r3lBLAwQUAAAACAAyi31dkOeBi4EAAAC2AAAAFAAAAHhsL3NoYXJlZFN0cmluZ3MueG1sVc47DsIwDIDhq0Q5QB0YGFCaio25A3sEhkTkJdsCjk9KERLj/9mybKdXTuqBxLGWUW8GoydnmUV1LzzqINL2AHwOmD0PtWHpk2ul7KUn3YAbob9wQJScYGvMDrKPRfcz0VlxM2KyIM7C0qudIj75H2nxY613tTp96fDLzyr039wbUEsDBBQAAAAIADKLfV1uhi4GwAAAAHMBAAAWAAAAeGwvd29ya3NoZWV0cy9kYXRhLnhtbG2QTQ7CIBCFr9JwgE5LExeG0vizce0JsKIlFmhgUj2+IxqsiTvmPd43D0T3sGMx6xCNdy2ry4p1Utx9uMVBayzIdbFlA+K0Boj9oK2KpZ+0I+fig1VIY7hCnIJW5xSyI/CqWoFVxjEpkrZXqKQI/l4E2kJq/zpsalZgyyLNs6wEzFJA//G2S6/OHhAjg3gG8cVl/gva8TeCOv2nNJnSJIpxo3H6iIF0E6VAeUiKAKTkS/mWfCdOf0vC4uWQv1Q+AVBLAQIUAxQAAAAIADKLfV3muHRrXAAAAGIAAAATAAAAAAAAAAAAAACAAQAAAABbQ29udGVudF9UeXBlc10ueG1sUEsBAhQDFAAAAAgAMot9XVo5fIGfAAAA+AAAAA8AAAAAAAAAAAAAAIABjQAAAHhsL3dvcmtib29rLnhtbFBLAQIUAxQAAAAIADKLfV1Lp5wQmAAAAAQBAAAaAAAAAAAAAAAAAACAAVkBAAB4bC9fcmVscy93b3JrYm9vay54bWwucmVsc1BLAQIUAxQAAAAIADKLfV2Q54GLgQAAALYAAAAUAAAAAAAAAAAAAACAASkCAAB4bC9zaGFyZWRTdHJpbmdzLnhtbFBLAQIUAxQAAAAIADKLfV1uhi4GwAAAAHMBAAAWAAAAAAAAAAAAAACAAdwCAAB4bC93b3Jrc2hlZXRzL2RhdGEueG1sUEsFBgAAAAAFAAUATAEAANADAAAAAA=="
}
