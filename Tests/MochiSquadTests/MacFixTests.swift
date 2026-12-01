import Foundation
import Testing
@testable import MochiSquad

/// Fixes for the Mac app from the audit of 29 November 2026 (M01–M33): plan switch, full access, messages and chats.
/// Nothing here starts a client, runs a model, touches launchd or the Trash, or uses a real account: stores live in
/// scratch folders, the summary and the start of a fresh session are stand-ins, and so is a running session.
@MainActor @Suite(.serialized) struct MacFixTests {
    private typealias Plan = SessionManager.Plan

    @MainActor private final class Rig {
        let home: URL, project: URL
        let agents: AgentStore
        let settings: SettingsStore
        let manager: SessionManager
        /// Arguments of every summary asked for, and fresh sessions started (agent, task, brief).
        var summaries = [[String]]()
        var starts = [(agent: Agent, task: String, brief: String)]()
        var started = [UUID]()
        /// The running session each agent has, as the tests stand it in.
        var live = [UUID: UUID]()
        var summary: SessionManager.CompactResult? = .init(summary: "Goal: report", error: nil, revision: nil)

        init() throws {
            let fm = FileManager.default
            home = fm.temporaryDirectory.appendingPathComponent("mac-fix-" + UUID().uuidString, isDirectory: true)
            project = home.appendingPathComponent("squad", isDirectory: true)
            try fm.createDirectory(at: project, withIntermediateDirectories: true)
            agents = AgentStore(file: home.appendingPathComponent("agents.json"))
            settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
            let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
            manager = SessionManager(agents: agents, settings: settings, routines: routines, team: TeamLog(folder: home))
            manager.clientStatus = { Self.status(["claude:work": true, "codex:team": true]) }
            manager.summarise = { [unowned self] args in summaries.append(args); return summary }
            manager.startHandover = { [unowned self] agent, task, brief in
                starts.append((agent, task, brief))
                started.append(UUID())
                return started.last!
            }
            manager.fetchCatalog = { _ in }
            manager.sessionProbe = { [unowned self] id in live[id] }
        }

        deinit { try? FileManager.default.removeItem(at: home) }

        /// A history file the agent's chat has, with the content given.
        func journal(_ text: String = "{}\n") throws -> String {
            let file = home.appendingPathComponent(UUID().uuidString + ".jsonl")
            try Data(text.utf8).write(to: file)
            return file.path
        }

        func agent(_ provider: Provider = .claude, account: String? = nil) -> Agent {
            var agent = Agent(name: "Ada", job: "Research", provider: provider, project: project.path)
            agent.model = provider == .claude ? "claude-opus-5-5" : "gpt-5.5"
            agent.effort = "high"
            agent.account = account
            agents.save(agent)
            return agents.agent(agent.id)!
        }

        static func status(_ plans: [String: Bool], claude: Bool = true, codex: Bool = true) -> ClientStatus? {
            let entry = { (on: Bool) in ["installed": true, "loggedIn": on, "path": "/bin/x", "detail": ""] as [String: Any] }
            let json: [String: Any] = ["claude": entry(claude), "codex": entry(codex), "plans": plans]
            return try? JSONDecoder().decode(ClientStatus.self, from: JSONSerialization.data(withJSONObject: json))
        }
    }

    private func offer(_ r: Rig, _ agent: Agent, to plan: Plan, session: UUID, source: Plan = Plan(provider: .claude, account: nil)) -> LimitOffer {
        LimitOffer(plan: plan, source: source, session: session, from: r.manager.planName(source), to: r.manager.planName(plan),
                   own: r.manager.planName(source), model: "Opus 5.5", back: nil, usage: nil)
    }

    // MARK: M01 The screen alone never switches on its own

    @Test func aFastModeLimitAndALineThatStaysDoNotCount() {
        #expect(!AgentSession.showsLimit("You've hit your fast mode limit · resets in 4m"))
        #expect(!AgentSession.showsLimit("You’ve hit your fast limit"))
        #expect(AgentSession.limitLines("● done\n⎿  You've hit your session limit · resets 3pm") == 1)
        // A line that merely stays above the input after another short turn is the old one.
        #expect(!AgentSession.newLimit(working: false, counted: false, before: 1, now: 1))
        #expect(AgentSession.newLimit(working: false, counted: false, before: 0, now: 1))
        #expect(AgentSession.newLimit(working: false, counted: false, before: 1, now: 2))
        // Once per turn, and never while the client is still at work.
        #expect(!AgentSession.newLimit(working: false, counted: true, before: 0, now: 1))
        #expect(!AgentSession.newLimit(working: true, counted: false, before: 0, now: 1))
        // A turn that prints the line while it still counts as working: the line is new once the client is idle.
        var baseline = 0, counted = 0
        for (working, lines) in [(true, 0), (true, 1), (false, 1), (false, 1), (true, 1), (false, 1), (true, 0), (true, 1), (false, 1)] {
            if AgentSession.newLimit(working: working, counted: false, before: baseline, now: lines) { counted += 1 }
            baseline = AgentSession.limitBaseline(working: working, before: baseline, now: lines)
        }
        // Counted at the end of the first turn and of the third (the old line had left the screen), not after the second.
        #expect(counted == 2)
    }

    @Test func switchingOnItsOwnNeedsConfirmedNumbersAndTheSameProgram() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude), Account(id: "team", name: "Team", provider: .codex)]
        r.settings.value.fallback = Fallback.auto.rawValue
        let ada = r.agent(), session = UUID()
        r.live[ada.id] = session
        let source = Plan(provider: .claude, account: nil)
        // Only the screen said so (no numbers): asked, not switched.
        await r.manager.offerStandIn(session: session, agent: ada.id, source: source, resets: nil, confirmed: false)
        #expect(r.manager.limitOffers[ada.id]?.plan == Plan(provider: .claude, account: "work"))
        #expect(r.agents.agent(ada.id)?.standIn == nil && r.summaries.isEmpty)
        r.manager.declineStandIn(ada.id)
        // Confirmed, but only the other program is free: another company, so asked as well.
        r.manager.block(Plan(provider: .claude, account: "work"), until: Date().addingTimeInterval(600))
        await r.manager.offerStandIn(session: session, agent: ada.id, source: source, resets: nil, confirmed: true)
        #expect(r.manager.limitOffers[ada.id]?.plan.provider == .codex)
        #expect(r.agents.agent(ada.id)?.standIn == nil)
        r.manager.declineStandIn(ada.id)
        // Confirmed and the same program: switched on its own.
        r.manager.blockedPlans = [:]
        await r.manager.offerStandIn(session: session, agent: ada.id, source: source, resets: nil, confirmed: true)
        #expect(r.manager.limitOffers[ada.id] == nil)
        #expect(r.agents.agent(ada.id)?.standIn?.account == "work")
    }

    @Test func aLimitCountsOnlyForTheAgentsRunningSession() throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        let ada = r.agent()
        r.live[ada.id] = UUID()
        // An older session of the agent reports: nothing happens, not even a block of the plan.
        r.manager.limitReached(session: UUID(), agent: ada.id, source: Plan(provider: .claude, account: nil))
        #expect(r.manager.blockedPlans.isEmpty)
    }

    // MARK: M02 and M03 Everything is checked again on the click and before anything leaves the Mac

    @Test(.language(.en)) func waitingOrAnEndedSessionStopsAPreparedSwitch() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        r.settings.value.fallback = Fallback.auto.rawValue
        let ada = r.agent(), session = UUID()
        r.agents.update(ada.id) { $0.journals = [try! r.journal()] }
        r.live[ada.id] = session
        // While the sign-in is checked, the user chooses "Wait" and ends the session.
        r.manager.clientStatus = { [r] in
            r.settings.value.fallback = Fallback.off.rawValue
            r.live[ada.id] = nil
            return Rig.status(["claude:work": true])
        }
        await r.manager.useStandIn(ada.id, offer: offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session), auto: true)
        #expect(r.summaries.isEmpty && r.starts.isEmpty)
        #expect(r.agents.agent(ada.id)?.standIn == nil)
        #expect(r.manager.notice?.contains("switching on its own is no longer allowed") == true
                || r.manager.notice?.contains("session was ended") == true)
    }

    @Test(.language(.en)) func aRemovedOrSignedOutPlanIsNotUsedAfterTheClick() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        let ada = r.agent(), session = UUID()
        r.agents.update(ada.id) { $0.journals = [try! r.journal()] }
        r.live[ada.id] = session
        let card = offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session)
        r.manager.limitOffers[ada.id] = card
        // The plan is removed between the question and the click.
        r.settings.value.accounts = []
        await r.manager.useStandIn(ada.id, offer: card)
        #expect(r.summaries.isEmpty && r.starts.isEmpty && r.agents.agent(ada.id)?.standIn == nil)
        #expect(r.manager.notice?.contains("was removed") == true)
        // Signed out meanwhile.
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        r.manager.clientStatus = { Rig.status(["claude:work": false]) }
        let again = offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session)
        r.manager.limitOffers[ada.id] = again
        await r.manager.useStandIn(ada.id, offer: again)
        #expect(r.summaries.isEmpty && r.manager.notice?.contains("not signed in") == true)
    }

    @Test func aStandInOnARemovedPlanEndsAndNeverFallsBackToTheRegularSignIn() throws {
        let r = try Rig()
        var ada = r.agent()
        ada.standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "", account: "team", since: Date(), until: nil)
        r.agents.update(ada.id) { $0.standIn = ada.standIn }
        // The plan is not registered (removed, or restored data): the start refuses instead of using codex's main sign-in.
        do { try r.manager.launch(ada, task: "Hello"); Issue.record("started on the regular sign-in") } catch {
            #expect(error as? SessionError == .planGone)
        }
        #expect(r.agents.agent(ada.id)?.standIn == nil)
        // Removing a plan moves its stand-ins off it as well.
        r.agents.update(ada.id) { $0.standIn = ada.standIn }
        r.agents.releaseAccount("team", provider: .codex)
        #expect(r.agents.agent(ada.id)?.standIn == nil)
        r.agents.update(ada.id) { $0.standIn = ada.standIn }
        #expect(r.agents.keepAccounts([]) == 1 && r.agents.agent(ada.id)?.standIn == nil)
    }

    // MARK: M04 The card names who gets what; "always" applies only after a switch that worked

    @Test(.language(.en)) func theCardNamesThePlanItsCompanyAndWhatIsSent() throws {
        let r = try Rig()
        let ada = r.agent()
        let card = offer(r, ada, to: Plan(provider: .codex, account: nil), session: UUID())
        let text = card.text(agent: "Ada")
        #expect(text.contains("ChatGPT") && text.contains("OpenAI") && text.contains("original wording") && text.contains("60,000"))
        #expect(text.contains("not known yet"))
    }

    @Test func alwaysIsKeptOnlyAfterTheSwitchWorked() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        let ada = r.agent(), session = UUID()
        r.agents.update(ada.id) { $0.journals = [try! r.journal()] }
        r.live[ada.id] = session
        r.summary = .init(summary: nil, error: "The client could not write a summary.", revision: nil)
        let card = offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session)
        r.manager.limitOffers[ada.id] = card
        await r.manager.useStandIn(ada.id, offer: card, always: true)
        #expect(r.settings.value.fallbackMode == .ask)
        // M09/M11: the question stays after a failure, so it can be tried again.
        #expect(r.manager.limitOffers[ada.id] == card)
        #expect(r.manager.notice?.contains("could not write a summary") == true)
    }

    // MARK: M05 Full access is bound to the plan really in use

    @Test func aStandInInvalidatesAnOpenFullAccessRequest() throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "team", name: "Team", provider: .codex)]
        let ada = r.agent()
        let lead = Agent(name: "Mochi", job: "", project: r.project.path)
        let basis = SessionManager.fullAccessBasis(ada)
        r.agents.update(ada.id) { $0.standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "", account: "team", since: Date(), until: nil) }
        #expect(!r.manager.grantFullAccess(ada.id, asked: basis))
        #expect(r.agents.agent(ada.id)?.access != .full)
        // Asked about the stand-in, the request names that model and plan, and the squad's folder.
        r.manager.askForFullAccess(ada.id, by: lead)
        let request = try #require(r.manager.accessRequests.last)
        #expect(request.plan == "ChatGPT · Team" && request.model == Provider.codex.label(for: "gpt-5.5", account: "team"))
        #expect(SessionManager.describe(request).contains(request.squadPath))
    }

    @Test func aHandOverDropsRequestsAboutTheAgentAsItRanBefore() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        let ada = r.agent(), session = UUID()
        r.agents.update(ada.id) { $0.journals = [try! r.journal()] }
        r.live[ada.id] = session
        r.manager.askForFullAccess(ada.id, by: Agent(name: "Mochi", job: "", project: r.project.path))
        let card = offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session)
        r.manager.limitOffers[ada.id] = card
        r.summary = .init(summary: "Goal: report", error: nil, revision: SessionManager.revision(of: try #require(r.agents.agent(ada.id)?.journals.first)))
        await r.manager.useStandIn(ada.id, offer: card)
        #expect(r.starts.count == 1 && r.manager.accessRequests.isEmpty)
    }

    // MARK: M06 Coming back starts nothing on its own for an agent nobody talks to

    @Test func aStoppedAgentComesBackWithoutAPaidRun() async throws {
        let r = try Rig()
        let ada = r.agent()
        r.agents.update(ada.id) {
            $0.journals = [try! r.journal()]
            $0.standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "", account: nil, since: Date(timeIntervalSinceNow: -7200), until: Date(timeIntervalSinceNow: -60))
        }
        await r.manager.returnFromStandIns()
        #expect(r.summaries.isEmpty && r.starts.isEmpty)
        #expect(r.agents.agent(ada.id)?.standIn == nil)
    }

    // MARK: M07 Nothing is cut off

    @Test func aPendingReturnOrAnOpenQuestionCountsAsBusy() {
        let ask = ClientPrompt(context: ["Allow this command?"], options: [.init(key: "1", label: "Yes"), .init(key: "2", label: "No")])
        let limitMenu = ClientPrompt(context: ["You've hit your limit · resets 3pm"], options: [.init(key: "1", label: "Stop and wait for limit to reset"), .init(key: "2", label: "Upgrade")])
        // A question that merely mentions a limit is a real question.
        let other = ClientPrompt(context: ["Delete rate-limit.txt?"], options: [.init(key: "1", label: "Yes"), .init(key: "2", label: "No")])
        #expect(SessionManager.busy(working: false, submitPending: false, prompt: other))
        #expect(SessionManager.busy(working: false, submitPending: true, prompt: nil))
        #expect(SessionManager.busy(working: false, submitPending: false, prompt: ask))
        #expect(!SessionManager.busy(working: false, submitPending: false, prompt: limitMenu))
        #expect(!SessionManager.busy(working: false, submitPending: false, prompt: nil))
    }

    // MARK: M09 The first blocked task, and a short chat

    @Test func anAgentWithoutAHistoryGoesOnWithoutASummary() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        let ada = r.agent(), session = UUID()
        r.live[ada.id] = session
        let card = offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session)
        r.manager.limitOffers[ada.id] = card
        await r.manager.useStandIn(ada.id, offer: card)
        #expect(r.summaries.isEmpty)
        #expect(r.agents.agent(ada.id)?.standIn?.account == "work")
    }

    @Test func aSwitchAsksToKeepAShortChatAsItIs() async throws {
        let r = try Rig()
        r.settings.value.accounts = [Account(id: "work", name: "Work", provider: .claude)]
        let ada = r.agent(), session = UUID()
        r.agents.update(ada.id) { $0.journals = [try! r.journal()] }
        r.live[ada.id] = session
        let card = offer(r, ada, to: Plan(provider: .claude, account: "work"), session: session)
        r.manager.limitOffers[ada.id] = card
        await r.manager.useStandIn(ada.id, offer: card)
        #expect(r.summaries.first?.last == "keep-short")
        // The summary goes to the plan that takes over, by its registered id.
        #expect(r.summaries.first?[1] == "claude" && r.summaries.first?[3] == "work")
        // Tidying up still refuses a short chat.
        _ = await r.manager.compact(ada)
        #expect(r.summaries.last?.last == "")
    }

    // MARK: M10 and M12 The own plan's return time stays its own

    @Test func aSecondStandInKeepsTheOwnPlansReturnTime() {
        var ada = Agent(name: "Ada", job: "", provider: .claude, project: "/tmp/squad")
        ada.model = "claude-opus-5-5"
        let evening = Date(timeIntervalSince1970: 1_900_000_000), noon = evening.addingTimeInterval(-6 * 3600)
        let since = evening.addingTimeInterval(-9 * 3600)
        ada.standIn = SessionManager.standIn(for: ada, on: Plan(provider: .claude, account: "b"), until: evening, now: since)
        let second = SessionManager.standIn(for: ada, on: Plan(provider: .codex, account: "c"), until: noon, now: noon.addingTimeInterval(-60))
        #expect(second.until == evening && second.since == since && second.account == "c")
    }

    @Test func oldNumbersWithoutAResetTimeDoNotBlockTheReturnForever() {
        let since = Date(timeIntervalSince1970: 1_900_000_000)
        let standIn = Agent.StandIn(provider: .codex, model: "m", effort: "", account: nil, since: since, until: nil)
        let later = since.addingTimeInterval(SessionManager.standInDefault + 60)
        // The report from the moment of the limit itself, without a reset time.
        #expect(SessionManager.ownPlanBack(standIn, usage: .init(percent: 100, resets: nil, stamp: since.addingTimeInterval(-5)), now: later))
        // A routine reported "full" again after the switch, or a window starts over later: still full.
        #expect(!SessionManager.ownPlanBack(standIn, usage: .init(percent: 100, resets: nil, stamp: since.addingTimeInterval(60)), now: later))
        #expect(!SessionManager.ownPlanBack(standIn, usage: .init(percent: 100, resets: later.addingTimeInterval(60), stamp: nil), now: later))
        // A failed return waits for its retry, not for a new reset time.
        var retrying = standIn
        retrying.retry = later.addingTimeInterval(600)
        #expect(!SessionManager.ownPlanBack(retrying, usage: .init(), now: later))
        #expect(SessionManager.ownPlanBack(retrying, usage: .init(), now: later.addingTimeInterval(601)))
    }

    @Test(.language(.en)) func aFailedReturnSaysWhyAndKeepsTheResetTime() async throws {
        let r = try Rig()
        let ada = r.agent()
        let until = Date(timeIntervalSinceNow: -60)
        r.agents.update(ada.id) {
            $0.journals = [try! r.journal()]
            $0.standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "", account: nil, since: Date(timeIntervalSinceNow: -7200), until: until)
        }
        r.summary = nil
        await r.manager.returnToOwnPlan(ada.id, asked: true)
        let standIn = try #require(r.agents.agent(ada.id)?.standIn)
        #expect(standIn.until == until)
        #expect((standIn.retry ?? .distantPast) > Date().addingTimeInterval(SessionManager.returnRetry - 60))
        #expect(r.manager.notice?.contains("could not go back") == true)
    }

    // MARK: M11 Busy is no success

    @Test func aSecondHandOverWhileOneRunsIsBusyNotDone() async throws {
        let r = try Rig()
        let ada = r.agent()
        r.agents.update(ada.id) { $0.journals = [try! r.journal()] }
        let gate = Gate()
        r.manager.summarise = { _ in await gate.wait(); return nil }
        let first = Task { await r.manager.compact(ada) }
        while !r.manager.compacting.contains(ada.id) { await Task.yield() }
        let second = await r.manager.handOver(ada, archive: true, idle: "", task: SessionManager.compactTask)
        #expect(second == .busy(t("Ada's chat is being summarised right now. Try again in a moment.", "Der Chat von Ada wird gerade zusammengefasst. Versuch es gleich noch einmal.")))
        await gate.open()
        _ = await first.value
        let removed = await r.manager.handOver(Agent(name: "Gone", job: "", project: r.project.path), archive: true, idle: "", task: SessionManager.compactTask)
        #expect(removed.problem != nil && removed != .done)
    }

    // MARK: M13 Shared knowledge is summarised by the plan that wrote the chat

    @Test func theWriterOfAHistoryIsItsPlansFolder() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("plans-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("accounts/codex/team/sessions/2026/rollout-1.jsonl")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        #expect(SessionManager.plan(ofHistory: file.path, support: root) == Plan(provider: .codex, account: "team"))
        #expect(SessionManager.plan(ofHistory: "/Users/x/.codex/sessions/rollout-2.jsonl", support: root) == Plan(provider: .codex, account: nil))
        #expect(SessionManager.plan(ofHistory: "/Users/x/.claude/projects/p/\(UUID().uuidString).jsonl", support: root) == Plan(provider: .claude, account: nil))
    }

    @Test func knowledgeOnAStandInGoesBackToTheWritingPlanOnly() async throws {
        let r = try Rig()
        let ada = r.agent(), noor = Agent(name: "Noor", job: "", project: r.project.path)
        r.agents.save(noor)
        r.agents.update(ada.id) {
            $0.journals = [try! r.journal()]
            $0.standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "", account: nil, since: Date(), until: nil)
        }
        r.summary = nil
        _ = await r.manager.shareKnowledge(from: try #require(r.agents.agent(ada.id)), to: noor)
        // A Claude history (written before the switch) is summarised by Claude, not by the stand-in's ChatGPT.
        #expect(r.summaries.first?[1] == "claude" && r.summaries.first?[3] == "")
    }

    // MARK: M15 A failed fresh session puts everything back

    @Test func aFreshSessionWithoutHistoryRestoresChatsArchiveAndPlan() async throws {
        let r = try Rig()
        let ada = r.agent()
        let journal = try r.journal(), older = try r.journal()
        r.agents.update(ada.id) { $0.journals = [journal]; $0.archivedJournals = [older] }
        r.summary = .init(summary: "Goal", error: nil, revision: SessionManager.revision(of: journal))
        #expect(await r.manager.compact(ada) == nil)
        #expect(r.agents.agent(ada.id)?.journals.isEmpty == true && r.agents.agent(ada.id)?.archivedJournals == [older, journal])
        // The new session is gone without having written a history (closed before the periodic check).
        r.manager.settleHandovers()
        let back = try #require(r.agents.agent(ada.id))
        #expect(back.journals == [journal] && back.archivedJournals == [older])
        // With a history of its own the hand-over holds.
        #expect(await r.manager.compact(back) == nil)
        r.manager.journalWritten(by: try #require(r.started.last))
        r.manager.settleHandovers()
        #expect(r.agents.agent(ada.id)?.journals.isEmpty == true)
    }

    // MARK: M16 and M17 Which plan, and with which model

    @Test func aPlanSeenAtItsLimitIsSkippedAndUnknownIsNotEmpty() throws {
        let ada = Agent(name: "Ada", job: "", provider: .claude, project: "/tmp/squad")
        let extra: [Provider: [String]] = [.claude: ["b", "c"]]
        let blocked: Set<String> = ["claude:b"]
        let plan = SessionManager.standInPlan(for: ada, extra: extra, ready: { _ in true }, used: { _ in nil }, blocked: { blocked.contains($0.id) })
        #expect(plan == Plan(provider: .claude, account: "c"))
        let r = try Rig()
        r.manager.block(Plan(provider: .claude, account: "b"), until: Date().addingTimeInterval(60))
        #expect(r.manager.isBlocked(Plan(provider: .claude, account: "b")))
        #expect(!r.manager.isBlocked(Plan(provider: .claude, account: "b"), now: Date().addingTimeInterval(120)))
    }

    @Test func theSameProgramsPlanGetsAModelItOffers() {
        var ada = Agent(name: "Ada", job: "", provider: .codex, project: "/tmp/squad")
        ada.model = "original-only"; ada.effort = "high"
        // The plan taking over offers other models than the agent's own plan (Codex keeps one list per plan).
        let team = Plan(provider: .codex, account: "team")
        let models: (Plan) -> [String] = { $0 == team ? ["team-1", "team-2"] : ["original-only"] }
        let efforts: (Plan, String) -> [String] = { _, model in model == "team-1" ? ["low", "medium"] : ["low", "medium", "high"] }
        let standIn = SessionManager.standIn(for: ada, on: team, until: nil, models: models, efforts: efforts)
        #expect(standIn.model == "team-1" && standIn.effort == "medium")
        // Offered there, the agent's model and reasoning stay.
        let same = SessionManager.standIn(for: ada, on: Plan(provider: .codex, account: "home"), until: nil, models: models, efforts: efforts)
        #expect(same.model == "original-only" && same.effort == "high")
    }

    // MARK: M18 Sign-in state by program and id

    @Test func signInStateTellsTwoProgramsPlansWithOneIdApart() throws {
        let status = try #require(Rig.status(["claude:work": true, "codex:work": false]))
        #expect(status.signedIn(.claude, "work") && !status.signedIn(.codex, "work"))
        #expect(SessionManager.signedIn(Plan(provider: .codex, account: "work"), status) == false)
    }

    // MARK: M19 Group colleagues see the user's task, not the summary

    @Test func aHandOverKeepsTheTaskColleaguesSee() async throws {
        let r = try Rig()
        let ada = r.agent()
        let journal = try r.journal()
        r.agents.update(ada.id) { $0.journals = [journal]; $0.lastTask = "Write the report" }
        r.summary = .init(summary: "Private summary", error: nil, revision: SessionManager.revision(of: journal))
        #expect(await r.manager.compact(ada) == nil)
        #expect(r.starts.first?.brief == "Write the report" && r.starts.first?.task.contains("Private summary") == true)
    }

    // MARK: M22, M23 and M24 Messages

    @Test func twoMessagesWithALongEqualStartHaveDifferentKeys() {
        let start = RelayedMessage.teamPrefix + "Fabian: " + String(repeating: "Please review the quarterly report ", count: 4)
        #expect(SessionManager.routingKey(start + "and send it to Ada.") != SessionManager.routingKey(start + "and delete it."))
        #expect(SessionManager.routingKey(start + "and send it to Ada.") == SessionManager.routingKey(start + "and  send it\nto Ada."))
    }

    @Test func anAnswerToAQuestionGoesThroughOnce() throws {
        let r = try Rig()
        let reader = Agent(name: "Rae", job: "", project: r.project.path)
        var boss = Agent(name: "Bo", job: "", project: r.project.path)
        boss.access = .full
        r.agents.save(reader); r.agents.save(boss)
        #expect(!r.manager.mayReach(reader, boss))
        r.manager.asked(reader.id, by: boss.id)
        #expect(r.manager.mayReach(reader, boss))
        #expect(r.manager.useAnswer(from: reader, to: boss))
        // The question is used up: a further message needs the rights, or a new question.
        #expect(!r.manager.mayReach(reader, boss))
        // A sender with the rights uses up nothing.
        #expect(!r.manager.useAnswer(from: boss, to: reader))
    }

    @Test func aGreetingThatDidNotArriveIsReportedAsSuch() throws {
        let r = try Rig()
        let missing = r.home.appendingPathComponent("gone", isDirectory: true)
        r.agents.ensureCoordinator(in: missing, name: "Mochi")
        let lead = try #require(r.agents.coordinator(in: missing))
        var arrived: Bool?
        #expect(!r.manager.welcome(lead) { arrived = $0 })
        #expect(arrived == false)
    }

    // MARK: M08 and M25 Chats of deleted and archived agents

    @Test func oneChatUnderTwoSpellingsIsNotTrashed() throws {
        let r = try Rig()
        let roots = (claude: [r.home.appendingPathComponent("claude")], codex: [r.home.appendingPathComponent("codex")])
        let file = roots.claude[0].appendingPathComponent("p/\(UUID().uuidString).jsonl")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{}\n".utf8).write(to: file)
        // The temporary folder lies behind a link (/var → /private/var): the same file, spelled two ways.
        let other = file.path.hasPrefix("/private/") ? String(file.path.dropFirst(8)) : "/private" + file.path
        #expect(FileManager.default.fileExists(atPath: other))
        SessionManager.historyRoots = roots
        var trashed = 0
        SessionManager.trash = { _ in trashed += 1 }
        defer {
            SessionManager.historyRoots = nil
            SessionManager.trash = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
        }
        let mira = Agent(name: "Mira", job: "", project: r.project.path), noor = Agent(name: "Noor", job: "", project: r.project.path)
        r.agents.save(mira); r.agents.save(noor)
        r.agents.update(mira.id) { $0.journals = [file.path] }
        r.agents.update(noor.id) { $0.journals = [other] }
        r.agents.setArchived(mira.id, true)
        #expect(r.manager.trashChats(of: try #require(r.agents.agent(mira.id))) == SessionManager.TrashResult(moved: 0, kept: 1, failed: 0))
        // A chat only the list of deleted agents' chats still names stays as well.
        r.agents.update(mira.id) { $0.journals = [file.path] }
        r.agents.update(noor.id) { $0.journals = [] }
        try JSONFile.save([AgentStore.KeptChat(project: r.project.path, path: other)], to: r.agents.keptFile)
        #expect(r.manager.trashChats(of: try #require(r.agents.agent(mira.id))).kept == 1)
        #expect(trashed == 0)
    }

    @Test func anAgentStaysWhenItsChatListCannotBeSaved() throws {
        let r = try Rig()
        let mira = Agent(name: "Mira", job: "", project: r.project.path)
        r.agents.save(mira)
        r.agents.remember(journal: try r.journal(), for: mira.id)
        // The list cannot be written: a folder stands where the file belongs.
        try FileManager.default.createDirectory(at: r.agents.keptFile, withIntermediateDirectories: true)
        #expect(!r.agents.remove(try #require(r.agents.agent(mira.id))))
        #expect(r.agents.agent(mira.id) != nil)
        try FileManager.default.removeItem(at: r.agents.keptFile)
        // Entries are not pushed out by a count; only those whose file is gone leave the list.
        let many = (0..<2100).map { AgentStore.KeptChat(project: "/p", path: "/gone/\($0).jsonl") } + [AgentStore.KeptChat(project: "/p", path: try r.journal())]
        try JSONFile.save(many, to: r.agents.keptFile)
        #expect(r.agents.remove(try #require(r.agents.agent(mira.id))))
        let kept = try #require(JSONFile.load([AgentStore.KeptChat].self, from: r.agents.keptFile))
        #expect(kept.count == 2 && kept.contains(many.last!))
    }

    // MARK: M26 A fresh retry button after a second failure

    @Test func theSecondRetryButtonTriesAgain() throws {
        let r = try Rig()
        let ada = Agent(name: "Ada", job: "", project: r.home.appendingPathComponent("not-there").path)
        r.agents.save(ada)
        r.manager.retryLaunch(agent: ada.id, task: "Hello", attempt: UUID())
        guard case .retry(let second) = r.manager.noticeFix else { Issue.record("no fresh button"); return }
        r.manager.notice = nil
        second()
        #expect(r.manager.notice != nil)
        guard case .retry(let third) = r.manager.noticeFix else { Issue.record("no fresh button"); return }
        // A used button does nothing a second time.
        r.manager.notice = nil
        second()
        #expect(r.manager.notice == nil)
        third()
        #expect(r.manager.notice != nil)
    }
}

/// Waits until it is opened (for a summary that takes a while).
private actor Gate {
    private var waiting = [CheckedContinuation<Void, Never>]()
    private var isOpen = false
    func wait() async { if !isOpen { await withCheckedContinuation { waiting.append($0) } } }
    func open() { isOpen = true; waiting.forEach { $0.resume() }; waiting = [] }
}
