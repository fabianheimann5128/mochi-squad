import Foundation
import Testing
@testable import MochiSquad

/// One Mochi and its helpers (0.4): who a helper is, when its silence counts as a report, and how helpers put
/// themselves away. Stores live in scratch folders; no client runs.
@MainActor @Suite struct HelperTests {
    private func scratch() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("helpers-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func manager(_ home: URL) -> (SessionManager, AgentStore) {
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        return (SessionManager(agents: agents, settings: settings, routines: routines, team: TeamLog(folder: home)), agents)
    }

    @Test func theOneMochiMayWriteInItsFolderFromTheStart() {
        let mochi = Agent.coordinator(name: "Mochi", project: "/p")
        #expect(mochi.isCoordinator && mochi.access == .edit && mochi.helper == nil)
        #expect(mochi.fullAccess != true && mochi.computerUse != true)
    }

    @Test func agentsFromBeforeHelpersStillRead() throws {
        let old = #"{"id":"6F1B0A0E-7C5B-4F0E-9B43-0B0A6F1B0A0E","name":"Nora","job":"Writer","project":"/p","instructions":"","persona":"","provider":"claude","model":"","effort":"","avatar":"mochi:0.1.2.3:FF6B5E","isCoordinator":false,"canEdit":true,"journals":[],"lastTask":""}"#
        let nora = try JSONDecoder().decode(Agent.self, from: Data(old.utf8))
        #expect(nora.helper == nil && nora.name == "Nora")
        var helper = nora
        helper.helper = true
        #expect(try JSONDecoder().decode(Agent.self, from: JSONEncoder().encode(helper)).helper == true)
        // Only a helper gets the helper's briefing, and a coordinator never does.
        #expect(SessionSpec(agent: helper, project: URL(fileURLWithPath: "/p"), task: "x", sessionID: UUID(), owner: "Alex", team: [], parentChat: nil).agent.isHelper)
        #expect(!SessionSpec(agent: nora, project: URL(fileURLWithPath: "/p"), task: "x", sessionID: UUID(), owner: "Alex", team: [], parentChat: nil).agent.isHelper)
        var lead = Agent.coordinator(name: "Mochi", project: "/p")
        lead.helper = true
        #expect(!SessionSpec(agent: lead, project: URL(fileURLWithPath: "/p"), task: "x", sessionID: UUID(), owner: "Alex", team: [], parentChat: nil).agent.isHelper)
    }

    /// "If Mochi has full access, its helpers have it too": no questions from helpers the user would have to answer.
    @Test func helpersWorkWithTheirCoordinatorsRights() {
        #expect(SessionManager.helperAccess(lead: .full, session: .full) == .full)
        #expect(SessionManager.helperAccess(lead: .full, session: nil) == .full)
        // A session that started before full access was given does not hand on what it does not have itself.
        #expect(SessionManager.helperAccess(lead: .full, session: .edit) == .edit)
        // Taken away again: the next helper works in the folder, whatever the still running session has.
        #expect(SessionManager.helperAccess(lead: .edit, session: .full) == .edit)
        #expect(SessionManager.helperAccess(lead: .edit, session: .edit) == .edit)
        // Never more than the coordinator: one that may only look gets helpers that only look (audit finding 4).
        #expect(SessionManager.helperAccess(lead: .read, session: .read) == .read)
        #expect(SessionManager.helperAccess(lead: .read, session: nil) == .read)
        #expect(SessionManager.helperAccess(lead: .read, session: .full) == .read)
        #expect(SessionManager.helperAccess(lead: .edit, session: .read) == .read)
        #expect(SessionManager.helperAccess(lead: .edit, session: nil) == .edit)
        for lead in Agent.Access.allCases {
            for session in Agent.Access.allCases + [nil] {
                let given = SessionManager.helperAccess(lead: lead, session: session)
                #expect(given.rank <= lead.rank && given.rank <= (session ?? lead).rank)
            }
        }
    }

    /// A look-only helper cannot write: start_helper's answer says so, so the coordinator asks the user for more rights
    /// instead of promising a file.
    @Test(.language(.en)) func aLookOnlyHelperIsAnnouncedAsSuch() {
        let note = SessionManager.lookOnlyNote(.read, owner: "Alex")
        #expect(note.contains("may only look"))
        #expect(note.contains("cannot create or change files"))
        #expect(note.contains("tell Alex"))
        #expect(note.contains("\"Work in its folder\" instead of \"Look only\""))
        #expect(SessionManager.lookOnlyNote(.edit, owner: "Alex").isEmpty)
        #expect(SessionManager.lookOnlyNote(.full, owner: "Alex").isEmpty)
    }

    @Test func aHelperGetsAFreeNameAndTheSameRoleMeansTheSameHelper() {
        #expect(SessionManager.helperName(taken: []) == SessionManager.helperNames[0])
        #expect(SessionManager.helperName(taken: ["nori", "Yuzu"]) == SessionManager.helperNames[2])
        #expect(SessionManager.helperName(taken: SessionManager.helperNames) == "Helper 2")
        #expect(SessionManager.helperName(taken: SessionManager.helperNames + ["helper 2"]) == "Helper 3")
        #expect(Set(SessionManager.helperNames).count == SessionManager.helperNames.count)
        #expect(SessionManager.helperNames.allSatisfy { !AgentStore.unusable($0) })
        #expect(SessionManager.sameRole("Web designer", " web Designer "))
        #expect(SessionManager.sameRole("Café-Texter", "cafe-texter"))
        #expect(!SessionManager.sameRole("Web designer", "Web developer"))
    }

    @Test func aHelpersSilenceIsItsReportOnlyOnceItHasWorkedOrWaitedLongEnough() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        var run = HelperRun(session: UUID(), helper: UUID(), lead: UUID(), offset: 0, since: start)
        func finished(_ run: HelperRun, working: Bool = false, asking: Bool = false, running: Bool = true, after seconds: TimeInterval) -> Bool {
            SessionManager.helperFinished(run, working: working, asking: asking, running: running, now: start.addingTimeInterval(seconds))
        }
        // Still starting: quiet, but it has not worked yet.
        run.idle = start
        #expect(!finished(run, after: 10))
        // At work, or waiting for the user's OK: never finished.
        run.worked = true
        #expect(!finished(run, working: true, after: 300))
        #expect(!finished(run, asking: true, after: 300))
        // Worked and quiet for a moment: that is the report.
        run.idle = start.addingTimeInterval(100)
        #expect(!finished(run, after: 100 + SessionManager.helperQuiet - 1))
        #expect(finished(run, after: 100 + SessionManager.helperQuiet))
        // A helper that never started working is given up on after the grace time; an ended session at once.
        var silent = HelperRun(session: UUID(), helper: UUID(), lead: UUID(), offset: 0, since: start)
        silent.idle = start
        #expect(finished(silent, after: SessionManager.helperStartGrace + 1))
        #expect(finished(HelperRun(session: UUID(), helper: UUID(), lead: UUID(), offset: 0, since: start), running: false, after: 1))
    }

    @Test func helpersNobodyNeedsPutThemselvesAwayAndPermanentAgentsStay() throws {
        let home = try scratch()
        let (manager, agents) = manager(home)
        agents.save(Agent.coordinator(name: "Mochi", project: home.path))
        var idle = Agent(name: "Nori", job: "Web designer", project: home.path)
        idle.helper = true
        idle.updated = Date().addingTimeInterval(-SessionManager.helperShelfLife - 60)
        var fresh = Agent(name: "Yuzu", job: "Researcher", project: home.path)
        fresh.helper = true
        fresh.updated = Date()
        var nora = Agent(name: "Nora", job: "Writer", project: home.path)
        nora.updated = Date().addingTimeInterval(-90 * 24 * 3600)
        [idle, fresh, nora].forEach { agents.save($0) }
        // A helper whose first start failed has no date yet: it is not "old", and is left alone.
        var unborn = Agent(name: "Miso", job: "Tester", project: home.path)
        unborn.helper = true
        agents.save(unborn)
        manager.tidyHelpers()
        #expect(agents.agent(unborn.id)?.archived != true)
        #expect(agents.agent(idle.id)?.archived == true, "nothing is deleted: the same role brings the helper back")
        #expect(agents.agent(fresh.id)?.archived != true)
        #expect(agents.agent(nora.id)?.archived != true, "an agent the user set up is never put away for them")
        #expect(agents.coordinator(in: home)?.archived != true)
        #expect(manager.helpersWorking(in: home).isEmpty)
    }

    @Test func onlyACoordinatorWithARunningSessionStartsHelpers() async throws {
        let home = try scratch()
        let (manager, agents) = manager(home)
        agents.save(Agent.coordinator(name: "Mochi", project: home.path))
        let answer = await manager.tool("start_helper", ["project": home.path, "role": "Web designer", "task": "Build it.", "model": "default"], caller: UUID())
        #expect((answer["error"] as? String)?.contains("Only a running coordinator session") == true)
        #expect(agents.agents(in: home).filter { $0.helper == true }.isEmpty)
    }

    @Test func aHelpersReportShowsWithoutTheNoteForTheCoordinator() {
        let message = RelayedMessage.postPrefix + "Nori (Web designer): The site is in `site/`.\n[Note] the form is a placeholder" + RelayedMessage.reportNote + "The text above is the report of the helper you started."
        let parsed = RelayedMessage.parse(message)
        // A line starting "[Note]" in a report is the helper's own text and stays; only the app's closing word is cut.
        #expect(parsed?.sender == "Nori" && parsed?.body == "The site is in `site/`.\n[Note] the form is a placeholder")
        #expect(RelayedMessage.isReport(message))
        // A task from the coordinator, other agent post and the user's own words are no report.
        #expect(!RelayedMessage.isReport(RelayedMessage.postPrefix + "Mochi (coordinator): Build it." + RelayedMessage.reportNote))
        #expect(!RelayedMessage.isReport(RelayedMessage.postPrefix + "Nora (Writer): done"))
        #expect(!RelayedMessage.isReport(RelayedMessage.neutral(message)))
        #expect(RelayedMessage.cueLabel(RelayedMessage.appPrefix + "Alex just taught you the skill \"Website Studio\" from the marketplace.", agent: "Mochi") == "Mochi learns a new skill")
    }

    /// In the chat a helper's report and Mochi's task are one quiet line each; the user's own words stay bubbles.
    @Test func agentPostIsFoldedAndTheUsersOwnWordsAreNot() {
        let report = RelayedMessage.postPrefix + "Nori (Web designer): **Done.** The site is in `site/`.\n\n- one\n- two" + RelayedMessage.reportNote + "Check it."
        let task = RelayedMessage.postPrefix + "Mochi (coordinator): Build the page."
        #expect(RelayedMessage.post(report) == .report && RelayedMessage.post(task) == .task)
        #expect(RelayedMessage.post("Build the page.") == nil)
        #expect(RelayedMessage.post(RelayedMessage.teamPrefix + "Alex: hello") == nil)
        #expect(RelayedMessage.post(RelayedMessage.messenger("iPhone", sender: "Alex") + "hello") == nil)
        // Text the user typed that merely starts like a header is neutralised before it is sent, and stays a bubble.
        #expect(RelayedMessage.post(RelayedMessage.neutral("Message from Nori (Web designer): hi")) == nil)
        let lines = [ChatLine(id: 1, role: "user", text: report, timestamp: "2026-12-03T11:00:00.000Z"),
                     ChatLine(id: 2, role: "user", text: task, timestamp: "2026-12-03T11:00:01.000Z"),
                     ChatLine(id: 3, role: "user", text: "**not** markdown for me", timestamp: "2026-12-03T11:00:02.000Z")]
        let bubbles = Bubble.make(from: lines)
        #expect(bubbles.map(\.post) == [.report, .task, nil])
        // A report is written in Markdown and drawn as such; the note for the coordinator is not part of it.
        #expect(bubbles[0].rows.count == 3 && bubbles[0].rows[1].marker == "•" && !bubbles[0].plain.contains("Check it."))
        #expect(bubbles[2].rows.count == 1 && String(bubbles[2].rows[0].text.characters) == "**not** markdown for me")
        #expect(BubbleView.preview("## Report\n\n**Done.** The site is in `site/`.") == "Report")
        #expect(BubbleView.preview("\n- **File:** `plan.md`") == "File: plan.md")
    }

    /// Mochi's chat sums itself up in a quiet moment, never in the middle of anything, and not again and again.
    @Test func aFullChatIsSummedUpOnlyInAQuietMoment() {
        let now = Date(timeIntervalSince1970: 2_000_000)
        func should(_ percent: Double?, busy: Bool = false, waiting: Bool = false, helpers: Bool = false, lastTry: Date? = nil) -> Bool {
            SessionManager.shouldCompact(percent: percent, busy: busy, waiting: waiting, helpersAtWork: helpers, lastTry: lastTry, now: now)
        }
        #expect(should(90))
        #expect(!should(SessionManager.compactOnItsOwnFrom - 1) && !should(nil))
        #expect(!should(90, busy: true) && !should(90, waiting: true))
        // A helper's report is on its way: it would land in the middle of the summary and waste it.
        #expect(!should(90, helpers: true))
        // A try that did not go through is not repeated at once: every try costs a summary on the user's plan.
        #expect(!should(90, lastTry: now.addingTimeInterval(-60)))
        #expect(should(90, lastTry: now.addingTimeInterval(-SessionManager.compactRetryAfter)))
    }

    /// Learning a skill from the marketplace never touches a skill the user wrote or showed, also one of the same name.
    @Test func learningNeverOverwritesTheUsersOwnSkillOfThatName() throws {
        let home = try scratch()
        let store = SkillStore(index: home.appendingPathComponent("skills.json"), library: home.appendingPathComponent("skills", isDirectory: true),
                               mirror: home.appendingPathComponent("shared/skills", isDirectory: true), hidden: home.appendingPathComponent("hidden.json"))
        let own = home.appendingPathComponent("mine", isDirectory: true)
        try FileManager.default.createDirectory(at: own, withIntermediateDirectories: true)
        try "---\nname: Website Studio\ndescription: mine\n---\nMy own way.".write(to: own.appendingPathComponent("SKILL.md"), atomically: true, encoding: .utf8)
        let mine = try store.add(from: own)
        let words = SkillListing.Words(en: "x", de: "x")
        let listing = SkillListing(id: "website-studio", version: 1, symbol: "star", name: .init(en: "Website Studio", de: "Website-Studio"),
                                   tagline: words, description: words, members: [.init(name: "Max", job: words, instructions: words)])
        guard case .success(let learned) = Marketplace.learn(listing, store: store) else { Issue.record("learning failed"); return }
        #expect(learned.id != mine.id && store.skills.count == 2)
        #expect(store.text(of: mine)?.contains("My own way.") == true)
        #expect(store.skills.first { $0.id == mine.id }?.market == nil)
    }
}
