import Foundation
import MochiLink

/// A line of the conversation as the iPhone app gets it (the app's own `ChatLine` is a line of a client history).
typealias PhoneLine = MochiLink.ChatLine

/// The Mochi app on the user's iPhone. Pairing is one QR code: it carries a secret that only this Mac and that phone
/// know. From then on they talk directly in the same network, and through the user's own iCloud elsewhere; every
/// message is encrypted end to end, and no server of Mochi Squad is involved.
@MainActor final class PhoneLink: ObservableObject {
    enum State: Equatable {
        /// Not set up.
        case off
        /// The code is shown and waits to be scanned.
        case waiting(URL)
        /// Paired; `direct` while the phone is connected in the same network.
        case paired(device: String, direct: Bool)
    }

    @Published private(set) var state = State.off
    /// What the user writes on the phone.
    var onMessage: ((PhoneLine) -> Void)?
    var onStartRoutine: ((String) -> Void)?
    /// The phone answers a waiting question of an agent's program.
    var onAnswer: ((_ approval: String, _ option: String) -> Void)?
    /// The phone makes a routine out of a task.
    var onSaveRoutine: ((_ task: String, _ hour: Int, _ minute: Int, _ days: [Int]) -> Void)?
    /// Questions that wait for the user, filled in by the hub.
    var approvals: () -> [Approval] = { [] }
    /// History and team for the phone, filled in by the hub.
    var history: () -> [PhoneLine] = { [] }
    var snapshot: () -> TeamSnapshot? = { nil }

    private let settings: SettingsStore
    private let secrets: Secrets
    private var link: LinkChannel?
    private var poll: Task<Void, Never>?
    private static let secretName = "phone-link-secret"
    private static let tokenKey = "phoneLinkChangeToken"

    /// Where the shared secret is kept: the keychain, or a stand-in in tests.
    struct Secrets {
        static func testStore(bundleID: String?, directory: String?) -> Secrets? {
            guard bundleID == "dev.mochisquad.test", let directory, directory.hasPrefix("/") else { return nil }
            let folder = URL(fileURLWithPath: directory, isDirectory: true)
            return Secrets(read: { name in
                try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
            }, save: { value, name in
                do {
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                            attributes: [.posixPermissions: 0o700])
                    let temporary = folder.appendingPathComponent(UUID().uuidString)
                    defer { try? FileManager.default.removeItem(at: temporary) }
                    guard FileManager.default.createFile(atPath: temporary.path, contents: Data(value.utf8),
                                                         attributes: [.posixPermissions: 0o600]) else { return false }
                    return rename(temporary.path, folder.appendingPathComponent(name).path) == 0
                } catch { return false }
            }, delete: { name in try? FileManager.default.removeItem(at: folder.appendingPathComponent(name)) })
        }

        var read: (String) -> String? = Keychain.read
        var save: (String, String) -> Bool = { Keychain.save($0, as: $1) }
        var delete: (String) -> Void = Keychain.delete
    }

    init(settings: SettingsStore, secrets: Secrets? = nil, useCloud: Bool = CloudLink.available) {
        self.settings = settings
        self.secrets = secrets ?? Secrets.testStore(bundleID: Bundle.main.bundleIdentifier,
                                                   directory: ProcessInfo.processInfo.environment["MOCHI_TEST_SECRETS_DIR"]) ?? Secrets()
        self.useCloud = useCloud
    }

    private let useCloud: Bool

    var config: Messengers.Phone? { settings.messengers.phone }
    var paired: Bool { config?.device != nil }
    /// False in a build without iCloud (from source): the phone then reaches the Mac only in the same network.
    var iCloud: Bool { useCloud }

    /// At launch: listen again if a phone was paired, or a code was waiting.
    func start() {
        guard link == nil, let config, let secret = secrets.read(Self.secretName).flatMap({ Data(base64Encoded: $0) }) else { return }
        open(Pairing(mac: config.mac, name: Self.macName, secret: secret))
    }

    /// Shows a fresh code. A phone paired before is replaced once the new one scans it.
    func beginPairing() {
        stop()
        let pairing = Pairing(name: Self.macName)
        guard secrets.save(pairing.secret.base64EncodedString(), Self.secretName) else { return }
        settings.messengers.phone = .init(mac: pairing.mac, device: nil)
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        open(pairing)
    }

    private func open(_ pairing: Pairing) {
        let link = LinkChannel(pairing: pairing, side: .mac, useCloud: useCloud, changeToken: UserDefaults.standard.data(forKey: Self.tokenKey))
        link.onTokenChange = { [weak self, weak link] token in
            DispatchQueue.main.async {
                guard let self, let link, self.link === link else { return }
                UserDefaults.standard.set(token, forKey: Self.tokenKey)
            }
        }
        link.onMessage = { [weak self, weak link] frame in
            guard let self, let link, self.link === link else { return }
            self.handle(frame)
        }
        link.onDirect = { [weak self, weak link] direct in
            guard let self, let link, self.link === link else { return }
            self.refreshState(direct: direct)
        }
        link.start()
        self.link = link
        refreshState(direct: false)
        if !paired { state = .waiting(pairing.url) }
        // The Mac has no push from iCloud: it looks for new messages every few seconds while a phone is paired.
        poll?.cancel()
        poll = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(4))
                await self?.link?.fetch()
            }
        }
    }

    private func refreshState(direct: Bool) {
        guard let device = config?.device else { return }
        state = .paired(device: device, direct: direct)
    }

    private func handle(_ frame: Frame) {
        switch frame.message {
        case .hello(let device, _):
            let name = String(device.prefix(60))
            if config?.device != name { settings.messengers.phone?.device = name }
            refreshState(direct: link?.direct ?? false)
            send(.welcome(mac: Self.macName, owner: settings.value.owner))
            sendState()
        case .chat(let line) where line.kind == .user:
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { onMessage?(line) }
        case .refresh:
            sendState()
        case .startRoutine(let id):
            onStartRoutine?(id)
        case .answer(let approval, let option):
            onAnswer?(approval, option)
        case .saveRoutine(let task, let hour, let minute, let days):
            let text = task.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, (0..<24).contains(hour), (0..<60).contains(minute) else { return }
            onSaveRoutine?(String(text.prefix(4000)), hour, minute, days.filter { (1...7).contains($0) })
        case .unpair:
            forget(tellPhone: false)
        default:
            break
        }
    }

    /// The conversation and the team, as the phone shows them.
    func sendState() {
        send(.history(history()))
        if let team = snapshot() { send(.snapshot(team)) }
        send(.approvals(approvals()))
    }

    /// The waiting questions, sent whenever they change.
    func send(approvals list: [Approval]) { send(.approvals(list)) }

    func send(_ line: PhoneLine) { send(.chat(line)) }

    private func send(_ message: LinkMessage) {
        guard let link else { return }
        Task { _ = try? await link.send(message) }
    }

    func stop() {
        poll?.cancel(); poll = nil
        link?.stop(); link = nil
    }

    /// Ends the pairing on both sides and removes its traces from the keychain and from iCloud.
    func forget(tellPhone: Bool = true) {
        let old = link
        poll?.cancel(); poll = nil
        link = nil
        if tellPhone, paired, let old {
            // Keep the unpair frame until the phone receives it.
            Task {
                _ = try? await old.send(.unpair)
                try? await Task.sleep(for: .milliseconds(500))
                old.stop()
            }
        } else {
            old?.stop()
            if !tellPhone { Task { await old?.clear() } }
        }
        secrets.delete(Self.secretName)
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        settings.messengers.phone = nil
        state = .off
    }

    static var macName: String { Host.current().localizedName ?? "Mac" }
}
