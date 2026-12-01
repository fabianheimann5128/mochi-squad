import Foundation
import Testing
@testable import MochiSquad

/// 0.3.2: outdated Claude Code / Codex (versions, the requirement table, the client's own error line, the decision
/// and the update flow with a stand-in updater) and the move into the Applications folder (path classification and
/// the copy, in scratch folders). Nothing here runs a real updater, touches /Applications or the Trash.
@MainActor @Suite(.serialized) struct ClientUpdateTests {
    private let error = "API Error: 400 Claude Code 2.1.131 does not support this model; version 2.1.280 or newer is required. Run 'claude update', or update the Claude desktop app, then try again."

    @Test func versionsAreParsedAndCompared() {
        #expect(ClientVersion("2.1.131 (Claude Code)")?.description == "2.1.131")
        #expect(ClientVersion("codex-cli 0.98.0")?.description == "0.98.0")
        #expect(ClientVersion("1.2")?.description == "1.2.0")
        #expect(ClientVersion("no number") == nil)
        #expect(ClientVersion("2.1.131")! < ClientVersion("2.1.280")!)
        #expect(ClientVersion("2.10.0")! > ClientVersion("2.9.99")!)
        #expect(ClientVersion("2.1")! == ClientVersion("2.1.0")!)
    }

    @Test func theTableKnowsWhichModelsNeedANewerClaudeCode() {
        let needed = ClientVersion("2.1.280")
        #expect(ClientRequirements.minimum(.claude, model: ClaudeModels.standard) == needed)
        #expect(ClientRequirements.minimum(.claude, model: "claude-fable-5-2") == needed)
        #expect(ClientRequirements.minimum(.claude, model: "claude-fable-5-9") == needed)
        #expect(ClientRequirements.minimum(.claude, model: "opus") == needed)
        #expect(ClientRequirements.minimum(.claude, model: "claude-sonnet-5-5") == nil)
        #expect(ClientRequirements.minimum(.claude, model: "claude-opus-5-50") == nil)
        #expect(ClientRequirements.minimum(.codex, model: "claude-opus-5-5") == nil)
    }

    @Test(.language(.en)) func theClientsOwnErrorLineIsRead() throws {
        let found = try #require(ClientCheck.reported(in: error, provider: .claude))
        #expect(found == OutdatedClient(provider: .claude, installed: ClientVersion("2.1.131"), required: ClientVersion("2.1.280")))
        #expect(found.text == "Claude Code is out of date (2.1.131). This model needs at least 2.1.280.")
        // Wrapped by the terminal, also in the middle of a word.
        let wrapped = "⎿  API Error: 400 Claude Code 2.1.131 does not support this mo\ndel; version 2.1.280 or newer is req\nuired."
        #expect(ClientCheck.reported(in: wrapped, provider: .claude)?.required == ClientVersion("2.1.280"))
        // A future model and a different wording of the program's name still count; the version comes from the line.
        let codex = "Codex 0.98.0 does not support this model, version 0.120.0 or newer is required"
        #expect(ClientCheck.reported(in: codex, provider: .claude) == OutdatedClient(provider: .codex, installed: ClientVersion("0.98.0"), required: ClientVersion("0.120.0")))
        // The launcher's own words for a Codex without permission profiles.
        #expect(ClientCheck.reported(in: "Diese Codex-Version kennt keine Rechteprofile, die Lesesperren würden nicht greifen.", provider: .codex)?.provider == .codex)
        #expect(ClientCheck.reported(in: "The model answered: all good, version 3 is required for nothing.", provider: .claude) == nil)
    }

    @Test func theDecisionPrefersTheErrorAndDropsAnOutgrownOne() {
        let old = ClientVersion("2.1.131"), new = ClientVersion("2.1.300")
        // The error decides, even for a model the table does not know.
        #expect(ClientCheck.decide(provider: .claude, model: "claude-sonnet-9", installed: old, errorText: error)?.required == ClientVersion("2.1.280"))
        // After the update the old error no longer counts.
        #expect(ClientCheck.decide(provider: .claude, model: ClaudeModels.standard, installed: new, errorText: error) == nil)
        // Without an error the table decides, and only with a known version.
        #expect(ClientCheck.decide(provider: .claude, model: ClaudeModels.standard, installed: old, errorText: nil)?.installed == old)
        #expect(ClientCheck.decide(provider: .claude, model: ClaudeModels.standard, installed: nil, errorText: nil) == nil)
        #expect(ClientCheck.decide(provider: .claude, model: "claude-sonnet-5-5", installed: old, errorText: nil) == nil)
        // Settings and setup: the highest need among the agents' models.
        #expect(ClientCheck.needed(.claude, models: ["claude-sonnet-5-5", "claude-opus-5-5"], installed: old)?.required == ClientVersion("2.1.280"))
        #expect(ClientCheck.needed(.claude, models: ["claude-sonnet-5-5"], installed: old) == nil)
        #expect(ClientCheck.needed(.claude, models: ["claude-opus-5-5"], installed: new) == nil)
        // The fallback offers only models the installed version can run.
        let offered = ClientCheck.supported(.claude, installed: old)
        #expect(offered.contains("claude-sonnet-5-5") && !offered.contains("claude-opus-5-5") && !offered.contains("claude-fable-5-2"))
        #expect(ClientCheck.supported(.claude, installed: nil).contains("claude-opus-5-5"))
    }

    @Test func anUpdateRunsOnlyWhenAskedAndReportsTheNewVersion() async {
        let updater = ClientUpdater()
        var calls = 0
        updater.runner = { _, _ in
            calls += 1
            return .init(ok: true, before: "2.1.131", version: "2.1.290", output: "Updated", how: "self", instruction: "claude update")
        }
        #expect(calls == 0)
        #expect(await updater.update(.claude))
        #expect(calls == 1)
        #expect(updater.versions[.claude] == ClientVersion("2.1.290"))
        #expect(updater.phase(.claude) == .updated("2.1.290"))
        #expect(updater.outdated(.claude, model: ClaudeModels.standard, errorText: error) == nil)

        updater.runner = { _, _ in .init(ok: false, before: "2.1.131", version: "2.1.131", output: "EACCES", how: "self", instruction: "claude update") }
        updater.reset(.claude)
        #expect(await updater.update(.claude) == false)
        if case .failed(let report) = updater.phase(.claude) { #expect(report.output == "EACCES") } else { Issue.record("not failed") }

        // A route the app may not run itself ends as "by hand", never as updated.
        updater.runner = { _, _ in .init(ok: false, before: "0.98.0", version: "0.98.0", output: "", how: "app", instruction: "Update the ChatGPT app", manual: true) }
        #expect(await updater.update(.codex) == false)

        // Updated, but still below what the model needs: no "updated", the card offers "Check again".
        updater.runner = { _, _ in .init(ok: true, before: "2.1.131", version: "2.1.200", output: "", how: "self", instruction: "claude update") }
        updater.reset(.claude)
        #expect(await updater.update(.claude, required: ClientVersion("2.1.280")) == false)
        #expect(updater.phase(.claude) == .stillOld("2.1.200"))
    }

    /// Only the client's own note raises the card; an answer that explains such an error does not.
    @Test func anAnswerQuotingTheErrorRaisesNoCard() {
        let quoted = Bubble.make(from: [ChatLine(id: 1, role: "assistant", text: error, timestamp: "")])
        #expect(quoted.allSatisfy { !$0.synthetic })
        let own = Bubble.make(from: [ChatLine(id: 2, role: "assistant", text: error, timestamp: "", synthetic: true)])
        #expect(own.contains { $0.synthetic })
        // An error that names the other program is not about this agent's program.
        let codex = "Codex 0.98.0 does not support this model, version 0.120.0 or newer is required"
        #expect(ClientCheck.decide(provider: .claude, model: ClaudeModels.standard, installed: ClientVersion("2.1.300"), errorText: codex) == nil)
    }

    // MARK: Move to Applications

    @Test func launchPlacesAreToldApart() {
        let home = "/Users/me"
        func place(_ path: String, readOnly: Bool = false, image: Bool = false) -> LaunchPlace {
            LaunchPlace.classify(path, home: home, readOnlyVolume: readOnly, diskImage: image)
        }
        #expect(place("/Volumes/Mochi Squad/Mochi Squad.app", readOnly: true, image: true) == .diskImage)
        // A read-only volume that is not a confirmed disk image is never ejected.
        #expect(place("/Volumes/Mochi Squad/Mochi Squad.app", readOnly: true) == .readOnly)
        #expect(place("/Volumes/Stick/Mochi Squad.app", image: true) == .diskImage)
        #expect(place("/private/var/folders/xy/T/AppTranslocation/1A2B-3C/d/Mochi Squad.app", readOnly: true) == .translocated)
        #expect(place("/Users/me/Downloads/Mochi Squad.app") == .downloads)
        #expect(place("/Users/me/Downloads/new/Mochi Squad.app") == .downloads)
        #expect(place("/Applications/Mochi Squad.app") == .applications)
        #expect(place("/Users/me/Applications/Mochi Squad.app") == .applications)
        #expect(place("/Users/me/Projects/mochi/.build-test/Mochi Squad.app") == .elsewhere)
        #expect(place("/Users/me/../me/Downloads/Mochi Squad.app") == .downloads)
        #expect(place("/Users/me/Desktop/Mochi Squad.app") == .elsewhere)
        #expect(LaunchPlace.downloads.shouldMove && LaunchPlace.diskImage.shouldMove && LaunchPlace.translocated.shouldMove)
        #expect(!LaunchPlace.applications.shouldMove && !LaunchPlace.elsewhere.shouldMove)
        #expect(AppMover.volumeRoot("/Volumes/Mochi Squad/Mochi Squad.app") == "/Volumes/Mochi Squad")
        #expect(AppMover.volumeRoot("/Users/me/Downloads/Mochi Squad.app") == nil)
    }

    @Test func diskImagesAreReadFromHdiutil() throws {
        let info: [String: Any] = ["images": [["system-entities": [["content-hint": "GUID_partition_scheme"],
                                                                   ["mount-point": "/Volumes/Mochi Squad"]]]]]
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        #expect(AppMover.mountPoints(fromHdiutil: data) == ["/Volumes/Mochi Squad"])
        #expect(AppMover.mountPoints(fromHdiutil: Data("junk".utf8)).isEmpty)
    }

    @Test func theMoveReplacesAnOlderCopyThroughTheTrashAndLeavesDataAlone() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("move-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: root) }
        let source = root.appendingPathComponent("dmg/Mochi Squad.app/Contents", isDirectory: true)
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        try Data("new".utf8).write(to: source.appendingPathComponent("Info.plist"))
        let apps = root.appendingPathComponent("Applications", isDirectory: true)
        let old = apps.appendingPathComponent("Mochi Squad.app/Contents", isDirectory: true)
        try fm.createDirectory(at: old, withIntermediateDirectories: true)
        try Data("old".utf8).write(to: old.appendingPathComponent("Info.plist"))
        let data = root.appendingPathComponent("Application Support/Mochi Squad", isDirectory: true)
        try fm.createDirectory(at: data, withIntermediateDirectories: true)
        try Data("agents".utf8).write(to: data.appendingPathComponent("agents.json"))
        let bin = root.appendingPathComponent("Trash", isDirectory: true)
        try fm.createDirectory(at: bin, withIntermediateDirectories: true)
        let trash: (URL) throws -> URL? = { url in
            let place = bin.appendingPathComponent(url.lastPathComponent)
            try fm.moveItem(at: url, to: place)
            return place
        }

        let target = try AppMover.install(root.appendingPathComponent("dmg/Mochi Squad.app"), into: apps, name: "Mochi Squad.app", trash: trash)
        #expect(try String(contentsOf: target.appendingPathComponent("Contents/Info.plist"), encoding: .utf8) == "new")
        #expect(try String(contentsOf: bin.appendingPathComponent("Mochi Squad.app/Contents/Info.plist"), encoding: .utf8) == "old")
        #expect(try String(contentsOf: data.appendingPathComponent("agents.json"), encoding: .utf8) == "agents")
        #expect(try fm.contentsOfDirectory(atPath: apps.path) == ["Mochi Squad.app"])

        // When the old copy cannot go, it stays where it was and nothing half-done is left behind.
        try Data("v2".utf8).write(to: source.appendingPathComponent("Info.plist"))
        #expect(throws: (any Error).self) {
            try AppMover.install(root.appendingPathComponent("dmg/Mochi Squad.app"), into: apps, name: "Mochi Squad.app",
                                 trash: { _ in throw CocoaError(.fileWriteNoPermission) })
        }
        #expect(try String(contentsOf: target.appendingPathComponent("Contents/Info.plist"), encoding: .utf8) == "new")
        #expect(try fm.contentsOfDirectory(atPath: apps.path) == ["Mochi Squad.app"])
    }

    /// Only an older Mochi Squad of the same developer is replaced; a namesake or a newer copy stays.
    @Test func theMoveReplacesOnlyAnOlderMochiOfTheSameTeam() throws {
        let own = BundleIdentity(id: "dev.mochisquad.app", version: "0.3.3", team: "TEAMA")
        #expect(ReplaceDecision.decide(existing: nil, own: own) == .nothingThere)
        #expect(ReplaceDecision.decide(existing: BundleIdentity(id: "dev.mochisquad.app", version: "0.3.2", team: "TEAMA"), own: own) == .replace)
        #expect(ReplaceDecision.decide(existing: BundleIdentity(id: "dev.mochisquad.app", version: "0.3.10", team: "TEAMA"), own: own) == .newer("0.3.10"))
        #expect(ReplaceDecision.decide(existing: BundleIdentity(id: "dev.mochisquad.app", version: "0.3.2", team: "OTHER"), own: own) == .foreign)
        #expect(ReplaceDecision.decide(existing: BundleIdentity(id: "com.example.mochi", version: "1.0", team: "TEAMA"), own: own) == .foreign)
        #expect(ReplaceDecision.decide(existing: BundleIdentity(id: nil, version: nil, team: nil), own: own) == .foreign)

        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("move-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: root) }
        let source = root.appendingPathComponent("dmg/Mochi Squad.app/Contents", isDirectory: true)
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        try Data("new".utf8).write(to: source.appendingPathComponent("Info.plist"))
        let apps = root.appendingPathComponent("Applications", isDirectory: true)
        // A folder of the same name that is no app at all.
        let namesake = apps.appendingPathComponent("Mochi Squad.app/Contents", isDirectory: true)
        try fm.createDirectory(at: namesake, withIntermediateDirectories: true)
        try Data("mine".utf8).write(to: namesake.appendingPathComponent("notes.txt"))
        var trashed = 0
        #expect(throws: MoveRefusal.self) {
            try AppMover.install(root.appendingPathComponent("dmg/Mochi Squad.app"), into: apps, name: AppMover.targetName,
                                 check: AppMover.identityCheck(own: own), trash: { url in trashed += 1; return url })
        }
        #expect(trashed == 0)
        #expect(try String(contentsOf: namesake.appendingPathComponent("notes.txt"), encoding: .utf8) == "mine")
        #expect(try fm.contentsOfDirectory(atPath: apps.path) == ["Mochi Squad.app"])
    }
}
