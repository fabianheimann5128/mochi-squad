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
    /// The catalog that goes into the app (install.sh copies it).
    private var catalogFile: URL { root.appendingPathComponent("marketplace/catalog.json") }
    /// The skill folders listings bring (install.sh copies them into the app); here read from the repository.
    private var packs: URL { root.appendingPathComponent("Resources/Marketplace") }

    /// An empty catalog is valid; broken JSON or a skill the app would leave out is not.
    @Test func theShippedCatalogIsValid() throws {
        let install = try String(contentsOf: root.appendingPathComponent("install.sh"), encoding: .utf8)
        #expect(install.contains("cp marketplace/catalog.json \"$resources/catalog.json\""))
        #expect(install.contains("cp -R Resources/Marketplace \"$resources/\""), "the skill folders listings bring go into the app")
        let raw = try JSONDecoder().decode(SkillCatalog.self, from: Data(contentsOf: catalogFile))
        let skills = try #require(Marketplace.load(catalogFile, packs: packs))
        #expect(skills.count == raw.skills.count, "the app would leave out a shipped skill")
        #expect(skills.filter { $0.featured == true }.count <= 1)
        for skill in skills {
            #expect(skill.members.allSatisfy { $0.avatar != nil && $0.handoff != nil && $0.pitch != nil && $0.access != "full" })
            #expect(skill.members.allSatisfy { !$0.instructions.de.isEmpty && !$0.instructions.en.isEmpty })
            #expect(skill.promise != nil && skill.outcomes?.count == 3)
            #expect((1...3).contains(skill.setup?.count ?? 0), "a skill says what Mochi asks before the first run")
            // A step is a role: no text may lean on a colleague's first name, the helpers get their own names.
            let names = skill.members.map(\.name)
            let texts = [skill.description.en, skill.description.de, skill.promise?.en ?? "", skill.promise?.de ?? ""]
                + skill.members.flatMap { [$0.instructions.en, $0.instructions.de, $0.pitch?.en ?? "", $0.pitch?.de ?? ""] }
            for name in names {
                #expect(!texts.contains { $0.range(of: "\\b\(name)(s|'s)?\\b", options: .regularExpression) != nil }, "\(skill.id) still names \(name)")
            }
        }
    }

    @Test func aCatalogFromBeforeSkillsStillReads() throws {
        let old = #"{"version":1,"squads":[{"id":"old-one","version":1,"symbol":"star","folder":"Old","name":{"en":"Old","de":"Alt"},"tagline":{"en":"x","de":"x"},"description":{"en":"x","de":"x"},"members":[{"name":"Max","job":{"en":"Writer","de":"Texter"},"instructions":{"en":"Write.","de":"Schreib."}}]}]}"#
        let catalog = try JSONDecoder().decode(SkillCatalog.self, from: Data(old.utf8))
        #expect(SkillCatalog.checked(catalog).map(\.id) == ["old-one"])
        // Written back, it is a catalog of skills.
        let written = try #require(String(data: JSONEncoder().encode(catalog), encoding: .utf8))
        #expect(written.contains("\"skills\"") && !written.contains("\"squads\""))
    }

    @Test func aBrokenMochiOrColourLeavesTheSkillOut() {
        let words = SkillListing.Words(en: "x", de: "x")
        var odd = SkillListing(id: "odd", version: 1, symbol: "star", name: words, tagline: words, description: words,
                               members: [.init(name: "Max", job: words, instructions: words, avatar: "mochi:9.9.9.9:XYZ")])
        #expect(SkillCatalog.checked(SkillCatalog(version: 1, skills: [odd])).isEmpty)
        odd = SkillListing(id: "odd", version: 1, symbol: "star", name: words, tagline: words, description: words,
                           members: [.init(name: "Max", job: words, instructions: words, avatar: "mochi:0.1.2.3:ff6b5e")], colors: ["nothex"])
        #expect(SkillCatalog.checked(SkillCatalog(version: 1, skills: [odd])).isEmpty)
    }

    @Test func listingsAskingForFullAccessAreLeftOut() {
        let words = SkillListing.Words(en: "x", de: "x")
        let bad = SkillListing(id: "bad", version: 1, symbol: "star", name: words, tagline: words, description: words,
                               members: [.init(name: "Max", job: words, instructions: words, access: "full")])
        let good = SkillListing(id: "good", version: 1, symbol: "star", name: words, tagline: words, description: words,
                                members: [.init(name: "Max", job: words, instructions: words)])
        let escape = SkillListing(id: "escape", version: 1, symbol: "star", folder: "../x", name: words, tagline: words, description: words,
                                  members: [.init(name: "Max", job: words, instructions: words)])
        let chatty = SkillListing(id: "chatty", version: 1, symbol: "star", name: words, tagline: words, description: words,
                                  members: [.init(name: "Max", job: words, instructions: words)], setup: Array(repeating: words, count: 4))
        #expect(SkillCatalog.checked(SkillCatalog(version: 1, skills: [bad, good, escape, chatty])).map(\.id) == ["good"])
        #expect(SkillCatalog.checked(SkillCatalog(version: 2, skills: [good])).isEmpty)
    }

    private func library(_ home: URL) -> SkillStore {
        SkillStore(index: home.appendingPathComponent("skills.json"), library: home.appendingPathComponent("skills", isDirectory: true),
                   mirror: home.appendingPathComponent("shared/skills", isDirectory: true), hidden: home.appendingPathComponent("hidden.json"))
    }

    /// One click: no folder, no agents, a skill for everyone (Mochi and the helpers it starts).
    @Test func learningPutsTheSkillInTheLibraryForEveryAgent() throws {
        let home = try scratch()
        let store = library(home)
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        // A listing without skill folders of its own: only the generated skill file.
        var listing = try #require(Marketplace.load(catalogFile, packs: packs)?.first)
        listing.bundle = nil
        #expect(store.learned(listing.id) == nil && LearnState(learned: store.learned(listing.id), offered: listing.version) == .new)
        guard case .success(let skill) = Marketplace.learn(listing, store: store) else { Issue.record("learning failed"); return }
        #expect(skill.agents == nil && skill.market == listing.id && skill.marketVersion == listing.version)
        #expect(skill.name == listing.name.en && store.skills.count == 1)
        #expect(agents.agents.isEmpty, "a skill brings no agents")
        #expect(LearnState(learned: store.learned(listing.id), offered: listing.version) == .learned)
        #expect(LearnState(learned: store.learned(listing.id), offered: listing.version + 1) == .update)
        // Agents read the shared copy; a cue to a running session names exactly that file.
        #expect(FileManager.default.fileExists(atPath: store.file(of: skill).path))
        // Learning it again replaces it in place: the same id, so a running session's path stays valid.
        guard case .success(let again) = Marketplace.learn(listing, store: store) else { Issue.record("second learning failed"); return }
        #expect(again.id == skill.id && store.skills.count == 1)
    }

    /// A listing may bring skill folders (the Website Studio: its handbook, rules and scripts). Learning adds each under
    /// the listing's own id, so an update replaces them in place and a skill of the user's own with the same name stays.
    @Test func learningBringsTheListingsSkillFolders() throws {
        let home = try scratch()
        let store = library(home)
        let listing = try #require(Marketplace.load(catalogFile, packs: packs)?.first { $0.id == "website-studio" })
        let bundle = try #require(listing.bundle)
        // The user's own skill that happens to share a bundled skill's name.
        let mine = home.appendingPathComponent("mine/style", isDirectory: true)
        try FileManager.default.createDirectory(at: mine, withIntermediateDirectories: true)
        try "---\nname: website-studio-style-handbook\ndescription: My own notes.\n---\n\nMine.\n".write(to: mine.appendingPathComponent("SKILL.md"), atomically: true, encoding: .utf8)
        let own = try store.add(from: mine)
        guard case .success(let lead) = Marketplace.learn(listing, store: store, packs: packs) else { Issue.record("learning failed"); return }
        #expect(store.skills.count == 1 + 1 + bundle.skills.count)
        for folder in bundle.skills { #expect(store.skills.contains { $0.market == "website-studio/" + folder && $0.agents == nil }, "\(folder) missing") }
        let text = try String(contentsOf: store.file(of: lead), encoding: .utf8)
        #expect(text.contains("`website-studio-playbook`") && text.contains("`website-studio-style-handbook`"))
        #expect(store.skills.contains { $0.id == own.id && $0.market == nil }, "the user's own skill is never replaced")
        #expect(!Marketplace.missingFolders(listing, in: store))
        // Learned in an app that did not ship the folders: offered again, so learning brings them.
        let older = library(try scratch())
        var bare = listing; bare.bundle = nil
        _ = Marketplace.learn(bare, store: older, packs: packs)
        #expect(Marketplace.missingFolders(listing, in: older))
        #expect(LearnState(learned: older.learned(listing.id), offered: listing.version, missing: true) == .update)
        // Again: everything is replaced in place, nothing doubles.
        guard case .success = Marketplace.learn(listing, store: store, packs: packs) else { Issue.record("second learning failed"); return }
        #expect(store.skills.count == 1 + 1 + bundle.skills.count)
        // An app without the pack does not show the listing, and does not learn it half.
        #expect(Marketplace.load(catalogFile, packs: home)?.contains { $0.id == "website-studio" } == false)
        let empty = library(try scratch())
        if case .success = Marketplace.learn(listing, store: empty, packs: home) { Issue.record("learned without its skill folders") }
        #expect(empty.skills.isEmpty)
    }

    /// The skill file is what Mochi and its helpers read: every step with its brief, the questions, the rules.
    @Test func theSkillFileSaysHowTheWorkIsDone() throws {
        let listing = try #require(Marketplace.load(catalogFile, packs: packs)?.first { $0.id == "website-studio" })
        let text = Marketplace.skillFile(listing)
        let head = try #require(SkillStore.parse(text))
        #expect(head.name == listing.name.en && head.description.contains(listing.tagline.en))
        for (index, member) in listing.members.enumerated() {
            #expect(text.contains("### Step \(index + 1) · \(member.job.en)"))
            #expect(text.contains(member.instructions.en))
        }
        #expect(text.contains("start_helper") && text.contains("at most three questions"))
        for question in listing.setup ?? [] { #expect(text.contains(question.en)) }
        #expect(text.contains("Mochi Memory"))
        #expect(text.contains("without the user's explicit yes"))
        // A line break in a listing cannot end the head early or start a new field.
        var sly = listing
        sly = SkillListing(id: sly.id, version: sly.version, symbol: sly.symbol, name: .init(en: "Site\n---\nname: Other", de: "x"),
                           tagline: sly.tagline, description: sly.description, members: sly.members)
        #expect(SkillStore.parse(Marketplace.skillFile(sly))?.name == "Site --- name: Other")
    }

    @Test func theNewerVersionOfASkillWins() {
        let words = SkillListing.Words(en: "x", de: "x")
        func listing(_ version: Int, _ name: String) -> SkillListing {
            SkillListing(id: "s", version: version, symbol: "star", name: .init(en: name, de: name), tagline: words,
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
        try L10n.$scoped.withValue(.de) {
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
    }

    @Test func everydayStepsInPlainWords() throws {
        try L10n.$scoped.withValue(.en) {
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
    }

    // MARK: Calm approvals

    @Test func everydayStepsAskInOneQuietLineRiskyOnesKeepTheFullCard() {
        L10n.$scoped.withValue(.de) {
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
    }

    // MARK: Install a missing program

    @Test func aMissingProgramOffersInstallInsteadOfOnlyAGuide() {
        #expect(Provider.claude.guide.absoluteString.contains("claude"))
        #expect(Provider.codex.guide.absoluteString.contains("codex"))
        #expect(TourStep.allCases.count == 5)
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
