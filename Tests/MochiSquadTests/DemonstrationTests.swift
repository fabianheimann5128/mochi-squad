import AppKit
import Foundation
import Testing
@testable import MochiSquad

/// "Show me once": what a recording keeps and never keeps, its limits, the message to the agent and the skill that
/// comes back, using a fixed recording of the invoice example (mail → rename → folder → amount in a table).
@MainActor @Suite struct DemonstrationTests {
    private func home() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-demo-test-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func picture(_ width: Int = 2400, _ height: Int = 1600) -> CGImage {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    // MARK: Never recorded

    @Test func secureFieldsAndPasswordAppsAreNeverRead() {
        #expect(DemoPrivacy.isSecureField(role: "AXTextField", subrole: "AXSecureTextField", label: "Kennung"))
        #expect(DemoPrivacy.isSecureField(role: "AXTextField", subrole: nil, label: "Passwort"))
        #expect(DemoPrivacy.isSecureField(role: "AXTextField", subrole: nil, label: "Enter your PIN"))
        #expect(DemoPrivacy.isSecureField(role: "AXTextField", subrole: nil, label: "Einmalcode (TAN)"))
        #expect(!DemoPrivacy.isSecureField(role: "AXTextField", subrole: nil, label: "Betrag"))
        for app in ["com.apple.keychainaccess", "com.apple.Passwords", "com.1password.1password", "com.bitwarden.desktop", "dev.mochisquad.app"] {
            #expect(DemoPrivacy.isPrivateApp(app), "\(app)")
        }
        #expect(!DemoPrivacy.isPrivateApp("com.apple.mail"))
    }

    @Test func secretsGoAndCardNumbersAreMasked() {
        #expect(DemoPrivacy.clean("password: hunter22") == nil)
        #expect(DemoPrivacy.clean("Mein Passwort ist Sommer2026") == nil)
        #expect(DemoPrivacy.clean("sk-ant-abcdefghijklmnopqrstuvwx") == nil)
        #expect(DemoPrivacy.clean("Authorization: Bearer abc.def.ghi123") == nil)
        #expect(DemoPrivacy.clean("ghp_abcdefghijklmnopqrstuvwxyz0123") == nil)
        #expect(DemoPrivacy.clean("eyJhbGciOiJIUzI1.eyJzdWIiOiIxMjM0.SflKxwRJSMeKKF2QT4") == nil)
        let card = DemoPrivacy.clean("Karte 4111 1111 1111 1111 belastet")
        #expect(card == "Karte •••• 1111 belastet")
        #expect(DemoPrivacy.clean("IBAN DE89 3704 0044 0532 0130 00")?.contains("0532") == false)
        // What the task is about stays.
        #expect(DemoPrivacy.clean("149,90") == "149,90")
        #expect(DemoPrivacy.clean("Rechnung 2026-11 Telekom.pdf") == "Rechnung 2026-11 Telekom.pdf")
        #expect(DemoPrivacy.clean("Kundennummer 1234567890123") == "Kundennummer 1234567890123") // not a card (Luhn)
        #expect(DemoPrivacy.clean(String(repeating: "Wort ", count: 100))?.count == 241)
        #expect(DemoPrivacy.cleanURL("https://user:pw@mail.example.com/inbox?session=abc#msg") == "https://mail.example.com/inbox")
        #expect(DemoPrivacy.cleanURL("file:///Users/x/secret.txt") == nil)
        #expect(DemoPrivacy.homePath(URL(fileURLWithPath: "/Users/someone/Documents/Rechnungen/a.pdf"), home: URL(fileURLWithPath: "/Users/someone"))
                == "~/Documents/Rechnungen/a.pdf")
    }

    @Test func aPrivateMomentLeavesOnlyAMarkAndSecretsInFieldsAreDropped() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try DemoSession(agent: UUID(), root: root)
        session.add(DemoEvent(time: 0, kind: .hidden, app: "1Password", window: "Bank", label: "Passwort", value: "geheim123"), image: picture())
        session.tick(1)
        session.add(DemoEvent(time: 0, kind: .field, app: "Safari", label: "Notiz", value: "api_key=abcdef1234567890"))
        #expect(session.log.hiddenMoments == 1)
        #expect(session.log.events[0] == DemoEvent(id: session.log.events[0].id, time: 0, kind: .hidden, app: ""))
        #expect(session.log.events[1].value == nil)
        #expect(session.log.shots.isEmpty)
        // Nothing of it on disk either.
        let saved = try String(contentsOf: session.folder.appendingPathComponent("log.json"), encoding: .utf8)
        #expect(!saved.contains("geheim123") && !saved.contains("abcdef1234567890") && !saved.contains("1Password"))
    }

    // MARK: Limits

    @Test func picturesAreSmallAndLimited() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try DemoSession(agent: UUID(), root: root)
        session.add(DemoEvent(time: 0, kind: .click, app: "Mail", label: "Rechnung"), image: picture())
        let first = try #require(session.log.shots.first)
        let image = try #require(NSImage(contentsOf: session.folder.appendingPathComponent(first))?.cgImage(forProposedRect: nil, context: nil, hints: nil))
        #expect(max(image.width, image.height) <= Int(DemoLimits.pixels))
        let permissions = try FileManager.default.attributesOfItem(atPath: session.folder.appendingPathComponent(first).path)[.posixPermissions] as? Int
        #expect(permissions == 0o600)
        // A burst of clicks gives one picture.
        session.add(DemoEvent(time: 0, kind: .click, app: "Mail", label: "Weiter"), image: picture(200, 200))
        #expect(session.log.shots.count == 1)
        // At most 150 pictures; then the recording says it is full.
        for index in 0..<200 where session.active {
            session.tick(DemoLimits.shotGap)
            session.add(DemoEvent(time: 0, kind: .click, app: "Mail", label: "Schritt \(index)"), image: picture(200, 200))
        }
        #expect(session.log.shots.count == DemoLimits.shots)
        if case .full = session.state {} else { Issue.record("not full: \(session.state)") }
        #expect(!session.add(DemoEvent(time: 0, kind: .click, app: "Mail", label: "danach")))
    }

    @Test func doneTakesAPictureOfTheResultEvenRightAfterAnother() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try DemoSession(agent: UUID(), root: root)
        session.add(DemoEvent(time: 0, kind: .click, app: "Numbers", label: "B14"), image: picture(400, 300))
        // Within the gap between two pictures: the result still gets its own.
        #expect(session.add(DemoEvent(time: 0, kind: .result, app: "Numbers"), image: picture(400, 300), force: true))
        #expect(session.log.shots.count == 2)
        #expect(DemoBrief.steps(session.log).contains("Pressed Done. This is how Numbers looked at the end (the result) — picture shot-002.jpg"))
        #expect(DemoRecorder.short(session.log.events[1]) == t("The result in Numbers", "Das Ergebnis in Numbers"))
    }

    @Test func fifteenMinutesAndPausesDoNotCount() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try DemoSession(agent: UUID(), root: root)
        session.tick(100)
        session.pause()
        session.tick(5000)
        #expect(session.log.duration == 100)
        #expect(!session.add(DemoEvent(time: 0, kind: .click, app: "Mail")))
        session.resume()
        session.tick(DemoLimits.duration)
        if case .full = session.state {} else { Issue.record("not full after 15 minutes") }
    }

    // MARK: Cancel and clean up

    @Test func cancellingLeavesNothingBehind() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try DemoSession(agent: UUID(), root: root)
        session.add(DemoEvent(time: 0, kind: .click, app: "Mail", label: "Rechnung"), image: picture())
        session.narrate("Das mache ich jeden Monat.")
        session.cancel()
        #expect(!FileManager.default.fileExists(atPath: session.folder.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).isEmpty)
    }

    @Test func handingOverCopiesIntoTheSquadAndClearingRemovesEverything() throws {
        let root = try home(), project = try home()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: project) }
        let session = try Self.invoice(root: root, image: picture())
        session.removeShot("shot-002.jpg")
        #expect(!FileManager.default.fileExists(atPath: session.folder.appendingPathComponent("shot-002.jpg").path))
        let staged = try DemoHandOff.stage(session, project: project, owner: "Alex", scratch: root.appendingPathComponent("staging"))
        #expect(staged.count == 1 + session.log.shots.count)
        #expect(staged.allSatisfy { $0.hasPrefix(Attachments.folder + "/") })
        #expect(staged.allSatisfy { Attachments.resolve($0, in: project).map { FileManager.default.fileExists(atPath: $0.path) } == true })
        let steps = try String(contentsOf: try #require(Attachments.resolve(staged[0], in: project)), encoding: .utf8)
        #expect(steps.contains("Rechnung November") && steps.contains("149,90"))
        // Kept: the copies in the squad go, the recording stays.
        DemoHandOff.clear(staged: staged, project: project, recording: session.folder, keep: true)
        #expect(staged.allSatisfy { Attachments.resolve($0, in: project).map { !FileManager.default.fileExists(atPath: $0.path) } == true })
        #expect(FileManager.default.fileExists(atPath: session.folder.path))
        // Not kept (the default): the raw pictures go too.
        DemoHandOff.clear(staged: [], project: project, recording: session.folder, keep: false)
        #expect(!FileManager.default.fileExists(atPath: session.folder.path))
    }

    // MARK: The fixed example and its skill

    /// The invoice example as a recording would note it.
    static func invoice(root: URL, image: CGImage) throws -> DemoSession {
        let session = try DemoSession(agent: UUID(), root: root)
        let steps: [(DemoEvent, Bool)] = [
            (DemoEvent(time: 0, kind: .app, app: "Mail", window: "Posteingang"), true),
            (DemoEvent(time: 0, kind: .click, app: "Mail", window: "Posteingang", role: "AXRow", label: "Telekom – Ihre Rechnung November"), true),
            (DemoEvent(time: 0, kind: .click, app: "Mail", window: "Ihre Rechnung November", role: "AXButton", label: "Rechnung November.pdf sichern"), true),
            (DemoEvent(time: 0, kind: .file, app: "Finder", path: "~/Downloads/Rechnung November.pdf"), false),
            (DemoEvent(time: 0, kind: .app, app: "Finder", window: "Downloads"), true),
            (DemoEvent(time: 0, kind: .field, app: "Finder", window: "Downloads", role: "AXTextField", label: "Name", value: "2026-11 Telekom 149,90.pdf"), true),
            (DemoEvent(time: 0, kind: .file, app: "Finder", path: "~/Documents/Rechnungen/2026-11 Telekom 149,90.pdf"), false),
            (DemoEvent(time: 0, kind: .app, app: "Numbers", window: "Ausgaben 2026"), true),
            (DemoEvent(time: 0, kind: .field, app: "Numbers", window: "Ausgaben 2026", role: "AXTextField", label: "B14", value: "149,90"), true),
        ]
        for (index, (event, shot)) in steps.enumerated() {
            session.tick(4)
            if index == 1 { session.narrate("Das mache ich jeden Monat, wenn die Telekom-Rechnung kommt.") }
            session.add(event, image: shot ? image : nil)
        }
        session.finish()
        return session
    }

    static let answer = """
    Immer wenn eine Rechnung der Telekom per Mail kommt:
    1. Die PDF aus der Mail sichern.
    2. Sie umbenennen in „Jahr-Monat Telekom Betrag.pdf“.
    3. In „Dokumente › Rechnungen“ legen.
    4. Den Betrag in „Ausgaben 2026“ in die nächste freie Zeile eintragen.

    Jedes Mal anders: der Monat und der Betrag.
    Eine Frage: Soll ich auch Rechnungen anderer Absender so ablegen?

    ```mochi-skill
    ---
    name: Telekom-Rechnung ablegen
    description: Die monatliche Telekom-Rechnung aus Mail in Dokumente/Rechnungen ablegen und den Betrag in die Ausgaben-Tabelle eintragen.
    ---
    ## Goal
    Jede Telekom-Rechnung liegt mit Monat und Betrag im Namen im Ordner, und der Betrag steht in der Tabelle.

    ## Trigger
    Eine neue Mail der Telekom mit einer Rechnung als PDF.

    ## Inputs that change each time
    - Monat (aus dem Rechnungsdatum)
    - Betrag (aus der PDF)

    ## Steps
    1. [alone] Die neueste Telekom-Mail mit PDF finden und die PDF sichern.
    2. [alone] Monat und Betrag aus der PDF lesen.
    3. [alone] In „JJJJ-MM Telekom <Betrag>.pdf“ umbenennen und nach ~/Dokumente/Rechnungen legen.
    4. [screen] Den Betrag in „Ausgaben 2026“ in Numbers in die nächste freie Zeile eintragen.
    5. [ask] Wenn der Betrag stark vom Vormonat abweicht, vorher fragen.

    ## Done when
    Die Datei liegt im Ordner und der Betrag steht in der Tabelle.

    ## When something looks different
    Nachfragen statt raten. Nie etwas bezahlen, abschicken oder löschen.
    ```
    """

    @Test func theMessageToTheAgentHoldsTheStepsAndAsksForTheSkill() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try Self.invoice(root: root, image: picture())
        #expect(session.log.steps == 9)
        let files = ["\(Attachments.folder)/demonstration-steps.txt"] + session.log.shots.map { "\(Attachments.folder)/\($0)" }
        let message = DemoBrief.message(session.log, owner: "Alex", files: files, language: .de)
        #expect(message.hasPrefix(RelayedMessage.appPrefix))
        #expect(message.contains("Alex just showed you a task once"))
        #expect(message.contains("Answer Alex in German"))
        #expect(message.contains("written in German") && message.contains("Telekom-Rechnung ablegen"))
        #expect(message.contains("```mochi-skill"))
        #expect(message.contains("Clicked the row \"Telekom – Ihre Rechnung November\" in Mail"))
        #expect(message.contains("Entered \"149,90\" into the text field \"B14\" in Numbers"))
        #expect(message.contains("A file appeared: ~/Documents/Rechnungen/2026-11 Telekom 149,90.pdf"))
        #expect(message.contains("\"Das mache ich jeden Monat, wenn die Telekom-Rechnung kommt.\""))
        #expect(message.contains("never pay, send, publish or delete without asking first"))
        #expect(message.contains(Attachments.marker))
        #expect(message.contains("picture shot-001.jpg"))
        // The app's cue: the chat shows the agent's answer, not this message.
        #expect(RelayedMessage.cueLabel(message, agent: "Mochi") != nil)
    }

    @Test func theAnswerBecomesASkillOfThatAgentAndTheChatShowsNoBlock() throws {
        let found = try #require(DemoBrief.skill(in: Self.answer))
        #expect(found.name == "Telekom-Rechnung ablegen")
        #expect(found.description.hasPrefix("Die monatliche Telekom-Rechnung"))
        let steps = DemoBrief.skillSteps(found.text)
        #expect(steps.count == 5)
        #expect(steps.map(\.mark) == ["alone", "alone", "alone", "screen", "ask"])
        #expect(steps[3].text == "Den Betrag in „Ausgaben 2026“ in Numbers in die nächste freie Zeile eintragen.")
        // The chat: the answer without the block.
        let shown = DemoBrief.withoutSkill(Self.answer)
        #expect(!shown.contains("```") && !shown.contains("name: Telekom") && shown.hasSuffix("so ablegen?"))
        let bubbles = Bubble.make(from: [ChatLine(id: 1, role: "assistant", text: Self.answer, timestamp: "2026-12-01T10:00:00Z")])
        #expect(!bubbles.contains { $0.kind == .code })
        // No skill in an answer without the block, nor in one whose block has no name.
        #expect(DemoBrief.skill(in: "Ich habe es verstanden.") == nil)
        #expect(DemoBrief.skill(in: "```mochi-skill\n---\ndescription: x\n---\n```") == nil)

        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SkillStore(index: root.appendingPathComponent("skills.json"), library: root.appendingPathComponent("library"),
                               mirror: root.appendingPathComponent("mirror"), hidden: root.appendingPathComponent("hidden.json"))
        let agent = UUID(), day = Date(timeIntervalSince1970: 1_796_000_000)
        let skill = try store.adoptDemonstrated(found.text, agent: agent, on: day)
        #expect(skill.name == "Telekom-Rechnung ablegen" && skill.demonstrated == day && skill.agents == [agent])
        #expect(SkillsView.origin(of: skill).contains(day.formatted(.dateTime.year().locale(L10n.language.locale))))
        // Corrected (the same "Show me"): the same skill is replaced, not doubled.
        let again = try store.adoptDemonstrated(found.text.replacingOccurrences(of: "Nachfragen statt raten.", with: "Erst fragen."), agent: agent, replacing: skill)
        #expect(again.id == skill.id && store.skills.count == 1 && store.text(of: again)?.contains("Erst fragen.") == true)
        // Another "Show me" whose skill happens to have the same name (another agent's): a skill of its own, never a take-over.
        let other = UUID()
        let second = try store.adoptDemonstrated(found.text, agent: other)
        #expect(second.id != skill.id && second.name == "Telekom-Rechnung ablegen (2)" && second.agents == [other] && store.skills.count == 2)
        #expect(store.skills.first { $0.id == skill.id }?.agents == [agent])
        let reread = SkillStore(index: root.appendingPathComponent("skills.json"), library: root.appendingPathComponent("library"),
                                mirror: root.appendingPathComponent("mirror"), hidden: root.appendingPathComponent("hidden.json"))
        #expect(reread.skills.first?.demonstrated != nil)
    }

    @Test func aSkillComesBackOnlyForTheAgentThatWasShownAndAfterTheHandOff() throws {
        let center = DemoCenter()
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SkillStore(index: root.appendingPathComponent("skills.json"), library: root.appendingPathComponent("library"),
                               mirror: root.appendingPathComponent("mirror"), hidden: root.appendingPathComponent("hidden.json"))
        // Nobody waits for a skill: an answer with a block changes nothing.
        center.consider(Self.answer, written: Date(), agent: UUID(), skills: store)
        #expect(store.skills.isEmpty && center.proposals.isEmpty)
    }

    // MARK: Trial run and routine

    @Test func theTrialRunsEndIsReadAndLeftOutOfTheChat() {
        #expect(DemoBrief.trial(in: "Alles erledigt: Datei liegt im Ordner.\nmochi-trial: done") == .passed)
        #expect(DemoBrief.trial(in: "Schritt 4 ging nicht.\n  Mochi-Trial: stuck: Numbers war nicht geöffnet") == .stuck("Numbers war nicht geöffnet"))
        #expect(DemoBrief.trial(in: "Ich fange jetzt an.") == nil)
        // The last word counts.
        #expect(DemoBrief.trial(in: "mochi-trial: stuck: erst\nnochmal versucht\nmochi-trial: done") == .passed)
        #expect(DemoBrief.withoutSkill("Fertig.\nmochi-trial: done") == "Fertig.")
        let request = DemoBrief.trialRequest(skill: "Telekom-Rechnung ablegen")
        #expect(request.contains("mochi-trial: done") && request.contains("Telekom-Rechnung ablegen"))
    }

    @Test func aRoutineComesOnlyAfterATrialThatWorkedAndLeavesScreenStepsToTheUser() throws {
        let found = try #require(DemoBrief.skill(in: Self.answer))
        let routine = DemoBrief.routine(skill: found.name, text: found.text)
        #expect(routine.task.contains("Telekom-Rechnung ablegen"))
        // Step 4 needs the screen: the routine does the rest and says what is left; the note says why.
        #expect(routine.task.contains("4") && (routine.task.contains("screen") || routine.task.contains("Bildschirm")))
        #expect(routine.note.contains("Eine neue Mail der Telekom") && (routine.note.contains("never") || routine.note.contains("nie")))
        #expect(DemoBrief.section("Done when", in: found.text) == "Die Datei liegt im Ordner und der Betrag steht in der Tabelle.")
        #expect(DemoBrief.section("Inputs that change each time", in: found.text) == "Monat (aus dem Rechnungsdatum) Betrag (aus der PDF)")
        // Without a screen step, no word about it.
        let calm = DemoBrief.routine(skill: "x", text: "---\nname: x\n---\n## Steps\n1. [alone] Datei verschieben.\n")
        #expect(!calm.task.contains("Bildschirm") && !calm.task.contains("screen"))

        let center = DemoCenter(), nav = Navigation()
        var agent = Agent(name: "Mochi", job: "", project: "/tmp/squad", isCoordinator: true)
        agent.avatar = "mochi:0.2.1.2:FFFFFF"
        center.proposals[agent.id] = .init(agent: agent.id, skill: Skill(id: "s", name: found.name, description: found.description), text: found.text)
        center.makeRoutine(agent, nav: nav)
        #expect(nav.routineDraft == nil)
        // The trial run's answer: stuck, then worked.
        center.proposals[agent.id]?.trialAsked = true
        center.proposals[agent.id]?.trialSent = Date()
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SkillStore(index: root.appendingPathComponent("skills.json"), library: root.appendingPathComponent("library"),
                               mirror: root.appendingPathComponent("mirror"), hidden: root.appendingPathComponent("hidden.json"))
        // An answer from before the trial run says nothing about it.
        center.consider("mochi-trial: done", written: Date().addingTimeInterval(-600), agent: agent.id, skills: store)
        #expect(center.proposals[agent.id]?.trial == nil)
        center.consider("Numbers fehlte.\nmochi-trial: stuck: Numbers war zu", written: Date(), agent: agent.id, skills: store)
        #expect(center.proposals[agent.id]?.trial == .stuck("Numbers war zu"))
        center.makeRoutine(agent, nav: nav)
        #expect(nav.routineDraft == nil)
        center.consider("Erledigt.\nmochi-trial: done", written: Date(), agent: agent.id, skills: store)
        #expect(center.proposals[agent.id]?.trial == .passed)
        center.makeRoutine(agent, nav: nav)
        #expect(nav.routineDraft?.agent == agent.id && nav.routineDraft?.task == routine.task && nav.routineDraft?.note == routine.note)
        #expect(store.skills.isEmpty)
    }

    @Test func aStepIsChangedOrTakenOutRightOnTheCardAndTheSkillCanBeRenamed() throws {
        let found = try #require(DemoBrief.skill(in: Self.answer))
        let changed = DemoBrief.replacingStep(3, with: "Den Betrag in die Zeile des Monats eintragen.", in: found.text)
        let steps = DemoBrief.skillSteps(changed)
        #expect(steps.count == 5 && steps[3].text == "Den Betrag in die Zeile des Monats eintragen." && steps[3].mark == "screen")
        let shorter = DemoBrief.replacingStep(1, with: nil, in: changed)
        #expect(DemoBrief.skillSteps(shorter).count == 4)
        #expect(shorter.contains("\n4. [ask]") && !shorter.contains("\n5. "))
        #expect(DemoBrief.replacingStep(9, with: "x", in: found.text) == found.text)

        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = SkillStore(index: root.appendingPathComponent("skills.json"), library: root.appendingPathComponent("library"),
                               mirror: root.appendingPathComponent("mirror"), hidden: root.appendingPathComponent("hidden.json"))
        let agent = UUID()
        let skill = try store.adoptDemonstrated(found.text, agent: agent)
        let center = DemoCenter()
        center.proposals[agent] = .init(agent: agent, skill: skill, text: found.text, trialAsked: true, trial: .passed)
        center.editStep(agent, index: 1, to: nil, skills: store)
        #expect(DemoBrief.skillSteps(store.text(of: skill) ?? "").count == 4)
        // The old trial run was the old way: it has to work again before a routine.
        #expect(center.proposals[agent]?.trial == nil)
        let renamed = try #require(store.rename(skill, to: "Rechnungen ablegen"))
        #expect(renamed.id == skill.id && renamed.name == "Rechnungen ablegen" && renamed.demonstrated != nil)
        #expect(store.text(of: renamed)?.contains("name: Rechnungen ablegen") == true)
        #expect(store.rename(skill, to: "  ") == nil)
    }

    // MARK: Narration and the chat cue

    @Test func eachSentenceKeepsTheMomentItWasSaid() {
        var track = DemoNarrationTrack()
        track.update("Das mache", at: 1)
        track.update("Das mache ich jeden Monat.", at: 2)
        track.update("Das mache ich jeden Monat. Dann umbenen", at: 5)
        // The recogniser replaces its latest guess.
        track.update("Das mache ich jeden Monat. Dann benenne ich sie um.", at: 6)
        let sentences = track.sentences()
        #expect(sentences.count == 2)
        #expect(sentences[0].time == 1 && sentences[0].text == "Das mache ich jeden Monat.")
        #expect(sentences[1].time == 5 && sentences[1].text == "Dann benenne ich sie um.")
    }

    @Test func aSentenceInTheChatStartsShowMe() {
        for text in ["Ich zeig dir das mal", "ich zeige dir wie", "Zeig ich dir!", "Watch me", "let me show you", "I'll show you", "Okay, ich zeig es dir"] {
            #expect(DemoCenter.isCue(text), "\(text)")
        }
        for text in ["Kannst du mir zeigen, wie das geht?", "Show me the invoices from November", "", "I'll show you the error", "Ich zeig dir mal das Log",
                     "Ich zeig dir das mal, aber erst musst du mir erklären, wie die Tabelle aufgebaut ist und welche Spalten wir brauchen"] {
            #expect(!DemoCenter.isCue(text), "\(text)")
        }
    }
}
