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
    @Published private(set) var team: TeamSnapshot?
    /// True while the phone talks to the Mac directly in the same Wi-Fi.
    @Published private(set) var direct = false
    /// When the Mac was heard from last.
    @Published private(set) var heard: Date?
    /// The Mac removed this phone; shown once on the start screen.
    @Published var unpairedByMac = false
    /// A look around without a Mac (for people who just installed the app, and for App Review).
    @Published private(set) var demo = false

    private var link: LinkChannel?
    private var active = true
    private static let secretKey = "pairing"
    private static let tokenKey = "cloudChangeToken"

    init() {
        restore()
        if let pairing = Self.loadPairing() { open(pairing) }
    }

    var paired: Bool { pairing != nil }
    var coordinator: String { team?.coordinator ?? "Mochi" }
    var coordinatorAvatar: String { team?.members.first(where: \.coordinator)?.avatar ?? "mochi" }
    var coordinatorWorking: Bool { team?.members.first(where: \.coordinator)?.working == true }

    // MARK: Pairing

    /// Takes a scanned or pasted code. False if it is no Mochi Squad code.
    @discardableResult
    func pair(text: String) -> Bool {
        guard let pairing = Pairing(text: text) else { return false }
        pair(pairing)
        return true
    }

    @discardableResult
    func pair(url: URL) -> Bool {
        guard let pairing = Pairing(url: url) else { return false }
        pair(pairing)
        return true
    }

    private func pair(_ pairing: Pairing) {
        link?.stop()
        demo = false
        unpairedByMac = false
        guard Self.savePairing(pairing) else { return }
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        if pairing.mac != self.pairing?.mac { lines = []; team = nil; unsent = []; persist() }
        macName = pairing.name
        open(pairing)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func open(_ pairing: Pairing) {
        self.pairing = pairing
        if macName.isEmpty { macName = pairing.name }
        let link = LinkChannel(pairing: pairing, side: .phone, useCloud: CloudLink.available,
                        changeToken: UserDefaults.standard.data(forKey: Self.tokenKey))
        link.onTokenChange = { token in UserDefaults.standard.set(token, forKey: Self.tokenKey) }
        link.onMessage = { [weak self] frame in self?.handle(frame) }
        link.onDirect = { [weak self] up in
            guard let self else { return }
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
                await old.clear()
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
        lines = []; team = nil; unsent = []; direct = false; heard = nil; macName = ""
        persist()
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
        persist()
        if demo { return demoAnswer(to: trimmed) }
        Task { await deliver(line) }
    }

    private func deliver(_ line: ChatLine) async {
        guard let link else { unsent.insert(line.id); return }
        let ok = (try? await link.send(.chat(line))) ?? false
        if ok { unsent.remove(line.id) } else { unsent.insert(line.id) }
    }

    func retry(_ line: ChatLine) { Task { await deliver(line) } }

    private func resendUnsent() async {
        for line in lines where unsent.contains(line.id) { await deliver(line) }
    }

    func startRoutine(_ routine: TeamSnapshot.Routine) {
        if demo {
            lines.append(ChatLine(kind: .notice, from: "", text: t("▶︎ Started: \(routine.agent) · \(routine.summary). The result follows here.",
                                                                   "▶︎ Gestartet: \(routine.agent) · \(routine.summary). Das Ergebnis kommt hierher.")))
            return
        }
        Task { _ = try? await link?.send(.startRoutine(routine.id)) }
    }

    func refresh() async {
        if demo { return }
        await link?.fetch()
        _ = try? await link?.send(.refresh)
    }

    private func handle(_ frame: Frame) {
        heard = Date()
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
            persist()
        case .unpair:
            forget()
            unpairedByMac = true
        default:
            break
        }
    }

    /// The Mac's history is the truth; lines written here that it does not have yet stay.
    private func merge(_ history: [ChatLine]) {
        let known = Set(history.map(\.id))
        let mine = lines.filter { !known.contains($0.id) && ($0.kind == .user || unsent.contains($0.id)) && $0.time > (history.first?.time ?? .distantPast) }
        lines = (history + mine).sorted { $0.time < $1.time }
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
            .init(id: UUID(), name: "Mochi", job: t("Coordinator", "Koordinator"), avatar: "mochi", working: false, coordinator: true),
            .init(id: UUID(), name: "Mira", job: t("Research", "Recherche"), avatar: "mira", working: true, coordinator: false),
            .init(id: UUID(), name: "Otto", job: t("Developer", "Entwickler"), avatar: "otto", working: false, coordinator: false),
        ], routines: [
            .init(id: "demo1", agent: "Mira", summary: t("daily at 08:00", "täglich um 08:00"), task: t("Check the competitors' prices", "Preise der Konkurrenz prüfen"), running: false),
            .init(id: "demo2", agent: "Otto", summary: t("every 6 hours", "alle 6 Stunden"), task: t("Run the shop's tests", "Die Tests des Shops ausführen"), running: false),
        ])
        lines = [
            ChatLine(kind: .user, from: owner, text: t("How far is the new product page?", "Wie weit ist die neue Produktseite?"), time: now.addingTimeInterval(-600)),
            ChatLine(kind: .coordinator, from: "Mochi", text: t("Otto finished the layout an hour ago. Mira is checking the texts against the competitors right now; I'll tell you when she is done.",
                                                               "Otto hat das Layout vor einer Stunde fertig gemacht. Mira prüft gerade die Texte gegen die Konkurrenz; ich sag dir Bescheid, wenn sie fertig ist."),
                     time: now.addingTimeInterval(-590)),
        ]
    }

    func endDemo() {
        demo = false
        lines = []; team = nil; owner = ""; macName = ""
    }

    private func demoAnswer(to text: String) {
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            lines.append(ChatLine(kind: .coordinator, from: "Mochi", text: t("This is the demo. Once your Mac is connected, I answer here for real and hand out the work to your agents.",
                                                                            "Das ist die Demo. Sobald dein Mac verbunden ist, antworte ich hier wirklich und verteile die Arbeit an deine Agenten.")))
        }
    }

    // MARK: Storage

    private struct Saved: Codable { var lines: [ChatLine]; var team: TeamSnapshot?; var macName: String; var owner: String }

    private static var file: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("conversation.json")
    }

    private func persist() {
        guard !demo else { return }
        let saved = Saved(lines: Array(lines.suffix(300)), team: team, macName: macName, owner: owner)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: Self.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    private func restore() {
        guard let data = try? Data(contentsOf: Self.file), let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        lines = saved.lines; team = saved.team; macName = saved.macName; owner = saved.owner
    }

    // The pairing's secret lives in the keychain, on this device only.
    private static func query() -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "dev.mochisquad.phone", kSecAttrAccount as String: secretKey]
    }

    private static func savePairing(_ pairing: Pairing) -> Bool {
        guard let data = try? JSONEncoder().encode(pairing) else { return false }
        SecItemDelete(query() as CFDictionary)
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

/// The phone's name as the user sees it on the Mac ("Fabian's iPhone" needs an entitlement; the model name does not).
enum UIDeviceName {
    static var current: String {
        #if os(iOS)
        return UIDevice.current.model
        #else
        return Host.current().localizedName ?? "Mac"
        #endif
    }
}
