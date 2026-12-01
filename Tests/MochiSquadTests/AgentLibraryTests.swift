import Foundation
import Testing
@testable import MochiSquad

/// The agent's library: the files it made, found in its histories, only inside its squad and never the app's own.
@Suite struct AgentLibraryTests {
    @Test func bothClientsWrittenFilesAreFound() {
        let claude = #"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Write","input":{"file_path":"/s/report.md","content":"x"}},{"type":"tool_use","name":"Read","input":{"file_path":"/s/other.md"}}]}}"#
        let codex = #"{"type":"response_item","payload":{"type":"custom_tool_call","name":"apply_patch","input":"*** Begin Patch\n*** Add File: notes/plan.txt\n+hi\n*** Update File: /s/a.py\n*** Move to: /s/b.py\n*** End Patch"}}"#
        #expect(AgentLibrary.paths(inHistory: claude + "\n" + codex) == ["/s/report.md", "notes/plan.txt", "/s/a.py", "/s/b.py"])
    }

    @Test func onlyExistingFilesInsideTheSquadNewestFirst() throws {
        let fm = FileManager.default
        let squad = fm.temporaryDirectory.appendingPathComponent("library-\(UUID().uuidString)", isDirectory: true).resolvingSymlinksInPath()
        let outside = fm.temporaryDirectory.appendingPathComponent("outside-\(UUID().uuidString).txt")
        try fm.createDirectory(at: squad.appendingPathComponent("notes"), withIntermediateDirectories: true)
        try fm.createDirectory(at: squad.appendingPathComponent(".mochi-squad"), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: squad); try? fm.removeItem(at: outside) }
        let old = squad.appendingPathComponent("report.md"), new = squad.appendingPathComponent("notes/plan.txt")
        for file in [old, new, outside, squad.appendingPathComponent(".mochi-squad/x.txt")] { try Data("x".utf8).write(to: file) }
        try fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: old.path)
        let history = squad.appendingPathComponent("history.jsonl")
        let lines = [
            #"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Write","input":{"file_path":"\#(old.path)"}}]}}"#,
            #"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"\#(outside.path)"}}]}}"#,
            #"{"payload":{"input":"*** Add File: notes/plan.txt\n*** Add File: gone.txt\n*** Add File: .mochi-squad/x.txt\n"}}"#,
            #"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"\#(old.path)"}}]}}"#,
        ]
        try lines.joined(separator: "\n").write(to: history, atomically: true, encoding: .utf8)
        let items = AgentLibrary.items(histories: [history.path, "/nonexistent/history.jsonl"], project: squad)
        #expect(items.map(\.url.lastPathComponent) == ["plan.txt", "report.md"])
    }
}
