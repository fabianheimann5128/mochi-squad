import Foundation
import Testing
@testable import MochiSquad

/// Stages 2 and 3 of the memory vault: the layout, notes in subfolders, the daily note, versions and the secrets guard.
@MainActor @Suite struct MemoryVaultStageTests {
    private func folder() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("memvault-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root.resolvingSymlinksInPath()
    }

    @Test(.language(.de)) func theLayoutHasItsFoldersAndAnOverviewPerSquad() throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        // A squad note of an earlier version on the top level moves into its folder.
        try "---\nmochi: project\nproject: /tmp/Shop\n---\n# Shop\n- Sells mugs\n".write(to: root.appendingPathComponent("Shop.md"), atomically: true, encoding: .utf8)
        let store = MemoryStore(folder: root)
        store.arrange(projects: [URL(fileURLWithPath: "/tmp/Shop"), URL(fileURLWithPath: "/tmp/Blog")])
        for name in VaultLayout.folders(in: root) { #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent(name).path)) }
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("02 Squads/Shop/Shop.md").path))
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Shop.md").path))
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("02 Squads/Blog/Blog.md").path))
        // Notes in subfolders still count; the archive does not.
        #expect(store.entries(for: "/tmp/Shop").map(\.text) == ["Sells mugs"])
        try "---\nmochi: project\nproject: /tmp/Shop\n---\n- Old\n".write(to: root.appendingPathComponent("09 Archiv/Old.md"), atomically: true, encoding: .utf8)
        store.reload()
        #expect(store.entries(for: "/tmp/Shop").map(\.text) == ["Sells mugs"])
        // A new fact of a new squad goes to its overview note in its folder.
        try store.remember("Uses Shopify", project: "/tmp/Garden", author: "Mira", source: MemorySource(user: true))
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("02 Squads/Garden/Garden.md").path))
    }

    @Test(.language(.de)) func theDailyNoteHasItsPlaceAndAnIndex() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 10))!
        #expect(VaultLayout.dailyPath(in: URL(fileURLWithPath: "/nonexistent-vault"), for: date, calendar: calendar) == "01 Tagesnotizen/2026-12/2026-12-01.md")
        let template = VaultLayout.dailyTemplate(for: date)
        #expect(template.contains("## Index") && template.contains("created: 2026-12-01"))
    }

    @Test func newSecretLinesAreTakenOutOthersStay() {
        let before = "- Uses Shopify\n- api_key: old-and-known"
        let after = "- Uses Shopify\n- api_key: old-and-known\n- password: hunter2\n  - token = abc\n- Ships on Mondays"
        let checked = MemoryKeeper.withoutSecrets(after, before: before)
        let lines = checked.split(separator: "\n").map(String.init)
        #expect(lines[1] == "- api_key: old-and-known")   // was there before: not the keeper's to change
        #expect(lines[2] == "- password: " + MemoryKeeper.redaction && lines[3] == "  - token = " + MemoryKeeper.redaction)
        #expect(lines[4] == "- Ships on Mondays")
        #expect(MemoryKeeper.withoutSecrets("- Ships on Mondays", before: "") == "- Ships on Mondays")
    }

    @Test func aChangedNoteKeepsItsVersionAndCanGoBack() async throws {
        let root = try folder(), history = try folder()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: history) }
        let note = root.appendingPathComponent("Plan.md")
        try "- first".write(to: note, atomically: true, encoding: .utf8)
        let keeper = MemoryKeeper(history: history)
        keeper.use(root)
        await keeper.look()   // seen first: only noted
        #expect(keeper.versions(of: note).isEmpty)
        try await Task.sleep(for: .milliseconds(1100))
        try "- first\n- second\n- password: hunter2".write(to: note, atomically: true, encoding: .utf8)
        await keeper.look()
        #expect(keeper.versions(of: note).count == 1 && keeper.removed.first?.note == "Plan")
        #expect(try String(contentsOf: note, encoding: .utf8) == "- first\n- second\n- password: " + MemoryKeeper.redaction)
        try await keeper.restore(try #require(keeper.versions(of: note).first), to: note)
        #expect(try String(contentsOf: note, encoding: .utf8) == "- first")
    }
}
