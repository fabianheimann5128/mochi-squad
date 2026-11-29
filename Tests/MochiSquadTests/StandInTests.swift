import Foundation
import Testing
@testable import MochiSquad

/// An agent at its plan's limit goes on with another plan (StandIn.swift). Nothing here starts a client or reads a
/// real account: stores live in scratch folders and the sign-in state is made up.
@MainActor @Suite(.serialized) struct StandInTests {
    private typealias Plan = SessionManager.Plan

    private func agent(_ provider: Provider = .claude, account: String? = nil) -> Agent {
        var agent = Agent(name: "Ada", job: "Research", provider: provider, project: "/tmp/squad")
        agent.model = provider == .claude ? "claude-opus-5-5" : "gpt-5.5"
        agent.effort = "high"
        agent.account = account
        return agent
    }

    // MARK: The client's own line

    @Test func claudeAndCodexLimitLinesCount() {
        #expect(AgentSession.showsLimit("⎿  You've hit your session limit · resets 3pm (Europe/Berlin)"))
        #expect(AgentSession.showsLimit("You’ve hit your weekly limit · resets Mon 9am"))
        #expect(AgentSession.showsLimit("■ You've hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit …"))
        #expect(AgentSession.showsLimit("■ You've hit your usage limit for gpt-5.5. Switch to another model now, or try again at 3:10 PM."))
    }

    @Test func otherTextDoesNotCount() {
        // Fast mode pauses only fast mode; it is no plan limit.
        #expect(!AgentSession.showsLimit("You've hit your fast limit · resets in 4m"))
        // An agent's answer that talks about limits mid-sentence.
        #expect(!AgentSession.showsLimit("● I checked: if you've hit your limit, the app offers another plan."))
        #expect(!AgentSession.showsLimit("Claude usage at 80 % of the 5-hour limit"))
        // Only the last lines count: an old line high up on the screen does not.
        let old = "■ You've hit your usage limit.\n" + (1...8).map { "line \($0)" }.joined(separator: "\n")
        #expect(!AgentSession.showsLimit(old))
    }

    // MARK: Which plan takes over

    @Test func sameProgramFirstThenTheOther() {
        let ada = agent(.claude)
        let extra: [Provider: [String]] = [.claude: ["work"], .codex: ["team"]]
        let all: (Plan) -> Bool = { _ in true }
        #expect(SessionManager.standInPlan(for: ada, extra: extra, ready: all, used: { _ in 0 }) == Plan(provider: .claude, account: "work"))
        // The other Claude plan is full: ChatGPT, the regular sign-in first.
        let plan = SessionManager.standInPlan(for: ada, extra: extra, ready: all, used: { $0.id == "claude:work" ? 97 : 0 })
        #expect(plan == Plan(provider: .codex, account: nil))
    }

    @Test func onlySignedInAndFreePlans() {
        let ada = agent(.codex)
        let extra: [Provider: [String]] = [.codex: ["team"]]
        // Nothing signed in: nothing to switch to.
        #expect(SessionManager.standInPlan(for: ada, extra: extra, ready: { _ in false }, used: { _ in 0 }) == nil)
        // Only Claude is signed in.
        #expect(SessionManager.standInPlan(for: ada, extra: extra, ready: { $0.provider == .claude }, used: { _ in 0 })
                == Plan(provider: .claude, account: nil))
        // Every other plan is full as well.
        #expect(SessionManager.standInPlan(for: ada, extra: extra, ready: { _ in true }, used: { _ in 99 }) == nil)
    }

    @Test func aStandInAtItsLimitNeverLeadsBackToTheFullOwnPlan() {
        var ada = agent(.claude)
        ada.standIn = SessionManager.standIn(for: ada, on: Plan(provider: .codex, account: nil), until: nil)
        let plan = SessionManager.standInPlan(for: ada, extra: [.codex: ["team"]], ready: { _ in true }, used: { _ in 0 })
        #expect(plan == Plan(provider: .codex, account: "team"))
        let none = SessionManager.standInPlan(for: ada, extra: [:], ready: { _ in true }, used: { _ in 0 })
        #expect(none == nil)
    }

    // MARK: How the agent runs meanwhile

    @Test func sameProgramKeepsModelOtherTakesItsStandard() {
        let ada = agent(.claude)
        let same = SessionManager.standIn(for: ada, on: Plan(provider: .claude, account: "work"), until: nil)
        #expect(same.model == ada.model && same.effort == "high" && same.account == "work")
        let other = SessionManager.standIn(for: ada, on: Plan(provider: .codex, account: nil), until: nil)
        #expect(other.provider == .codex && other.model == Provider.codex.defaultModel() && other.model != ada.model)
    }

    @Test func runningUsesTheStandInAndKeepsTheOwnSettings() {
        var ada = agent(.claude)
        #expect(ada.running == ada)
        ada.standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "medium", account: "team", since: Date(), until: nil)
        let running = ada.running
        #expect(running.provider == .codex && running.model == "gpt-5.5" && running.account == "team" && running.standIn == nil)
        #expect(ada.provider == .claude && ada.model == "claude-opus-5-5")
        #expect(running.sessionSignature != ada.sessionSignature)
    }

    @Test func comingBackWaitsForTheResetAndFreeNumbers() {
        let now = Date()
        let withReset = Agent.StandIn(provider: .codex, model: "m", effort: "", account: nil, since: now.addingTimeInterval(-600),
                                      until: now.addingTimeInterval(60))
        typealias Usage = SessionManager.PlanUsage
        #expect(!SessionManager.ownPlanBack(withReset, usage: Usage(percent: 0), now: now))
        #expect(SessionManager.ownPlanBack(withReset, usage: Usage(percent: 10), now: now.addingTimeInterval(120)))
        // Past the reset, but numbers reported after the switch still say full.
        #expect(!SessionManager.ownPlanBack(withReset, usage: Usage(percent: 99, stamp: now), now: now.addingTimeInterval(120)))
        // Without a reset time: after five hours.
        let without = Agent.StandIn(provider: .codex, model: "m", effort: "", account: nil, since: now, until: nil)
        #expect(!SessionManager.ownPlanBack(without, usage: Usage(percent: 0), now: now.addingTimeInterval(3600)))
        #expect(SessionManager.ownPlanBack(without, usage: Usage(percent: 0), now: now.addingTimeInterval(5 * 3600 + 1)))
    }

    // MARK: Stored and edited

    @Test func editorKeepsTheStandInAndItSurvivesARestart() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("stand-in-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let file = home.appendingPathComponent("agents.json")
        let store = AgentStore(file: file)
        var ada = agent(.claude)
        store.save(ada)
        let standIn = Agent.StandIn(provider: .codex, model: "gpt-5.5", effort: "", account: nil, since: Date(timeIntervalSince1970: 1_800_000_000), until: nil)
        store.update(ada.id) { $0.standIn = standIn }
        // An editor that was open before the switch saves its older copy.
        ada.job = "Writing"
        store.save(ada)
        #expect(store.agent(ada.id)?.standIn == standIn && store.agent(ada.id)?.job == "Writing")
        store.flush()
        #expect(AgentStore(file: file).agent(ada.id)?.standIn == standIn)
    }

    @Test func fallbackSettingDefaultsToAsking() throws {
        var value = AppSettings()
        #expect(value.fallbackMode == .ask)
        value.fallback = "auto"
        #expect(value.fallbackMode == .auto)
        value.fallback = "nonsense"
        #expect(value.fallbackMode == .ask)
        value.fallback = "auto"
        let data = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(AppSettings.self, from: data).fallbackMode == .auto)
    }

    @Test func tasksSayWhatHappened() {
        let task = SessionManager.standInTask("Goal: report", from: "Claude", to: "ChatGPT")
        #expect(task.hasPrefix(SessionManager.compactMark) && task.contains("Claude reached its usage limit") && task.contains("ChatGPT"))
        let back = SessionManager.returnTask("Goal: report", to: "Claude")
        #expect(back.hasPrefix(SessionManager.compactMark) && back.contains("Claude is free again"))
    }
}
