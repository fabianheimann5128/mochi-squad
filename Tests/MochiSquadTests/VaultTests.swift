import Foundation
import Testing
@testable import MochiSquad

/// The memory vault: the plain format Obsidian reads too ([[links]], properties), our own code.
@MainActor @Suite struct VaultTests {
    private func vault() throws -> (Vault, URL) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("vault-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Shop/Jobs"), withIntermediateDirectories: true)
        return (Vault(root: root), root.resolvingSymlinksInPath())
    }

    @Test func linksAreReadLikeObsidianOutsideCodeOnly() {
        let text = "See [[Shop]], [[Jobs/Ads|the ads]] and [[Pricing#Plans]], ![[logo.png]].\n`[[not a link]]`\n```\n[[nor this]]\n```"
        let links = VaultFile.links(in: text)
        #expect(links.map(\.target) == ["Shop", "Jobs/Ads", "Pricing", "logo.png"])
        #expect(links[1].alias == "the ads" && links[2].heading == "Plans" && links[3].embed)
    }

    @Test func propertiesReadAndWriteBack() {
        let text = "---\nstatus: active\ntags: [a, b]\nproject: \"shop: main\"\n---\n# Body\ntext"
        let (pairs, body) = VaultFile.properties(of: text)
        #expect(pairs.map(\.key) == ["status", "tags", "project"] && pairs[1].value == "a, b" && pairs[2].value == "shop: main" && body == 5)
        let written = VaultFile.setting(properties: [("status", "done"), ("type", "plan")], in: text)
        #expect(written == "---\nstatus: done\ntype: plan\n---\n# Body\ntext")
        #expect(VaultFile.setting(properties: [], in: text) == "# Body\ntext")
        #expect(VaultFile.properties(of: "no block").pairs.isEmpty)
    }

    @Test func aNameFindsTheClosestNote() {
        let resolver = VaultResolver(paths: ["Shop/Notes.md", "Blog/Notes.md", "Shop/Jobs/Ads.md", "Index.md"])
        #expect(resolver.resolve("ads") == "Shop/Jobs/Ads.md")
        #expect(resolver.resolve("Notes", from: "Blog/Today.md") == "Blog/Notes.md")
        #expect(resolver.resolve("Shop/Notes") == "Shop/Notes.md")
        #expect(resolver.resolve("Missing") == nil)
    }

    @Test func theScanFindsTreeBacklinksAndMissingNotes() async throws {
        let (vault, root) = try vault()
        defer { try? FileManager.default.removeItem(at: root) }
        try "Overview: [[Ads]], [[Pricing]]".write(to: root.appendingPathComponent("Shop/Shop.md"), atomically: true, encoding: .utf8)
        try "Back to [[Shop]]".write(to: root.appendingPathComponent("Shop/Jobs/Ads.md"), atomically: true, encoding: .utf8)
        try FileManager.default.createDirectory(at: root.appendingPathComponent(".obsidian"), withIntermediateDirectories: true)
        try "x".write(to: root.appendingPathComponent(".obsidian/app.md"), atomically: true, encoding: .utf8)
        await vault.refresh()
        #expect(vault.scan.notes.keys.sorted() == ["Shop/Jobs/Ads.md", "Shop/Shop.md"])
        #expect(vault.scan.tree.map(\.name) == ["Shop"] && vault.scan.tree[0].children?.first?.name == "Jobs")
        #expect(vault.scan.backlinks["Shop/Shop.md"] == ["Shop/Jobs/Ads.md"] && vault.scan.backlinks["Shop/Jobs/Ads.md"] == ["Shop/Shop.md"])
        #expect(vault.scan.graph.missing["Pricing"] == ["Shop/Shop.md"])
    }

    @Test func renamingANoteUpdatesItsLinksEverywhere() async throws {
        let (vault, root) = try vault()
        defer { try? FileManager.default.removeItem(at: root) }
        try "[[Ads|our ads]] and [[Ads#Budget]] but `[[Ads]]`".write(to: root.appendingPathComponent("Shop/Shop.md"), atomically: true, encoding: .utf8)
        try "ads".write(to: root.appendingPathComponent("Shop/Jobs/Ads.md"), atomically: true, encoding: .utf8)
        await vault.refresh()
        try vault.move("Shop/Jobs/Ads.md", to: "Shop/Jobs/Facebook Ads.md")
        #expect(try vault.text(of: "Shop/Shop.md") == "[[Facebook Ads|our ads]] and [[Facebook Ads#Budget]] but `[[Ads]]`")
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("Shop/Jobs/Facebook Ads.md").path))
    }

    @Test func nothingLeavesTheVault() throws {
        let (vault, root) = try vault()
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(throws: Vault.Failure.outside) { try vault.url(for: "../escape.md") }
        let outside = FileManager.default.temporaryDirectory.appendingPathComponent("outside-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: outside) }
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("Link"), withDestinationURL: outside)
        #expect(throws: Vault.Failure.outside) { try vault.url(for: "Link/secret.md") }
        // New notes get free names; titles lose what a link cannot carry.
        let first = try vault.createNote(in: "Shop", title: "Plan: Q1/Q2")
        let second = try vault.createNote(in: "Shop", title: "Plan: Q1/Q2")
        #expect(first == "Shop/Plan Q1 Q2.md" && second == "Shop/Plan Q1 Q2 2.md")
    }

    @Test func searchFindsNamesBeforeText() throws {
        let (_, root) = try vault()
        defer { try? FileManager.default.removeItem(at: root) }
        let a = root.appendingPathComponent("Shop/Budget.md"), b = root.appendingPathComponent("Shop/Shop.md")
        try "numbers".write(to: a, atomically: true, encoding: .utf8)
        try "line one\nThe budget is 300 €".write(to: b, atomically: true, encoding: .utf8)
        let hits = Vault.search("budget", in: ["Shop/Budget.md": a, "Shop/Shop.md": b])
        #expect(hits.map(\.path) == ["Shop/Budget.md", "Shop/Shop.md"] && hits[1].line == "The budget is 300 €")
    }
}
