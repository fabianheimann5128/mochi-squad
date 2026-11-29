import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Every question the Mac recognises reaches the phone with its kind and the answers' meaning, so the phone words it
/// in its own language whatever language the Mac uses (report point 65, old point 30). Independent of the Mac's
/// language: the phone's side is played by fixed English and German translators.
@MainActor @Suite struct PhoneLanguageTests {
    let english: PromptWording.Translate = { en, _ in en }
    let german: PromptWording.Translate = { _, de in de }
    let agent = Agent(name: "Otto", job: "", project: "/tmp/A/Shop")

    private func sent(_ context: [String], _ labels: [String], key: String? = nil) throws -> Approval {
        let options = labels.enumerated().map { ClientPrompt.Option(key: key ?? "\($0.offset + 1)", label: $0.element) }
        let approval = MessengerHub.approval(ClientPrompt(context: context, options: options), agent: agent, session: UUID(), since: nil)
        // As it arrives on the phone.
        return try JSONDecoder().decode(Approval.self, from: JSONEncoder().encode(approval))
    }

    @Test func everyRecognisedQuestionIsWordedByThePhone() throws {
        let cases: [(Approval, PromptKind, String, [String])] = [
            (try sent(["Do you trust the files in this folder?", "/tmp/A/Shop"], ["Yes, I trust this folder", "No, exit"]),
             .folder, "May Otto work in this folder?", ["Yes, work here", "No"]),
            (try sent(["WARNING: Claude Code running in Bypass Permissions mode"], ["No, exit", "Yes, I accept"]),
             .fullAccess, "Give Otto full access?", ["Yes, full access", "No"]),
            (try sent(["Security notes:", "Claude can make mistakes"], ["Continue"], key: TerminalPromptScanner.continueKey),
             .securityNotes, "Good to know", ["Got it"]),
            (try sent(["Your plan renews tomorrow"], ["Continue"], key: TerminalPromptScanner.continueKey),
             .notice, "A note from Otto's program", ["Continue"]),
            (try sent(["Bash command", "npm test"], ["Yes", "Yes, and don't ask again for npm commands", "No, and tell Claude what to do differently (esc)"]),
             .approval, "Otto asks before going on", ["Allow", "Allow and don't ask again", "Deny"]),
            (try sent(["Which plan?"], ["Pro", "Max"]), .question, "Otto has a question", ["Pro", "Max"]),
        ]
        for (approval, kind, title, answers) in cases {
            #expect(approval.promptKind == kind)
            #expect(approval.headline(english) == title)
            #expect(approval.subline(english) == PromptWording.text(kind, agent: "Otto", folder: kind == .folder ? "Shop" : nil, english))
            #expect(approval.options.map { $0.label(english) } == answers, "\(kind)")
            // The German phone gets the German sentences of the same kind.
            #expect(approval.headline(german) == PromptWording.title(kind, agent: "Otto", german))
        }
        // A program's own choices have no role: they stay in its words in every language.
        let menu = try sent(["Which plan?"], ["Pro", "Max"])
        #expect(menu.options.allSatisfy { $0.role == nil } && menu.options.map { $0.label(german) } == ["Pro", "Max"])
    }

    @Test func theMacsCardUsesTheSameWordsAsThePhone() {
        // One source for both: the Mac's own card says what the phone says, in the Mac's language.
        let guide = PromptGuide.explain(ClientPrompt(context: ["Bash command", "npm test"],
                                                     options: [.init(key: "1", label: "Yes"), .init(key: "2", label: "No")]), name: "Otto")
        #expect(guide.kind == .approval && guide.title == PromptWording.title(.approval, agent: "Otto", t))
        #expect(guide.choices.map(\.title) == [PromptWording.answer(.allow, t), PromptWording.answer(.deny, t)])
        #expect(PromptCard.wording("Yes, and auto-accept edits") == (PromptWording.answer(.allowAutoEdits, t), "Yes, and auto-accept edits"))
        #expect(PromptCard.wording("Pro") == ("Pro", nil))
    }

    @Test func suggestionsCarryTheirAnswersMeaning() {
        let idea = Idea(id: "idea-1", time: Timestamp.string(Date()), text: "Check the links.", task: "Check all links.",
                        agent: UUID().uuidString, agentName: "Otto", project: "/tmp/A/Shop")
        let approval = Pulse.approval(idea, coordinator: "Mochi", avatar: "")
        #expect(approval.options.map { $0.label(english) } == ["Do it", "Later", "No"])
        #expect(approval.options.map { $0.label(german) } == ["Mach", "Später", "Nein"])
    }
}

/// "Read" only once the client's history holds this very message (findings 36 and I07), decided without a live client.
@Suite struct ReadReceiptTests {
    @Test func readNeedsTheMessageInTheClientsHistory() {
        typealias M = SessionManager
        // Work, an empty input line or a history of its own are no sign for this message any more: only the history.
        #expect(M.handover(running: true, journal: false) == nil)
        #expect(M.handover(running: true, journal: true) == true)
        // Ended first: lost, whatever was seen before.
        #expect(M.handover(running: false, journal: true) == false)
        // The message is found in a user turn also when the client rewrapped it, but another message is not it.
        let sent = "Please check the shop's checkout and tell me what fails."
        #expect(M.journal("Team chat · Alex: Please check the shop's\ncheckout and tell me what fails.\n\nContext …", holds: sent))
        #expect(M.journal("Please\u{2060} check the shop's checkout and tell me what fails.", holds: sent))
        #expect(!M.journal("Team chat · Alex: Please check the blog", holds: sent))
        #expect(!M.journal("anything", holds: "   "))
    }
}
