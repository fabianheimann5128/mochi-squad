import Foundation
import Testing
@testable import MochiSquad

/// The app "Job applications" after the launch audit (wave 1): Mochi cannot switch sending on by itself, a real daily
/// limit, the sending run knows every earlier application, a second sending never becomes a second entry, a
/// spreadsheet without an ID column is not doubled, and the app routines that only read mail run without the web.
@MainActor @Suite struct SendingPlanTests {
    private func home() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-plan-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private func world() throws -> (SessionManager, JobApplicationStore, URL) {
        let home = try home()
        let shop = home.appendingPathComponent("Shop", isDirectory: true)
        try FileManager.default.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        _ = settings.addProject(shop)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        agents.save(Agent(name: "Mochi", job: "", project: shop.path, isCoordinator: true))
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: TeamLog(folder: home))
        return (manager, JobApplicationStore(folder: home.appendingPathComponent("store", isDirectory: true)), shop)
    }

    // MARK: Daily limit

    @Test func theDailyLimitIsThirtyAndBoundsWhatADayShows() {
        let plan = SendingPlan()
        #expect(plan.limit == 30 && plan.perDay == 30)  // 17 hours every 20 minutes would be 51
        #expect(plan.summary.contains("30"))
        var old = SendingPlan()
        old.dailyLimit = 0  // as plans before the limit stored it
        old.clamp()
        #expect(old.dailyLimit == 30)
        var more = SendingPlan()
        more.dailyLimit = 500
        more.clamp()
        #expect(more.limit == 30)
        var few = SendingPlan()
        few.dailyLimit = 10
        #expect(few.perDay == 10)
        few.minutes = 120; few.from = 9; few.until = 11
        #expect(few.perDay == 1)  // fewer slots than the limit
    }

    @Test func aStoredPlanWithoutLimitLoadsWithThirty() throws {
        let folder = try home()
        var stored = SendingPlan()
        stored.dailyLimit = 0
        try JSONFile.save(stored, to: folder.appendingPathComponent("plan.json"))
        #expect(JobApplicationStore(folder: folder).plan.limit == 30)
    }

    @Test func theSendingRoutineStopsAtTheLimitAndKnowsEveryEarlierApplication() throws {
        let squad = try home()
        let agent = Agent(name: "Mochi", job: "", project: squad.path, isCoordinator: true)
        var plan = SendingPlan()
        plan.active = true
        plan.dailyLimit = 12
        let routine = AppState.sendingRoutine(Routine(agent: agent), plan: plan, squad: squad)
        #expect(routine.pace?.limit == 12 && routine.active)
        #expect(routine.task.contains(JobApplicationStore.appliedList(in: squad).path))
        #expect(routine.task.contains("sent_today") && routine.task.contains("Never apply to a company and role that is already in that list"))
    }

    // MARK: Mochi cannot switch sending on

    @Test func switchingOnByMochiWaitsForTheClickInTheApp() throws {
        let (manager, store, shop) = try world()
        let answer = manager.changeSendingPlan(["active": "yes", "minutes": "-", "from_hour": "-", "until_hour": "-", "days": "-", "daily_limit": "-"],
                                               project: shop.path, store: store)
        #expect(!store.plan.active)
        #expect((answer["waiting_for_user"] as? String)?.contains("click") == true)
        #expect((answer["waiting_for_user"] as? String)?.contains("cannot be confirmed from a messenger or the phone") == true)
        let proposal = try #require(manager.planProposal)
        #expect(proposal.project == shop.path && proposal.after.active)
        // Phone and messengers only ever see setting and watcher proposals; this one is not among them.
        #expect(manager.settingProposals.isEmpty && manager.watcherProposals.isEmpty)
        #expect(manager.confirmSendingPlan(proposal.id, store: store))
        #expect(store.plan.active && manager.planProposal == nil)
        #expect(!manager.confirmSendingPlan(proposal.id, store: store))
    }

    @Test func pausingAndChangesWhilePausedApplyAtOnce() throws {
        let (manager, store, shop) = try world()
        _ = manager.changeSendingPlan(["minutes": "45", "daily_limit": "10"], project: shop.path, store: store)
        #expect(store.plan.minutes == 45 && store.plan.limit == 10 && manager.planProposal == nil)
        var on = store.plan
        on.active = true
        store.setPlan(on)
        _ = manager.changeSendingPlan(["active": "yes"], project: shop.path, store: store)  // nothing more: nothing to confirm
        #expect(manager.planProposal == nil)
        _ = manager.changeSendingPlan(["active": "no"], project: shop.path, store: store)
        #expect(!store.plan.active)
    }

    @Test func sendingMoreWhileOnNeedsTheClickSendingLessDoesNot() throws {
        let (manager, store, shop) = try world()
        var on = SendingPlan()
        on.active = true
        on.dailyLimit = 10
        on.days = [1, 2, 3]
        store.setPlan(on)
        for more in [["daily_limit": "20"], ["minutes": "10"], ["from_hour": "4"], ["until_hour": "22"], ["days": "1,2,3,4"], ["days": "all"]] {
            let answer = manager.changeSendingPlan(more, project: shop.path, store: store)
            #expect(answer["waiting_for_user"] != nil, "\(more)")
            #expect(store.plan == on, "\(more)")
        }
        let less = manager.changeSendingPlan(["daily_limit": "5", "days": "1,2"], project: shop.path, store: store)
        #expect(less["plan"] != nil && store.plan.limit == 5 && store.plan.days == [1, 2])
    }

    @Test func aPlanThatChangedMeanwhileIsNotOverwritten() throws {
        let (manager, store, shop) = try world()
        _ = manager.changeSendingPlan(["active": "yes"], project: shop.path, store: store)
        let proposal = try #require(manager.planProposal)
        var changed = store.plan
        changed.minutes = 90
        store.setPlan(changed)
        #expect(!manager.confirmSendingPlan(proposal.id, store: store))
        #expect(!store.plan.active)
    }

    @Test func sendsMoreKnowsWhatMoreMeans() {
        var off = SendingPlan()
        var on = off
        on.active = true
        #expect(on.sendsMore(than: off))
        #expect(!off.sendsMore(than: on))
        off.dailyLimit = 50
        #expect(!off.sendsMore(than: SendingPlan()))  // off never sends more
        var later = on
        later.until = 23
        #expect(later.sendsMore(than: on))
        var fewer = on
        fewer.days = [1, 2]
        fewer.minutes = 60
        #expect(!fewer.sendsMore(than: on))
    }

    @Test func theConfirmationSaysWhatHappensInOneSentence() {
        let text = SendingPlanView.confirmation(mochi: "Mochi", perDay: 30, from: "anna@example.com")
        #expect(text.contains("30") && text.contains("anna@example.com"))
        #expect(text.filter { $0 == "." }.count <= 2)  // the address' dot and the end
    }

    // MARK: Earlier applications

    @Test func aSecondSendingToTheSameJobIsNoSecondEntry() throws {
        let (_, store, _) = try world()
        let first = Date(timeIntervalSince1970: 1_800_000_000)
        store.record(["company": "Müller GmbH", "role": "Data Analyst", "stage": "sent", "key": "m1"], now: first)
        // Within the hour: the same sending, told again.
        store.record(["company": "Müller GmbH", "role": "Data Analyst", "stage": "sent"], now: first.addingTimeInterval(600))
        #expect(store.items.count == 1 && store.items[0].events.count == 1)
        // Hours later: a second sending, kept as a warning on the same entry.
        store.record(["company": "MULLER gmbh", "role": "data analyst", "stage": "sent", "key": "m2"], now: first.addingTimeInterval(7200))
        #expect(store.items.count == 1)
        #expect(store.items[0].events.count == 2 && store.items[0].events.last?.stage == nil)
        // A reply without a key finds it too.
        store.record(["company": "Müller GmbH", "role": "Data Analyst", "stage": "rejected"], now: first.addingTimeInterval(9000))
        #expect(store.items.count == 1 && store.items[0].stage == .rejected)
        // Another role at the same company is another application.
        store.record(["company": "Müller GmbH", "role": "Data Engineer", "stage": "sent"], now: first.addingTimeInterval(9600))
        #expect(store.items.count == 2)
    }

    @Test func anUpdateWithoutStageIsNoSecondSending() throws {
        let (_, store, _) = try world()
        let first = Date(timeIntervalSince1970: 1_800_000_000)
        store.record(["company": "Acme", "role": "Designer", "stage": "sent"], now: first)
        // A day later the details of the same application, without key and stage: an update, not a warning.
        store.record(["company": "Acme", "role": "Designer", "stage": "-", "next_step": "Call on Monday"], now: first.addingTimeInterval(86_400))
        #expect(store.items.count == 1 && store.items[0].nextStep == "Call on Monday")
        #expect(store.items[0].events.allSatisfy { $0.stage != nil })
    }

    @Test func theAppliedListHoldsRejectionsTodayAndTheLimit() throws {
        let (_, store, shop) = try world()
        let now = Date()
        store.record(["company": "Acme", "role": "Designer", "stage": "rejected", "sent": "2026-01-05", "posting": "https://jobs.example/1"], now: now)
        store.record(["company": "Beta", "role": "Designer", "stage": "sent", "key": "b1"], now: now)
        store.record(["company": "Gamma", "role": "Designer", "stage": "draft"], now: now)
        store.writeAppliedList(projects: [shop], now: now)
        let data = try Data(contentsOf: JobApplicationStore.appliedList(in: shop))
        let list = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let rows = try #require(list["applications"] as? [[String: String]])
        #expect(Set(rows.map { $0["company"] ?? "" }) == ["Acme", "Beta"])
        #expect(rows.contains { $0["stage"] == "rejected" && $0["posting"] == "https://jobs.example/1" })
        #expect(list["sent_today"] as? Int == 1 && list["daily_limit"] as? Int == 30)
    }

    // MARK: Import without an ID column

    @Test func aRowWithoutIDMatchesTheSameCompanyAndRole() {
        let day = Date(timeIntervalSince1970: 1_800_000_000)
        var known = JobApplication(company: "Acme AG", role: "Product Owner")
        known.sent = day
        var row = JobApplication(company: "acme ag", role: "Product  Owner")
        row.sent = day.addingTimeInterval(3600)
        #expect(JobApplicationStore.match(row, in: [known]) == 0)
        row.sent = day.addingTimeInterval(5 * 86_400)
        #expect(JobApplicationStore.match(row, in: [known]) == nil)  // another day: another application
        row.sent = nil
        #expect(JobApplicationStore.match(row, in: [known]) == 0)
        #expect(JobApplicationStore.match(JobApplication(company: "Acme AG", role: "Designer"), in: [known]) == nil)
    }

    // MARK: App routines and the web

    @Test func routinesThatOnlyReadMailRunWithoutTheWeb() throws {
        let squad = try home()
        let agent = Agent(name: "Mochi", job: "", project: squad.path, isCoordinator: true)
        let replies = AppState.replyCheckRoutine(Routine(agent: agent), active: true, squad: squad)
        #expect(!replies.allowWeb)
        #expect(replies.pace?.minutes == 30)
        #expect(replies.task.contains("last 30 minutes") && !replies.task.contains("last hour"))
        let invoices = AppState.financeMailRoutine(Routine(agent: agent), active: true, incoming: squad.path)
        #expect(!invoices.allowWeb)
        #expect(invoices.task.contains("Never open links"))
    }
}
