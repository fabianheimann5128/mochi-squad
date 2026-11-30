import Foundation
import MochiLink
import Testing
@testable import MochiSquad

/// Settings the coordinator suggests (0.3.4): the app words the change, nothing changes before "Apply", a value that
/// changed meanwhile is not overwritten, and full access or computer use are never among them.
@MainActor @Suite struct SettingProposalTests {
    private func world() throws -> (SessionManager, SettingsStore, AgentStore, Agent, URL) {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-set-" + UUID().uuidString)
        let shop = home.appendingPathComponent("Shop", isDirectory: true)
        try FileManager.default.createDirectory(at: shop, withIntermediateDirectories: true)
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        _ = settings.addProject(shop)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        agents.save(Agent(name: "Mochi", job: "", project: shop.path, isCoordinator: true))
        var nora = Agent(name: "Nora", job: "Writer", project: shop.path)
        nora.access = .read
        agents.save(nora)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        return (SessionManager(agents: agents, settings: settings, routines: routines, team: TeamLog(folder: home)), settings, agents, nora, shop)
    }

    @Test func nothingChangesBeforeApplyAndThenExactlyThat() throws {
        let (manager, _, agents, nora, shop) = try world()
        let answer = manager.proposeSetting(["setting": "access", "value": "edit", "agent": "Nora", "reason": "She has to save drafts."], in: shop)
        #expect(answer["shown"] != nil)
        let proposal = try #require(manager.settingProposals.first)
        #expect(proposal.change.contains("Nora") && proposal.change.contains("→"))
        #expect(agents.agent(nora.id)?.access == .read)
        #expect(manager.applySetting(proposal.id))
        #expect(agents.agent(nora.id)?.access == .edit && manager.settingProposals.isEmpty)
        // A second "Apply" for the same card does nothing.
        #expect(!manager.applySetting(proposal.id))
    }

    @Test func aValueThatChangedMeanwhileIsNotOverwritten() throws {
        let (manager, settings, _, _, shop) = try world()
        _ = manager.proposeSetting(["setting": "stay_awake", "value": "on", "agent": "-", "reason": ""], in: shop)
        let proposal = try #require(manager.settingProposals.first)
        settings.value.alwaysAwake = true
        #expect(!manager.applySetting(proposal.id))
    }

    @Test func fullAccessComputerUseAndUnknownSettingsAreRefused() throws {
        let (manager, _, _, _, shop) = try world()
        #expect(manager.proposeSetting(["setting": "access", "value": "full", "agent": "Nora", "reason": ""], in: shop)["error"] != nil)
        #expect(manager.proposeSetting(["setting": "computer_use", "value": "on", "agent": "Nora", "reason": ""], in: shop)["error"] != nil)
        #expect(manager.proposeSetting(["setting": "model", "value": "made-up-model", "agent": "Nora", "reason": ""], in: shop)["error"] != nil)
        #expect(manager.proposeSetting(["setting": "access", "value": "edit", "agent": "Nobody", "reason": ""], in: shop)["error"] != nil)
        #expect(manager.proposeSetting(["setting": "language", "value": "fr", "agent": "-", "reason": ""], in: shop)["error"] != nil)
        #expect(manager.proposeSetting(["setting": "access", "value": "read", "agent": "Nora", "reason": ""], in: shop)["error"] != nil)
        #expect(manager.settingProposals.isEmpty)
    }

    @Test func onThePhoneRightsAreDecidedInTheAppOnly() throws {
        let (manager, _, _, _, shop) = try world()
        _ = manager.proposeSetting(["setting": "access", "value": "edit", "agent": "Nora", "reason": ""], in: shop)
        _ = manager.proposeSetting(["setting": "online_dictation", "value": "on", "agent": "-", "reason": ""], in: shop)
        let rights = try #require(manager.settingProposals.first { $0.key == .access }).approval(coordinator: "Mochi", avatar: "")
        let dictation = try #require(manager.settingProposals.first { $0.key == .onlineDictation }).approval(coordinator: "Mochi", avatar: "")
        #expect(rights.allowOption == nil && dictation.allowOption?.key == "apply")
        #expect(dictation.id.hasPrefix("setting-"))
    }
}
