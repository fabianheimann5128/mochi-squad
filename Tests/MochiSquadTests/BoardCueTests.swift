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

    @Test func saidNoMeansNoBoard() {
        for text in ["Bitte keinen Whiteboard-Modus öffnen.", "Kein Whiteboard bitte, mach mir lieber eine Liste", "Öffne das Whiteboard nicht",
                     "Don't open a whiteboard", "Please do not open a whiteboard.", "Let's not use the whiteboard mode", "Lass uns heute nicht das Whiteboard nehmen"] {
            #expect(!BoardCue.wantsBoard(text), "\(text)")
        }
        // A "no" in another sentence does not count.
        #expect(BoardCue.wantsBoard("Keine Liste heute. Mach mir ein Whiteboard zur Strategie!"))
        #expect(BoardCue.wantsBoard("Let’s do whiteboard mode"))
        // A polite question with "nicht"/"not" is an ask, a firm "kein"/"don't" in a question is still a no.
        for text in ["Kannst du nicht ein Whiteboard öffnen?", "Könntest du nicht mal das Whiteboard aufmachen?", "Why not open a whiteboard?"] {
            #expect(BoardCue.wantsBoard(text), "\(text)")
        }
        for text in ["Kannst du bitte kein Whiteboard öffnen?", "Could you not open a whiteboard.", "Kannst du mir erklären, was ein Whiteboard ist?"] {
            #expect(!BoardCue.wantsBoard(text), "\(text)")
        }
    }

    @Test func aQuotedCueLineStaysInTheText() {
        let quote = "Bitte erkläre diese Zeile:\n\n[Whiteboard open: Beispiel] im Handbuch."
        #expect(BoardCue.strip(quote) == quote)
        #expect(Attachments.split(quote).text == quote)
        // Even a whole quoted cue in the middle of the text is the user's.
        let project = URL(fileURLWithPath: "/tmp/squad")
        let line = BoardCue.line(for: project.appendingPathComponent("Whiteboards/a.board.json"), project: project)
        let quoted = "Was heißt" + line + " in meiner Nachricht?"
        #expect(BoardCue.strip(quoted) == quoted)
        // The app's own line at the end goes, a quoted one before it stays.
        #expect(BoardCue.strip(quoted + line) == quoted)
        #expect(BoardCue.board(in: quoted + line) == "Whiteboards/a.board.json")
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
