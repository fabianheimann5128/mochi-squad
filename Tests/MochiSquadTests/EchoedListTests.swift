import Foundation
import Testing
@testable import MochiSquad

/// Audit finding 7: a numbered message of the user, shown again in the client's history ("> 1. …" in Claude Code,
/// "› 1. …" in Codex), must not pass for one of the client's questions and block the chat.
@MainActor @Suite struct EchoedListTests {
    private let list = "1. Milch kaufen\n2. Mama anrufen"

    /// Claude Code after a short answer: the message stands above the answer, the empty input line below.
    private var claudeIdle: [String] {
        ["╭──────────────────────────────────────────────╮",
         "│ ✻ Welcome to Claude Code!                    │",
         "│   cwd: /Users/alex/Mochi Squad/Home          │",
         "╰──────────────────────────────────────────────╯",
         "",
         "> 1. Milch kaufen",
         "  2. Mama anrufen",
         "",
         "⏺ Notiert: Milch kaufen und Mama anrufen.",
         "",
         "────────────────────────────────────────────────",
         "> ",
         "────────────────────────────────────────────────",
         "  ? for shortcuts"]
    }

    /// Codex after a short answer: its composer ("› ") below, with its hint line.
    private var codexIdle: [String] {
        [">_ OpenAI Codex (v0.171.0)",
         "",
         "› 1. Milch kaufen",
         "  2. Mama anrufen",
         "",
         "• Notiert: Milch kaufen und Mama anrufen.",
         "",
         "› ",
         "",
         "  ⏎ send   ⌃J newline   ⌃T transcript   ⌃C quit"]
    }

    /// A real permission question of Claude Code: no input line while it asks.
    private let claudeQuestion = ["────────────────────────────────────────────────",
                                  " Bash command",
                                  "",
                                  "   rm -rf build",
                                  "   Remove the build folder",
                                  "",
                                  " Do you want to proceed?",
                                  " ❯ 1. Yes",
                                  "   2. Yes, and don't ask again for rm commands in this folder",
                                  "   3. No, and tell Claude what to do differently (esc)",
                                  "",
                                  " Esc to cancel"]

    /// A real approval of Codex: its composer is replaced by the question.
    private let codexQuestion = ["Would you like to run the following command?",
                                 "",
                                 "Reason: tidy up the build folder",
                                 "",
                                 "$ rm -rf build",
                                 "",
                                 "› 1. Yes, proceed (y)",
                                 "  2. Yes, and don't ask again for this command (a)",
                                 "  3. No, and tell Codex what to do differently (esc)",
                                 "",
                                 "Press enter to confirm or esc to cancel"]

    @Test func theUsersOwnListAboveTheInputLineIsNoQuestion() {
        let claude = claudeIdle, codex = codexIdle
        // Without what tells them apart, the old way: the list looks like a menu with a marked first line.
        #expect(TerminalPromptScanner.parse(screen: claude)?.options.map(\.label) == ["Milch kaufen", "Mama anrufen"])
        #expect(TerminalPromptScanner.parse(screen: codex)?.options.map(\.label) == ["Milch kaufen", "Mama anrufen"])
        // The empty input line below it: the client waits for a message, not for a choice.
        #expect(TerminalPromptScanner.parse(screen: claude, input: claude.firstIndex(of: "> ")) == nil)
        #expect(TerminalPromptScanner.parse(screen: codex, input: codex.firstIndex(of: "› ")) == nil)
        // The message that just went in: its numbered lines are no menu, also without the input line.
        #expect(TerminalPromptScanner.parse(screen: claude, sent: ["Hallo", list]) == nil)
        #expect(TerminalPromptScanner.parse(screen: codex, sent: [list]) == nil)
        // The audit's short case.
        #expect(TerminalPromptScanner.parse(["> 1. A", "2. B", "", "> "], input: 3) == nil)
        // The text still in the input line, right after pasting and before its Return.
        let pasted = ["Earlier answer", "", "────────", "> 1. Milch kaufen", "  2. Mama anrufen", "────────"]
        #expect(TerminalPromptScanner.parse(screen: pasted) != nil)
        #expect(TerminalPromptScanner.parse(screen: pasted, sent: [list]) == nil)
    }

    @Test func aLongLineOfTheListWrappedByTheConsoleIsStillTheList() {
        let message = "1. Milch kaufen, und zwar die gute vom Biohof an der Ecke, nicht die aus dem Supermarkt\n2. Mama anrufen"
        let screen = ["> 1. Milch kaufen, und zwar die gute vom Biohof an der Ecke, nicht die",
                      "  aus dem Supermarkt",
                      "  2. Mama anrufen",
                      ""]
        #expect(TerminalPromptScanner.parse(screen: screen) != nil)
        #expect(TerminalPromptScanner.parse(screen: screen, sent: [message]) == nil)
        // Another list than the one sent is still read as before.
        #expect(TerminalPromptScanner.parse(screen: screen, sent: ["1. Brot\n2. Butter"]) != nil)
    }

    @Test func realQuestionsAreStillRecognised() throws {
        for (screen, labels) in [(claudeQuestion, ["Yes", "Yes, and don't ask again for rm commands in this folder",
                                                   "No, and tell Claude what to do differently (esc)"]),
                                 (codexQuestion, ["Yes, proceed (y)", "Yes, and don't ask again for this command (a)",
                                                  "No, and tell Codex what to do differently (esc)"])] {
            // Neither an input line nor a list that went in changes anything about a real question.
            let ask = try #require(TerminalPromptScanner.parse(screen: screen, sent: [list]))
            #expect(ask.options.map(\.label) == labels)
            #expect(ask.options.map(\.key) == ["1", "2", "3"])
            // Where the cursor stands on an answer, that is no input line below the question.
            #expect(TerminalPromptScanner.parse(screen: screen, input: screen.firstIndex { $0.contains("1. Yes") }) == ask)
        }
        // Answers with long descriptions run past the 12-line block without an empty line: still the question, as before.
        let described = ["Which layout should the page get?", "", "❯ 1. Grid"] + Array(repeating: "     A grid of cards with pictures", count: 4)
            + ["  2. List"] + Array(repeating: "     One entry below the other", count: 4)
            + ["  3. Cards"] + Array(repeating: "     Large cards, one per row", count: 4)
        let long = try #require(TerminalPromptScanner.parse(screen: described))
        #expect(long.options.map(\.label) == ["Grid", "List", "Cards"])
        // The trust question without numbers stays a question as well.
        let trust = ["Do you trust the files in this folder?", "", "❯ Yes, proceed", "No, exit", "", "Enter to confirm · Esc to cancel"]
        #expect(TerminalPromptScanner.parse(screen: trust, input: 2)?.options.count == 2)
        // A history with an input line below is no menu without numbers either.
        #expect(TerminalPromptScanner.parse(screen: trust + ["", "> "], input: 7) == nil)
    }

    /// The list stays in the history above a real question that comes later: the question is the last menu on the
    /// screen, so an answer can never go to the list's "1".
    @Test func aQuestionBelowTheListIsTheOneShown() throws {
        let claude = Array(claudeIdle.prefix(9)) + [""] + claudeQuestion
        let ask = try #require(TerminalPromptScanner.parse(screen: claude))
        #expect(ask.options.first?.label == "Yes")
        #expect(ask.context.last == "Do you want to proceed?")
        let codex = Array(codexIdle.prefix(6)) + [""] + codexQuestion
        #expect(try #require(TerminalPromptScanner.parse(screen: codex)).options.first?.label == "Yes, proceed (y)")
    }

    /// The safety: a "question" that came up right after a message and stood unchanged for long while the client is
    /// idle and waits on its input line does not block the chat forever.
    @Test func aQuestionThatStandsForLongAfterAMessageNoLongerBlocks() {
        let sent = Date(timeIntervalSince1970: 1_000_000)
        let since = sent.addingTimeInterval(1)
        let later = since.addingTimeInterval(TerminalPromptScanner.staleAfter)
        #expect(TerminalPromptScanner.staleQuestion(since: since, sent: sent, working: false, now: later))
        // Not before its time, not while the client works, and not for a question that had nothing to do with a message.
        #expect(!TerminalPromptScanner.staleQuestion(since: since, sent: sent, working: false, now: later.addingTimeInterval(-1)))
        #expect(!TerminalPromptScanner.staleQuestion(since: since, sent: sent, working: true, now: later))
        #expect(!TerminalPromptScanner.staleQuestion(since: since, sent: nil, working: false, now: later))
        #expect(!TerminalPromptScanner.staleQuestion(since: sent.addingTimeInterval(60), sent: sent, working: false, now: later.addingTimeInterval(60)))
        #expect(!TerminalPromptScanner.staleQuestion(since: sent.addingTimeInterval(-30), sent: sent, working: false, now: later))

        // And only while the cursor waits behind the prompt sign on a line that is none of the answers.
        let ask = ClientPrompt(context: [], options: [.init(key: "1", label: "Milch kaufen"), .init(key: "2", label: "Mama anrufen")])
        #expect(TerminalPromptScanner.waitsForMessage(beforeCursor: "> ", row: "> ", besides: ask))
        #expect(TerminalPromptScanner.waitsForMessage(beforeCursor: "› ", row: "› Ask Codex to do anything", besides: ask))
        #expect(!TerminalPromptScanner.waitsForMessage(beforeCursor: "❯ ", row: "❯ 1. Milch kaufen", besides: ask))
        #expect(!TerminalPromptScanner.waitsForMessage(beforeCursor: "  ", row: "  Esc to cancel", besides: ask))
        #expect(!TerminalPromptScanner.waitsForMessage(beforeCursor: "> ", row: "> Mama anrufen", besides: ask))
    }
}
