import Combine
import Foundation
import Testing
@testable import MochiSquad

/// Obsidian vaults, Mochi Memory moves, the process display, Codex model lists, plan folders and the usage ring
/// (review of 28 Nov 2026). Only scratch folders and fakes: no real vault, no real Codex, no helper runs.
private func scratch() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-vault-" + UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return Obsidian.canonical(folder)
}

private func makeVault(_ url: URL) throws {
    try FileManager.default.createDirectory(at: url.appendingPathComponent(".obsidian"), withIntermediateDirectories: true)
}

@Suite struct VaultDetectionTests {
    @Test func sameNamedVaultsAreToldApartAndKeepTheirIds() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        for path in ["A/Notizen", "B/Notizen", "Solo"] { try makeVault(home.appendingPathComponent(path)) }
        let list = """
        {"vaults":{"id-a":{"path":"\(home.path)/A/Notizen","ts":3},"id-b":{"path":"\(home.path)/B/Notizen","ts":2},"id-s":{"path":"\(home.path)/Solo","ts":1}}}
        """
        let vaults = Obsidian.vaults(from: Data(list.utf8), home: home)
        #expect(Obsidian.labels(vaults) == ["Notizen (A)", "Notizen (B)", "Solo"])
        #expect(vaults.map(\.key) == ["id-a", "id-b", "id-s"])
    }

    @Test func aFileNamedObsidianIsNoVaultAnywhere() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let fake = home.appendingPathComponent("Fake", isDirectory: true)
        try FileManager.default.createDirectory(at: fake, withIntermediateDirectories: true)
        try Data().write(to: fake.appendingPathComponent(".obsidian"))
        #expect(!Obsidian.hasMarker(fake))
        #expect(!Obsidian.usable(fake, home: home))
        #expect(Obsidian.vault(containing: fake.appendingPathComponent("Mochi Memory"), home: home) == nil)
    }

    @Test func homeMarkerMeansNoVaultAndLinksResolveLikeTheLauncher() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        try makeVault(home)
        #expect(Obsidian.vault(containing: home.appendingPathComponent("Docs/Mochi Memory"), home: home) == nil)
        let vault = home.appendingPathComponent("Docs/Notes", isDirectory: true)
        try makeVault(vault)
        let link = home.appendingPathComponent("Docs/Link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: vault)
        #expect(Obsidian.vault(containing: link.appendingPathComponent("Mochi Memory"), home: home)?.path == vault.path)
    }

    @Test func squadsInsideTheVaultAreNamed() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let vault = home.appendingPathComponent("Notes", isDirectory: true)
        try makeVault(vault)
        let paths = [vault.path, vault.appendingPathComponent("Site").path, home.appendingPathComponent("Notes2").path, home.path]
        #expect(Obsidian.squads(paths, inside: vault) == [vault.path, vault.appendingPathComponent("Site").path])
        #expect(MemoryView.notesHelp(squadsInside: []).contains(t("full access", "Vollzugriff")))
        #expect(MemoryView.notesHelp(squadsInside: ["Site"]).contains("Site"))
    }

    @Test func registryIsReadOnlyUpToItsLimit() throws {
        let folder = try scratch()
        defer { try? FileManager.default.removeItem(at: folder) }
        let big = folder.appendingPathComponent("big.json"), small = folder.appendingPathComponent("small.json")
        try Data(count: 1_000_001).write(to: big)
        try Data("{}".utf8).write(to: small)
        let link = folder.appendingPathComponent("link.json")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: small)
        #expect(AppPaths.readSmallFile(big, limit: 1_000_000, follow: true) == nil)
        #expect(AppPaths.readSmallFile(link, limit: 1_000_000, follow: true) == Data("{}".utf8))
        #expect(AppPaths.readSmallFile(link) == nil)
    }
}

@MainActor @Suite struct MemoryMoveTests {
    @Test func noteWithTheEarlierIntroIsMergedNotKeptTwice() throws {
        let root = try scratch()
        defer { try? FileManager.default.removeItem(at: root) }
        let old = root.appendingPathComponent("Old", isDirectory: true), new = root.appendingPathComponent("New", isDirectory: true)
        for folder in [old, new] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        let head = "---\nmochi: project\nproject: \"/tmp/sq\"\n---\n# sq\n\n"
        let earlier = head + "What the team remembers about this project. About the person: [[About me]]\n\n- Old fact\n"
        #expect(MemoryStore.onlyEntries(Data(earlier.utf8)))
        #expect(!MemoryStore.onlyEntries(Data((head + "Something the user wrote.\n\n- Old fact\n").utf8)))
        try Data(earlier.utf8).write(to: old.appendingPathComponent("sq.md"))
        try Data((head + MemoryStore.projectIntro + "\n\n- New fact\n").utf8).write(to: new.appendingPathComponent("sq.md"))
        let store = MemoryStore(folder: old)
        let result = store.move(to: new)
        #expect(result.switched && result.stayed.isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: new.path).filter { $0.hasSuffix(".md") } == ["sq.md"])
        #expect(Set(store.entries(for: "/tmp/sq").map(\.text)) == ["Old fact", "New fact"])
    }
}

@Suite struct ActivityFileTests {
    private func line(_ file: String) -> String {
        #"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Read","input":{"file_path":"/x/\#(file)"}}]}}"# + "\n"
    }

    @Test func sameLengthReplacementInTheSameSecondIsSeen() throws {
        let folder = try scratch()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("h.jsonl"), next = folder.appendingPathComponent("next.jsonl")
        try Data(line("Alpha.md").utf8).write(to: file)
        #expect(Activity.describe(file: file.path) == t("Reads Alpha.md", "Liest Alpha.md"))
        let stamp = try #require(try FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date)
        try Data(line("Bravo.md").utf8).write(to: next)
        try FileManager.default.setAttributes([.modificationDate: stamp], ofItemAtPath: next.path)
        #expect(rename(next.path, file.path) == 0)
        #expect(Activity.describe(file: file.path) == t("Reads Bravo.md", "Liest Bravo.md"))
    }

    @Test func aPipeAtTheHistoryPathIsRefusedWithoutWaiting() throws {
        let folder = try scratch()
        defer { try? FileManager.default.removeItem(at: folder) }
        let pipe = folder.appendingPathComponent("stuck.jsonl")
        #expect(mkfifo(pipe.path, 0o600) == 0)
        let started = Date()
        #expect(Activity.describe(file: pipe.path) == nil)
        #expect(Date().timeIntervalSince(started) < 2)
    }
}

@Suite(.serialized) struct CodexCatalogTests {
    private static let listed = #"{"models":[{"slug":"std-1","visibility":"list","supported_reasoning_levels":[{"effort":"low"}]},{"slug":"odd"}]}"#

    private func withHomes(_ body: (URL, URL) async throws -> Void) async throws {
        let root = try scratch()
        let standard = root.appendingPathComponent("std", isDirectory: true), plan = root.appendingPathComponent("plan", isDirectory: true)
        for folder in [standard, plan] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        let saved = (CodexCatalog.standardHome, CodexCatalog.accountHome, CodexCatalog.fetcher)
        CodexCatalog.standardHome = { standard }
        CodexCatalog.accountHome = { $0 == "plan-1a2b" ? plan : nil }
        defer {
            (CodexCatalog.standardHome, CodexCatalog.accountHome, CodexCatalog.fetcher) = saved
            try? FileManager.default.removeItem(at: root)
        }
        try await body(standard, plan)
    }

    @Test func aFreshPlanFetchesItsOwnListAlthoughTheRegularOneHasEntries() async throws {
        try await withHomes { standard, plan in
            try Data(Self.listed.utf8).write(to: standard.appendingPathComponent("models_cache.json"))
            #expect(CodexCatalog.models(account: "plan-1a2b").map(\.slug) == ["std-1"])
            #expect(CodexCatalog.provisional(account: "plan-1a2b"))
            #expect(CodexCatalog.missing(account: "plan-1a2b"))
            #expect(!CodexCatalog.missing(account: nil))
            let calls = Counter()
            CodexCatalog.fetcher = { account in
                calls.add()
                try? await Task.sleep(for: .milliseconds(200))
                let own = #"{"models":[{"slug":"plan-only","visibility":"list","supported_reasoning_levels":[]}]}"#
                try? Data(own.utf8).write(to: plan.appendingPathComponent("models_cache.json"))
                #expect(account == "plan-1a2b")
            }
            async let first = CodexCatalog.fetchIfMissing(account: "plan-1a2b")
            async let second = CodexCatalog.fetchIfMissing(account: "plan-1a2b")
            let results = await [first, second]
            #expect(results == [true, true])
            #expect(calls.value == 1)
            #expect(CodexCatalog.models(account: "plan-1a2b").map(\.slug) == ["plan-only"])
            #expect(!CodexCatalog.provisional(account: "plan-1a2b"))
        }
    }

    @Test func emptyOrBrokenListsCountAsMissing() async throws {
        try await withHomes { standard, _ in
            for broken in [#"{"models":[]}"#, "{broken", #"{"models":[{"slug":"x","visibility":"hide","supported_reasoning_levels":[]}]}"#] {
                try Data(broken.utf8).write(to: standard.appendingPathComponent("models_cache.json"))
                #expect(CodexCatalog.missing(account: nil), "\(broken)")
            }
            #expect(!CodexCatalog.missing(account: "../evil"))
        }
    }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    func add() { lock.withLock { count += 1 } }
    var value: Int { lock.withLock { count } }
}

@Suite struct PlanFolderTests {
    @Test func aLinkedStepLeadsToNoPlanFolder() throws {
        let root = try scratch()
        defer { try? FileManager.default.removeItem(at: root) }
        let elsewhere = root.appendingPathComponent("elsewhere", isDirectory: true)
        try FileManager.default.createDirectory(at: elsewhere.appendingPathComponent("work-1a2b"), withIntermediateDirectories: true)
        #expect(AppPaths.accountHome("work-1a2b", root: root)?.path == root.appendingPathComponent("accounts/codex/work-1a2b").path)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("accounts"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("accounts/codex"), withDestinationURL: elsewhere)
        #expect(AppPaths.accountHome("work-1a2b", root: root) == nil)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("accounts/claude"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("accounts/claude/team-1a2b"), withDestinationURL: elsewhere)
        #expect(AppPaths.accountHome("team-1a2b", provider: .claude, root: root) == nil)
    }
}

@MainActor @Suite struct UsageResetTests {
    @Test func theRingIsToldToRedrawOnceAResetPasses() {
        let now = Date()
        let limit = PlanLimit(id: "test-reset-\(UUID().uuidString)", five: .init(percent: 90, resets: now.timeIntervalSince1970 + 30), week: nil, stamp: nil)
        #expect(!LimitStore.resetPassed([limit], after: now, upTo: now.addingTimeInterval(20)))
        #expect(LimitStore.resetPassed([limit], after: now, upTo: now.addingTimeInterval(60)))
        #expect(!LimitStore.resetPassed([limit], after: now.addingTimeInterval(60), upTo: now.addingTimeInterval(120)))
        let store = LimitStore()
        store.apply([limit])
        var changes = 0
        let watch = store.objectWillChange.sink { changes += 1 }
        store.tick(now: now)
        store.tick(now: now.addingTimeInterval(20))
        #expect(changes == 0)
        store.tick(now: now.addingTimeInterval(61))
        #expect(changes == 1)
        #expect(PlanLimit.current(limit.five, now: now.addingTimeInterval(61)) == 0)
        watch.cancel()
    }
}
