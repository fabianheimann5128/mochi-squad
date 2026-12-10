import Foundation
import MochiLink
#if os(iOS)
import BackgroundTasks
#endif
import Security
import SwiftUI
import UserNotifications
#if os(iOS)
import UIKit
#endif

/// Everything the iPhone app knows: the pairing with one Mac, the conversation with its coordinator and the team.
/// The conversation is kept on the phone, so it is there at once when the app opens, also without a connection.
@MainActor final class PhoneStore: ObservableObject {
    static let shared = PhoneStore()

    @Published private(set) var pairing: Pairing? {
        // The widget waits for a paired Mac's first report instead of asking to connect one.
        didSet { Glance.shared.paired = pairing != nil }
    }
    @Published private(set) var macName = ""
    @Published private(set) var owner = ""
    @Published private(set) var lines = [ChatLine]()
    /// Where the user's own messages are: on their way, failed, delivered to the Mac, read by the coordinator.
    @Published private(set) var outbox = Outbox()

    /// Under the user's own messages, like in a messenger. Only what the Mac confirmed: "delivered" when it has the
    /// message (its receipt, or its history holds it), "read" when the coordinator took this very message up; a
    /// message without any word from the Mac for half an hour shows as failed, with "try again" and "discard".
    func receipt(for line: ChatLine) -> Outbox.State { outbox.state(of: line) }
    @Published private(set) var team: TeamSnapshot?
    /// Questions of the agents' programs that wait for an answer.
    @Published private(set) var approvals = [Approval]()
    /// True while the phone talks to the Mac directly in the same Wi-Fi.
    @Published private(set) var direct = false
    @Published private(set) var cloudAvailable = false
    /// What is wrong with iCloud on this iPhone right now (signed out, storage full), nil if nothing is known to be.
    @Published private(set) var cloudProblem: CloudProblem?
    /// The user refused Mochi the local network ("Don't Allow"): the Mac is never found in the same Wi-Fi, and only
    /// the iPhone's settings can change that. A new code would not help.
    @Published private(set) var localNetworkDenied = false
    /// The Mac said in its welcome whether it reads iCloud: false for a Mac app without iCloud (built from source, or a
    /// download up to 0.3.2), which the phone then reaches only in the same Wi-Fi. Nil: not known yet.
    @Published private(set) var macCloud: Bool?
    /// When this pairing was opened: a Mac that has not answered a while later may show another code by now.
    @Published private(set) var openedAt: Date?
    /// When the Mac was heard from last: the time it wrote its latest frame.
    @Published private(set) var heard: Date?
    /// Answers sent to the Mac whose question it has not closed yet, and when they were sent.
    @Published private(set) var answering = [String: Date]()
    /// The Mac removed this phone; shown once on the start screen.
    @Published var unpairedByMac = false
    /// The pages on top of the chat (Squad, settings); empty is the chat. `-MochiTab <1…3>` opens one at launch
    /// (1 and 2: the squad with its routines, 3: the settings), for the App Store screenshots.
    @Published var path: [Page] = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-MochiTab"), let tab = arguments.dropFirst(index + 1).first.flatMap({ Int($0) }) else { return [] }
        return tab == 3 ? [.settings] : tab >= 1 ? [.squad] : []
    }()
    enum Page: Hashable { case squad, settings }

    /// Text the chat's input field takes over once (a tap on an agent in the squad: "Mira: ").
    @Published var prefill: String?
    /// A waiting question the chat brings into view once (a tap on "waits for you" in the squad).
    @Published var focusApproval: String?

    /// To the chat, with the agent's name in the input field.
    func write(to agent: String) { prefill = "\(agent): "; path = [] }
    /// To the chat, at the agent's waiting question.
    func showQuestion(of agent: String) {
        focusApproval = approvals.last(where: { $0.agent == agent })?.id
        path = []
    }

    /// A message of the user that waits for the Mac longer than it should, while the Mac gives no sign of life.
    func macSilent(now: Date = Date()) -> Bool {
        guard !demo, !direct else { return false }
        let mine = lines.filter { $0.kind == .user }
        // A Mac reached only in the same Wi-Fi, away from it: recent messages go out by themselves once back there.
        if macCloud == false, mine.contains(where: { line in
            if case .failed = outbox.state(of: line) { return now.timeIntervalSince(line.time) < Outbox.resendWindow }
            return false
        }) { return true }
        // Otherwise: a message waits longer than it should, and the Mac has given no sign of life for a minute.
        let waiting = mine.contains { line in
            if case .sending = outbox.state(of: line) { return now.timeIntervalSince(line.time) > 15 }
            return false
        }
        return waiting && (heard.map { now.timeIntervalSince($0) > 60 } ?? true)
    }

    /// A look around without a Mac (for people who just installed the app, and for App Review).
    @Published private(set) var demo = false {
        didSet { Glance.shared.demo = demo }
    }
    /// A code of another Mac that was scanned or opened while this phone is paired: nothing changes until the user
    /// confirms the switch (a link opened by mistake must not wipe the conversation or the messages on their way).
    @Published private(set) var candidate: Pairing?
    /// The conversation could not be written on this iPhone (storage full, not unlocked yet): it is kept in memory and
    /// tried again; the chat says so.
    @Published private(set) var storageFailing = false
    /// Routines started or saved from this phone and what the Mac said about each (by the request's id).
    @Published private(set) var operations = [UUID: Operation]()
    /// Photos, scans and files: what waits in the composer, and files fetched from the Mac.
    let files = PhoneFiles()
    /// The names of the files each own message took along, so its bubble names them also once the Mac's history has
    /// replaced the line (finding B30).
    @Published private(set) var sentFiles = [UUID: [String]]()
    /// Files asked for from the Mac, by the request's id, so a "not sent" answer can stop the progress.
    private var fetches = [UUID: (line: UUID, name: String)]()
    /// The latest start request for each routine, so its button can show what became of it.
    @Published private(set) var routineRuns = [String: UUID]()
    /// When the Mac settled a request (started it or turned it down): a later team report without the run ends it.
    private var settledAt = [UUID: Date]()
    enum Operation: Equatable {
        /// On its way: written to the Mac, no word from it yet.
        case sent
        /// The Mac has it.
        case accepted
        /// The Mac started (or saved) it.
        case done
        /// The Mac has it but did not run it (already running, failed, another squad by now).
        case failed
    }
    #if DEBUG
    /// Measurements for the speed test (`-MochiBench`), shown to the UI test in "bench-state".
    struct Bench { var restore: TimeInterval = 0; var ready: TimeInterval = 0; var root: TimeInterval?; var render: TimeInterval?; var burst: TimeInterval?; var saved: Int?; var drawn: Int?; var on = false }
    @Published private(set) var bench = Bench()
    /// When the app's process started its Swift code (close to the cold start).
    static let started = Date()
    /// Points on the way to the first chat, for the speed test.
    nonisolated(unsafe) static var marks = [String]()
    nonisolated static func mark(_ name: String) {
        marks.append(name + "=" + String(format: "%.0f", Date().timeIntervalSince(MainActor.assumeIsolated { started }) * 1000))
    }
    /// UI tests only (`-MochiFixture`): a made-up Mac in memory; what would go to it is noted here instead.
    @Published private(set) var fixtureSent = [String]()
    private(set) var fixture = false
    #if DEBUG
    /// The fixture's code, and whether a late answer for another phone key changed nothing (UI tests, finding B23).
    var fixtureCode: Pairing?
    var fixtureRekeyIgnored = false
    #endif
    private var fixtureQueue = [String]()
    private var fixtureOnSheet: String?
    #endif

    /// The Mac remembers every message of this phone (newer Macs say so in their welcome): sending one again is safe.
    private var macInbox = false
    /// The Mac's time of the newest history, team and question list shown: a late frame does not turn them back.
    private var freshness = Freshness()
    /// The Mac sent its list of questions since the app started.
    private var approvalsKnown = false
    /// The contact time last written to disk, so not every frame writes the file.
    private var savedHeard: Date?
    /// Questions a notification was shown for, so each is announced once.
    private var announced = Set(UserDefaults.standard.stringArray(forKey: "announcedApprovals") ?? [])
    private var delivering = Set<UUID>()
    private var link: LinkChannel?
    /// In front and in use. A launch in the background (a silent push from iCloud) starts inactive, so its news shows
    /// as notifications.
    private var active = true
    /// Looks in iCloud every few seconds while the app is in front and no direct connection is up.
    private var poller: Task<Void, Never>?
    static let pollEvery: TimeInterval = 4
    /// The last hello that went through iCloud: the Mac answers it with its whole state, so not on every return to the app.
    private var cloudHello: Date?
    static let cloudHelloEvery: TimeInterval = 5 * 60
    /// The conversation is written in the background, the latest state wins; a failed write keeps its state.
    private let writer = LatestWriter(label: "mochi.phone.conversation", options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    private static let secretKey = "pairing"
    private static let tokenKey = "cloudChangeToken"

    init() {
        #if DEBUG
        Self.mark("init")
        let restoring = Date()
        if ProcessInfo.processInfo.arguments.contains("-MochiBench") { Self.writeBenchConversation(to: Self.file) }
        #endif
        // The pairing first: the conversation, the queue and the widget are taken only if they belong to it.
        let stored = Self.loadPairing()
        let restored = restore(for: stored)
        // The files belong to the pairing too: those of another one (or of none) go (finding B15); of this one, only
        // what messages still on their way need stays (finding B54).
        if !restored { files.reset() }
        files.bind(to: stored?.identity)
        if stored != nil { files.keepOnly(outbox.needingFiles) }
        #if DEBUG
        bench.restore = Date().timeIntervalSince(restoring)
        Self.mark("restored")
        #endif
        // The widget keeps what it showed (the questions waiting, the last contact) until the Mac reports anew, if it
        // showed this pairing; otherwise it starts empty. Done right after the first screen, not before it: the
        // widget's files and timelines are no reason to keep the app from appearing (finding B32).
        // What the store knows by then (also a demo or fixture started below) is what the widget gets.
        DispatchQueue.main.async { [self] in
            if restored { Glance.shared.restore() } else { Glance.shared.reset() }
            Glance.shared.update(team: team, approvals: approvalsKnown || demo ? approvals : nil)
            // The widget learns the last real contact, not the app's start.
            if let heard { Glance.shared.contact(at: heard) }
        }
        writer.onFailing = { failing in
            Task { @MainActor in PhoneStore.shared.storageFailing = failing }
        }
        #if os(iOS)
        active = UIApplication.shared.applicationState != .background
        let center = NotificationCenter.default
        center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { PhoneStore.shared.wake() }
        }
        center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { PhoneStore.shared.sleep() }
        }
        #endif
        // For the App Store screenshots and the UI tests: `-MochiDemo` opens the demo, even on a paired phone,
        // so a test can never tap a real approval.
        if ProcessInfo.processInfo.arguments.contains("-MochiDemo") { startDemo() }
        else if startFixtureIfAsked() {}
        else if benchIfAsked() {}
        else if let pairing = stored {
            open(pairing)
            // Already in front (the store was made late): start now; otherwise becoming active does it.
            #if os(iOS)
            if UIApplication.shared.applicationState == .active { wake() }
            #endif
        }
        #if DEBUG
        bench.ready = Date().timeIntervalSince(Self.started)
        #endif
    }

    var paired: Bool { pairing != nil }
    var coordinator: String { team?.coordinator ?? "Mochi" }
    var coordinatorAvatar: String { team?.members.first(where: \.coordinator)?.avatar ?? MochiLook.coordinator.key }
    var coordinatorWorking: Bool { team?.members.first(where: \.coordinator)?.working == true }
    /// The coordinator's latest steps while it works (empty from Macs that do not send them).
    var coordinatorSteps: [String] { team?.members.first(where: { $0.coordinator && $0.working })?.steps ?? [] }

    /// Where the latest own message stands while no answer has come yet: nil once the coordinator answered (or nothing was sent).
    var progress: TaskProgress.Step? {
        outbox.progress(lines: lines, approvals: approvals, coordinatorWorking: coordinatorWorking)
            .flatMap { TaskProgress.Step(rawValue: $0.rawValue) }
    }
    /// "… is thinking": after the user's own message only once the Mac confirmed it; otherwise while the Mac's
    /// latest word, not older than a few minutes, says the coordinator is working.
    var thinking: Bool {
        outbox.thinking(lines: lines, questionsWait: !approvals.isEmpty, coordinatorWorking: coordinatorWorking, heard: heard)
    }

    // MARK: Pairing

    /// What became of a scanned or pasted code: a code that is no Mochi Squad code is told apart from a good one this
    /// iPhone could not keep (its keychain refused it), which can be tried again (finding B62).
    enum PairResult: Equatable { case paired, invalid, notSaved }
    /// A good code the keychain refused, shown with a way to try it again.
    @Published var unsavedPairing: Pairing?

    /// Takes a scanned or pasted code.
    @discardableResult
    func pair(text: String) -> PairResult {
        guard let pairing = Pairing(text: text) else { return .invalid }
        return pair(pairing)
    }

    @discardableResult
    func pair(url: URL) -> PairResult {
        guard let pairing = Pairing(url: url) else { return .invalid }
        return pair(pairing)
    }

    private func pair(_ pairing: Pairing) -> PairResult {
        // The code this pairing began with, scanned again after its secret was replaced: it opens nothing any more,
        // and the pairing stays as it is (finding B23).
        if let current = self.pairing, current.mac == pairing.mac, current.origin == pairing.tag, !demo { return .paired }
        // Already paired with another Mac (or the same Mac with a new key): the switch waits for the user's yes.
        if let current = self.pairing, current.identity != pairing.identity, !demo {
            candidate = pairing
            return .paired
        }
        return connect(pairing)
    }

    /// Connects to the code's Mac; a refusal of the keychain is kept so the user can try the same code again.
    @discardableResult
    func connect(_ pairing: Pairing) -> PairResult {
        guard switchTo(pairing) else {
            unsavedPairing = pairing
            return .notSaved
        }
        unsavedPairing = nil
        return .paired
    }

    /// How many of the user's messages the Mac has not confirmed yet: they would be lost with a switch.
    var unconfirmedCount: Int { lines.filter { $0.kind == .user && outbox.pending.contains($0.id) && !outbox.confirmed($0.id) }.count }

    /// The user confirmed the switch to the scanned Mac.
    func confirmCandidate() {
        guard let candidate else { return }
        self.candidate = nil
        // Nothing changed if it could not be kept: the app says so and offers to try again (finding B62).
        connect(candidate)
    }

    func cancelCandidate() { candidate = nil }

    @discardableResult
    private func switchTo(_ pairing: Pairing) -> Bool {
        guard Self.savePairing(pairing) else { return false }
        link?.stop()
        demo = false
        unpairedByMac = false
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        // Another pairing (another Mac, or a new key): nothing of the previous one stays on screen, in the
        // notifications or in the widget (I12). Written at once and bound to the new pairing, so a restart in between
        // never shows the old conversation with the new Mac.
        let changed = pairing.identity != self.pairing?.identity
        self.pairing = pairing
        if changed { resetForNewMac(); persist(); writer.flush() }
        files.bind(to: pairing.identity)
        macName = pairing.name
        open(pairing)
        // A new pairing says hello at once, whichever way works.
        cloudHello = nil
        wake()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        return true
    }

    /// Makes the link for a pairing. It starts looking for the Mac when the app is in front (`wake`); launched in the
    /// background by a push, it only reads iCloud.
    private func open(_ pairing: Pairing) {
        self.pairing = pairing
        openedAt = Date()
        if macName.isEmpty { macName = pairing.name }
        // A new question shows as a notification from iCloud itself, also when iOS holds back the silent push.
        CloudLink.alertText = t("Mochi has a question for you.", "Mochi hat eine Frage an dich.")
        let link = LinkChannel(pairing: pairing, side: .phone, useCloud: CloudLink.available,
                        changeToken: UserDefaults.standard.data(forKey: Self.tokenKey))
        cloudAvailable = false
        cloudProblem = nil
        link.onCloudAvailability = { [weak self, weak link] available in
            guard let self, let link, self.link === link else { return }
            self.cloudAvailable = available
        }
        link.onCloudProblem = { [weak self, weak link] problem in
            guard let self, let link, self.link === link else { return }
            // Only what the user can do something about is shown; a passing network problem is not.
            switch problem {
            case .noAccount?, .full?: self.cloudProblem = problem
            case nil: self.cloudProblem = nil
            default: break
            }
        }
        link.onLocalNetworkDenied = { [weak self, weak link] denied in
            guard let self, let link, self.link === link else { return }
            self.localNetworkDenied = denied
        }
        link.onTokenChange = { [weak self, weak link] token in
            Task { @MainActor in
                guard let self, let link, self.link === link else { return }
                UserDefaults.standard.set(token, forKey: Self.tokenKey)
            }
        }
        link.onMessage = { [weak self, weak link] frame in
            guard let self, let link, self.link === link else { return }
            self.handle(frame)
        }
        // From iCloud: deleted there only once it is on this iPhone's disk (or known); otherwise read again later.
        link.accept = { [weak self, weak link] frame in
            guard let self, let link, self.link === link else { return false }
            self.handle(frame)
            return self.writer.flush()
        }
        link.onDirect = { [weak self, weak link] up in
            guard let self, let link, self.link === link else { return }
            // Only once the Mac proved the pairing on it: an open port alone is no "same Wi-Fi".
            let was = self.direct
            self.direct = up
            // Proved: what waited goes out the direct way now.
            if up { Task { await self.resendUnsent() } }
            else if was, self.active { self.directLost(link) }
        }
        link.onOpen = { [weak self, weak link] in
            guard let self, let link, self.link === link else { return }
            // Every new connection begins with hello: the Mac answers with the conversation and the team, which proves it.
            Task { await self.introduce(force: true) }
        }
        self.link = link
    }

    /// The direct connection broke while the app is in use (the phone left the Wi-Fi, the Mac went to sleep). What
    /// the Mac wrote into it at the end may be lost: once the Mac has noticed too (a few seconds), a hello through
    /// iCloud brings the conversation and the team again.
    private func directLost(_ lost: LinkChannel) {
        Task {
            try? await Task.sleep(for: .seconds(12))
            guard self.link === lost, self.active, !self.direct else { return }
            await self.introduce(force: true)
        }
    }

    /// Says hello and asks for the latest state, the direct way or through iCloud. Through iCloud only now and then
    /// (`force` aside): the Mac answers every hello with its whole state, and what it sent meanwhile is in iCloud anyway.
    private func introduce(force: Bool = false, now: Date = Date()) async {
        guard let link else { return }
        let throughCloud = !link.linked
        if throughCloud, !force, let last = cloudHello, now.timeIntervalSince(last) < Self.cloudHelloEvery,
           heard.map({ now.timeIntervalSince($0) < Self.cloudHelloEvery }) == true {
            await resendUnsent()
            return
        }
        // A Mac that does not read iCloud: nothing goes there, also no hello.
        if throughCloud, !cloudAllowed { return }
        if throughCloud { cloudHello = now }
        let device = UIDeviceName.current
        // This phone binds every message to the squad it shows (and sends none before it knows one).
        _ = try? await link.send(.hello(device: device, app: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0",
                                        binds: true, key: rekeyShare(for: link.pairing)), viaCloud: cloudAllowed)
        await resendUnsent()
    }

    /// This run's key for replacing the code's secret, made once per pairing that still uses the secret from its code
    /// (finding B23). Not kept on disk: after a restart the phone sends a new one, and the Mac answers that one.
    private var rekeyKey: (pairing: String, key: Rekey.Key)?

    private func rekeyShare(for pairing: Pairing) -> Data? {
        guard pairing.origin == nil, !demo else { return nil }
        if rekeyKey?.pairing != pairing.identity { rekeyKey = (pairing.identity, Rekey.makeKey()) }
        return rekeyKey.map { Rekey.share($0.key) }
    }

    /// The Mac answered this phone's key: both now have the same new secret. Kept in the keychain first; only then
    /// does the phone use it (the Mac listens on both until it hears from the phone on the new one).
    private func adoptRekey(_ answer: RekeyAnswer) {
        guard let pairing, pairing.origin == nil, let mine = rekeyKey, mine.pairing == pairing.identity,
              answer.phone == Rekey.share(mine.key),
              let secret = Rekey.secret(mine: mine.key, theirs: answer.mac, pairing: pairing) else { return }
        let next = pairing.rekeyed(secret: secret)
        #if DEBUG
        // The UI tests' made-up Mac: the agreed pairing is taken in memory only (no keychain, no link).
        if fixture { self.pairing = next; rekeyKey = nil; return }
        #endif
        guard Self.savePairing(next) else { return }
        rekeyKey = nil
        // After the frame at hand: the link that brought it closes, the one on the new secret says hello.
        Task { @MainActor in
            guard self.pairing == pairing else { return }
            self.link?.stop()
            UserDefaults.standard.removeObject(forKey: Self.tokenKey)
            self.open(next)
            self.cloudHello = nil
            if self.active { self.wake() } else { await self.introduce(force: true) }
        }
    }

    func unpair() {
        let old = link
        link = nil
        if let old {
            Task {
                _ = try? await old.send(.unpair, viaCloud: cloudAllowed)
                try? await Task.sleep(for: .milliseconds(500))
                old.stop()
                // Leave the unpair frame in iCloud until the peer reads it.
            }
        }
        forget()
    }

    private func forget() {
        link?.stop()
        link = nil
        poller?.cancel(); poller = nil
        openedAt = nil
        Self.deletePairing()
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        pairing = nil
        resetForNewMac()
        persist()
    }

    /// Everything that belongs to one pairing, at once: the conversation, the team, the questions and answers on
    /// their way, the contact time, the notifications shown and the widget's state (finding I12).
    private func resetForNewMac() {
        lines = []; team = nil; approvals = []; outbox = Outbox(); answering = [:]; direct = false; heard = nil; savedHeard = nil
        macName = ""; owner = ""; macInbox = false; macCloud = nil; cloudHello = nil; freshness = Freshness(); approvalsKnown = false; delivering = []
        operations = [:]; routineRuns = [:]; settledAt = [:]; fetches = [:]; sentFiles = [:]
        // Drafts, files on their way and files fetched belong to the previous Mac as well (finding B15).
        files.reset()
        // Every notification of the app belongs to the one pairing: questions and answers of the previous Mac leave
        // the lock screen and the notification centre, delivered or still scheduled.
        let center = UNUserNotificationCenter.current()
        center.removeAllDeliveredNotifications()
        center.removeAllPendingNotificationRequests()
        announced = []
        UserDefaults.standard.removeObject(forKey: "announcedApprovals")
        Glance.shared.reset()
    }

    // MARK: Life cycle

    /// The app came to the front: look for the Mac again and fetch what came through iCloud.
    func wake() {
        active = true
        UNUserNotificationCenter.current().setBadgeCount(0)
        // The chat shows the questions now: iCloud's notification for them has done its job.
        Self.removeQuestionAlerts()
        guard let link else { return }
        link.start()
        Task {
            await link.fetch()
            // A direct connection that opens says hello on its own (onOpen); give it a moment before iCloud is used.
            try? await Task.sleep(for: .seconds(1.5))
            guard self.link === link, self.active, !link.linked else { return }
            await introduce()
        }
        startPolling()
    }

    /// While the app is in front without a direct connection, iCloud is read every few seconds: a silent push is
    /// not guaranteed (iOS may hold it back), and the chat should not wait for one.
    private func startPolling() {
        poller?.cancel()
        poller = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Self.pollEvery))
                guard !Task.isCancelled, let self, self.active, let link = self.link else { continue }
                guard !self.direct else { continue }
                await link.fetch()
                // What found no way before (iCloud was off or busy) goes again on its own; to a Mac that does not
                // read iCloud only once it is reached directly.
                if !self.outbox.unsent.isEmpty, self.reachable { await self.resendUnsent() }
            }
        }
    }

    /// The app went to the background: the direct connection is closed, iCloud keeps the messages.
    func sleep() {
        active = false
        poller?.cancel(); poller = nil
        link?.stop()
        direct = false
        // Written before the app is suspended.
        writer.flush()
        scheduleRefresh()
    }

    /// Called on a push from iCloud: what it brought, for iOS.
    func fetch() async -> CloudFetchResult { await link?.fetch() ?? .noData }

    /// iOS's background refresh: one more chance, besides the silent push, to read iCloud while the app is not in use,
    /// so a waiting question becomes a notification. iOS decides when (and whether) it comes.
    nonisolated static var refreshTask: String { (Bundle.main.bundleIdentifier ?? "dev.mochisquad.phone") + ".refresh" }
    static let refreshEvery: TimeInterval = 15 * 60

    /// Asks iOS for the next background refresh, while paired with a Mac that reads iCloud.
    func scheduleRefresh() {
        #if os(iOS)
        #if DEBUG
        if fixture { return }
        #endif
        guard paired, !demo, macCloud != false, CloudLink.available else { return }
        let request = BGAppRefreshTaskRequest(identifier: Self.refreshTask)
        request.earliestBeginDate = Date(timeIntervalSinceNow: Self.refreshEvery)
        try? BGTaskScheduler.shared.submit(request)
        #endif
    }

    /// Removes iCloud's own notifications for questions: the app shows the question itself (a card, or its own
    /// notification with more to say).
    nonisolated static func removeQuestionAlerts() {
        UNUserNotificationCenter.current().getDeliveredNotifications { delivered in
            let ids = delivered.filter { CloudLink.isQuestionAlert($0.request.content.userInfo) }.map(\.request.identifier)
            if !ids.isEmpty { UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids) }
        }
    }

    // MARK: Messages

    /// Paired, but the Mac has not said yet which squad it is in (right after pairing): nothing is sent until then,
    /// so a message cannot reach a squad it was not written for (finding I11). An older Mac's team has no squad id
    /// and is no reason to wait.
    var awaitingSquad: Bool { paired && !demo && team == nil }

    /// False if nothing was sent: empty, too long, the squad is not known yet, or the user has not agreed yet that
    /// messages go on to the AI program on the Mac (the caller keeps the draft).
    @discardableResult
    func send(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // A photo or scan alone is a message too, also in the demo (finding B29).
        let attached = !files.draft.isEmpty
        guard !trimmed.isEmpty || attached, !awaitingSquad, trimmed.count <= ChatLine.maxText else { return false }
        guard !needsConsent else { askConsent = true; return false }
        // Bound to the squad it was written to: a Mac that has switched squads since does not pass it to another team.
        // Photos and files go first, in pieces; the line names them so the Mac waits for them. They are kept on disk
        // until the Mac has the message (finding B06); if that fails, nothing is sent and the draft stays.
        let id = UUID()
        let names: [String]
        if demo { names = files.takeForDemo() } else {
            guard let kept = files.take(for: id, squad: team?.squad) else { return false }
            names = kept
        }
        enqueue(ChatLine(id: id, kind: .user, from: owner, text: trimmed, squad: team?.squad, files: names))
        return true
    }

    /// A new own message: into the chat and on its way.
    private func enqueue(_ line: ChatLine) {
        lines.append(line)
        if let names = line.files, !names.isEmpty { sentFiles[line.id] = names }
        if !demo { outbox.pending.insert(line.id) }
        persist()
        if demo { demoAnswer(to: line.text); return }
        Task { await deliver(line) }
    }

    private func deliver(_ line: ChatLine) async {
        guard outbox.pending.contains(line.id), !outbox.confirmed(line.id), delivering.insert(line.id).inserted else { return }
        defer { delivering.remove(line.id) }
        #if DEBUG
        if fixture { let ok = await transmit(.chat(line)); outbox.sent(line.id, ok: ok); return }
        #endif
        // A Mac that does not read iCloud and is not reached directly: nothing goes into iCloud, the message waits here
        // ("not sent") until the phone is in the same Wi-Fi.
        guard let link, reachable else { outbox.sent(line.id, ok: false); persist(); return }
        // Its photos and files go ahead of it; the Mac puts them together and waits for them before it passes the message on.
        // They come from disk, so also after a restart; a message whose files are no longer all there does not go
        // without them (finding B06).
        var parts = [FilePart]()
        if !(line.files ?? []).isEmpty {
            guard let all = files.pieces(for: line.id, squad: line.squad) else {
                outbox.sent(line.id, ok: false); persist()
                files.problem = Self.filesGone
                return
            }
            parts = all
        }
        for part in parts {
            guard (try? await link.send(.file(part), viaCloud: cloudAllowed)) == true else { outbox.sent(line.id, ok: false); persist(); return }
        }
        let ok = (try? await link.send(.chat(line), viaCloud: cloudAllowed)) ?? false
        guard self.link === link, outbox.pending.contains(line.id) else { return }
        // A receipt that came in meanwhile stays: a failed later attempt does not take it back. A Mac that does not
        // read iCloud cannot get it away from home: "not sent" at once, and it goes again in the same Wi-Fi.
        outbox.sent(line.id, ok: ok && reachable)
        persist()
    }

    /// "Try again" on a message that failed or got no word from the Mac. A message the Mac refused (it was written
    /// to another squad) goes out as a new message to the squad shown now.
    /// A message the Mac could not pass on (lost) is sent as a new one as well: the Mac remembers the old one's state.
    /// Sent again as a new message, it takes its own files along, never what waits in the composer now; the old one
    /// leaves the chat only once the new one is on its way (finding B28).
    func retry(_ line: ChatLine) {
        let state = outbox.state(of: line)
        guard state != .refused, state != .lost else {
            guard !awaitingSquad else { return }
            guard !needsConsent else { askConsent = true; return }
            let id = UUID()
            var names = [String]()
            if !(line.files ?? sentFiles[line.id] ?? []).isEmpty {
                guard let moved = files.move(from: line.id, to: id, squad: team?.squad) else { files.problem = Self.filesGone; return }
                names = moved
            }
            enqueue(ChatLine(id: id, kind: .user, from: owner, text: line.text, squad: team?.squad, files: names))
            discard(line)
            return
        }
        // Sent again by hand: it counts as young again for the automatic attempts too (finding I10).
        outbox.retried(line.id)
        persist()
        Task { await deliver(line) }
    }

    /// "Discard": a message that never arrived leaves the chat.
    func discard(_ line: ChatLine) {
        lines.removeAll { $0.id == line.id }
        outbox.discard(line.id)
        files.delivered(line.id)
        sentFiles[line.id] = nil
        persist()
    }

    static var filesGone: String {
        t("The attachments of this message are no longer on this iPhone. Discard it and attach them to a new message.",
          "Die Anhänge dieser Nachricht sind nicht mehr auf diesem iPhone. Verwirf sie und hänge sie an eine neue Nachricht an.")
    }

    /// On a new connection: what failed, and, to a Mac that remembers what it has, what went out but was never
    /// confirmed (it may have gone through iCloud the Mac does not read, or into a connection that was already gone).
    /// Older than half an hour, nothing goes again by itself: the message says so and offers "try again".
    private func resendUnsent() async {
        // Consent withdrawn: messages still on their way stay here (with their files) until the user agrees again.
        guard !needsConsent else { return }
        for line in outbox.toResend(lines, inbox: macInbox) { await deliver(line) }
    }

    /// Starts a routine on the Mac. True once the request is on its way; `operations` then follows what the Mac says
    /// about it (accepted, started, not started). The request has its own id: however often it arrives, it runs once.
    func startRoutine(_ routine: TeamSnapshot.Routine) async -> Bool {
        if demo { return demoStart(routine) }
        guard !needsConsent else { askConsent = true; return false }
        let op = UUID()
        guard await transmit(.startRoutine(routine.id, op: op)) else { return false }
        operations[op] = operations[op] ?? .sent
        routineRuns[routine.id] = op
        return true
    }

    /// What became of the latest start of this routine from this phone (nil: none, or another pairing).
    func run(of routine: TeamSnapshot.Routine) -> Operation? { routineRuns[routine.id].flatMap { operations[$0] } }

    func refresh() async {
        if demo { return }
        await link?.fetch()
        guard reachable else { return }
        _ = try? await link?.send(.refresh, viaCloud: cloudAllowed)
    }

    func handle(_ frame: Frame) {
        // The contact is the time the Mac wrote the frame: a late copy from iCloud does not pass for news.
        let contact = Freshness.heard(heard, frame: frame.sent)
        if contact != heard { heard = contact }
        Glance.shared.contact(at: contact)
        switch frame.message {
        case .file(let part):
            // A file that came whole: its request is done (finding B52).
            if files.receive(part), let line = part.chat { fetches = fetches.filter { $0.value.line != line || $0.value.name != part.name } }
        case .receipt(let id, let read, let refused, let failed):
            // A file asked for: not sent means the progress stops (the Mac says why in the chat).
            if let fetch = fetches[id] {
                if refused == true || failed == true { files.failed(fetch.line, fetch.name); fetches[id] = nil }
                break
            }
            // A routine started or saved from here: what the Mac did with it.
            if operations[id] != nil {
                operations[id] = refused == true || failed == true ? .failed : read ? .done : (operations[id] == .done ? .done : .accepted)
                if operations[id] == .done || operations[id] == .failed { settledAt[id] = frame.sent }
                break
            }
            // The Mac's word, with the time it wrote it; only for this phone's own messages.
            guard lines.contains(where: { $0.id == id && $0.kind == .user }) else { break }
            outbox.receipt(id, read: read, refused: refused == true, failed: failed == true, at: frame.sent)
            if refused != true, failed != true { files.delivered(id) }
            persist()
        case .welcome(let mac, let owner, let inbox, let cloud, let rekey):
            // The Mac's half of the new secret for this phone's key: from now on the pairing uses that (finding B23).
            if let rekey { adoptRekey(rekey) }
            // An older welcome that came the slow way (iCloud, after a newer one directly) does not turn back what the
            // Mac said last, for example whether it reads iCloud.
            guard freshness.accept("welcome", sent: frame.sent, seq: frame.seq) else { break }
            macName = mac; self.owner = owner
            macInbox = inbox == true
            macCloud = cloud
            persist()
        case .history(let history):
            guard freshness.accept("history", sent: frame.sent, seq: frame.seq) else { break }
            merge(history)
        case .chat(let line):
            guard !lines.contains(where: { $0.id == line.id }) else { return }
            lines.append(line)
            lines.sort { $0.time < $1.time }
            persist()
            if !active, line.kind != .user { notify(line) }
        case .snapshot(let snapshot):
            // An older report of the team (it came the slow way) does not replace a newer one.
            guard freshness.accept("snapshot", sent: frame.sent, seq: frame.seq), team.map({ snapshot.time >= $0.time }) ?? true else { break }
            team = snapshot
            // A run that the Mac started and that its newer report no longer shows running is over: "Run now" again.
            for (routine, op) in routineRuns {
                guard let settled = settledAt[op], snapshot.time > settled,
                      snapshot.routines.first(where: { $0.id == routine })?.running != true else { continue }
                routineRuns[routine] = nil
            }
            persist()
            // Before the Mac's first list of questions in this run, the widget keeps the number it showed.
            Glance.shared.update(team: snapshot, approvals: approvalsKnown ? approvals : nil)
        case .approvals(let list, let refused):
            // An answer the Mac did not take: its card is answerable again at once (finding I15), also from a late list.
            for id in refused ?? [] { answering[id] = nil }
            guard freshness.accept("approvals", sent: frame.sent, seq: frame.seq) else { break }
            receive(approvals: list)
        case .unpair:
            let old = link
            forget()
            Task { await old?.clear() }
            unpairedByMac = true
        default:
            break
        }
        // The contact time is written now and then, whatever the frame was, so a restart finds it.
        if savedHeard.map({ contact.timeIntervalSince($0) > 60 }) ?? true { persist() }
    }

    private func receive(approvals list: [Approval]) {
        approvals = list
        approvalsKnown = true
        let ids = Set(list.map(\.id))
        // An answer is through once the Mac's list no longer holds its question (or the Mac sent it back changed).
        answering = answering.filter { ids.contains($0.key) }
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: announced.subtracting(ids).map { "approval-" + $0 })
        // While the app is open the card in the chat shows the question; a notification is for when it is not.
        if !active {
            let new = list.filter { !announced.contains($0.id) }
            for approval in new { notify(approval) }
            // iCloud may have shown its short notification for the same question already: the app's own replaces it.
            // With no question left (answered on the Mac), it has nothing to point to any more.
            if !new.isEmpty || list.isEmpty { Self.removeQuestionAlerts() }
        }
        announced = ids
        UserDefaults.standard.set(Array(ids), forKey: "announcedApprovals")
        Glance.shared.update(team: team, approvals: list)
    }

    /// Answers a waiting question. False if the Mac could not be reached; the question then stays.
    func answer(_ approval: String, option: String) async -> Bool {
        guard let item = approvals.first(where: { $0.id == approval }) else {
            // Answered from a notification before the list arrived: the Mac decides whether it is still open. Through
            // the same way as everything else: a Mac that does not read iCloud is not reached away from home.
            guard !demo else { return false }
            return await transmit(.answer(approval: approval, option: option))
        }
        if demo {
            // As with a real Mac: the answer is on its way for a moment (the card shows the short confirmation), then
            // the question closes.
            answering[approval] = Date()
            try? await Task.sleep(for: .seconds(1.6))
            answering[approval] = nil
            approvals.removeAll { $0.id == approval }
            let title = item.options.first { $0.key == option }?.label ?? option
            lines.append(ChatLine(kind: .notice, from: "", text: t("📱 \(item.agent): “\(title)” from the iPhone", "📱 \(item.agent): „\(title)“ vom iPhone")))
            Glance.shared.update(team: team, approvals: approvals)
            return true
        }
        guard await transmit(.answer(approval: approval, option: option)) else { return false }
        // On its way, not yet decided: the card stays and says so until the Mac's next list no longer has the question
        // (the Mac took the answer) or brings it back (it refused it). The Mac may be asleep, iCloud slow.
        answering[approval] = Date()
        return true
    }

    /// The answer to this question went out and the Mac has not closed it yet. After two minutes without word the
    /// card is answerable again.
    func isAnswering(_ approval: Approval, now: Date = Date()) -> Bool {
        answering[approval.id].map { now.timeIntervalSince($0) < Self.answerWait } == true
    }
    static let answerWait: TimeInterval = 120

    /// Makes a routine of a task: the coordinator does it at this time (days 1 = Monday … 7; empty = daily). `squad` is
    /// the squad the form showed when it opened; the Mac refuses the routine if it has switched squads since.
    /// `op` is the form's own id: saving again from the same form (its answer got lost) makes no second routine.
    func saveRoutine(task: String, hour: Int, minute: Int, days: [Int], squad: (name: String, id: String?), op: UUID = UUID()) async -> Bool {
        if demo { return demoSave(task: task, hour: hour, minute: minute, days: days) }
        guard !needsConsent else { askConsent = true; return false }
        guard await transmit(.saveRoutine(task: task, hour: hour, minute: minute, days: days, squad: squad.name, squadID: squad.id, op: op)) else { return false }
        operations[op] = operations[op] ?? .sent
        return true
    }

    /// Asks the Mac for a file an answer named. The file comes back in pieces; `files` shows the progress.
    func fetch(_ name: String, of line: ChatLine) {
        guard !demo, files.received[PhoneFiles.key(line.id, name)] == nil, files.fetching[PhoneFiles.key(line.id, name)] == nil else { return }
        let op = UUID()
        // An earlier request for the same file that never ended is replaced (finding B52).
        fetches = fetches.filter { $0.value.line != line.id || $0.value.name != name }
        fetches[op] = (line.id, name)
        files.started(line.id, name)
        Task {
            if await !transmit(.fetchFile(line: line.id, name: name, op: op)) {
                files.failed(line.id, name)
                files.problem = t("Your Mac cannot be reached right now. Try again in a moment.", "Dein Mac ist gerade nicht erreichbar. Versuch es gleich noch einmal.")
            }
        }
    }

    /// Sends one message to the Mac; false if it found no way. Nothing goes into iCloud for a Mac that said it does
    /// not read it: that way the message would only wait there, unseen, and arrive much later or never.
    private func transmit(_ message: LinkMessage) async -> Bool {
        #if DEBUG
        // Like the real way: nothing leaves for a Mac that cannot be reached (it does not read iCloud).
        if fixture { guard reachable else { return false }; fixtureSent.append(Self.describe(message)); return true }
        #endif
        guard let link, reachable else { return false }
        return (try? await link.send(message, viaCloud: cloudAllowed)) == true
    }

    /// The Mac can be reached now: directly, or through iCloud unless it said it does not read it.
    var reachable: Bool { direct || cloudAllowed }
    /// Whether anything may go through iCloud: not to a Mac that said it does not read it.
    var cloudAllowed: Bool { macCloud != false }

    // MARK: Consent

    /// What the user writes here goes to the Mac, and there to the AI program set up on it (Claude Code, Codex),
    /// whose provider receives it. Asked once, before the first real message; can be withdrawn in the settings.
    @Published private(set) var consented = UserDefaults.standard.bool(forKey: PhoneStore.consentKey)
    /// The chat shows the question (set when something was to be sent without the user's yes).
    @Published var askConsent = false
    static let consentKey = "providerConsent.v1"

    var needsConsent: Bool {
        #if DEBUG
        if fixture, !ProcessInfo.processInfo.arguments.contains("-MochiAskConsent") { return false }
        #endif
        return !demo && !consented
    }

    func setConsent(_ yes: Bool) {
        consented = yes
        UserDefaults.standard.set(yes, forKey: Self.consentKey)
        // Agreed again: what waited here goes on now.
        if yes { askConsent = false; if paired, !demo { Task { await resendUnsent() } } }
    }

    private func notify(_ approval: Approval) {
        let content = UNMutableNotificationContent()
        // Without text in notifications: only that a question waits, neither the agent's name in the title nor
        // anything in the text (finding B31), and no quick answer (nothing to decide on).
        let wording = NotificationWording.approval(approval, showText: Self.notificationText, t)
        content.title = wording.title
        content.body = wording.body
        let body = wording.body
        content.sound = .default
        var info: [String: String] = ["approval": approval.id]
        // Decided from the lock screen only where the notification shows everything there is to decide on: not for a
        // suggestion, whose full task is read in the app, not for a decision with real consequences, not for a
        // question longer than a notification shows, and not for a folder (decided in the app, on its path; an older
        // Mac still sends the marks for it).
        if Self.notificationText, approval.caution != true, !approval.isIdea, approval.complete, approval.promptKind != .folder,
           Self.fitsNotification(body), Self.fitsNotification(content.title),
           let allow = approval.allowOption, let deny = approval.denyOption {
            content.categoryIdentifier = Self.approvalCategory
            info["allow"] = allow.key; info["deny"] = deny.key
        }
        content.userInfo = info
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "approval-" + approval.id, content: content, trigger: nil))
    }

    /// Short enough for the lock screen to show whole (the Mac applies the same rule before it sends quick actions).
    static func fitsNotification(_ text: String) -> Bool {
        text.count <= Approval.notificationLimit && text.split(separator: "\n", omittingEmptySubsequences: false).count <= 4
    }

    nonisolated static let approvalCategory = "mochi.approval"
    /// Suggestions had quick actions of their own up to version 1.0; the category is removed on update (App.swift).
    nonisolated static let oldIdeaCategory = "mochi.idea"

    /// The Mac's history is the truth; lines written here that it does not have yet stay.
    private func merge(_ history: [ChatLine]) {
        // The Mac's history holds it: delivered, whether or not its receipt came through.
        outbox.inHistory(history.map(\.id))
        lines = ChatLine.merging(history: history, local: lines, pending: outbox.pending)
        persist()
    }

    /// Notifications with the text of the answer (default), or only that there is one: the lock screen then shows
    /// no project names or paths, whatever the iOS preview setting is.
    static let notificationTextKey = "notificationText"
    static var notificationText: Bool { UserDefaults.standard.object(forKey: notificationTextKey) as? Bool ?? true }

    private func notify(_ line: ChatLine) {
        let content = UNMutableNotificationContent()
        // Without text in notifications neither the coordinator's name nor its words (finding B31).
        let wording = NotificationWording.line(line, showText: Self.notificationText, t)
        content.title = wording.title
        content.body = wording.body
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "chat-" + line.id.uuidString, content: content, trigger: nil))
    }

    // MARK: Demo

    /// Shows what the app does, with a made-up team, until a Mac is paired.
    func startDemo() {
        demo = true
        owner = t("You", "Du")
        macName = "MacBook"
        let now = Date()
        team = TeamSnapshot(project: "Shop", coordinator: "Mochi", members: [
            .init(id: UUID(), name: "Mochi", job: t("Your assistant", "Dein Assistent"), avatar: MochiLook.coordinator.key, working: false, coordinator: true),
            .init(id: UUID(), name: "Mira", job: t("Research", "Recherche"), avatar: MochiLook(build: .classic, top: .bunny, eyes: .happy, extra: .glasses, hex: "FFC43D").key, working: true, coordinator: false,
                  steps: [t("reads the product page", "liest die Produktseite"), t("compares 3 competitors", "vergleicht 3 Konkurrenten")], helper: true),
            .init(id: UUID(), name: "Otto", job: t("Developer", "Entwickler"), avatar: MochiLook(build: .chubby, top: .propeller, eyes: .wink, extra: .none, hex: "9B7BFF").key, working: false, coordinator: false, helper: true),
        ], routines: [
            .init(id: "demo1", agent: "Mira", summary: t("daily at 08:00", "täglich um 08:00"), task: t("Check the competitors' prices", "Preise der Konkurrenz prüfen"), running: false),
            .init(id: "demo2", agent: "Otto", summary: t("every 6 hours", "alle 6 Stunden"), task: t("Run the shop's tests", "Die Tests des Shops ausführen"), running: false),
        ])
        approvals = [Approval(id: "demo-approval", agent: "Otto", avatar: team?.members.last?.avatar ?? MochiLook.coordinator.key, permission: true,
                              context: t("Run the shop's tests: npm test", "Die Tests des Shops ausführen: npm test"),
                              options: [.init(key: "1", title: t("Allow", "Erlauben"), allow: true),
                                        .init(key: "3", title: t("Deny", "Ablehnen"), allow: false)])]
        lines = [
            ChatLine(kind: .user, from: owner, text: t("How far is the new product page?", "Wie weit ist die neue Produktseite?"), time: now.addingTimeInterval(-600)),
            ChatLine(kind: .coordinator, from: "Mochi", text: t("Otto finished the layout an hour ago. Mira is checking the texts against the competitors right now; I'll tell you when she is done.",
                                                               "Otto hat das Layout vor einer Stunde fertig gemacht. Mira prüft gerade die Texte gegen die Konkurrenz; ich sag dir Bescheid, wenn sie fertig ist."),
                     time: now.addingTimeInterval(-590)),
        ]
        #if DEBUG
        // Screenshots of the first moment: an empty chat with the start ideas (`-MochiEmpty`, debug builds only).
        if ProcessInfo.processInfo.arguments.contains("-MochiEmpty") { lines = []; approvals = [] }
        draftPhotoIfAsked()
        #endif
        Glance.shared.update(team: team, approvals: approvals)
    }

    /// The demo starts a routine and, a moment later, shows a result that says it is made up.
    private func demoStart(_ routine: TeamSnapshot.Routine) -> Bool {
        setDemoRunning(routine.id, true)
        lines.append(ChatLine(kind: .notice, from: "", text: t("▶︎ Started: \(routine.agent) · \(routine.summary). The result follows here.",
                                                               "▶︎ Gestartet: \(routine.agent) · \(routine.summary). Das Ergebnis kommt hierher.")))
        Task {
            try? await Task.sleep(for: .seconds(3))
            guard demo else { return }
            setDemoRunning(routine.id, false)
            lines.append(ChatLine(kind: .coordinator, from: "Mochi", text: t("Demo result of “\(routine.task)”: with your Mac connected, \(routine.agent)'s real result arrives here.",
                                                                             "Demo-Ergebnis von „\(routine.task)“: Mit verbundenem Mac kommt hier das echte Ergebnis von \(routine.agent) an.")))
        }
        return true
    }

    private func setDemoRunning(_ id: String, _ running: Bool) {
        guard let team else { return }
        let routines = team.routines.map { item in
            TeamSnapshot.Routine(id: item.id, agent: item.agent, summary: item.summary, task: item.task, running: item.id == id ? running : item.running)
        }
        self.team = TeamSnapshot(project: team.project, coordinator: team.coordinator, members: team.members, routines: routines, squad: team.squad)
    }

    /// The demo keeps a routine made from the chat like the Mac would: with the chosen days, in the list.
    private func demoSave(task: String, hour: Int, minute: Int, days: [Int]) -> Bool {
        let summary = RoutineWording.summary(hour: hour, minute: minute, days: days, t)
        lines.append(ChatLine(kind: .notice, from: "", text: t("🗓 New routine: \(coordinator) · \(summary). You can change it on the Mac.",
                                                               "🗓 Neue Routine: \(coordinator) · \(summary). Ändern kannst du sie auf dem Mac.")))
        if let team {
            let routine = TeamSnapshot.Routine(id: "demo-" + UUID().uuidString.prefix(8).lowercased(), agent: coordinator, summary: summary,
                                               task: String(task.prefix(200)), running: false)
            self.team = TeamSnapshot(project: team.project, coordinator: team.coordinator, members: team.members,
                                     routines: team.routines + [routine], squad: team.squad)
        }
        return true
    }

    func endDemo() {
        demo = false
        files.reset()
        lines = []; team = nil; approvals = []; owner = ""; macName = ""
        Glance.shared.update(team: nil, approvals: [])
    }

    private func demoAnswer(to text: String) {
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            guard demo else { return }
            let answer = t("This is the demo. Once your Mac is connected, I answer here for real and get helpers for the bigger things.",
                           "Das ist die Demo. Sobald dein Mac verbunden ist, antworte ich hier wirklich und hole mir für Größeres Helfer.")
            lines.append(ChatLine(kind: .coordinator, from: "Mochi", text: answer))
        }
    }

    // MARK: Storage

    fileprivate struct Saved: Codable, Sendable {
        var lines: [ChatLine]; var team: TeamSnapshot?; var macName: String; var owner: String; var pending: Set<UUID>?; var unsent: Set<UUID>?
        /// Receipts and the last contact with the Mac (optional, so older saved states still read).
        var deliveredAt: [UUID: Date]?; var readAt: [UUID: Date]?; var heard: Date?
        var refused: Set<UUID>?; var macInbox: Bool?; var freshness: Freshness?
        var lost: Set<UUID>?; var attempted: [UUID: Date]?
        /// Whether the Mac reads iCloud (its welcome); optional like the rest.
        var macCloud: Bool?
        /// The pairing all of this belongs to (`Pairing.identity`). A state of another pairing, or of none, is not
        /// shown, not sent again and not given to the widget. Nil from versions up to 0.3.3 (build 5).
        var pairing: String?
        /// The names of the files own messages took along (finding B30); optional like the rest.
        var sentFiles: [UUID: [String]]?
    }

    fileprivate static var file: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("conversation.json")
    }

    private func persist() {
        guard !demo else { return }
        #if DEBUG
        guard !fixture else { return }
        #endif
        // The latest lines, and own messages still on their way (for a week at most); confirmed ones leave with the
        // window, also routine keywords that never show up in the Mac's history.
        let kept = outbox.kept(lines)
        if kept.count != lines.count { lines = kept }
        var box = outbox
        box.prune(to: kept)
        if box != outbox { outbox = box }
        let ids = Set(kept.map(\.id))
        if sentFiles.keys.contains(where: { !ids.contains($0) }) { sentFiles = sentFiles.filter { ids.contains($0.key) } }
        // The files of messages the Mac has, or that left the chat, go (finding B54).
        files.keepOnly(box.needingFiles)
        let saved = Saved(lines: kept, team: team, macName: macName, owner: owner, pending: box.pending, unsent: box.unsent,
                          deliveredAt: box.deliveredAt, readAt: box.readAt, heard: heard,
                          refused: box.refused, macInbox: macInbox, freshness: freshness, lost: box.lost, attempted: box.attempted,
                          macCloud: macCloud, pairing: pairing?.identity, sentFiles: sentFiles.isEmpty ? nil : sentFiles)
        // Encoded and written off the main thread; several changes in a row are written once.
        writer.write(saved, to: Self.file)
        savedHeard = heard
    }

    /// Reads the saved conversation if it belongs to `pairing`; true if it did (or there was none). One of another
    /// pairing (a switch the app did not finish writing), or one without any pairing, is deleted unseen.
    private func restore(for pairing: Pairing?) -> Bool {
        guard let data = try? Data(contentsOf: Self.file), let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return true }
        var mine = Self.belongs(saved: saved.pairing, to: pairing?.identity)
        #if DEBUG
        // The speed test writes its own conversation for a made-up Mac.
        if ProcessInfo.processInfo.arguments.contains("-MochiBench") { mine = true }
        #endif
        guard mine else {
            try? FileManager.default.removeItem(at: Self.file)
            return false
        }
        outbox = Outbox(pending: saved.pending ?? Set(saved.lines.filter { $0.kind == .user }.map(\.id)), unsent: saved.unsent ?? [],
                        deliveredAt: saved.deliveredAt ?? [:], readAt: saved.readAt ?? [:], refused: saved.refused ?? [],
                        lost: saved.lost ?? [], attempted: saved.attempted ?? [:])
        lines = saved.lines; team = saved.team; macName = saved.macName; owner = saved.owner
        heard = saved.heard; savedHeard = saved.heard
        macInbox = saved.macInbox ?? false; freshness = saved.freshness ?? Freshness(); macCloud = saved.macCloud
        sentFiles = saved.sentFiles ?? [:]
        return true
    }

    /// A saved state belongs to the current pairing if it names it. A state from before this rule (no name) is taken
    /// once for the pairing there is, and named with the next write; without a pairing nothing is taken.
    nonisolated static func belongs(saved: String?, to current: String?) -> Bool {
        guard let current else { return false }
        return saved.map { $0 == current } ?? true
    }

    // The pairing's secret lives in the keychain, on this device only.
    private static func query() -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "dev.mochisquad.phone", kSecAttrAccount as String: secretKey]
    }

    private static func savePairing(_ pairing: Pairing) -> Bool {
        #if DEBUG
        // UI tests of a keychain that refuses the pairing (`-MochiKeychainFails`, debug builds only).
        if ProcessInfo.processInfo.arguments.contains("-MochiKeychainFails") { return false }
        #endif
        guard let data = try? JSONEncoder().encode(pairing) else { return false }
        let updated = SecItemUpdate(query() as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if updated == errSecSuccess { return true }
        guard updated == errSecItemNotFound else { return false }
        let item = query().merging([kSecValueData as String: data,
                                    kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]) { $1 }
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    private static func loadPairing() -> Pairing? {
        var item: CFTypeRef?
        let request = query().merging([kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(Pairing.self, from: data)
    }

    private static func deletePairing() { SecItemDelete(query() as CFDictionary) }
}

// MARK: Fixture for the UI tests

extension PhoneStore {
    /// `-MochiFixture` (debug builds only): a made-up Mac, squads and question in memory. Nothing leaves the phone, no
    /// pairing is stored in the keychain and no conversation on disk. Further steps come from the launch arguments.
    /// `-MochiBench` (debug builds only, see the speed test below); always false in a release build.
    fileprivate func benchIfAsked() -> Bool {
        #if DEBUG
        return startBenchIfAsked()
        #else
        return false
        #endif
    }

    fileprivate func startFixtureIfAsked() -> Bool {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-MochiFixture") else { return false }
        fixture = true
        lines = []; team = nil; outbox = Outbox()
        let arguments = ProcessInfo.processInfo.arguments
        func value(_ name: String) -> String? { arguments.firstIndex(of: name).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil } }
        fixtureQueue = value("-MochiFixtureSteps")?.split(separator: ",").map(String.init) ?? []
        fixtureOnSheet = value("-MochiFixtureOnSheet")
        fixturePair("Fixture Mac")
        fixtureStep("first")
        handle(Frame(from: .mac, message: .history([ChatLine(kind: .user, from: "Alex", text: t("Check the shop's prices", "Preise im Shop prüfen"),
                                                             squad: "first-squad")])))
        handle(Frame(from: .mac, message: .approvals([Self.fixtureApproval])))
        draftPhotoIfAsked()
        return true
        #else
        return false
        #endif
    }

    #if DEBUG
    /// Screenshots and tests of the composer with a photo waiting (`-MochiDraftPhoto`, debug builds only).
    func draftPhotoIfAsked() {
        guard ProcessInfo.processInfo.arguments.contains("-MochiDraftPhoto") else { return }
        let size = CGSize(width: 800, height: 600)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(red: 0.95, green: 0.55, blue: 0.3, alpha: 1).setFill(); context.fill(CGRect(origin: .zero, size: size))
            UIColor.white.setFill(); context.fill(CGRect(x: 250, y: 150, width: 300, height: 300))
        }
        Task { await files.add(photo: image, name: "Heizung.jpg") }
    }

    /// The next step of `-MochiFixtureSteps` (the test taps the invisible "fixture-next" button).
    func fixtureNext() {
        guard fixture, !fixtureQueue.isEmpty else { return }
        fixtureStep(fixtureQueue.removeFirst())
    }

    /// `-MochiFixtureOnSheet <step>`: the step runs a moment after the routine form opened, while it is open.
    func fixtureSheetAppeared() {
        guard fixture, let step = fixtureOnSheet else { return }
        fixtureOnSheet = nil
        Task { try? await Task.sleep(for: .seconds(1.5)); fixtureStep(step) }
    }

    private static let fixtureApproval = Approval(
        id: "fixture-approval", agent: "Otto", avatar: MochiLook.coordinator.key, permission: true, context: "npm test",
        options: [.init(key: "1", title: "Allow", allow: true, role: AnswerRole.allow.rawValue),
                  .init(key: "3", title: "Deny", allow: false, role: AnswerRole.deny.rawValue)],
        title: "Otto asks before going on", kind: PromptKind.approval.rawValue)

    private func fixturePair(_ name: String) {
        pairing = Pairing(name: name)
        fixtureCode = pairing
        macName = name
        openedAt = Date()
    }

    private func fixtureStep(_ step: String) {
        func team(_ name: String, _ squad: String) -> TeamSnapshot {
            TeamSnapshot(project: name, coordinator: "Mochi", members: [
                .init(id: UUID(), name: "Mochi", job: "Coordinator", avatar: MochiLook.coordinator.key, working: false, coordinator: true)],
                routines: [], squad: squad)
        }
        switch step {
        case "first": handle(Frame(from: .mac, message: .snapshot(team("First", "first-squad"))))
        case "second": handle(Frame(from: .mac, message: .snapshot(team("Second", "second-squad"))))
        // The Mac did not take the answer: its card is answerable again at once.
        case "refuse": handle(Frame(from: .mac, message: .approvals([Self.fixtureApproval], refused: [Self.fixtureApproval.id])))
        // Paired with another Mac that has not reported yet.
        case "newmac": resetForNewMac(); fixturePair("Other Mac")
        // That Mac answers: first its welcome (a contact before any team), then its team.
        // The Mac's app cannot read iCloud: away from home nothing reaches it, and the phone says so at once.
        case "nocloud": handle(Frame(from: .mac, message: .welcome(mac: "Fixture Mac", owner: "Alex", inbox: true, cloud: false)))
        // The Mac answers the phone's half of a new secret (finding B23): first an answer to a key this phone does not
        // hold (a late copy from before a restart), which changes nothing, then the answer to its own key.
        case "rekey":
            guard let pairing, let phone = rekeyShare(for: pairing) else { break }
            let mac = Rekey.share(Rekey.makeKey())
            handle(Frame(from: .mac, message: .welcome(mac: macName, owner: "Alex", inbox: true,
                                                       rekey: RekeyAnswer(phone: Rekey.share(Rekey.makeKey()), mac: mac))))
            fixtureRekeyIgnored = self.pairing?.origin == nil && self.pairing == pairing
            handle(Frame(from: .mac, message: .welcome(mac: macName, owner: "Alex", inbox: true, rekey: RekeyAnswer(phone: phone, mac: mac))))
        // The code the pairing began with, pasted again after the switch: it changes nothing.
        case "scan-code-again":
            guard let pairing, let origin = fixtureCode, pairing.origin == origin.tag else { break }
            _ = pair(origin)
        case "welcome":
            handle(Frame(from: .mac, message: .welcome(mac: "Other Mac", owner: "Alex", inbox: true)))
            handle(Frame(from: .mac, message: .snapshot(team("Third", "third-squad"))))
        // The user tapped "Don't Allow" on the local network question, then allowed it in the settings.
        case "lan-denied": localNetworkDenied = true
        case "lan-allowed": localNetworkDenied = false
        default: break
        }
    }

    /// What a frame says, short enough for a test to read it.
    fileprivate static func describe(_ message: LinkMessage) -> String {
        switch message {
        case .saveRoutine(let task, _, _, _, let squad, let id, _): return "routine|\(task)|\(squad ?? "")|\(id ?? "")"
        case .answer(let approval, let option): return "answer|\(approval)|\(option)"
        case .chat(let line): return "chat|\(line.text)|\(line.squad ?? "")"
        default: return "other"
        }
    }

    /// For the UI tests: the last frame that would have gone out, the widget's contact and what is shown.
    var fixtureState: String {
        let heard = Glance.shared.current?.heard != nil ? "heard" : "unheard"
        // The pairing: still on the code's secret, or on the agreed one with the code's identity kept (finding B23).
        let key = pairing.map { $0.origin == nil ? "code" : $0.identity == fixtureCode?.identity && $0.tag != fixtureCode?.tag ? "agreed" : "other" } ?? "none"
        let late = fixtureRekeyIgnored ? "late-ignored" : "-"
        return [fixtureSent.last ?? "-", heard, macName, team?.project ?? "-", "\(approvals.count)", "\(lines.count)", "key:" + key, late,
                "widget:" + widgetState].joined(separator: " · ")
    }

    /// What the widget shows now, in one word: none, unpaired, waiting (for the Mac's first report), stale, fresh.
    var widgetState: String {
        guard let data = Glance.shared.current else { return "none" }
        if data.waitingForMac { return "waiting" }
        if !data.paired { return "unpaired" }
        return data.stale(at: Date()) ? "stale" : "fresh"
    }
    #endif
}

#if DEBUG
// MARK: Speed test

extension PhoneStore {
    /// `-MochiBench` (debug builds only): a paired-looking phone with a long conversation read from disk the normal
    /// way, then a burst of 100 answers handled like frames from the Mac. Nothing leaves the phone.
    fileprivate func startBenchIfAsked() -> Bool {
        guard ProcessInfo.processInfo.arguments.contains("-MochiBench") else { return false }
        bench.on = true
        pairing = Pairing(name: "Bench Mac")
        macName = "Bench Mac"
        team = TeamSnapshot(project: "Shop", coordinator: "Mochi", members: [
            .init(id: UUID(), name: "Mochi", job: "Coordinator", avatar: MochiLook.coordinator.key, working: false, coordinator: true)],
            routines: [], squad: "bench")
        return true
    }

    func benchRoot() { if bench.on, bench.root == nil { bench.root = Date().timeIntervalSince(Self.started) } }

    /// The chat was drawn for the first time: how long since the start, then the burst.
    func benchRendered(drawn: Int) {
        guard bench.on, bench.render == nil else { return }
        bench.render = Date().timeIntervalSince(Self.started)
        bench.drawn = drawn
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            let start = Date()
            for index in 0..<100 {
                handle(Frame(from: .mac, message: .chat(ChatLine(kind: .coordinator, from: "Mochi", text: Self.benchText(index)))))
            }
            bench.burst = Date().timeIntervalSince(start)
            // What a restart would find: the conversation written in the background.
            writer.flush()
            bench.saved = (try? JSONDecoder().decode(Saved.self, from: Data(contentsOf: Self.file)))?.lines.count
            print("MEASURE " + benchState)
        }
    }

    var benchState: String {
        func ms(_ value: TimeInterval?) -> String { value.map { String(format: "%.1f", $0 * 1000) } ?? "-" }
        return Self.marks.joined(separator: " ") + " restore=\(ms(bench.restore)) ready=\(ms(bench.ready)) root=\(ms(bench.root)) render=\(ms(bench.render)) burst=\(ms(bench.burst)) lines=\(lines.count) saved=\(bench.saved.map(String.init) ?? "-") drawn=\(bench.drawn.map(String.init) ?? "-")"
    }

    static func benchText(_ index: Int) -> String {
        "**Answer \(index)**: " + String(repeating: "Mira checked the prices against three competitors and found the shop _cheaper_ on most items. ", count: 15)
    }

    /// 300 lines of a long conversation, as an older run would have written them.
    static func writeBenchConversation(to file: URL) {
        var lines = [ChatLine]()
        let start = Date().addingTimeInterval(-86_400)
        for index in 0..<300 {
            let time = start.addingTimeInterval(Double(index) * 60)
            lines.append(index % 2 == 0 ? ChatLine(kind: .user, from: "Alex", text: "Question \(index): how far is it?", time: time)
                                        : ChatLine(kind: .coordinator, from: "Mochi", text: benchText(index), time: time))
        }
        let saved = Saved(lines: lines, team: nil, macName: "Bench Mac", owner: "Alex", pending: [], unsent: [], deliveredAt: [:], readAt: [:],
                          heard: Date(), refused: [], macInbox: true, freshness: nil, lost: [], attempted: [:], macCloud: true, pairing: nil)
        try? JSONEncoder().encode(saved).write(to: file, options: .atomic)
    }
}
#endif

/// The phone's name as the user sees it on the Mac ("Alex's iPhone" needs an entitlement; the model name does not).
enum UIDeviceName {
    static var current: String {
        #if os(iOS)
        return UIDevice.current.model
        #else
        return Host.current().localizedName ?? "Mac"
        #endif
    }
}

/// The question and its answers in the phone's own language (PromptWording.headline and friends, in MochiLink).
extension Approval {
    var headline: String { headline(t) }
    var subline: String { subline(t) }
}

extension Approval.Option {
    var label: String { label(t) }
}
