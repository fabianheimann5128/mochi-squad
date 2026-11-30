import Foundation
import Testing
@testable import MochiSquad

/// The whiteboard (0.3.4): which view a file gets, which named file opens by itself, how Markdown is laid out.
@Suite struct WhiteboardTests {
    @Test func eachFileGetsItsView() {
        #expect(BoardItem(file: URL(fileURLWithPath: "/p/site/index.html")).kind == .web)
        #expect(BoardItem(file: URL(fileURLWithPath: "/p/logo.svg")).kind == .web)
        #expect(BoardItem(file: URL(fileURLWithPath: "/p/Plan.md")).kind == .markdown)
        #expect(BoardItem(file: URL(fileURLWithPath: "/p/app.swift")).kind == .code)
        #expect(BoardItem(file: URL(fileURLWithPath: "/p/Brand.pdf")).kind == .look)
        #expect(BoardItem(file: URL(fileURLWithPath: "/p/Pitch.pptx")).kind == .look)
    }

    @Test func onlyAFreshFileWorthLookingAtOpensByItself() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("board-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let page = folder.appendingPathComponent("index.html"), config = folder.appendingPathComponent("settings.json")
        let old = folder.appendingPathComponent("old.md")
        for file in [page, config, old] { try Data("x".utf8).write(to: file) }
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-3600)], ofItemAtPath: old.path)
        #expect(BoardItem.pick([config, old, page])?.file == page)
        #expect(BoardItem.pick([config, old]) == nil)
    }

    @Test func markdownBecomesBlocks() {
        let blocks = MarkdownBoard.parse("---\ntitle: x\n---\n# Title\n\nOne\nline\n\n- a\n2. b\n> quote\n```\ncode\n```\n---")
        #expect(blocks.map(\.style) == [.h1, .paragraph, .bullet, .numbered, .quote, .code, .rule])
        #expect(blocks[1].text == "One line" && blocks[3].text == "2. b" && blocks[5].text == "code")
    }
}
