import AppKit
import Foundation
import Testing
@testable import MochiSquad

/// The memory's polish: #tags and [[links]] in the editor, German names for new notes.
@MainActor @Suite struct MemoryPolishTests {
    @Test func tagsAndLinksAreClickableHeadingsAreNot() {
        let storage = NSTextStorage(string: "# Heading\nA #rechnung and [[Haushalt]], not a#b nor #1")
        MarkdownStyle.apply(to: storage)
        let text = storage.string as NSString
        func link(at word: String) -> String? { storage.attribute(.link, at: text.range(of: word).location, effectiveRange: nil) as? String }
        #expect(link(at: "#rechnung") == "tag:rechnung")
        #expect(link(at: "[[Haushalt]]") == "note:Haushalt")
        #expect(link(at: "# Heading") == nil && link(at: "a#b") == nil && link(at: "#1") == nil)
    }

    @Test func newNotesSpeakTheInterfaceLanguage() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("polish-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try L10n.$scoped.withValue(.de) {
            let store = MemoryStore(folder: root)
            store.arrange(projects: [URL(fileURLWithPath: "/tmp/Laden")])
            let overview = try String(contentsOf: root.appendingPathComponent("02 Squads/Laden/Laden.md"), encoding: .utf8)
            #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("Über mich.md").path))
            #expect(overview.contains("Übersicht von Laden") && overview.contains("[[Über mich]]"))
            // A note holding only the app's own lines is still recognised as such.
            #expect(MemoryStore.onlyEntries(Data(overview.utf8)))
        }
    }
}
