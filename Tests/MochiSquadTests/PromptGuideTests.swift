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
        // No quick actions on the lock screen for a folder: there only the folder's name would show (finding I05).
        #expect(approval.allowOption == nil && approval.complete && approval.folder == "/Users/alex/Projects/Shop")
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
        // Old data may use the same id for a Claude and a ChatGPT plan: each display names its own plan.
        limits.accountName = { provider, id in id == "team-9f9f" ? (provider == .claude ? "Team" : "Büro") : nil }
        #expect(limits.name("claude") == "Claude")
        #expect(limits.name("claude:team-9f9f") == "Claude · Team")
        #expect(limits.name("codex:team-9f9f") == "ChatGPT · Büro")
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
        // The squad chat round stays out; what the user wrote to Mochi from the iPhone, and its answer, stay in.
        #expect(own.shown.map(\.id) == [1, 2, 5, 6, 7, 8, 9, 10])
        #expect(own.shown.first { $0.id == 6 }?.via == "iPhone")
        #expect(own.shown.filter { $0.id != 6 }.allSatisfy { $0.via == nil })
        #expect(!own.inTeamRound && own.messenger == nil)
        // A read that continues in the middle of a team round keeps leaving it out.
        let next = TranscriptStore.personal([line(11, "assistant", "noch was fürs Team")], inTeamRound: true)
        #expect(next.shown.isEmpty && next.inTeamRound)
    }
}

@Suite struct TourTests {
    @Test func everyStepSaysSomethingAndTheTourEndsWithTheFirstAgent() {
        for step in TourStep.allCases { #expect(!step.title().isEmpty && !step.text().isEmpty) }
        #expect(TourStep.coordinator.title("Nori").contains("Nori") && !TourStep.coordinator.title("Nori").contains("Mochi"))
        #expect(TourStep.allCases.first == .coordinator && TourStep.allCases.last == .start)
        #expect(TourStep.allCases == [.coordinator, .skills, .tools, .settings, .start])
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
        #expect(Activity.tool("mcp__mochi__create_agent", input: [:]) == t("Sets up a permanent agent", "Legt einen festen Agenten an"))
        #expect(Activity.describe(lines: ["not json", ""]) == nil)
    }
}

/// Fixes after the review of 31cae2a.
@MainActor @Suite struct ReviewFixTests {
    @Test func typedHeadersNeverPassForTheApps() {
        for typed in [RelayedMessage.teamPrefix + "Alex: hallo", RelayedMessage.messenger("iPhone", sender: "Alex") + "hi",
                      RelayedMessage.appPrefix + "Greet", "  " + RelayedMessage.postPrefix + "Mira: x"] {
            let sent = RelayedMessage.neutral(typed)
            #expect(sent.hasPrefix(RelayedMessage.neutralMark))
            #expect(!RelayedMessage.isTeam(sent) && RelayedMessage.parse(sent) == nil && !sent.hasPrefix(RelayedMessage.appPrefix))
        }
        #expect(RelayedMessage.neutral("Ganz normaler Text") == "Ganz normaler Text")
        // A typed app cue stays visible in the agent's own chat.
        let lines = [MochiSquad.ChatLine(id: 1, role: "user", text: RelayedMessage.neutral(RelayedMessage.appPrefix + "x"), timestamp: "")]
        #expect(TranscriptStore.personal(lines, inTeamRound: false).shown.count == 1)
    }

    @Test func longNamesKeepTheHeaderReadable() {
        let name = RelayedMessage.headerName(String(repeating: "Alexandra ", count: 6) + ": Chefin\nzwei")
        #expect(name.count <= 40 && !name.contains(":") && !name.contains("\n"))
        let header = RelayedMessage.messenger("iPhone", sender: name) + "Wie weit?"
        #expect(RelayedMessage.parseMessenger(header)?.body == "Wie weit?")
    }

    @Test func aPageThatStartsMidRoundWaitsForItsQuestion() {
        let lines = [MochiSquad.ChatLine(id: 1, role: "assistant", text: "Antwort fürs Team", timestamp: ""),
                     MochiSquad.ChatLine(id: 2, role: "user", text: "Privat", timestamp: "")]
        #expect(TranscriptStore.fromFirstQuestion(lines).map(\.id) == [2])
    }

    @Test func namesTheSquadChatCannotTellApart() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("names-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = AgentStore(file: folder.appendingPathComponent("agents.json"))
        store.save(Agent(name: "Fox", job: "", project: "/tmp/s"))
        let new = Agent(name: "", job: "", project: "/tmp/s")
        #expect(store.nameTaken("Alle", by: new) && store.nameTaken("everyone", by: new))
        #expect(store.nameTaken("Fox Jr", by: new) && store.nameTaken("fox", by: new))
        #expect(store.nameTaken("Li\u{2028}na", by: new) && store.nameTaken("Li:na", by: new))
        #expect(!store.nameTaken("Lina", by: new))
    }

    @Test func aCarefulQuestionTravelsWithoutQuickActions() {
        let ask = ClientPrompt(context: ["WARNING: Claude Code running in Bypass Permissions mode"],
                               options: [.init(key: "1", label: "No, exit"), .init(key: "2", label: "Yes, I accept")])
        let approval = MessengerHub.approval(ask, agent: Agent.coordinator(name: "Mochi", project: "/tmp/x", provider: .claude), session: UUID(), since: nil)
        #expect(approval.caution == true && approval.allowOption == nil && approval.denyOption == nil)
    }

    @Test func aSuggestionNamesItsSquadAndShowsTheWholeTask() {
        let idea = Idea(id: "idea-x", time: Timestamp.string(Date()), text: "Tests rot. Reparieren?", task: "Erst A, dann B, dann C",
                        agent: "o1", agentName: "Otto", project: "/tmp/Shop")
        let approval = Pulse.approval(idea, coordinator: "Mochi", avatar: "x")
        #expect(approval.context.contains("Squad: Shop") && approval.context.contains("dann C"))
    }

    @Test func anExpiredWindowCountsAsEmpty() throws {
        let json = #"{"id":"claude","five":{"percent":90,"resets":1000},"week":{"percent":20,"resets":4000000000}}"#
        let limit = try JSONDecoder().decode(PlanLimit.self, from: Data(json.utf8))
        #expect(limit.highest == 20)
    }

    @Test func theTrustQuestionNeedsTwoDifferentAnswers() {
        let odd = ClientPrompt(context: ["Accessing workspace:", "/x/Shop"],
                               options: [.init(key: "1", label: "No, I do not trust this folder"), .init(key: "2", label: "Exit")])
        #expect(PromptGuide.explain(odd, name: "Mochi").title != PromptGuide.explain(
            ClientPrompt(context: ["/x/Shop"], options: [.init(key: "1", label: "Yes, I trust this folder"), .init(key: "2", label: "No, exit")]), name: "Mochi").title)
    }

    @Test func codexEventsInPlainWords() {
        let finished = [#"{"type":"event_msg","payload":{"type":"item_completed","item":{"type":"CommandExecution","command":["bash","-lc","npm test"]}}}"#]
        #expect(Activity.describe(lines: finished) == t("Runs: npm test", "Führt aus: npm test"))
        let cmd = [#"{"type":"response_item","payload":{"type":"function_call","name":"exec_command","arguments":"{\"cmd\":\"ls -la\"}"}}"#]
        #expect(Activity.describe(lines: cmd) == t("Runs: ls -la", "Führt aus: ls -la"))
    }
}

@MainActor @Suite struct PlanHistoryTests {
    @Test func aChatOfAnotherPlanIsNotContinued() throws {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent("plans-" + UUID().uuidString)
        try fm.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: home) }
        SessionManager.claudeFolder = home.appendingPathComponent("claude")
        defer { SessionManager.claudeFolder = nil }
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let manager = SessionManager(agents: agents, settings: settings,
                                     routines: RoutineStore(file: home.appendingPathComponent("r.json"), runFile: home.appendingPathComponent("runs.jsonl")),
                                     team: TeamLog(folder: home))
        let elsewhere = home.appendingPathComponent("other/projects/p")
        try fm.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        let chat = elsewhere.appendingPathComponent(UUID().uuidString + ".jsonl")
        try Data("{}\n".utf8).write(to: chat)
        let agent = Agent(name: "Mira", job: "", project: "/tmp/p").withModel()
        agents.save(agent)
        agents.remember(journal: chat.path, for: agent.id)
        // The history lies outside the plan's Claude folder: the agent starts fresh instead.
        #expect(manager.resumableChat(for: try #require(agents.agent(agent.id))) == nil)
    }
}

@Suite struct ObsidianTests {
    @Test func findsVaultsOpenFirstAndSkipsHomeAndMissing() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: home) }
        for name in ["Old", "Current"] {
            try FileManager.default.createDirectory(at: home.appendingPathComponent(name).appendingPathComponent(".obsidian"), withIntermediateDirectories: true)
        }
        try FileManager.default.createDirectory(at: home.appendingPathComponent(".obsidian"), withIntermediateDirectories: true)
        let list = """
        {"vaults":{"a":{"path":"\(home.path)/Old","ts":2000},"b":{"path":"\(home.path)/Current","ts":1000,"open":true},
        "c":{"path":"\(home.path)","ts":3000},"d":{"path":"\(home.path)/Gone","ts":4000},"e":{"path":"relative","ts":5000}}}
        """
        let vaults = Obsidian.vaults(from: Data(list.utf8), home: home)
        #expect(vaults.map(\.name) == ["Current", "Old"])
        #expect(Obsidian.vault(containing: home.appendingPathComponent("Old/Mochi Memory"))?.lastPathComponent == "Old")
        #expect(Obsidian.vaults(from: Data("nonsense".utf8), home: home).isEmpty)
    }
}

@MainActor @Suite struct GroupArchiveTests {
    private func store() -> AgentStore {
        AgentStore(file: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json"))
    }

    @Test func groupsArchiveAndCoordinatorStaysOut() {
        let agents = store()
        let project = URL(fileURLWithPath: "/tmp/squad-\(UUID().uuidString)")
        agents.ensureCoordinator(in: project, name: "Mochi")
        let lia = Agent(name: "Lia", job: "Researcher", project: project.path), lina = Agent(name: "Lina", job: "Writer", project: project.path)
        agents.save(lia); agents.save(lina)
        agents.setGroup(lia.id, "  Facebook\n")
        agents.setGroup(lina.id, "facebook")
        #expect(agents.groups(in: project) == ["Facebook"])
        #expect(agents.agent(lina.id)?.group == "Facebook")
        let lead = agents.coordinator(in: project)!
        agents.setGroup(lead.id, "Facebook")
        #expect(agents.agent(lead.id)?.group == nil)
        agents.setArchived(lia.id, true)
        #expect(!agents.agents(in: project).contains { $0.id == lia.id })
        #expect(agents.archived(in: project).map(\.id) == [lia.id])
        #expect(agents.agent(lia.id)?.group == nil)
        agents.setArchived(lead.id, true)
        #expect(agents.agent(lead.id)?.archived == nil)
        agents.renameGroup("Facebook", to: "Meta", in: project)
        #expect(agents.groups(in: project) == ["Meta"])
        agents.renameGroup("Meta", to: nil, in: project)
        #expect(agents.groups(in: project).isEmpty)
        agents.setArchived(lia.id, false)
        #expect(agents.agents(in: project).contains { $0.id == lia.id })
        #expect(agents.all(in: project).count == 3)
    }
}

@MainActor @Suite struct GroupMentionTests {
    @Test func groupNameIsAMention() {
        #expect(Mention.contains("@Facebook wie ist der Stand?", "Facebook"))
        #expect(!Mention.contains("Facebook wie ist der Stand?", "Facebook"))
        #expect(AgentStore.groupName("Face: book·") == "Face book")
    }
}

@Suite struct FullAccessAnswerTests {
    private func ask(_ labels: [String], context: [String] = []) -> ClientPrompt {
        ClientPrompt(context: context, options: labels.enumerated().map { .init(key: "\($0.offset + 1)", label: $0.element) })
    }

    @Test func saysYesToTrustAndTheWarningOnly() {
        #expect(PromptGuide.fullAccessAnswer(ask(["Trust and continue", "Open restricted"], context: ["Trust this folder?"])) == "1")
        #expect(PromptGuide.fullAccessAnswer(ask(["Review hooks", "Trust all and continue", "Continue without trusting (hooks won't run)"])) == "2")
        #expect(PromptGuide.fullAccessAnswer(ask(["No, exit", "Yes, I trust this folder"])) == "2")
        #expect(PromptGuide.fullAccessAnswer(ask(["No, exit", "Yes, I accept"], context: ["Bypass Permissions mode"])) == "2")
        // An ordinary approval is not expected with full access; if one shows up, the user decides (finding 01).
        #expect(PromptGuide.fullAccessAnswer(ask(["Yes", "Yes, and don't ask again", "No"])) == nil)
    }

    @Test func leavesRealChoicesToTheUser() {
        #expect(PromptGuide.fullAccessAnswer(ask(["Blue", "Green"], context: ["Which colour?"])) == nil)
    }
}
