import AppKit
import Foundation
import SwiftUI
import Testing
@testable import MochiSquad

/// Regression tests for the findings of the external audit (Astra), Mac side. Everything runs in scratch folders;
/// no client, no network, no real squad.
@MainActor @Suite struct AstraMacTests {
    private func scratch(_ name: String = "astra") throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(name + "-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    // MARK: B37 A replaced or rewritten file gets a new card

    @Test func aReplacedFileGetsANewCard() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let file = home.appendingPathComponent("order.txt")
        try Data("Fassung ALPHA – alte Bestellung".utf8).write(to: file)
        let first = FilePreviewList.Card(file)
        #expect(FilePreviewList.Card(file) == first)
        // Replaced atomically under the same name: another identity, another card.
        try Data("Fassung BETA – neuer Liefertermin".utf8).write(to: file, options: .atomic)
        let second = FilePreviewList.Card(file)
        #expect(second != first && second.file == first.file)
        // Written again in place (same file): the date or size changes, and so does the card.
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(" und mehr".utf8))
        try handle.close()
        #expect(FilePreviewList.Card(file) != second)
    }

    // MARK: B38 Conversation mode never sends after the whiteboard gave way

    @Test func aSentenceIsNotSentOnceTheConversationEnded() {
        #expect(ConversationPause.mayStillSend(cancelled: false, conversing: true))
        #expect(!ConversationPause.mayStillSend(cancelled: false, conversing: false))
        #expect(!ConversationPause.mayStillSend(cancelled: true, conversing: true))
    }

    // MARK: B44 Self-built copies do not look for updates

    private func bundle(_ info: [String: Any]) throws -> Bundle {
        let root = try scratch("bundle").appendingPathComponent("Test.app", isDirectory: true)
        let contents = root.appendingPathComponent("Contents", isDirectory: true)
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try data.write(to: contents.appendingPathComponent("Info.plist"))
        return try #require(Bundle(url: root))
    }

    @Test func onlyTheDownloadedAppLooksForUpdates() throws {
        let release: [String: Any] = ["CFBundleIdentifier": "dev.mochisquad.app", "SUPublicEDKey": "key"]
        #expect(Updates.official(try bundle(release)))
        // install.sh marks every copy signed without a Developer ID, as setup.sh builds it.
        #expect(!Updates.official(try bundle(release.merging(["MochiSelfBuilt": true]) { $1 })))
        #expect(!Updates.official(try bundle(["CFBundleIdentifier": "dev.mochisquad.test", "SUPublicEDKey": "key"])))
        #expect(!Updates.official(try bundle(["CFBundleIdentifier": "dev.mochisquad.app"])))
        let install = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("install.sh"), encoding: .utf8)
        #expect(install.contains("Add :MochiSelfBuilt bool true"))
    }

    // MARK: B45 The profile shows only the user's own documents

    @Test func aSquadNamedAboutMeKeepsItsDocumentsOutOfTheProfile() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let memory = home.appendingPathComponent("memory", isDirectory: true)
        let source = home.appendingPathComponent("plan.txt")
        try Data("Budget: 100".utf8).write(to: source)
        let squad = home.appendingPathComponent(MemoryStore.profileTitle, isDirectory: true).path
        try MemoryDocuments.add(source, memory: memory, project: squad)
        let own = home.appendingPathComponent("me.txt")
        try Data("I like tea".utf8).write(to: own)
        try MemoryDocuments.add(own, memory: memory, project: nil)
        // Both share the folder "About me"; the stored scope decides.
        #expect(MemoryDocuments.list(memory: memory, project: nil).map(\.source) == ["me.txt"])
        #expect(MemoryDocuments.list(memory: memory, project: squad).map(\.source) == ["plan.txt"])
    }

    // MARK: B46 Writing on the red button is readable

    private func contrast(_ a: Color, _ b: Color) throws -> Double {
        func luminance(_ color: Color) throws -> Double {
            let c = try #require(NSColor(color).usingColorSpace(.sRGB))
            func channel(_ v: CGFloat) -> Double { let v = Double(v); return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * channel(c.redComponent) + 0.7152 * channel(c.greenComponent) + 0.0722 * channel(c.blueComponent)
        }
        let (x, y) = (try luminance(a), try luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    @Test func buttonWritingMeetsTheContrastMinimum() throws {
        #expect(try contrast(Desk.onDanger, Desk.danger) >= 4.5)
        #expect(try contrast(Desk.onPrimary, Desk.primary) >= 4.5)
    }

    // MARK: B49, B87, B88 Service logos

    @Test func onlyPlainLogosPassAndAStoredOneIsCheckedAgain() throws {
        #expect(BrandIconFetcher.plain(Data(#"<svg role="img" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><title>AT&amp;T</title><path d="M0 0h24v24H0z"/></svg>"#.utf8)))
        for bad in [#"<svg viewBox="0 0 24 24"><style>path{fill:url(https://x/y)}</style><path d="M0 0"/></svg>"#,
                    #"<svg viewBox="0 0 24 24" onload="alert(1)"><path d="M0 0"/></svg>"#,
                    #"<svg viewBox="0 0 24 24"><path d="M0 0" fill="url(#a)"/></svg>"#,
                    #"<svg viewBox="0 0 24 24"><foreignObject/><path d="M0 0"/></svg>"#,
                    ##"<svg viewBox="0 0 24 24"><use xlink:href="#a"/><path d="M0 0"/></svg>"##,
                    #"<!DOCTYPE svg [<!ENTITY a "b">]><svg><path d="M0"/></svg>"#,
                    #"<svg viewBox="0 0 24 24"></svg>"#] {
            #expect(!BrandIconFetcher.plain(Data(bad.utf8)), "\(bad)")
        }
        #expect(!BrandIconFetcher.plain(Data((#"<svg><path d=""# + String(repeating: "0", count: 70_000) + #""/></svg>"#).utf8)))
        // A stored logo is checked before the image decoder sees it; a bad one is removed (and fetched again later).
        let folder = try scratch("brand")
        let before = BrandIconFetcher.folder
        BrandIconFetcher.folder = folder
        defer { BrandIconFetcher.folder = before; try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("astra-test-bad.svg")
        try Data(#"<svg viewBox="0 0 24 24"><script>x</script><path d="M0 0"/></svg>"#.utf8).write(to: file)
        #expect(BrandIcons.image(BrandIcons.Icon(slug: "astra-test-bad", title: "Bad", hex: "000000", aka: [])) == nil)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    private final class FakeNet: @unchecked Sendable {
        var online = false
        var asked = [String]()
        let lock = NSLock()
        func get(_ url: URL) -> Data? {
            lock.withLock {
                asked.append(url.lastPathComponent)
                guard online else { return nil }
                if url.lastPathComponent == "simple-icons.json" { return Data(#"[{"title":"Linear","slug":"linear","hex":"5E6AD2"}]"#.utf8) }
                return Data(#"<svg viewBox="0 0 24 24"><path d="M0 0h24v24H0z"/></svg>"#.utf8)
            }
        }
    }

    @Test func aLogoThatFailedOfflineIsAskedForAgainOnline() async throws {
        let folder = try scratch("brand")
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data(#"[{"title":"Linear","slug":"linear","hex":"5E6AD2"}]"#.utf8).write(to: folder.appendingPathComponent("simple-icons.json"))
        let net = FakeNet()
        let fetcher = BrandIconFetcher(cache: folder)
        fetcher.get = { url, _ in net.get(url) }
        fetcher.retryPause = 0
        #expect(await fetcher.icon(for: "linear") == nil)
        net.online = true
        #expect(await fetcher.icon(for: "linear")?.slug == "linear")
        #expect(net.asked.filter { $0 == "linear.svg" }.count == 2)
    }

    @Test func aStoredLogoStaysOfflineWhenTheListIsOld() async throws {
        let folder = try scratch("brand")
        defer { try? FileManager.default.removeItem(at: folder) }
        let list = folder.appendingPathComponent("simple-icons.json")
        try Data(#"[{"title":"Linear","slug":"linear","hex":"5E6AD2"}]"#.utf8).write(to: list)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-31 * 86_400)], ofItemAtPath: list.path)
        try Data(#"<svg viewBox="0 0 24 24"><path d="M0 0h24v24H0z"/></svg>"#.utf8).write(to: folder.appendingPathComponent("linear.svg"))
        let net = FakeNet()
        let fetcher = BrandIconFetcher(cache: folder)
        fetcher.get = { url, _ in net.get(url) }
        #expect(await fetcher.icon(for: "linear")?.slug == "linear")
        #expect(net.asked == ["simple-icons.json"])
    }

    // MARK: B34 Skill archives are checked before and while they unpack

    private func zip(_ folder: URL, to archive: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-c", "-k", "--keepParent", folder.path, archive.path]
        try process.run()
        process.waitUntilExit()
        #expect(process.terminationStatus == 0)
    }

    @Test func aSkillArchiveIsCheckedBeforeItUnpacks() async throws {
        let home = try scratch("skill-zip")
        defer { try? FileManager.default.removeItem(at: home) }
        let skill = home.appendingPathComponent("reviews", isDirectory: true)
        try FileManager.default.createDirectory(at: skill, withIntermediateDirectories: true)
        try Data("---\nname: reviews\ndescription: Answers reviews\n---\nBe kind.".utf8).write(to: skill.appendingPathComponent("SKILL.md"))
        let good = home.appendingPathComponent("good.zip")
        try zip(skill, to: good)
        try SkillStore.checkArchive(good)
        let store = SkillStore(index: home.appendingPathComponent("skills.json"), library: home.appendingPathComponent("lib", isDirectory: true),
                               mirror: home.appendingPathComponent("mirror", isDirectory: true), hidden: home.appendingPathComponent("hidden.json"))
        #expect(try await store.importing(from: good).name == "reviews")
        // 51 MB of zeros pack into a few KB: the archive's own list says it is too large, nothing is unpacked.
        let big = home.appendingPathComponent("big", isDirectory: true)
        try FileManager.default.createDirectory(at: big, withIntermediateDirectories: true)
        try Data("---\nname: big\ndescription: x\n---\n".utf8).write(to: big.appendingPathComponent("SKILL.md"))
        try Data(count: SkillStore.maxBytes + 1024 * 1024).write(to: big.appendingPathComponent("zeros.bin"))
        let bomb = home.appendingPathComponent("big.zip")
        try zip(big, to: bomb)
        #expect(throws: SkillStore.Failure.tooLarge) { try SkillStore.checkArchive(bomb) }
        await #expect(throws: SkillStore.Failure.tooLarge) { try await store.importing(from: bomb) }
        // More entries than a skill may have.
        let many = home.appendingPathComponent("many", isDirectory: true)
        try FileManager.default.createDirectory(at: many, withIntermediateDirectories: true)
        for index in 0...SkillStore.maxFiles { try Data().write(to: many.appendingPathComponent("f\(index)")) }
        let crowded = home.appendingPathComponent("many.zip")
        try zip(many, to: crowded)
        #expect(throws: SkillStore.Failure.tooLarge) { try SkillStore.checkArchive(crowded) }
        let junk = home.appendingPathComponent("junk.zip")
        try Data("not a zip".utf8).write(to: junk)
        #expect(throws: SkillStore.Failure.unreadable) { try SkillStore.checkArchive(junk) }
    }

    // MARK: B70 Each file keeps its own retry

    @Test func aSuccessfulWriteOfOneFileKeepsTheOtherFilesRetry() throws {
        let home = try scratch()
        defer { try? FileManager.default.removeItem(at: home) }
        let blocked = home.appendingPathComponent("blocked")
        try Data().write(to: blocked)  // a file where a folder should be: writing below it fails
        let hidden = blocked.appendingPathComponent("hidden.json")
        let index = home.appendingPathComponent("skills.json")
        let what = "astra-test-" + UUID().uuidString
        let pending = SaveGuard.pending
        SaveGuard.save(what, file: hidden) { try JSONFile.save(["/x"], to: hidden) }
        SaveGuard.save(what, file: index) { try JSONFile.save([String](), to: index) }
        #expect(SaveGuard.pending == pending + 1)
        try FileManager.default.removeItem(at: blocked)
        try FileManager.default.createDirectory(at: blocked, withIntermediateDirectories: true)
        SaveGuard.retry()
        #expect(JSONFile.load([String].self, from: hidden) == ["/x"])
    }

    // MARK: B73 The whole squad chat stays reachable

    @Test func earlierSquadLinesCanBeLoadedPageByPage() throws {
        let home = try scratch("team")
        defer { try? FileManager.default.removeItem(at: home) }
        let writer = TeamLog(folder: home)
        let project = "/tmp/astra-squad"
        for index in 1...2000 { writer.append(TeamLine(kind: .user, text: "line \(index)"), project: project) }
        let log = TeamLog(folder: home)
        log.open(project)
        #expect(log.lines.count == TeamLog.page && log.lines.first?.text == "line 1601" && log.hasEarlier)
        while log.hasEarlier { log.loadEarlier() }
        #expect(log.lines.count == 2000 && log.lines.first?.text == "line 1" && log.lines.last?.text == "line 2000")
        // Small pieces read backwards give the same lines.
        let file = try #require(try FileManager.default.contentsOfDirectory(at: home, includingPropertiesForKeys: nil).first { $0.pathExtension == "jsonl" })
        let (lines, more) = TeamLog.lastLines(of: file, count: 10, chunk: 64)
        #expect(lines.count == 10 && more)
    }

    // MARK: B75 The memory stays where it is when its documents cannot follow

    @Test func aFileNamedLikeTheDocumentsFolderStopsTheMove() throws {
        let home = try scratch("memory")
        defer { try? FileManager.default.removeItem(at: home) }
        let old = home.appendingPathComponent("old", isDirectory: true)
        let new = home.appendingPathComponent("new", isDirectory: true)
        try FileManager.default.createDirectory(at: new, withIntermediateDirectories: true)
        let store = MemoryStore(folder: old)
        _ = try store.remember("Likes tea", project: nil, author: "Test", source: MemorySource(user: true))
        let source = home.appendingPathComponent("guide.txt")
        try Data("Tone: calm".utf8).write(to: source)
        try MemoryDocuments.add(source, memory: old, project: nil)
        try Data("in the way".utf8).write(to: new.appendingPathComponent(MemoryDocuments.folderName))
        #expect(!MemoryDocuments.canMove(from: old, to: new))
        let result = store.move(to: new)
        #expect(!result.switched)
        #expect(store.folder.standardizedFileURL == old.standardizedFileURL)
        #expect(MemoryDocuments.list(memory: old, project: nil).count == 1)
        // Without the obstacle it moves, documents included.
        try FileManager.default.removeItem(at: new.appendingPathComponent(MemoryDocuments.folderName))
        #expect(store.move(to: new).switched)
        #expect(MemoryDocuments.list(memory: new, project: nil).count == 1)
    }

    // MARK: B76, B77 Plans at the limit and the sign-in card

    @Test func waitingAtTheLimitSaysWhyAndUntilWhen() {
        let text = SessionManager.waitNotice(agent: "Mira", plan: "Claude", resets: Date().addingTimeInterval(3600), confirmed: true)
        #expect(text.contains("Mira") && text.contains("Claude") && (text.contains("Wait") || text.contains("Warten")))
        let unsure = SessionManager.waitNotice(agent: "Mira", plan: "Claude", resets: nil, confirmed: false)
        #expect(unsure.contains("seems") || unsure.contains("scheint"))
    }

    @Test func aDeniedSignInKeepsTheCardOpen() {
        let start = "MOCHI-SIGN-IN For this agent you need to sign in once.\n"
        #expect(AgentSession.waitingForSignIn(start + "Opening browser …"))
        #expect(AgentSession.waitingForSignIn(start + "You are not signed in."))
        #expect(AgentSession.waitingForSignIn(start + "Login failed: you're not signed in"))
        #expect(!AgentSession.waitingForSignIn(start + "Successfully logged in"))
        #expect(!AgentSession.waitingForSignIn(start + "You are signed in."))
    }

    // MARK: B78 The setup tells a plan from an API key

    @Test func theSignInMethodIsNamed() throws {
        let json = #"{"installed":true,"loggedIn":true,"path":"/x","detail":"api_key","method":"api"}"#
        let entry = try JSONDecoder().decode(ClientStatus.Entry.self, from: Data(json.utf8))
        #expect(entry.method == "api")
        #expect(ClientRow.signedIn("api", plan: "Claude").contains("API"))
        #expect(ClientRow.signedIn("subscription", plan: "Claude").contains("Claude"))
        let broken = #"{"installed":false,"loggedIn":false,"path":"","detail":"","problem":"Could not check"}"#
        #expect(try JSONDecoder().decode(ClientStatus.Entry.self, from: Data(broken.utf8)).problem == "Could not check")
    }

    // MARK: B67 The setup looks less often when nothing changes

    @Test func theSetupBacksOffWhileNothingChanges() {
        #expect(Onboarding.nextPause(after: 5, changed: false) == 10)
        #expect(Onboarding.nextPause(after: 20, changed: false) == 30)
        #expect(Onboarding.nextPause(after: 30, changed: false) == 30)
        #expect(Onboarding.nextPause(after: 30, changed: true) == 5)
    }

    // MARK: B80 Fallback keys keep their face

    @Test func fallbackKeysKeepTheFaceTheyHadBeforeTheStudio() {
        // The looks these texts had with the kit before the studio grew (948047b).
        #expect(MochiLook(key: "anything").key == "mochi:3.13.0.4:FFC43D")
        #expect(MochiLook(key: "mochi:9.9.9.9:FFFFFF").key == "mochi:1.7.5.4:94A3B8")
        // Stored keys are read as they are.
        #expect(MochiLook(key: "mochi:5.21.0.9:FF7EB6").key == "mochi:5.21.0.9:FF7EB6")
    }

    // MARK: B90 Names: composed emoji work, and the reason is told

    @Test func composedEmojiAreNamesAndEveryRefusalSaysWhy() {
        #expect(AgentStore.issue("🧑🏽‍💻") == nil)
        #expect(AgentStore.issue("🏳️‍🌈") == nil)
        #expect(AgentStore.issue("Probe 🦊") == nil)
        #expect(AgentStore.issue(String(repeating: "a", count: 41)) == .tooLong)
        #expect(AgentStore.issue("Mira:") == .characters)
        #expect(AgentStore.issue("Mi\u{200D}ra") == .characters)
        #expect(AgentStore.issue("all") == .everyone)
        #expect(AgentWizard.nameText(.tooLong).contains("40"))
    }

    // MARK: B91 An empty squad says there is nobody yet

    @Test func anEmptySquadSaysNobodyGotTheMessage() throws {
        let home = try scratch("squad")
        defer { try? FileManager.default.removeItem(at: home) }
        let agents = AgentStore(file: home.appendingPathComponent("agents.json"))
        let settings = SettingsStore(file: home.appendingPathComponent("settings.json"), system: .en)
        let routines = RoutineStore(file: home.appendingPathComponent("routines.json"), runFile: home.appendingPathComponent("runs.jsonl"))
        let team = TeamLog(folder: home)
        let manager = SessionManager(agents: agents, settings: settings, routines: routines, team: team)
        let project = home.appendingPathComponent("Empty", isDirectory: true)
        team.open(project.path)
        manager.sendToTeam("Hallo", project: project)
        let notice = try #require(team.lines.last { $0.kind == .notice })
        // Said with Mochi, not with agents or a coordinator (wave 2 wording).
        #expect((notice.text.contains("Nobody got this message: your Mochi is not here yet")
                 || notice.text.contains("Diese Nachricht hat niemand bekommen: Dein Mochi ist noch nicht da")) && !notice.text.contains("@"))
    }

    // MARK: B39 Test helpers exist in every build configuration

    @Test func previewHelpersAreThereInEveryBuild() {
        let updates = Updates(arguments: ["-MochiDemoUpdate"], bundle: Bundle(for: SettingsStore.self))
        updates.showForPreview(.downloading(0.5))
        #expect(updates.phase == .downloading(0.5))
        _ = MarketplacePreview.page
    }
}
