import Foundation
import Testing
@testable import MochiSquad

@MainActor
struct MacFollowupTests {
    @Test func oneHistoryLineCannotConfirmTwoPostsAcrossRefreshes() {
        let outbox = ChatOutbox()
        let agent = UUID()
        _ = outbox.add("Danke", agent: agent) { _ in true }
        _ = outbox.add("Danke", agent: agent) { _ in true }

        for _ in 0..<2 {
            outbox.settle(agent: agent, running: true) { _, consumed in
                consumed.contains(42) ? nil : 42
            }
        }

        #expect(outbox.entries(for: agent).count == 1)
    }

    @Test func distinctFullMessagesWithTheSameTimestampBothSurviveMerge() {
        let prefix = String(repeating: "a", count: 200)
        let stamp = "2026-11-30T11:12:13Z"
        let first = ChatLine(id: 1, role: "user", text: prefix + " erster Entwurf", timestamp: stamp)
        let second = ChatLine(id: 2, role: "user", text: prefix + " zweiter Entwurf", timestamp: stamp)

        let merged = TranscriptStore.merge([first], [second])
        #expect(merged.map(\.text) == [first.text, second.text])
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MOCHI_REVIEW_PAGE_TEST"] == "1"))
    func earlierPageKeepsVisibleHistoryInALongRunningChat() async throws {
        // Run with a fresh HOME and CFFIXED_USER_HOME in /private/tmp and the checkout's MOCHI_SCRIPTS.
        let env = ProcessInfo.processInfo.environment
        let home = FileManager.default.homeDirectoryForCurrentUser.resolvingSymlinksInPath()
        let expectedHome = try #require(env["CFFIXED_USER_HOME"])
        try #require(home.path.hasPrefix("/private/tmp/") || home.path.hasPrefix("/tmp/"))
        try #require(home.path == URL(fileURLWithPath: expectedHome, isDirectory: true).resolvingSymlinksInPath().path)
        try #require(expectedHome == env["HOME"])
        let scripts = URL(fileURLWithPath: try #require(env["MOCHI_SCRIPTS"]), isDirectory: true)
        // The scripts folder for this test's task only, never the shared one (finding C26).
        try await AppPaths.$scopedScriptFolder.withValue(scripts) {
            let folder = home.appendingPathComponent(".claude/projects/" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            let file = folder.appendingPathComponent(UUID().uuidString.lowercased() + ".jsonl")
            func question(_ number: Int) -> String {
                "{\"type\":\"user\",\"timestamp\":\"2026-11-30T08:01:00Z\",\"message\":{\"content\":\"Normale Frage \(number)\"}}\n"
            }
            try Data((0..<100).map(question).joined().utf8).write(to: file)
            let owner = UUID()
            let store = TranscriptStore()
            store.reset(owner: owner)
            await store.load(file.path, provider: .claude, owner: owner)

            let handle = try FileHandle(forWritingTo: file)
            try handle.seekToEnd()
            try handle.write(contentsOf: Data((100..<1200).map(question).joined().utf8))
            try handle.close()
            await store.load(file.path, provider: .claude, owner: owner)
            let countBefore = store.lineCount
            try #require(countBefore == 1040)
            let oldestBefore = try #require(store.bubbles.first?.plain)
            await store.load(file.path, provider: .claude, more: true, owner: owner)
            #expect(store.lineCount > countBefore && store.bubbles.contains { $0.plain == oldestBefore })
        }
    }
}
