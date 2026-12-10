import Foundation
import os
import Testing
import WebKit
@testable import MochiSquad

/// Launch wave 2, memory: the page does not read unchanged notes again, a version is kept whenever the writer changes,
/// a board page cannot open the browser by itself, and a new memory gets folder names in the interface language.
@MainActor @Suite struct MemorySafetyTests {
    private func folder() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("memsafety-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root.resolvingSymlinksInPath()
    }

    private func write(_ text: String, _ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url, options: .atomic)
    }

    // MARK: The page reads only what changed

    @Test func anIdleRefreshReadsNoNote() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        for index in 0..<3000 {
            try write("Note \(index), see [[Note \((index + 1) % 3000)]]", root.appendingPathComponent("Folder \(index % 30)/Note \(index).md"))
        }
        let reads = OSAllocatedUnfairLock(initialState: 0)
        let vault = Vault(root: root) { url in
            reads.withLock { $0 += 1 }
            return AppPaths.readSmallFile(url, limit: VaultFile.maxNote)
        }
        await vault.refresh()
        #expect(reads.withLock { $0 } == 3000)
        #expect(vault.scan.notes.count == 3000 && vault.scan.graph.edges.count == 3000)
        let generation = vault.generation

        // Nothing changed: nothing is read, nothing on screen changes.
        await vault.refresh()
        await vault.refresh()
        #expect(reads.withLock { $0 } == 3000)
        #expect(vault.generation == generation)

        // One note changed: only that one is read, and its new link counts.
        try write("Now see [[Note 42]]", root.appendingPathComponent("Folder 7/Note 7.md"))
        await vault.refresh()
        #expect(reads.withLock { $0 } == 3001)
        #expect(vault.scan.backlinks["Folder 12/Note 42.md"]?.contains("Folder 7/Note 7.md") == true)
        #expect(vault.scan.backlinks["Folder 8/Note 8.md"]?.contains("Folder 7/Note 7.md") != true)

        // Changed in place with the same size: the nanoseconds of its date tell.
        let inPlace = root.appendingPathComponent("Folder 9/Note 9.md")
        let handle = try FileHandle(forWritingTo: inPlace)
        try handle.write(contentsOf: Data("Note 9, see [[Note 11]]".utf8))
        try handle.close()
        await vault.refresh()
        #expect(reads.withLock { $0 } == 3002)
        #expect(vault.scan.backlinks["Folder 11/Note 11.md"]?.contains("Folder 9/Note 9.md") == true)

        // A new note is read once; a removed one needs no reading.
        try write("New, see [[Note 1]]", root.appendingPathComponent("New.md"))
        try FileManager.default.removeItem(at: root.appendingPathComponent("Folder 3/Note 3.md"))
        await vault.refresh()
        #expect(reads.withLock { $0 } == 3003)
        #expect(vault.scan.notes["New.md"] != nil && vault.scan.notes["Folder 3/Note 3.md"] == nil)
        #expect(vault.scan.graph.missing["Note 3"] == ["Folder 2/Note 2.md"])
    }

    // MARK: Versions when the writer changes

    @Test func aVersionIsKeptWheneverTheWriterChanges() async throws {
        let root = try folder(), history = try folder()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let note = root.appendingPathComponent("Plan.md")
        try write("- first", note)
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        await keeper.look()
        let vault = Vault(root: root, keeper: keeper)
        func newest() throws -> String {
            try String(contentsOf: try #require(keeper.versions(of: note).first).url, encoding: .utf8)
        }

        // The user types: one version, and typing on within the minute adds none.
        try vault.save("- first\n- mine", to: "Plan.md")
        await keeper.look()
        #expect(keeper.versions(of: note).count == 1)
        try await Task.sleep(for: .milliseconds(20))
        try vault.save("- first\n- mine\n- more of mine", to: "Plan.md")
        await keeper.look()
        #expect(keeper.versions(of: note).count == 1)

        // An agent writes over it seconds later: the user's text is kept.
        try await Task.sleep(for: .milliseconds(20))
        try write("- the agent's plan", note)
        await keeper.look()
        #expect(keeper.versions(of: note).count == 2)
        #expect(try newest() == "- first\n- mine\n- more of mine")

        // The agent goes on writing within the minute: spaced again.
        try await Task.sleep(for: .milliseconds(20))
        try write("- the agent's plan\n- step two", note)
        await keeper.look()
        #expect(keeper.versions(of: note).count == 2)

        // The user changes it back: the agent's text is kept.
        try await Task.sleep(for: .milliseconds(20))
        try vault.save("- mine again", to: "Plan.md")
        await keeper.look()
        #expect(keeper.versions(of: note).count == 3)
        #expect(try newest() == "- the agent's plan\n- step two")
    }

    // MARK: Links on a board page

    @Test func onlyARealClickOpensTheBrowser() {
        let web = URL(string: "https://example.com/?q=secret")!
        #expect(BoardLinks.opensInBrowser(web, type: .linkActivated, userJustActed: true))
        // A script "clicking" a link or sending the page elsewhere, without the user doing anything.
        #expect(!BoardLinks.opensInBrowser(web, type: .linkActivated, userJustActed: false))
        #expect(!BoardLinks.opensInBrowser(web, type: .other, userJustActed: true))
        #expect(!BoardLinks.opensInBrowser(web, type: .formSubmitted, userJustActed: true))
        // Only web links.
        for other in ["mailto:a@example.com", "file:///etc/hosts", "javascript:alert(1)", "x-apple.systempreferences:"] {
            #expect(!BoardLinks.opensInBrowser(URL(string: other)!, type: .linkActivated, userJustActed: true))
        }
        #expect(!BoardWebView(frame: .zero).userJustActed)
    }

    @Test func aPageReadsOnlyItsOwnFolder() {
        let folder = URL(fileURLWithPath: "/p/Board")
        #expect(BoardLinks.staysInside(URL(fileURLWithPath: "/p/Board/index.html"), folder: folder))
        #expect(BoardLinks.staysInside(URL(string: "file:///p/Board/sub/page.html#top")!, folder: folder))
        #expect(!BoardLinks.staysInside(URL(fileURLWithPath: "/p/Board copy/index.html"), folder: folder))
        #expect(!BoardLinks.staysInside(URL(fileURLWithPath: "/p/Board/../secret.html"), folder: folder))
        #expect(!BoardLinks.staysInside(URL(string: "https://p/Board/index.html")!, folder: folder))
    }

    // MARK: Folder names

    @Test(.language(.en)) func aNewMemoryInEnglishGetsEnglishFolders() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        MemoryStore(folder: root).arrange(projects: [URL(fileURLWithPath: "/tmp/Shop")])
        for name in ["00 Inbox", "01 Daily notes", "02 Squads", "03 Processes", "09 Archive"] {
            #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent(name).path))
        }
        for name in ["00 Eingang", "01 Tagesnotizen", "03 Abläufe", "09 Archiv"] {
            #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent(name).path))
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 10))!
        #expect(VaultLayout.dailyPath(in: root, for: date, calendar: calendar) == "01 Daily notes/2026-12/2026-12-01.md")
        // The archive is left out under its English name too.
        try write("---\nmochi: project\nproject: /tmp/Shop\n---\n- Old\n", root.appendingPathComponent("09 Archive/Old.md"))
        let store = MemoryStore(folder: root)
        #expect(!store.entries(for: "/tmp/Shop").map(\.text).contains("Old"))
    }

    @Test(.language(.de)) func aNewMemoryInGermanGetsGermanFolders() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(VaultLayout.folders(in: root) == ["00 Eingang", "01 Tagesnotizen", "02 Squads", "03 Abläufe", "09 Archiv"])
    }

    @Test(.language(.en)) func aMemoryKeepsTheFoldersItHas() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        // An older memory with German folders, the app now in English: nothing is renamed or added beside them.
        for name in ["00 Eingang", "01 Tagesnotizen", "02 Squads", "03 Abläufe", "09 Archiv"] {
            try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
        }
        MemoryStore(folder: root).arrange(projects: [])
        let names = try FileManager.default.contentsOfDirectory(atPath: root.path).filter { !$0.hasSuffix(".md") }.sorted()
        #expect(names == ["00 Eingang", "01 Tagesnotizen", "02 Squads", "03 Abläufe", "09 Archiv"])
        #expect(VaultLayout.dailyPath(in: root).hasPrefix("01 Tagesnotizen/"))

        // Only one folder there: the missing ones follow its language.
        let partly = try folder()
        defer { try? FileManager.default.removeItem(at: partly) }
        try FileManager.default.createDirectory(at: partly.appendingPathComponent("09 Archiv"), withIntermediateDirectories: true)
        #expect(VaultLayout.folders(in: partly) == ["00 Eingang", "01 Tagesnotizen", "02 Squads", "03 Abläufe", "09 Archiv"])
    }
}
