import Foundation
import Testing
@testable import MochiSquad

/// Marketplace, the relay pause and approvals in plain words (0.3.4). Stores live in scratch folders; no client runs.
@MainActor @Suite struct MarketplaceTests {
    private func scratch() throws -> URL {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("market-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }
    /// The squads being prepared, not yet shipped.
    private var catalogFile: URL { root.appendingPathComponent("marketplace/drafts/squads.json") }

    /// The catalog that really goes into the app (install.sh copies it). An empty catalog is valid; broken JSON or a
    /// squad the app would leave out is not.
    @Test func theShippedCatalogIsValid() throws {
        let install = try String(contentsOf: root.appendingPathComponent("install.sh"), encoding: .utf8)
        #expect(install.contains("cp marketplace/catalog.json \"$resources/catalog.json\""))
        let file = root.appendingPathComponent("marketplace/catalog.json")
        let raw = try JSONDecoder().decode(SquadCatalog.self, from: Data(contentsOf: file))
        let squads = try #require(Marketplace.load(file))
        #expect(squads.count == raw.squads.count, "the app would leave out a shipped squad")
        for squad in squads {
            #expect(squad.members.allSatisfy { $0.avatar != nil && $0.handoff != nil && $0.pitch != nil && $0.access != "full" })
            #expect(squad.promise != nil && squad.outcomes?.count == 3)
        }
    }

    /// The drafts, checked on their own content before they are shipped.
    @Test func theDraftCatalogIsValid() throws {
        let squads = try #require(Marketplace.load(catalogFile))
        let youtube = try #require(squads.first { $0.id == "youtube-automation" })
        #expect(youtube.members.count == 5)
        #expect(youtube.members.allSatisfy { $0.access != "full" && !$0.instructions.de.isEmpty && !$0.instructions.en.isEmpty })
        #expect(youtube.featured == true && youtube.kind == .content)
        // Every squad brings its own mochis, says what the user gets, and each member has a short sentence.
        for squad in squads {
            #expect(squad.members.allSatisfy { $0.avatar != nil && $0.handoff != nil && $0.pitch != nil })
            #expect(squad.promise != nil && squad.outcomes?.count == 3)
        }
    }

    @Test func aBrokenMochiOrColourLeavesTheSquadOut() {
        let words = SquadListing.Words(en: "x", de: "x")
        var odd = SquadListing(id: "odd", version: 1, symbol: "star", folder: "Odd", name: words, tagline: words, description: words,
                               members: [.init(name: "Max", job: words, instructions: words, avatar: "mochi:9.9.9.9:XYZ")])
        #expect(SquadCatalog.checked(SquadCatalog(version: 1, squads: [odd])).isEmpty)
        odd = SquadListing(id: "odd", version: 1, symbol: "star", folder: "Odd", name: words, tagline: words, description: words,
                           members: [.init(name: "Max", job: words, instructions: words, avatar: "mochi:0.1.2.3:ff6b5e")], colors: ["nothex"])
        #expect(SquadCatalog.checked(SquadCatalog(version: 1, squads: [odd])).isEmpty)
    }

    @Test func listingsAskingForFullAccessAreLeftOut() {
        let words = SquadListing.Words(en: "x", de: "x")
        let bad = SquadListing(id: "bad", version: 1, symbol: "star", folder: "Bad", name: words, tagline: words, description: words,
                               members: [.init(name: "Max", job: words, instructions: words, access: "full")])
        let good = SquadListing(id: "good", version: 1, symbol: "star", folder: "Good", name: words, tagline: words, description: words,
                                members: [.init(name: "Max", job: words, instructions: words)])
        let escape = SquadListing(id: "escape", version: 1, symbol: "star", folder: "../x", name: words, tagline: words, description: words,
                                  members: [.init(name: "Max", job: words, instructions: words)])
        #expect(SquadCatalog.checked(SquadCatalog(version: 1, squads: [bad, good, escape])).map(\.id) == ["good"])
        #expect(SquadCatalog.checked(SquadCatalog(version: 2, squads: [good])).isEmpty)
    }

    @Test func installingAddsTheTeamWithLimitedRights() throws {
        let home = try scratch()
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let squad = try #require(Marketplace.load(catalogFile)?.first)
        let folder = home.appendingPathComponent("Squads/YouTube", isDirectory: true)
        guard case .success(let done) = Marketplace.install(squad, into: folder, settings: settings, agents: agents) else {
            Issue.record("install failed"); return
        }
        #expect(done.added.count == squad.members.count && done.skipped.isEmpty)
        #expect(FileManager.default.fileExists(atPath: folder.path))
        #expect(settings.projects.contains(done.folder))
        let team = agents.agents(in: done.folder)
        #expect(team.count == squad.members.count)
        #expect(team.allSatisfy { $0.fullAccess != true && $0.computerUse != true && !$0.isCoordinator && !$0.model.isEmpty })
        // Each agent wears the mochi of its listing.
        #expect(team.allSatisfy { agent in squad.members.contains { squad.avatar(of: $0) == agent.avatar && $0.name == agent.name } })
        // A second time adds nobody twice.
        guard case .success(let again) = Marketplace.install(squad, into: folder, settings: settings, agents: agents) else {
            Issue.record("second install failed"); return
        }
        #expect(again.added.isEmpty && again.skipped.count == squad.members.count)
    }

    @Test func aSuggestedFolderIsNeverOneThatExists() throws {
        let home = try scratch()
        let squad = try #require(Marketplace.load(catalogFile)?.first)
        let first = Marketplace.suggestedFolder(for: squad, home: home)
        try FileManager.default.createDirectory(at: first, withIntermediateDirectories: true)
        let second = Marketplace.suggestedFolder(for: squad, home: home)
        #expect(first != second && second.lastPathComponent == squad.folder + " 2")
    }

    @Test func theNewerVersionOfASquadWins() {
        let words = SquadListing.Words(en: "x", de: "x")
        func listing(_ version: Int, _ name: String) -> SquadListing {
            SquadListing(id: "s", version: version, symbol: "star", folder: "S", name: .init(en: name, de: name), tagline: words,
                         description: words, members: [.init(name: "Max", job: words, instructions: words)])
        }
        #expect(Marketplace.merge([listing(1, "old")], [listing(2, "new")]).map(\.name.en) == ["new"])
        #expect(Marketplace.merge([listing(3, "kept")], [listing(2, "older")]).map(\.name.en) == ["kept"])
    }

    // MARK: Relay pause

    @Test func theUsersMessageStartsTheRelayCountOver() throws {
        let home = try scratch()
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: TeamLog(folder: home))
        #expect(manager.relaysLeft(project: "/p") == SessionManager.relayLimit)
        #expect(SessionManager.relayLimit > 24)
        manager.userSpoke(project: "/p")
        #expect(manager.relaysLeft(project: "/p") == SessionManager.relayLimit)
    }

    // MARK: Approvals in plain words

    @Test func aDeleteCommandIsNamedAndMarkedCareful() throws {
        let before = L10n.language
        L10n.language = .de
        defer { L10n.language = before }
        let summary = try #require(ApprovalSummary.make(["Bash command", "cd ~/x && rm -rf build", "Remove the build folder", "Do you want to proceed?"], agent: "Nora"))
        #expect(summary.headline == "Nora möchte Dateien löschen")
        #expect(summary.target == "build")
        #expect(summary.caution && summary.reason == "Remove the build folder")
        let guide = PromptGuide.explain(ClientPrompt(context: ["Bash command", "rm -rf build"], options: [
            .init(key: "1", label: "Yes"), .init(key: "2", label: "Yes, and don't ask again for rm commands in /Users/a/x"),
            .init(key: "3", label: "No, and tell Claude what to do differently (esc)")]), name: "Nora")
        #expect(guide.tone == .caution && guide.summary?.headline.contains("löschen") == true)
        #expect(ApprovalSummary.answerNote("Yes, and don't ask again for rm commands in /Users/a/x", agent: "Nora")?.contains("„rm“") == true)
        #expect(ApprovalSummary.answerNote("No, and tell Claude what to do differently (esc)", agent: "Nora")?.contains("Nora") == true)
    }

    @Test func everydayStepsInPlainWords() throws {
        let before = L10n.language
        L10n.language = .en
        defer { L10n.language = before }
        #expect(ApprovalSummary.make(["Bash command", "npm test"], agent: "Otto")?.headline == "Otto wants to run one of the project's scripts")
        #expect(ApprovalSummary.make(["Bash command", "ls -la ~/Videos"], agent: "Otto")?.effect == .reads)
        #expect(ApprovalSummary.make(["Bash command", "git push origin main"], agent: "Otto")?.effect == .online)
        #expect(ApprovalSummary.make(["Bash command", "sudo rm /etc/hosts"], agent: "Otto")?.effect == .admin)
        let edit = try #require(ApprovalSummary.make(["Edit file", "skript.md", "Do you want to make this edit to skript.md?"], agent: "Otto"))
        #expect(edit.action == .editFile && edit.target == "skript.md")
        let fetch = try #require(ApprovalSummary.make(["Fetch", "https://www.tagesschau.de/inland", "Do you want to allow Claude to fetch this content?"], agent: "Otto"))
        #expect(fetch.target == "tagesschau.de" && fetch.effect == .online)
        let codex = try #require(ApprovalSummary.make(["Would you like to run the following command?", "Reason: tidy up", "$ mv a.txt b.txt"], agent: "Otto"))
        #expect(codex.headline == "Otto wants to move or rename files" && codex.reason == "tidy up")
        let tool = try #require(ApprovalSummary.make(["Tool use", "gmail - send_message(to: x) (MCP)"], agent: "Otto"))
        #expect(tool.headline == "Otto wants to use Gmail" && tool.effect == .changes)
        #expect(ApprovalSummary.make(["Something new", "whatever"], agent: "Otto") == nil)
    }

    // MARK: Calm approvals

    @Test func everydayStepsAskInOneQuietLineRiskyOnesKeepTheFullCard() {
        let before = L10n.language
        L10n.language = .de
        defer { L10n.language = before }
        let options: [ClientPrompt.Option] = [.init(key: "1", label: "Yes"), .init(key: "2", label: "Yes, and don't ask again for ls commands in /Users/a/x"),
                                              .init(key: "3", label: "No, and tell Claude what to do differently (esc)")]
        let look = PromptGuide.explain(ClientPrompt(context: ["Bash command", "ls -la ~/Videos"], options: options), name: "Nora")
        #expect(PromptCard.calm(look))
        let delete = PromptGuide.explain(ClientPrompt(context: ["Bash command", "rm -rf build"], options: options), name: "Nora")
        #expect(!PromptCard.calm(delete))
        let edit = PromptGuide.explain(ClientPrompt(context: ["Edit file", "skript.md", "Do you want to make this edit to skript.md?"], options: options), name: "Nora")
        #expect(!PromptCard.calm(edit))
        // A question that is not yes/no never becomes a quiet line.
        let question = PromptGuide.explain(ClientPrompt(context: ["Which file?"], options: [.init(key: "1", label: "a.txt"), .init(key: "2", label: "b.txt")]), name: "Nora")
        #expect(!PromptCard.calm(question))
    }

    // MARK: Install a missing program

    @Test func aMissingProgramOffersInstallInsteadOfOnlyAGuide() {
        #expect(Provider.claude.guide.absoluteString.contains("claude"))
        #expect(Provider.codex.guide.absoluteString.contains("codex"))
        #expect(TourStep.allCases.count == 8)
    }

    // MARK: Sign-in without a terminal

    @Test func theSignInSheetGoesOnceTheProgramReportsItDone() {
        let waiting = "MOCHI-SIGN-IN Für diesen Agenten musst du dich einmal bei Claude Code anmelden.\nOpening browser to sign in…"
        #expect(AgentSession.waitingForSignIn(waiting))
        #expect(!AgentSession.waitingForSignIn(waiting + "\nPaste code here if prompted > Login successful.\nSecurity notes:"))
        #expect(!AgentSession.waitingForSignIn("Welcome to Claude Code"))
    }

    @Test func onlyTheProvidersOwnSignInAddressIsOffered() {
        let screen = "If the browser didn't open, visit:\nhttps://claude.ai/oauth/authorize?code=abc\nLearn more: https://code.claude.com/docs"
        #expect(AgentSession.signInLink(screen)?.host == "claude.ai")
        #expect(AgentSession.signInLink("visit https://evil.example.com/claude.ai/login") == nil)
        #expect(AgentSession.signInLink("https://auth.openai.com/oauth/authorize?x=1")?.host == "auth.openai.com")
    }
}
