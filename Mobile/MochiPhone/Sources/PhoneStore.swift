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
    /// Lines written here that could not be sent yet.
    @Published private(set) var unsent = Set<UUID>()
    /// When the Mac took a message, and when the coordinator took it up (began working on it).
    @Published private(set) var deliveredAt = [UUID: Date]()
    @Published private(set) var readAt = [UUID: Date]()

    /// Under the user's own messages, like in a messenger: on its way, delivered to the Mac, read by the coordinator.
    enum Receipt: Equatable { case sending, failed, delivered(Date?), read(Date?) }

    func receipt(for line: ChatLine) -> Receipt {
        if unsent.contains(line.id) { return .failed }
        if pending.contains(line.id) && deliveredAt[line.id] == nil { return .sending }
        // Read: the coordinator answered after it, or started working on it.
        if let answer = lines.first(where: { $0.kind == .coordinator && $0.time > line.time }) { return .read(readAt[line.id] ?? answer.time) }
        if let read = readAt[line.id] { return .read(read) }
        return .delivered(deliveredAt[line.id])
    }
    @Published private(set) var team: TeamSnapshot?
    /// Questions of the agents' programs that wait for an answer.
    @Published private(set) var approvals = [Approval]()
    /// True while the phone talks to the Mac directly in the same Wi-Fi.
    @Published private(set) var direct = false
    @Published private(set) var cloudAvailable = false
    /// When the Mac was heard from last.
    @Published private(set) var heard: Date?
    /// The Mac removed this phone; shown once on the start screen.
    @Published var unpairedByMac = false
    /// A look around without a Mac (for people who just installed the app, and for App Review).
    @Published private(set) var demo = false

    private var pending = Set<UUID>()
    /// Questions a notification was shown for, so each is announced once.
    private var announced = Set(UserDefaults.standard.stringArray(forKey: "announcedApprovals") ?? [])
    private var delivering = Set<UUID>()
    private var link: LinkChannel?
    private var active = true
    private static let secretKey = "pairing"
    private static let tokenKey = "cloudChangeToken"

    init() {
        restore()
        Glance.shared.update(team: team, approvals: [])
        // For the App Store screenshots and the UI tests: `-MochiDemo` opens the demo, even on a paired phone,
        // so a test can never tap a real approval.
        if ProcessInfo.processInfo.arguments.contains("-MochiDemo") { startDemo() }
        else if let pairing = Self.loadPairing() { open(pairing) }
    }

    var paired: Bool { pairing != nil }
    var coordinator: String { team?.coordinator ?? "Mochi" }
    var coordinatorAvatar: String { team?.members.first(where: \.coordinator)?.avatar ?? MochiLook.coordinator.key }
    var coordinatorWorking: Bool { team?.members.first(where: \.coordinator)?.working == true }
    /// The user's message is the last word and no question waits: an answer is on its way. Right after sending,
    /// before the Mac reports the coordinator as working, the chat shows that something happens.
    var awaitingAnswer: Bool {
        guard approvals.isEmpty, let last = lines.last(where: { $0.kind != .notice }), last.kind == .user else { return false }
        return Date().timeIntervalSince(last.time) < 300 && !unsent.contains(last.id)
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
        if pairing.mac != self.pairing?.mac { lines = []; team = nil; pending = []; unsent = []; persist() }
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
            self.direct = up
            // Every new connection begins with hello: the Mac then sends the conversation and the team.
            if up { Task { await self.introduce() } }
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
        lines = []; team = nil; approvals = []; pending = []; unsent = []; direct = false; heard = nil; macName = ""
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
        let line = ChatLine(kind: .user, from: owner, text: trimmed)
        lines.append(line)
        if !demo { pending.insert(line.id) }
        persist()
        if demo { return demoAnswer(to: trimmed) }
        Task { await deliver(line) }
    }

    private func deliver(_ line: ChatLine) async {
        guard pending.contains(line.id), delivering.insert(line.id).inserted else { return }
        defer { delivering.remove(line.id) }
        guard let link else { unsent.insert(line.id); persist(); return }
        let ok = (try? await link.send(.chat(line))) ?? false
        guard self.link === link, pending.contains(line.id) else { return }
        if ok { unsent.remove(line.id); deliveredAt[line.id] = Date() } else { unsent.insert(line.id) }
        persist()
    }

    func retry(_ line: ChatLine) { Task { await deliver(line) } }

    private func resendUnsent() async {
        for line in lines where unsent.contains(line.id) { await deliver(line) }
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
        heard = Date()
        Glance.shared.contact()
        switch frame.message {
        case .welcome(let mac, let owner):
            macName = mac; self.owner = owner
        case .history(let history):
            merge(history)
        case .chat(let line):
            guard !lines.contains(where: { $0.id == line.id }) else { return }
            lines.append(line)
            lines.sort { $0.time < $1.time }
            persist()
            if !active, line.kind != .user { notify(line) }
        case .snapshot(let snapshot):
            team = snapshot
            // The coordinator took up the latest message: it counts as read from now on.
            if coordinatorWorking, let last = lines.last(where: { $0.kind != .notice }), last.kind == .user,
               readAt[last.id] == nil, !pending.contains(last.id) || deliveredAt[last.id] != nil {
                readAt[last.id] = Date()
            }
            persist()
            Glance.shared.update(team: snapshot, approvals: approvals)
        case .approvals(let list):
            receive(approvals: list)
        case .unpair:
            let old = link
            forget()
            Task { await old?.clear() }
            unpairedByMac = true
        default:
            break
        }
    }

    private func receive(approvals list: [Approval]) {
        approvals = list
        let ids = Set(list.map(\.id))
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
        approvals.removeAll { $0.id == approval }
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["approval-" + approval])
        Glance.shared.update(team: team, approvals: approvals)
        return true
    }

    /// Makes a routine of a task: the coordinator does it at this time (days 1 = Monday … 7; empty = daily).
    func saveRoutine(task: String, hour: Int, minute: Int, days: [Int]) async -> Bool {
        if demo {
            let summary = String(format: "%02d:%02d", hour, minute)
            lines.append(ChatLine(kind: .notice, from: "", text: t("🗓 New routine: \(coordinator) · daily at \(summary). You can change it on the Mac.",
                                                                   "🗓 Neue Routine: \(coordinator) · täglich um \(summary). Ändern kannst du sie auf dem Mac.")))
            return true
        }
        return (try? await link?.send(.saveRoutine(task: task, hour: hour, minute: minute, days: days))) == true
    }

    private func notify(_ approval: Approval) {
        let content = UNMutableNotificationContent()
        content.title = approval.isIdea ? t("\(approval.agent) has an idea", "\(approval.agent) hat eine Idee")
            : approval.title ?? (approval.permission ? t("\(approval.agent) needs your permission", "\(approval.agent) braucht deine Erlaubnis")
                                                    : t("\(approval.agent) has a question", "\(approval.agent) hat eine Rückfrage"))
        let body = approval.context.isEmpty ? (approval.explanation ?? "") : approval.context
        content.body = body.isEmpty ? t("Open Mochi to answer.", "Öffne Mochi, um zu antworten.") : String(body.prefix(300))
        content.sound = .default
        var info: [String: String] = ["approval": approval.id]
        // A decision with real consequences is not answered from the lock screen: the app shows the whole explanation.
        if approval.caution != true, let allow = approval.allowOption, let deny = approval.denyOption {
            content.categoryIdentifier = approval.isIdea ? Self.ideaCategory : Self.approvalCategory
            info["allow"] = allow.key; info["deny"] = deny.key
        }
        content.userInfo = info
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "approval-" + approval.id, content: content, trigger: nil))
    }

    static let approvalCategory = "mochi.approval"
    /// A suggestion: "Do it" and "No" on the notification, "Later" in the app.
    static let ideaCategory = "mochi.idea"

    /// The Mac's history is the truth; lines written here that it does not have yet stay.
    private func merge(_ history: [ChatLine]) {
        pending.subtract(history.map(\.id))
        unsent.formIntersection(pending)
        lines = ChatLine.merging(history: history, local: lines, pending: pending)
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

    private struct Saved: Codable { var lines: [ChatLine]; var team: TeamSnapshot?; var macName: String; var owner: String; var pending: Set<UUID>?; var unsent: Set<UUID>? }

    private static var file: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("conversation.json")
    }

    private func persist() {
        guard !demo else { return }
        let retained = Set(lines.suffix(300).map(\.id)).union(pending)
        let saved = Saved(lines: lines.filter { retained.contains($0.id) }, team: team, macName: macName, owner: owner, pending: pending, unsent: unsent)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: Self.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    private func restore() {
        guard let data = try? Data(contentsOf: Self.file), let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        pending = saved.pending ?? Set(saved.lines.filter { $0.kind == .user }.map(\.id))
        unsent = saved.unsent ?? []
        lines = saved.lines; team = saved.team; macName = saved.macName; owner = saved.owner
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
