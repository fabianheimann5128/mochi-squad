import Foundation
import MochiLink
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

    @Published private(set) var pairing: Pairing?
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
    /// A look around without a Mac (for people who just installed the app, and for App Review).
    @Published private(set) var demo = false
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
    /// The conversation is written in the background, the latest state wins.
    private let writer = ConversationWriter()
    private static let secretKey = "pairing"
    private static let tokenKey = "cloudChangeToken"

    init() {
        #if DEBUG
        Self.mark("init")
        let restoring = Date()
        if ProcessInfo.processInfo.arguments.contains("-MochiBench") { Self.writeBenchConversation(to: Self.file) }
        #endif
        restore()
        #if DEBUG
        bench.restore = Date().timeIntervalSince(restoring)
        Self.mark("restored")
        #endif
        // The widget keeps what it showed (the questions waiting, the last contact) until the Mac reports anew.
        Glance.shared.restore()
        #if DEBUG
        Self.mark("glanceRestored")
        #endif
        Glance.shared.update(team: team, approvals: nil)
        #if DEBUG
        Self.mark("glanceUpdated")
        #endif
        // The widget learns the last real contact, not the app's start.
        if let heard { Glance.shared.contact(at: heard) }
        #if DEBUG
        Self.mark("contact")
        #endif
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
        else if let pairing = Self.loadPairing() {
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
    /// "… is thinking": after the user's own message only once the Mac confirmed it; otherwise while the Mac's
    /// latest word, not older than a few minutes, says the coordinator is working.
    var thinking: Bool {
        outbox.thinking(lines: lines, questionsWait: !approvals.isEmpty, coordinatorWorking: coordinatorWorking, heard: heard)
    }

    // MARK: Pairing

    /// Takes a scanned or pasted code. False if it is no Mochi Squad code.
    @discardableResult
    func pair(text: String) -> Bool {
        guard let pairing = Pairing(text: text) else { return false }
        return pair(pairing)
    }

    @discardableResult
    func pair(url: URL) -> Bool {
        guard let pairing = Pairing(url: url) else { return false }
        return pair(pairing)
    }

    private func pair(_ pairing: Pairing) -> Bool {
        guard Self.savePairing(pairing) else { return false }
        link?.stop()
        demo = false
        unpairedByMac = false
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        // Another Mac: nothing of the previous one stays on screen, in the notifications or in the widget (I12).
        if pairing.mac != self.pairing?.mac { resetForNewMac(); persist() }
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
        if throughCloud { cloudHello = now }
        let device = UIDeviceName.current
        // This phone binds every message to the squad it shows (and sends none before it knows one).
        _ = try? await link.send(.hello(device: device, app: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0",
                                        binds: true))
        await resendUnsent()
    }

    func unpair() {
        let old = link
        link = nil
        if let old {
            Task {
                _ = try? await old.send(.unpair)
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
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: announced.map { "approval-" + $0 })
        center.removePendingNotificationRequests(withIdentifiers: announced.map { "approval-" + $0 })
        announced = []
        UserDefaults.standard.removeObject(forKey: "announcedApprovals")
        Glance.shared.reset()
    }

    // MARK: Life cycle

    /// The app came to the front: look for the Mac again and fetch what came through iCloud.
    func wake() {
        active = true
        UNUserNotificationCenter.current().setBadgeCount(0)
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
                // What found no way before (iCloud was off or busy) goes again on its own.
                if !self.outbox.unsent.isEmpty { await self.resendUnsent() }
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
    }

    /// Called on a push from iCloud.
    func fetch() async { await link?.fetch() }

    // MARK: Messages

    /// Paired, but the Mac has not said yet which squad it is in (right after pairing): nothing is sent until then,
    /// so a message cannot reach a squad it was not written for (finding I11). An older Mac's team has no squad id
    /// and is no reason to wait.
    var awaitingSquad: Bool { paired && !demo && team == nil }

    /// False if nothing was sent: empty, or the squad is not known yet (the caller keeps the draft).
    @discardableResult
    func send(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !awaitingSquad else { return false }
        // Bound to the squad it was written to: a Mac that has switched squads since does not pass it to another team.
        let line = ChatLine(kind: .user, from: owner, text: trimmed, squad: team?.squad)
        lines.append(line)
        if !demo { outbox.pending.insert(line.id) }
        persist()
        if demo { demoAnswer(to: trimmed); return true }
        Task { await deliver(line) }
        return true
    }

    private func deliver(_ line: ChatLine) async {
        guard outbox.pending.contains(line.id), !outbox.confirmed(line.id), delivering.insert(line.id).inserted else { return }
        defer { delivering.remove(line.id) }
        #if DEBUG
        if fixture { let ok = await transmit(.chat(line)); outbox.sent(line.id, ok: ok); return }
        #endif
        guard let link else { outbox.sent(line.id, ok: false); persist(); return }
        let ok = (try? await link.send(.chat(line))) ?? false
        guard self.link === link, outbox.pending.contains(line.id) else { return }
        // A receipt that came in meanwhile stays: a failed later attempt does not take it back. A Mac that does not
        // read iCloud cannot get it away from home: "not sent" at once, and it goes again in the same Wi-Fi.
        outbox.sent(line.id, ok: ok && reachable)
        persist()
    }

    /// "Try again" on a message that failed or got no word from the Mac. A message the Mac refused (it was written
    /// to another squad) goes out as a new message to the squad shown now.
    /// A message the Mac could not pass on (lost) is sent as a new one as well: the Mac remembers the old one's state.
    func retry(_ line: ChatLine) {
        let state = outbox.state(of: line)
        guard state != .refused, state != .lost else {
            guard !awaitingSquad else { return }
            discard(line)
            send(line.text)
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
        persist()
    }

    /// On a new connection: what failed, and, to a Mac that remembers what it has, what went out but was never
    /// confirmed (it may have gone through iCloud the Mac does not read, or into a connection that was already gone).
    /// Older than half an hour, nothing goes again by itself: the message says so and offers "try again".
    private func resendUnsent() async {
        for line in outbox.toResend(lines, inbox: macInbox) { await deliver(line) }
    }

    func startRoutine(_ routine: TeamSnapshot.Routine) async -> Bool {
        if demo, let team {
            let routines = team.routines.map { item in
                TeamSnapshot.Routine(id: item.id, agent: item.agent, summary: item.summary,
                                     task: item.task, running: item.running || item.id == routine.id)
            }
            self.team = TeamSnapshot(project: team.project, coordinator: team.coordinator, members: team.members, routines: routines)
            lines.append(ChatLine(kind: .notice, from: "", text: t("▶︎ Started: \(routine.agent) · \(routine.summary). The result follows here.",
                                                                   "▶︎ Gestartet: \(routine.agent) · \(routine.summary). Das Ergebnis kommt hierher.")))
            return true
        }
        return (try? await link?.send(.startRoutine(routine.id))) == true
    }

    func refresh() async {
        if demo { return }
        await link?.fetch()
        _ = try? await link?.send(.refresh)
    }

    func handle(_ frame: Frame) {
        // The contact is the time the Mac wrote the frame: a late copy from iCloud does not pass for news.
        let contact = Freshness.heard(heard, frame: frame.sent)
        if contact != heard { heard = contact }
        Glance.shared.contact(at: contact)
        switch frame.message {
        case .receipt(let id, let read, let refused, let failed):
            // The Mac's word, with the time it wrote it; only for this phone's own messages.
            guard lines.contains(where: { $0.id == id && $0.kind == .user }) else { break }
            outbox.receipt(id, read: read, refused: refused == true, failed: failed == true, at: frame.sent)
            persist()
        case .welcome(let mac, let owner, let inbox, let cloud):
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
        if !active { for approval in list where !announced.contains(approval.id) { notify(approval) } }
        announced = ids
        UserDefaults.standard.set(Array(ids), forKey: "announcedApprovals")
        Glance.shared.update(team: team, approvals: list)
    }

    /// Answers a waiting question. False if the Mac could not be reached; the question then stays.
    func answer(_ approval: String, option: String) async -> Bool {
        guard let item = approvals.first(where: { $0.id == approval }) else {
            // Answered from a notification before the list arrived: the Mac decides whether it is still open.
            guard !demo else { return false }
            return (try? await link?.send(.answer(approval: approval, option: option))) == true
        }
        if demo {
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
    func saveRoutine(task: String, hour: Int, minute: Int, days: [Int], squad: (name: String, id: String?)) async -> Bool {
        if demo {
            let summary = String(format: "%02d:%02d", hour, minute)
            lines.append(ChatLine(kind: .notice, from: "", text: t("🗓 New routine: \(coordinator) · daily at \(summary). You can change it on the Mac.",
                                                                   "🗓 Neue Routine: \(coordinator) · täglich um \(summary). Ändern kannst du sie auf dem Mac.")))
            return true
        }
        return await transmit(.saveRoutine(task: task, hour: hour, minute: minute, days: days, squad: squad.name, squadID: squad.id))
    }

    /// Sends one message to the Mac; false if it found no way.
    private func transmit(_ message: LinkMessage) async -> Bool {
        #if DEBUG
        if fixture { fixtureSent.append(Self.describe(message)); return reachable }
        #endif
        guard let link else { return false }
        let sent = (try? await link.send(message)) == true
        return sent && reachable
    }

    /// The Mac can be reached now: directly, or through iCloud unless it said it does not read it.
    var reachable: Bool { direct || macCloud != false }

    private func notify(_ approval: Approval) {
        let content = UNMutableNotificationContent()
        content.title = approval.headline
        let shown = approval.shownContext(t)
        var body = shown.isEmpty ? approval.subline : shown
        // A folder question names the whole folder: two folders can share their last part (finding I05).
        if approval.promptKind == .folder, let folder = approval.folder { body += "\n" + folder }
        content.body = body.isEmpty ? t("Open Mochi to answer.", "Öffne Mochi, um zu antworten.") : String(body.prefix(Approval.notificationLimit))
        content.sound = .default
        var info: [String: String] = ["approval": approval.id]
        // Decided from the lock screen only where the notification shows everything there is to decide on: not for a
        // suggestion, whose full task is read in the app, not for a decision with real consequences, not for a
        // question longer than a notification shows, and not for a folder (decided in the app, on its path; an older
        // Mac still sends the marks for it).
        if approval.caution != true, !approval.isIdea, approval.complete, approval.promptKind != .folder,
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

    private func notify(_ line: ChatLine) {
        let content = UNMutableNotificationContent()
        content.title = line.kind == .coordinator ? line.from : "Mochi Squad"
        content.body = String(line.shown(t).prefix(300))
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: line.id.uuidString, content: content, trigger: nil))
    }

    // MARK: Demo

    /// Shows what the app does, with a made-up team, until a Mac is paired.
    func startDemo() {
        demo = true
        owner = t("You", "Du")
        macName = "MacBook"
        let now = Date()
        team = TeamSnapshot(project: "Shop", coordinator: "Mochi", members: [
            .init(id: UUID(), name: "Mochi", job: t("Coordinator", "Koordinator"), avatar: MochiLook.coordinator.key, working: false, coordinator: true),
            .init(id: UUID(), name: "Mira", job: t("Research", "Recherche"), avatar: MochiLook(build: .classic, top: .bunny, eyes: .happy, extra: .glasses, hex: "FFC43D").key, working: true, coordinator: false),
            .init(id: UUID(), name: "Otto", job: t("Developer", "Entwickler"), avatar: MochiLook(build: .chubby, top: .propeller, eyes: .wink, extra: .none, hex: "9B7BFF").key, working: false, coordinator: false),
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
        Glance.shared.update(team: team, approvals: approvals)
    }

    func endDemo() {
        demo = false
        lines = []; team = nil; approvals = []; owner = ""; macName = ""
        Glance.shared.update(team: nil, approvals: [])
    }

    private func demoAnswer(to text: String) {
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            guard demo else { return }
            let answer = t("This is the demo. Once your Mac is connected, I answer here for real and hand out the work to your agents.",
                           "Das ist die Demo. Sobald dein Mac verbunden ist, antworte ich hier wirklich und verteile die Arbeit an deine Agenten.")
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
        let saved = Saved(lines: kept, team: team, macName: macName, owner: owner, pending: box.pending, unsent: box.unsent,
                          deliveredAt: box.deliveredAt, readAt: box.readAt, heard: heard,
                          refused: box.refused, macInbox: macInbox, freshness: freshness, lost: box.lost, attempted: box.attempted,
                          macCloud: macCloud)
        // Encoded and written off the main thread; several changes in a row are written once.
        writer.write(saved, to: Self.file)
        savedHeard = heard
    }

    private func restore() {
        guard let data = try? Data(contentsOf: Self.file), let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        outbox = Outbox(pending: saved.pending ?? Set(saved.lines.filter { $0.kind == .user }.map(\.id)), unsent: saved.unsent ?? [],
                        deliveredAt: saved.deliveredAt ?? [:], readAt: saved.readAt ?? [:], refused: saved.refused ?? [],
                        lost: saved.lost ?? [], attempted: saved.attempted ?? [:])
        lines = saved.lines; team = saved.team; macName = saved.macName; owner = saved.owner
        heard = saved.heard; savedHeard = saved.heard
        macInbox = saved.macInbox ?? false; freshness = saved.freshness ?? Freshness(); macCloud = saved.macCloud
    }

    // The pairing's secret lives in the keychain, on this device only.
    private static func query() -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "dev.mochisquad.phone", kSecAttrAccount as String: secretKey]
    }

    private static func savePairing(_ pairing: Pairing) -> Bool {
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
        return true
        #else
        return false
        #endif
    }

    #if DEBUG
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
        case "welcome":
            handle(Frame(from: .mac, message: .welcome(mac: "Other Mac", owner: "Alex", inbox: true)))
            handle(Frame(from: .mac, message: .snapshot(team("Third", "third-squad"))))
        default: break
        }
    }

    /// What a frame says, short enough for a test to read it.
    fileprivate static func describe(_ message: LinkMessage) -> String {
        switch message {
        case .saveRoutine(let task, _, _, _, let squad, let id): return "routine|\(task)|\(squad ?? "")|\(id ?? "")"
        case .answer(let approval, let option): return "answer|\(approval)|\(option)"
        case .chat(let line): return "chat|\(line.text)|\(line.squad ?? "")"
        default: return "other"
        }
    }

    /// For the UI tests: the last frame that would have gone out, the widget's contact and what is shown.
    var fixtureState: String {
        let heard = Glance.shared.current?.heard != nil ? "heard" : "unheard"
        return [fixtureSent.last ?? "-", heard, macName, team?.project ?? "-", "\(approvals.count)", "\(lines.count)"].joined(separator: " · ")
    }
    #endif
}

/// Writes the conversation in the background: the main thread only hands over the state, and when several changes
/// come in a row (a history, a burst of answers) only the latest is written.
final class ConversationWriter: @unchecked Sendable {
    private let queue = DispatchQueue(label: "mochi.phone.conversation", qos: .utility)
    private let lock = NSLock()
    private var waiting: (any Encodable & Sendable, URL)?

    func write(_ value: some Encodable & Sendable, to file: URL) {
        let first = lock.withLock { () -> Bool in
            defer { waiting = (value, file) }
            return waiting == nil
        }
        guard first else { return }
        queue.async { [self] in drain() }
    }

    /// Waits until everything handed over is on disk (before the app is suspended, and in tests).
    func flush() { queue.sync { drain() } }

    private func drain() {
        guard let (value, file) = lock.withLock({ () -> (any Encodable & Sendable, URL)? in
            defer { waiting = nil }
            return waiting
        }) else { return }
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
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
                          heard: Date(), refused: [], macInbox: true, freshness: nil, lost: [], attempted: [:], macCloud: true)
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
