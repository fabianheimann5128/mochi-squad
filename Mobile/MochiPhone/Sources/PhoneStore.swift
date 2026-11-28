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
    /// When the Mac was heard from last: the time it wrote its latest frame.
    @Published private(set) var heard: Date?
    /// Answers sent to the Mac whose question it has not closed yet, and when they were sent.
    @Published private(set) var answering = [String: Date]()
    /// The Mac removed this phone; shown once on the start screen.
    @Published var unpairedByMac = false
    /// A look around without a Mac (for people who just installed the app, and for App Review).
    @Published private(set) var demo = false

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
    private var active = true
    private static let secretKey = "pairing"
    private static let tokenKey = "cloudChangeToken"

    init() {
        restore()
        // The widget keeps what it showed (the questions waiting, the last contact) until the Mac reports anew.
        Glance.shared.restore()
        Glance.shared.update(team: team, approvals: nil)
        // The widget learns the last real contact, not the app's start.
        if let heard { Glance.shared.contact(at: heard) }
        // For the App Store screenshots and the UI tests: `-MochiDemo` opens the demo, even on a paired phone,
        // so a test can never tap a real approval.
        if ProcessInfo.processInfo.arguments.contains("-MochiDemo") { startDemo() }
        else if let pairing = Self.loadPairing() { open(pairing) }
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
        if pairing.mac != self.pairing?.mac { lines = []; team = nil; outbox = Outbox(); macInbox = false; freshness = Freshness(); persist() }
        macName = pairing.name
        open(pairing)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        return true
    }

    private func open(_ pairing: Pairing) {
        self.pairing = pairing
        if macName.isEmpty { macName = pairing.name }
        let link = LinkChannel(pairing: pairing, side: .phone, useCloud: CloudLink.available,
                        changeToken: UserDefaults.standard.data(forKey: Self.tokenKey))
        cloudAvailable = false
        link.onCloudAvailability = { [weak self, weak link] available in
            guard let self, let link, self.link === link else { return }
            self.cloudAvailable = available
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
            self.direct = up
            // Proved: what waited goes out the direct way now.
            if up { Task { await self.resendUnsent() } }
        }
        link.onOpen = { [weak self, weak link] in
            guard let self, let link, self.link === link else { return }
            // Every new connection begins with hello: the Mac answers with the conversation and the team, which proves it.
            Task { await self.introduce() }
        }
        self.link = link
        link.start()
        Task { await introduce() }
    }

    /// Says hello and asks for the latest state, the direct way or through iCloud.
    private func introduce() async {
        guard let link else { return }
        let device = UIDeviceName.current
        _ = try? await link.send(.hello(device: device, app: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"))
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
        Self.deletePairing()
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        pairing = nil
        lines = []; team = nil; approvals = []; outbox = Outbox(); answering = [:]; direct = false; heard = nil; macName = ""
        macInbox = false; freshness = Freshness()
        persist()
        Glance.shared.update(team: nil, approvals: [])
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
            await introduce()
        }
    }

    /// The app went to the background: the direct connection is closed, iCloud keeps the messages.
    func sleep() {
        active = false
        link?.stop()
        direct = false
    }

    /// Called on a push from iCloud.
    func fetch() async { await link?.fetch() }

    // MARK: Messages

    func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // Bound to the squad it was written to: a Mac that has switched squads since does not pass it to another team.
        let line = ChatLine(kind: .user, from: owner, text: trimmed, squad: team?.squad)
        lines.append(line)
        if !demo { outbox.pending.insert(line.id) }
        persist()
        if demo { return demoAnswer(to: trimmed) }
        Task { await deliver(line) }
    }

    private func deliver(_ line: ChatLine) async {
        guard outbox.pending.contains(line.id), !outbox.confirmed(line.id), delivering.insert(line.id).inserted else { return }
        defer { delivering.remove(line.id) }
        guard let link else { outbox.sent(line.id, ok: false); persist(); return }
        let ok = (try? await link.send(.chat(line))) ?? false
        guard self.link === link, outbox.pending.contains(line.id) else { return }
        // A receipt that came in meanwhile stays: a failed later attempt does not take it back.
        outbox.sent(line.id, ok: ok)
        persist()
    }

    /// "Try again" on a message that failed or got no word from the Mac. A message the Mac refused (it was written
    /// to another squad) goes out as a new message to the squad shown now.
    func retry(_ line: ChatLine) {
        guard outbox.state(of: line) != .refused else {
            discard(line)
            return send(line.text)
        }
        // Sent again by hand: it counts as young again for the automatic attempts too.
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

    private func handle(_ frame: Frame) {
        // The contact is the time the Mac wrote the frame: a late copy from iCloud does not pass for news.
        let contact = Freshness.heard(heard, frame: frame.sent)
        if contact != heard { heard = contact }
        Glance.shared.contact(at: contact)
        switch frame.message {
        case .receipt(let id, let read, let refused):
            // The Mac's word, with the time it wrote it; only for this phone's own messages.
            guard lines.contains(where: { $0.id == id && $0.kind == .user }) else { break }
            outbox.receipt(id, read: read, refused: refused == true, at: frame.sent)
            persist()
        case .welcome(let mac, let owner, let inbox):
            macName = mac; self.owner = owner
            macInbox = inbox == true
            persist()
        case .history(let history):
            guard freshness.accept("history", sent: frame.sent) else { break }
            merge(history)
        case .chat(let line):
            guard !lines.contains(where: { $0.id == line.id }) else { return }
            lines.append(line)
            lines.sort { $0.time < $1.time }
            persist()
            if !active, line.kind != .user { notify(line) }
        case .snapshot(let snapshot):
            // An older report of the team (it came the slow way) does not replace a newer one.
            guard freshness.accept("snapshot", sent: frame.sent), team.map({ snapshot.time >= $0.time }) ?? true else { break }
            team = snapshot
            persist()
            // Before the Mac's first list of questions in this run, the widget keeps the number it showed.
            Glance.shared.update(team: snapshot, approvals: approvalsKnown ? approvals : nil)
        case .approvals(let list):
            guard freshness.accept("approvals", sent: frame.sent) else { break }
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
            let title = item.options.first { $0.key == option }?.title ?? option
            lines.append(ChatLine(kind: .notice, from: "", text: t("📱 \(item.agent): “\(title)” from the iPhone", "📱 \(item.agent): „\(title)“ vom iPhone")))
            Glance.shared.update(team: team, approvals: approvals)
            return true
        }
        guard let link, (try? await link.send(.answer(approval: approval, option: option))) == true else { return false }
        // On its way, not yet decided: the card stays and says so until the Mac's next list no longer has the question
        // (the Mac took the answer) or brings it back (it refused it). The Mac may be asleep, iCloud slow.
        answering[approval] = Date()
        return true
    }

    /// The answer to this question went out and the Mac has not closed it yet. After two minutes without word the
    /// card is answerable again.
    func isAnswering(_ approval: Approval, now: Date = Date()) -> Bool {
        answering[approval.id].map { now.timeIntervalSince($0) < 120 } == true
    }

    /// Makes a routine of a task: the coordinator does it at this time (days 1 = Monday … 7; empty = daily). `squad` is
    /// the squad the form showed when it opened; the Mac refuses the routine if it has switched squads since.
    func saveRoutine(task: String, hour: Int, minute: Int, days: [Int], squad: (name: String, id: String?)?) async -> Bool {
        if demo {
            let summary = String(format: "%02d:%02d", hour, minute)
            lines.append(ChatLine(kind: .notice, from: "", text: t("🗓 New routine: \(coordinator) · daily at \(summary). You can change it on the Mac.",
                                                                   "🗓 Neue Routine: \(coordinator) · täglich um \(summary). Ändern kannst du sie auf dem Mac.")))
            return true
        }
        return (try? await link?.send(.saveRoutine(task: task, hour: hour, minute: minute, days: days, squad: squad?.name, squadID: squad?.id))) == true
    }

    private func notify(_ approval: Approval) {
        let content = UNMutableNotificationContent()
        content.title = approval.headline
        let body = approval.context.isEmpty ? approval.subline : approval.context
        content.body = body.isEmpty ? t("Open Mochi to answer.", "Öffne Mochi, um zu antworten.") : String(body.prefix(Approval.notificationLimit))
        content.sound = .default
        var info: [String: String] = ["approval": approval.id]
        // Decided from the lock screen only where the notification shows everything there is to decide on: not for a
        // suggestion, whose full task is read in the app, not for a decision with real consequences, and not for a
        // question longer than a notification shows.
        if approval.caution != true, !approval.isIdea, approval.complete, Self.fitsNotification(body), Self.fitsNotification(content.title),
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

    static let approvalCategory = "mochi.approval"
    /// Suggestions had quick actions of their own up to version 1.0; the category is removed on update (App.swift).
    static let oldIdeaCategory = "mochi.idea"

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
        content.body = String(line.text.prefix(300))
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

    private struct Saved: Codable {
        var lines: [ChatLine]; var team: TeamSnapshot?; var macName: String; var owner: String; var pending: Set<UUID>?; var unsent: Set<UUID>?
        /// Receipts and the last contact with the Mac (optional, so older saved states still read).
        var deliveredAt: [UUID: Date]?; var readAt: [UUID: Date]?; var heard: Date?
        var refused: Set<UUID>?; var macInbox: Bool?; var freshness: Freshness?
    }

    private static var file: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("conversation.json")
    }

    private func persist() {
        guard !demo else { return }
        // The latest lines, and own messages still on their way (for a week at most); confirmed ones leave with the
        // window, also routine keywords that never show up in the Mac's history.
        let kept = outbox.kept(lines)
        if kept.count != lines.count { lines = kept }
        var box = outbox
        box.prune(to: kept)
        if box != outbox { outbox = box }
        let saved = Saved(lines: kept, team: team, macName: macName, owner: owner, pending: box.pending, unsent: box.unsent,
                          deliveredAt: box.deliveredAt, readAt: box.readAt, heard: heard,
                          refused: box.refused, macInbox: macInbox, freshness: freshness)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: Self.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            savedHeard = heard
        }
    }

    private func restore() {
        guard let data = try? Data(contentsOf: Self.file), let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        outbox = Outbox(pending: saved.pending ?? Set(saved.lines.filter { $0.kind == .user }.map(\.id)), unsent: saved.unsent ?? [],
                        deliveredAt: saved.deliveredAt ?? [:], readAt: saved.readAt ?? [:], refused: saved.refused ?? [])
        lines = saved.lines; team = saved.team; macName = saved.macName; owner = saved.owner
        heard = saved.heard; savedHeard = saved.heard
        macInbox = saved.macInbox ?? false; freshness = saved.freshness ?? Freshness()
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

extension Approval {
    /// The question in the phone's own language where the Mac says what kind it is; otherwise the Mac's wording.
    var headline: String {
        if isIdea { return t("\(agent) has an idea", "\(agent) hat eine Idee") }
        switch kind {
        case "folder": return t("May \(agent) work in this folder?", "Darf \(agent) in diesem Ordner arbeiten?")
        case "fullAccess": return t("Give \(agent) full access?", "\(agent) Vollzugriff geben?")
        default:
            return title ?? (permission ? t("\(agent) needs your permission", "\(agent) braucht deine Erlaubnis")
                                        : t("\(agent) has a question", "\(agent) hat eine Rückfrage"))
        }
    }

    var subline: String {
        if isIdea { return t("Nothing happens until you say yes.", "Es passiert nichts, bis du Ja sagst.") }
        switch kind {
        case "folder":
            guard let folder else { return explanation ?? "" }
            let name = URL(fileURLWithPath: folder).lastPathComponent
            return t("\(agent) wants to read and change files in “\(name)”. Say yes if this is your squad's folder and you know what is in it.",
                     "\(agent) möchte Dateien in „\(name)“ lesen und ändern. Sag Ja, wenn das der Ordner deines Squads ist und du weißt, was darin liegt.")
        case "fullAccess":
            return t("You chose full access for \(agent) in its settings. It will then change files and run commands without asking you first. If you are unsure, say no and choose “Edit in the folder” instead.",
                     "Du hast für \(agent) in den Einstellungen Vollzugriff gewählt. Dann ändert \(agent) Dateien und führt Befehle aus, ohne vorher zu fragen. Wenn du unsicher bist, sag Nein und wähle stattdessen „Im Ordner ändern“.")
        default:
            return explanation ?? (permission ? t("Read what is planned, then decide.", "Lies kurz, was geplant ist, und entscheide.")
                                              : t("Choose an answer.", "Wähle eine Antwort."))
        }
    }
}
