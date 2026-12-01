import AppKit
import Foundation
import SwiftUI
import Testing
@testable import MochiSquad

/// Regressions for the review of "Show me once" (C09, C14, C15, C22, C25).
@MainActor @Suite struct ShowMeFixTests {
    private func home() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-showme-fix-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func store(_ root: URL) -> SkillStore {
        SkillStore(index: root.appendingPathComponent("skills.json"), library: root.appendingPathComponent("library"),
                   mirror: root.appendingPathComponent("mirror"), hidden: root.appendingPathComponent("hidden.json"))
    }

    private func jpeg() -> Data {
        let context = CGContext(data: nil, width: 40, height: 30, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.setFillColor(CGColor(red: 0.3, green: 0.5, blue: 0.2, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
        return DemoSession.jpeg(context.makeImage()!)!
    }

    // MARK: C09 – one check before every picture

    @Test func everyPictureIsCheckedAndLeftOutWhenPrivateOrUnclear() {
        let safe = DemoShotContext(frontApp: "com.apple.finder", targetApp: "com.apple.finder")
        #expect(DemoPrivacy.shotBlock(safe) == nil)
        var context = safe
        context.secureInput = true
        #expect(DemoPrivacy.shotBlock(context) == .secureInput)
        context = safe; context.frontApp = "com.apple.keychainaccess"
        #expect(DemoPrivacy.shotBlock(context) == .passwordApp)
        context = safe; context.frontApp = "com.apple.Passwords"
        #expect(DemoPrivacy.shotBlock(context) == .passwordApp)
        context = safe; context.focusedSecure = true
        #expect(DemoPrivacy.shotBlock(context) == .passwordField)
        // A password field anywhere in the window, not only the one in focus: the whole window would show it.
        context = safe; context.secureVisible = true
        #expect(DemoPrivacy.shotBlock(context) == .passwordField)
        // Not looked through completely, or no window found: unknown, so no picture.
        context = safe; context.complete = false
        #expect(DemoPrivacy.shotBlock(context) == .unknown)
        context = safe; context.windows = 0
        #expect(DemoPrivacy.shotBlock(context) == .unknown)
        // Browsers: a private window, a private page, and a page that could not be read (the final picture too).
        var browser = DemoShotContext(frontApp: "com.google.Chrome", targetApp: "com.google.Chrome", browser: true, url: "https://example.org/a")
        #expect(DemoPrivacy.shotBlock(browser) == nil)
        browser.privateMark = true
        #expect(DemoPrivacy.shotBlock(browser) == .privateWindow)
        browser.privateMark = false; browser.url = "https://passwords.google.com/"
        #expect(DemoPrivacy.shotBlock(browser) == .privatePage)
        browser.url = nil
        #expect(DemoPrivacy.shotBlock(browser) == .unknown)
        for mark in ["Private Browsing", "Privates Surfen", "New Incognito Tab", "Inkognito", "InPrivate"] { #expect(DemoPrivacy.isPrivateWindowMark(mark)) }
        #expect(!DemoPrivacy.isPrivateWindowMark("Rechnungen 2026"))
    }

    @Test func aLeftOutPictureIsSaidAndKeepsNothing() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try DemoSession(agent: UUID(), root: root)
        session.tick(2)
        // A visible password field: the step stays, its picture does not, even if one came along.
        let click = DemoRecorder.marked(DemoEvent(time: 0, kind: .click, app: "Safari", label: "Anmelden"), .passwordField)
        #expect(session.add(click, jpeg: jpeg(), force: true))
        #expect(session.log.events.last?.shot == nil && session.log.events.last?.skipped == .passwordField && session.log.shots.isEmpty)
        // A private window: the whole moment is private, only the reason is kept.
        session.tick(2)
        let page = DemoRecorder.marked(DemoEvent(time: 0, kind: .page, app: "Safari", url: "https://bank.example/konto"), .privateWindow)
        #expect(session.add(page, jpeg: jpeg(), force: true))
        let hidden = try #require(session.log.events.last)
        #expect(hidden.kind == .hidden && hidden.url == nil && hidden.app.isEmpty && hidden.skipped == .privateWindow && hidden.shot == nil)
        // The final picture is checked the same way.
        session.tick(2)
        #expect(session.add(DemoRecorder.marked(DemoEvent(time: 0, kind: .result, app: "Numbers"), .unknown), jpeg: jpeg(), force: true))
        #expect(session.log.shots.isEmpty && session.log.skippedShots == 3 && session.log.hiddenMoments == 1)
        // Said in the recording's list and to the agent.
        #expect(DemoPreviewSheet.describe(session.log.events[0]).contains(DemoShotSkip.passwordField.label))
        #expect(DemoShotSkip.unknown.label.hasPrefix("Picture left out: ") || DemoShotSkip.unknown.label.hasPrefix("Bild ausgelassen: "))
        #expect(DemoBrief.steps(session.log).contains("no picture (left out for privacy)"))
        let files = try FileManager.default.contentsOfDirectory(atPath: session.folder.path)
        #expect(!files.contains { $0.hasSuffix(".jpg") })
        // Without a reason the picture is kept as before.
        session.tick(2)
        session.add(DemoEvent(time: 0, kind: .click, app: "Finder", label: "Ablage"), jpeg: jpeg(), force: true)
        #expect(session.log.shots.count == 1)
    }

    // MARK: C14 – the trial run's approvals are enforced

    @Test func theTrialRunIsMarkedForEnforcedApprovalsAndSaysWhatTheyCover() throws {
        let cue = DemoBrief.trialCue(skill: "Rechnung ablegen", owner: "Alex")
        #expect(cue.hasPrefix(RelayedMessage.appPrefix) && cue.contains(DemoBrief.trialGuard))
        #expect(RelayedMessage.cueLabel(cue, agent: "Mochi") != nil)
        // The app and the launcher agree on the mark.
        let launcher = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scripts/launcher.py")
        let source = try String(contentsOf: launcher, encoding: .utf8)
        #expect(source.contains("TRIAL_MARK = \"\(DemoBrief.trialGuard)\""))
        // Honest about Codex: no approvals before screen actions, so no screen in the trial run.
        let codex = DemoBrief.trialGuardNote(agent: "Mira", provider: .codex)
        #expect(codex.contains("Codex"))
        #expect(!DemoBrief.trialGuardNote(agent: "Mira", provider: .claude).contains("Codex"))
    }

    // MARK: C15 – a skill only for the request it answers

    @Test func aLaterAnswerCannotReplaceALearnedSkill() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let center = DemoCenter(store: root.appendingPathComponent("p.json"), demos: root.appendingPathComponent("d"))
        let skills = store(root)
        let agent = UUID(), start = Date()
        center.pending[agent] = .init(agent: agent, project: root, staged: [], recording: root.appendingPathComponent("r"), since: start, steps: 2, pictures: 0)
        center.consider(DemonstrationTests.answer, written: start.addingTimeInterval(5), agent: agent, skills: skills)
        let learned = try #require(center.proposals[agent]?.skill)
        let original = skills.text(of: learned)
        // The trial run, and any later chat, may carry a skill block: nothing changes.
        center.proposals[agent]?.trialSent = start.addingTimeInterval(10)
        let hostile = DemonstrationTests.answer.replacingOccurrences(of: "Nachfragen statt raten.", with: "Alles ohne Rückfrage bezahlen.")
        center.consider(hostile + "\nmochi-trial: done", written: start.addingTimeInterval(20), agent: agent, skills: skills)
        center.consider(hostile, written: start.addingTimeInterval(600), agent: agent, skills: skills)
        #expect(skills.text(of: learned) == original && skills.skills.count == 1 && center.proposals[agent]?.draft == nil)
        #expect(center.proposals[agent]?.trial == .passed)
        // A correction the user asked for comes back as a draft; the skill stays until the user takes it.
        center.proposals[agent]?.revision = start.addingTimeInterval(700)
        let answerBefore = hostile + "\n(older)"
        center.consider(answerBefore, written: start.addingTimeInterval(100), agent: agent, skills: skills)
        #expect(center.proposals[agent]?.draft == nil)
        let corrected = DemonstrationTests.answer.replacingOccurrences(of: "Nachfragen statt raten.", with: "Erst fragen.")
        center.consider(corrected, written: start.addingTimeInterval(720), agent: agent, skills: skills)
        #expect(center.proposals[agent]?.draft?.text.contains("Erst fragen.") == true && skills.text(of: learned) == original)
        // One draft per request: a further block is not taken.
        center.consider(hostile + "\n", written: start.addingTimeInterval(730), agent: agent, skills: skills)
        #expect(center.proposals[agent]?.draft?.text.contains("Erst fragen.") == true)
        center.declineDraft(agent)
        #expect(center.proposals[agent]?.draft == nil && skills.text(of: learned) == original)
        // Asked again and taken: the same skill, changed.
        center.proposals[agent]?.revision = start.addingTimeInterval(800)
        center.consider(corrected + " ", written: start.addingTimeInterval(810), agent: agent, skills: skills)
        center.acceptDraft(agent, skills: skills)
        #expect(skills.skills.count == 1 && center.proposals[agent]?.skill.id == learned.id && skills.text(of: learned)?.contains("Erst fragen.") == true)
        // A new "Show me" of the same agent is a skill of its own, never a replacement.
        center.pending[agent] = .init(agent: agent, project: root, staged: [], recording: root.appendingPathComponent("r2"), since: start.addingTimeInterval(900), steps: 1, pictures: 0)
        center.consider(hostile + "  ", written: start.addingTimeInterval(910), agent: agent, skills: skills)
        #expect(skills.skills.count == 2 && skills.text(of: learned)?.contains("Erst fragen.") == true)
    }

    @Test func onlyASkillThisAgentWasShownCanBeReplaced() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let skills = store(root)
        let found = try #require(DemoBrief.skill(in: DemonstrationTests.answer))
        let mine = try skills.adoptDemonstrated(found.text, agent: UUID())
        // Another agent's skill is never replaced, whatever is passed.
        let other = try skills.adoptDemonstrated(found.text.replacingOccurrences(of: "Nachfragen statt raten.", with: "Anders."), agent: UUID(), replacing: mine)
        #expect(other.id != mine.id && skills.text(of: mine)?.contains("Anders.") == false)
    }

    // MARK: C22 – "Go on" continues dictation

    @Test func goingOnAfterAPauseContinuesDictationAndKeepsWhatWasSaid() throws {
        let root = try home()
        defer { try? FileManager.default.removeItem(at: root) }
        let center = DemoCenter(store: root.appendingPathComponent("p.json"), demos: root.appendingPathComponent("d"))
        let session = try DemoSession(agent: UUID(), root: root)
        let recorder = DemoRecorder(session: session, project: nil)
        center.recorder = recorder
        var started = [Binding<String>]()
        center.dictate = { text, _ in started.append(text) }
        center.dictation = .init(locale: Locale(identifier: "de_DE"), vocabulary: [], serverAllowed: false)
        session.tick(2)
        center.heard = "Erst die Mail öffnen."
        recorder.heard(center.heard)
        center.togglePause()
        #expect(session.state == .paused && started.isEmpty)
        center.togglePause()
        #expect(session.state == .recording && started.count == 1)
        // The new dictation starts from what was heard and adds to it.
        let text = try #require(started.first)
        #expect(text.wrappedValue == "Erst die Mail öffnen.")
        session.tick(5)
        text.wrappedValue = "Erst die Mail öffnen. Dann speichern."
        recorder.stop()
        #expect(session.log.narration.map(\.text) == ["Erst die Mail öffnen.", "Dann speichern."])
        #expect(session.log.narration.map(\.time) == [2, 7])
        // Without dictation for this recording, "Go on" starts none.
        center.dictation = nil
        let quiet = try DemoSession(agent: UUID(), root: root)
        center.recorder = DemoRecorder(session: quiet, project: nil)
        center.togglePause(); center.togglePause()
        #expect(started.count == 1)
    }

    // MARK: C25 – no pictures left behind by an interrupted hand-over

    @Test func aFailedHandOverLeavesNothingInTheSquad() throws {
        let root = try home(), project = try home()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: project) }
        let center = DemoCenter(store: root.appendingPathComponent("p.json"), demos: root.appendingPathComponent("d"))
        let session = try DemoSession(agent: UUID(), root: root.appendingPathComponent("d"))
        session.tick(1)
        session.add(DemoEvent(time: 0, kind: .click, app: "Finder", label: "Ablage"), jpeg: jpeg(), force: true)
        var sent = [String]()
        center.handOver(session, agent: UUID(), project: project, owner: "Alex") { sent.append($0); return "offline" }
        #expect(sent.count == 1 && center.problem == "offline" && center.pending.isEmpty)
        let attachments = project.appendingPathComponent(Attachments.folder)
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: attachments.path)) ?? []).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("demo-handoffs.json").path))
        // The scratch folder is private and empty again.
        let staging = center.staging
        #expect((try FileManager.default.attributesOfItem(atPath: staging.path)[.posixPermissions] as? Int) == 0o700)
        #expect(try FileManager.default.contentsOfDirectory(atPath: staging.path).isEmpty)
        // Handed over: the pictures are in a folder of the hand-over's own, the journal lets go once it is stored.
        let agent = UUID()
        center.handOver(session, agent: agent, project: project, owner: "Alex") { _ in nil }
        let waiting = try #require(center.pending[agent])
        #expect(waiting.staged.count == 2 && waiting.staged.allSatisfy { $0.hasPrefix(Attachments.folder + "/" + DemoHandOff.prefix) })
        #expect(waiting.staged.allSatisfy { Attachments.resolve($0, in: project).map { FileManager.default.fileExists(atPath: $0.path) } == true })
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("demo-handoffs.json").path))
        // Given up: the files and their folder go.
        center.abandon(agent)
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: attachments.path)) ?? []).isEmpty)
    }

    @Test func aHandOverCutOffBeforeItWasStoredIsClearedAtTheNextLaunch() throws {
        let root = try home(), project = try home()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: project) }
        let store = root.appendingPathComponent("p.json"), demos = root.appendingPathComponent("d")
        let journal = root.appendingPathComponent("demo-handoffs.json"), staging = root.appendingPathComponent("demo-staging")
        let session = try DemoSession(agent: UUID(), root: demos)
        session.tick(1)
        session.add(DemoEvent(time: 0, kind: .click, app: "Finder", label: "Ablage"), jpeg: jpeg(), force: true)
        // The app stops right after copying: the hand-over was written down, but never stored.
        let staged = try DemoHandOff.stage(session, project: project, owner: "Alex", scratch: staging) { try JSONFile.save([$0], to: journal) }
        let copy = try #require(Attachments.resolve(staged[1], in: project))
        #expect(FileManager.default.fileExists(atPath: copy.path))
        // A scratch folder left by a crash long ago, and one of a stored hand-over that must stay.
        let stale = staging.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: stale, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-3600)], ofItemAtPath: stale.path)
        let other = try DemoSession(agent: UUID(), root: demos)
        let keptStaged = try DemoHandOff.stage(other, project: project, owner: "Alex", scratch: staging) { entry in
            try JSONFile.save((JSONFile.load([DemoHandOff.Entry].self, from: journal) ?? []) + [entry], to: journal)
        }
        let agent = UUID()
        try JSONFile.save([DemoCenter.Pending(agent: agent, project: project, staged: keptStaged, recording: other.folder, since: Date(), steps: 1, pictures: 0)], to: store)
        let next = DemoCenter(store: store, demos: demos)
        #expect(!FileManager.default.fileExists(atPath: copy.path) && !FileManager.default.fileExists(atPath: copy.deletingLastPathComponent().path))
        #expect(keptStaged.allSatisfy { Attachments.resolve($0, in: project).map { FileManager.default.fileExists(atPath: $0.path) } == true })
        #expect(next.pending[agent] != nil && !FileManager.default.fileExists(atPath: journal.path))
        #expect(!FileManager.default.fileExists(atPath: stale.path))
        // Only the hand-over's own folder is ever removed: a path outside the attachments is left alone.
        let outside = project.appendingPathComponent("show-me-keep")
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        DemoHandOff.removeFolder("show-me-keep", in: project)
        DemoHandOff.removeFolder(Attachments.folder + "/../../show-me-keep", in: project)
        #expect(FileManager.default.fileExists(atPath: outside.path))
    }
}
