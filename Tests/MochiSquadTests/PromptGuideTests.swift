import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// The program's technical questions in plain words, from the screens Claude Code shows on its first start.
@MainActor @Suite struct PromptGuideTests {
    @Test func trustingTheFolderIsAskedInPlainWords() throws {
        let screen = ["Accessing workspace:", "", "/Users/alex/Projects/Shop", "",
                      "Quick safety check: Is this a project you created or one you trust? (Like your own",
                      "code, a well-known open source project, or work from your team). If not, take a",
                      "moment to review what's in this folder first.", "",
                      "Claude Code'll be able to read, edit, and execute files here.", "", "Security guide", "",
                      "❯ No, exit", "Yes, I trust this folder", "", "Enter to confirm · Esc to cancel"]
        let ask = try #require(TerminalPromptScanner.parse(screen))
        let guide = PromptGuide.explain(ask, name: "Mochi")
        #expect(guide.title.contains("Mochi"))
        #expect(guide.text.contains("Shop"))
        #expect(guide.tone == .calm)
        #expect(!guide.showOriginal)
        let yes = try #require(guide.choices.first { $0.allow == true })
        #expect(yes.primary)
        #expect(ask.options.first { $0.key == yes.key }?.label == "Yes, I trust this folder")
        // The phone gets the same plain words and no technical text.
        let agent = Agent.coordinator(name: "Mochi", project: "/Users/alex/Projects/Shop", provider: .claude)
        let approval = MessengerHub.approval(ask, agent: agent, session: UUID(), since: nil)
        #expect(approval.title == guide.title)
        #expect(approval.context.isEmpty)
        #expect(approval.allowOption?.key == yes.key)
    }

    @Test func fullAccessIsACarefulDecision() {
        let ask = ClientPrompt(context: ["WARNING: Claude Code running in Bypass Permissions mode",
                                         "In Bypass Permissions mode, Claude Code will not ask for your approval before running potentially dangerous commands."],
                               options: [.init(key: "1", label: "No, exit"), .init(key: "2", label: "Yes, I accept")])
        let guide = PromptGuide.explain(ask, name: "Otto")
        #expect(guide.tone == .caution)
        // The careful answer is the main button.
        #expect(guide.choices.first { $0.primary }?.allow == false)
        let agent = Agent.coordinator(name: "Otto", project: "/tmp/x", provider: .claude)
        #expect(MessengerHub.approval(ask, agent: agent, session: UUID(), since: nil).caution == true)
    }

    @Test func noticesAndEverydayApprovals() {
        let notes = ClientPrompt(context: ["Security notes:", "1. Claude can make mistakes"], options: [.init(key: TerminalPromptScanner.continueKey, label: "Continue")])
        #expect(PromptGuide.explain(notes, name: "Mochi").choices.map(\.title) == [t("Got it", "Verstanden")])
        let command = ClientPrompt(context: ["Bash command", "npm test"], options: [.init(key: "1", label: "Yes"), .init(key: "2", label: "No")])
        let guide = PromptGuide.explain(command, name: "Mochi")
        #expect(guide.permission && guide.showOriginal)
        #expect(guide.original?.contains("npm test") == true)
        #expect(guide.choices.first?.allow == true)
    }

    @Test func theColourSchemeIsAnsweredByTheApp() {
        #expect(PromptGuide.answersItself("Let's get started.\nChoose the text style that looks best with your terminal\nTo change this later, run /theme"))
        #expect(!PromptGuide.answersItself("Choose an option"))
    }
}

@Suite struct MessengerLabelTests {
    @Test func aMessageFromThePhoneIsNotTheTeamChat() throws {
        let text = RelayedMessage.messenger("iPhone", sender: "Alex") + "Hallo Mochi" + RelayedMessage.teamContext + "\n- x" + RelayedMessage.teamHint + "Answer."
        let parsed = try #require(RelayedMessage.parse(text))
        #expect(parsed.sender == "Alex" && parsed.body == "Hallo Mochi")
        #expect(parsed.via == t("from the iPhone", "vom iPhone"))
        // Its answer still goes back to the phone like a team chat answer.
        #expect(RelayedMessage.isTeam(text))
        #expect(RelayedMessage.parse(RelayedMessage.messenger("Telegram", sender: "Alex") + "x")?.via == t("via Telegram", "über Telegram"))
    }
}

@Suite struct LanguageTests {
    @Test func theDefaultFollowsTheSystem() {
        #expect(Language.system(["de-DE"]) == .de)
        #expect(Language.system(["de-AT", "en-US"]) == .de)
        #expect(Language.system(["de-CH"]) == .de)
        #expect(Language.system(["en-GB", "de-DE"]) == .en)
        #expect(Language.system(["fr-FR"]) == .en)
        #expect(Language.system([]) == .en)
    }
}

/// Further Claude plans next to further ChatGPT plans.
@MainActor @Suite struct ClaudePlanTests {
    @Test func plansBelongToTheirProgram() throws {
        // Plans stored before Claude plans existed are ChatGPT plans.
        let old = try JSONDecoder().decode(Account.self, from: Data(#"{"id":"work-1a2b","name":"Work"}"#.utf8))
        #expect(old.program == .codex)
        #expect(AppPaths.accountHome("team-9f9f", provider: .claude)?.path.hasSuffix("accounts/claude/team-9f9f") == true)
        #expect(AppPaths.accountHome("work-1a2b")?.path.hasSuffix("accounts/codex/work-1a2b") == true)
        #expect(AppPaths.accountHome("../x", provider: .claude) == nil)
    }

    @Test func agentsKeepOnlyAPlanOfTheirOwnProgram() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("plans-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = AgentStore(file: folder.appendingPathComponent("agents.json"))
        var lina = Agent(name: "Lina", job: "Texte", project: "/tmp/shop"); lina.account = "team-9f9f"
        var otto = Agent(name: "Otto", job: "Code", project: "/tmp/shop"); otto.provider = .codex; otto.account = "team-9f9f"
        var mira = Agent(name: "Mira", job: "Recherche", project: "/tmp/shop"); mira.account = "gone-0000"
        for agent in [lina, otto, mira] { store.save(agent) }
        let plans = [Account(id: "team-9f9f", name: "Team", provider: .claude)]
        #expect(store.keepAccounts(plans) == 2)
        #expect(store.agent(lina.id)?.account == "team-9f9f")
        #expect(store.agent(otto.id)?.account == nil)
        #expect(store.agent(mira.id)?.account == nil)
        #expect(store.keepAccounts(plans) == 0)
    }

    @Test func theUsageDisplayNamesEachPlan() {
        let limits = LimitStore()
        limits.accountName = { $0 == "team-9f9f" ? "Team" : nil }
        #expect(limits.name("claude") == "Claude")
        #expect(limits.name("claude:team-9f9f") == "Claude · Team")
        #expect(limits.name("codex:team-9f9f") == "ChatGPT · Team")
        #expect(limits.name("claude:unknown") == "Claude")
    }
}

@Suite struct PersonalChatTests {
    private func line(_ id: Int, _ role: String, _ text: String) -> MochiSquad.ChatLine { MochiSquad.ChatLine(id: id, role: role, text: text, timestamp: "") }

    @Test func teamRoundsStayInTheTeamChat() {
        let lines = [line(1, "user", "Hallo Otto"), line(2, "assistant", "Hallo!"),
                     line(3, "user", RelayedMessage.teamPrefix + "Alex: @Otto bitte prüfen"), line(4, "assistant", "Mach ich im Team-Chat"),
                     line(5, "user", RelayedMessage.messenger("iPhone", sender: "Alex") + "Wie weit?"), line(6, "assistant", "Fast fertig"),
                     line(7, "user", "Und jetzt nur wir zwei"), line(8, "assistant", "Gern"),
                     line(9, "user", RelayedMessage.postPrefix + "Mira: Kannst du helfen?"), line(10, "assistant", "Ja")]
        let own = TranscriptStore.personal(lines, inTeamRound: false)
        #expect(own.shown.map(\.id) == [1, 2, 7, 8, 9, 10])
        #expect(!own.inTeamRound)
        // A read that continues in the middle of a team round keeps leaving it out.
        let next = TranscriptStore.personal([line(11, "assistant", "noch was fürs Team")], inTeamRound: true)
        #expect(next.shown.isEmpty && next.inTeamRound)
    }
}

@Suite struct TourTests {
    @Test func everyStepSaysSomethingAndTheTourEndsWithTheFirstAgent() {
        for step in TourStep.allCases { #expect(!step.title.isEmpty && !step.text.isEmpty) }
        #expect(TourStep.allCases.first == .coordinator && TourStep.allCases.last == .start)
        #expect(TourStep.allCases.contains(.processes) && TourStep.allCases.contains(.skills) && TourStep.allCases.contains(.memory))
    }

    @Test func theAppsWelcomeCueIsNotShownAsTheUsersMessage() {
        let lines = [MochiSquad.ChatLine(id: 1, role: "user", text: RelayedMessage.appPrefix + "Greet the user", timestamp: ""),
                     MochiSquad.ChatLine(id: 2, role: "assistant", text: "Hallo! Woran arbeitest du gerade?", timestamp: "")]
        #expect(TranscriptStore.personal(lines, inTeamRound: false).shown.map(\.id) == [2])
    }
}

@Suite struct ActivityTests {
    @Test func theNewestStepInPlainWords() {
        let claude = [
            #"{"type":"assistant","message":{"content":[{"type":"text","text":"Ich schaue mir das an."}]}}"#,
            #"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Read","input":{"file_path":"/x/README.md"}}]}}"#,
            #"{"type":"user","message":{"content":[{"type":"tool_result","content":"…"}]}}"#,
        ]
        #expect(Activity.describe(lines: claude) == t("Reads README.md", "Liest README.md"))
        let command = [#"{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"npm test"}}]}}"#]
        #expect(Activity.describe(lines: command) == t("Runs: npm test", "Führt aus: npm test"))
        let codex = [#"{"type":"response_item","payload":{"type":"function_call","name":"shell","arguments":"{\"command\":[\"git\",\"status\"]}"}}"#]
        #expect(Activity.describe(lines: codex) == t("Runs: git status", "Führt aus: git status"))
        #expect(Activity.tool("mcp__mochi__create_agent", input: [:]) == t("Hires a new agent", "Stellt einen neuen Agenten an"))
        #expect(Activity.describe(lines: ["not json", ""]) == nil)
    }
}
