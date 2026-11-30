import Foundation
import Testing
@testable import MochiSquad

struct BoardCueTests {
    @Test func asksForTheBoardInBothLanguages() {
        for text in ["Lass uns Whiteboard-Modus", "lass uns mal den whiteboard modus machen", "Ey, mach mir ein Whiteboard zur Marketingstrategie von XY",
                     "Öffne das Whiteboard", "let's do whiteboard mode", "Open a whiteboard for the launch", "Zeichne das auf dem Whiteboard"] {
            #expect(BoardCue.wantsBoard(text), "\(text)")
        }
        for text in ["Was ist ein Whiteboard?", "Ich habe ein Whiteboard im Büro gekauft", "Schreib mir eine Mail", "Tafelspitz zum Abendessen"] {
            #expect(!BoardCue.wantsBoard(text), "\(text)")
        }
    }

    @Test func theLineIsSentButNeverShown() {
        let project = URL(fileURLWithPath: "/tmp/squad")
        let line = BoardCue.line(for: project.appendingPathComponent("Whiteboards/2026-11-30-plan.board.json"), project: project)
        #expect(line.contains("Whiteboards/2026-11-30-plan.board.json"))
        #expect(line.contains(BoardCue.guide.path))
        let sent = "Wer ist unsere Zielgruppe?" + line
        #expect(BoardCue.strip(sent) == "Wer ist unsere Zielgruppe?")
        #expect(BoardCue.board(in: sent) == "Whiteboards/2026-11-30-plan.board.json")
        // With attachments after it, the chat shows text and files without the line.
        let withFiles = Attachments.message(sent, files: ["Anhänge/foto.png"])
        let shown = Attachments.split(withFiles)
        #expect(shown.text == "Wer ist unsere Zielgruppe?")
        #expect(shown.files == ["Anhänge/foto.png"])
        #expect(BoardCue.strip("Keine Tafel [Whiteboard] hier") == "Keine Tafel [Whiteboard] hier")
    }

    @Test func theGuidesExampleIsAValidBoard() throws {
        let guide = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scripts/mochi-guide.md")
        let text = try String(contentsOf: guide, encoding: .utf8)
        let start = try #require(text.range(of: "```json\n"))
        let end = try #require(text.range(of: "\n```", range: start.upperBound..<text.endIndex))
        let doc = try #require(BoardDoc.read(Data(text[start.upperBound..<end.lowerBound].utf8)))
        #expect(doc.nodes.count == 5)
        #expect(doc.nodes.last?.kind == .chart)
        #expect(doc.nodes[3].kind == .metric)
        #expect(BoardPlan.make(doc).frames.count == 5)
        for arrangement in BoardDoc.Arrangement.allCases { #expect(text.contains("`\(arrangement.rawValue)`"), "\(arrangement)") }
        for shape in BoardDoc.Shape.allCases { #expect(text.contains("`\(shape.rawValue)`"), "\(shape)") }
    }

    @Test func aSentenceGoesOutOnlyAfterAQuietMoment() {
        let quiet = [CGFloat](repeating: 0.02, count: 24)
        var talking = quiet
        talking[23] = 0.6
        #expect(ConversationPause.ready("Wer ist unsere Zielgruppe?", levels: quiet))
        #expect(!ConversationPause.ready("Wer ist unsere Zielgruppe?", levels: talking))
        #expect(!ConversationPause.ready("  ", levels: quiet))
        #expect(!ConversationPause.ready("", levels: quiet))
    }
}
