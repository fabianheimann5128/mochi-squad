import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Watchers (0.3.4): a coordinator only proposes; "Start" makes a quiet routine of the squad's coordinator with the
/// watch rules; the same proposal is a Start/No question on the phone. No launchd job is installed in tests.
@MainActor @Suite struct WatcherTests {
    private func manager() throws -> (SessionManager, Agent, URL) {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-watch-" + UUID().uuidString)
        let shop = home.appendingPathComponent("Shop", isDirectory: true)
        try FileManager.default.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        _ = settings.addProject(shop)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let lead = Agent(name: "Mochi", job: "", project: shop.path, isCoordinator: true)
        agents.save(lead)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        return (SessionManager(agents: agents, settings: settings, routines: routines, team: TeamLog(folder: home)), lead, shop)
    }

    private let args = ["sentence": "Ich schaue alle 2 Stunden nach dem Preis und melde mich unter 200 €.",
                        "condition": "Der Preis der Lampe auf https://example.com/lampe liegt unter 200 €",
                        "task": "Öffne die Seite und lies den Preis.", "minutes": "120", "web": "yes"]

    @Test func aProposalIsCheckedAndKeptWithinBounds() throws {
        let (manager, lead, shop) = try manager()
        guard case .success(let proposal) = WatcherProposal.make(args, project: shop.path, coordinator: lead.id) else { Issue.record("refused"); return }
        #expect(proposal.minutes == 120 && proposal.web)
        var tooOften = args
        tooOften["minutes"] = "5"
        #expect((try? WatcherProposal.make(tooOften, project: shop.path, coordinator: lead.id).get()) == nil)
        var odd = args
        odd["minutes"] = "100"
        #expect((try? WatcherProposal.make(odd, project: shop.path, coordinator: lead.id).get())?.minutes == 120)
        var empty = args
        empty["condition"] = "  "
        #expect((try? WatcherProposal.make(empty, project: shop.path, coordinator: lead.id).get()) == nil)
        // Proposing never creates a routine.
        #expect(manager.proposeWatcher(args, in: shop, by: lead)["shown"] != nil)
        #expect(manager.routines.routines.isEmpty && manager.watcherProposals.count == 1)
        // The same condition again replaces the old card instead of adding a second one.
        _ = manager.proposeWatcher(args, in: shop, by: lead)
        #expect(manager.watcherProposals.count == 1)
    }

    @Test func startMakesAQuietWatcherOfTheCoordinator() throws {
        let (manager, lead, shop) = try manager()
        _ = manager.proposeWatcher(args, in: shop, by: lead)
        let proposal = try #require(manager.watcherProposals.first)
        #expect(manager.startWatcher(proposal.id, minutes: 60))
        let routine = try #require(manager.routines.routines.first)
        #expect(routine.watch?.interval == 60 && routine.watch?.night == true && routine.watch?.cooldown == 6)
        #expect(routine.quiet == true && routine.allowWeb && routine.active && routine.agentID == lead.id && routine.kind == .hours)
        #expect(routine.summary.contains("Watches") || routine.summary.contains("Beobachtet"))
        #expect(manager.watcherProposals.isEmpty)
        // A second "Start" for the same card does nothing.
        #expect(!manager.startWatcher(proposal.id))
        #expect(manager.routines.routines.count == 1)
    }

    @Test func noLeavesNothingBehind() throws {
        let (manager, lead, shop) = try manager()
        _ = manager.proposeWatcher(args, in: shop, by: lead)
        manager.declineWatcher(try #require(manager.watcherProposals.first).id)
        #expect(manager.watcherProposals.isEmpty && manager.routines.routines.isEmpty)
    }

    @Test func onThePhoneItIsAStartOrNoQuestionWithAHintWhenItChecksOften() throws {
        let (_, lead, shop) = try manager()
        var often = args
        often["minutes"] = "15"
        let proposal = try WatcherProposal.make(often, project: shop.path, coordinator: lead.id).get()
        let approval = proposal.approval(coordinator: "Mochi", avatar: "")
        #expect(approval.id == "watch-" + proposal.id)
        #expect(approval.allowOption?.key == "start" && approval.denyOption?.key == "no")
        #expect(approval.context.contains("Abo") || approval.context.contains("plan"))
        #expect(Routine.Watch(condition: "x", minutes: 15).checksPerDay == 60)
        #expect(!Routine.Watch(condition: "x", minutes: 120).heavy)
        #expect(Routine.Watch(condition: "x", minutes: 1).interval == Routine.Watch.minMinutes)
    }
}
