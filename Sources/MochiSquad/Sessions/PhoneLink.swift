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
    /// What the user writes on the phone, once per message: the inbox has noted it before this is called.
    var onMessage: ((PhoneLine) -> Void)?
    var onStartRoutine: ((String) -> Void)?
    /// The phone answers a waiting question of an agent's program.
    var onAnswer: ((_ approval: String, _ option: String) -> Void)?
    /// The phone makes a routine out of a task.
    var onSaveRoutine: ((_ task: String, _ hour: Int, _ minute: Int, _ days: [Int], _ squad: SquadTag) -> Void)?
    /// The squad a request of the phone was made for: its folder name (newer phones) and its id (newest phones).
    struct SquadTag: Equatable { var name: String?; var id: String? }
    /// Questions that wait for the user, filled in by the hub.
    var approvals: () -> [Approval] = { [] }
    /// History and team for the phone, filled in by the hub.
    var history: () -> [PhoneLine] = { [] }
    var snapshot: () -> TeamSnapshot? = { nil }

    private let settings: SettingsStore
    /// Every message of the paired phone and what became of it, on disk: a copy sent again (its receipt got lost,
    /// the Mac restarted) is confirmed with that state instead of being a second task.
    let inbox: PhoneInbox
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

    init(settings: SettingsStore, secrets: Secrets? = nil, useCloud: Bool = CloudLink.available,
         inbox: URL = AppPaths.file("phone-inbox.json")) {
        self.settings = settings
        self.inbox = PhoneInbox(file: inbox)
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

    /// One frame of the phone (called by the link; internal for tests).
    func handle(_ frame: Frame) {
        switch frame.message {
        case .hello(let device, _, _):
            let name = String(device.prefix(60))
            if config?.device != name { settings.messengers.phone?.device = name }
            refreshState(direct: link?.direct ?? false)
            send(.welcome(mac: Self.macName, owner: settings.value.owner, inbox: true))
            sendState()
        case .chat(let line) where line.kind == .user:
            // The phone sends a message again while no receipt reached it: it gets the state it has, not a second run.
            if let known = inbox.state(of: line.id, pairing: pairingID) { return acknowledge(line.id, known) }
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            // Noted on disk before anything happens: after a restart the Mac still knows it, and what it did with it.
            inbox.receive(line, pairing: pairingID)
            sendReceipt(line.id, read: false)
            onMessage?(line)
        case .refresh:
            sendState()
        case .startRoutine(let id):
            onStartRoutine?(id)
        case .answer(let approval, let option):
            onAnswer?(approval, option)
        case .saveRoutine(let task, let hour, let minute, let days, let squad, let squadID):
            let text = task.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, (0..<24).contains(hour), (0..<60).contains(minute) else { return }
            // The whole task or none: the hub refuses one that is too long instead of saving a part of it.
            onSaveRoutine?(text, hour, minute, days.filter { (1...7).contains($0) }, .init(name: squad, id: squadID))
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

    /// Tells the phone that its message arrived (read false) or that the coordinator took it up (read true).
    func sendReceipt(_ id: UUID, read: Bool) { send(.receipt(chat: id, read: read)) }

    /// The pairing the inbox entries belong to: a new phone starts with an empty one.
    private var pairingID: String { config?.mac.uuidString ?? "" }

    private func acknowledge(_ id: UUID, _ state: PhoneInbox.State) {
        switch state {
        case .received, .failed: sendReceipt(id, read: false)
        case .handed: sendReceipt(id, read: true)
        case .refused: send(.receipt(chat: id, read: false, refused: true))
        }
    }

    /// What became of a message of the phone. Only the phone's own messages of this pairing get a receipt; the
    /// squad chat's other lines (also those of another squad) tell the phone nothing.
    func mark(_ id: UUID, _ state: PhoneInbox.State) {
        guard inbox.update(id, to: state, pairing: pairingID) else { return }
        acknowledge(id, state)
    }

    /// Messages that arrived but were never handed on (the Mac quit while they waited), oldest first.
    func unfinished() -> [PhoneInbox.Entry] { inbox.unfinished(pairing: pairingID) }

    /// Sees every message on its way to the phone, also while no link is open (for tests).
    var onSend: ((LinkMessage) -> Void)?

    private func send(_ message: LinkMessage) {
        onSend?(message)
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

/// The Mac's memory of the paired phone's messages: for each message id, what became of it. Kept on disk in the
/// app's data folder, so neither a lost receipt nor a restart of the Mac turns one message into two tasks, and a
/// message that waited when the Mac quit is handed on after the start instead of being lost.
@MainActor final class PhoneInbox {
    enum State: String, Codable {
        /// Arrived, not yet in a session.
        case received
        /// Taken up: pasted into the coordinator's session, started with it, or a routine was started.
        case handed
        /// Could not be handed on (the session closed, the start failed, too old after a restart).
        case failed
        /// Not passed on on purpose: it was written for another squad.
        case refused
    }
    struct Entry: Codable, Equatable {
        var id: UUID
        var state: State
        var time: Date
        /// Kept only until the message is handed on: then the squad chat has it.
        var text: String?
        var squad: String?
    }
    private struct Saved: Codable { var pairing: String; var entries: [Entry] }

    /// How long ids are remembered: the phone sends nothing again after that (Outbox.resendWindow, Sealer.maxAge).
    static let keep: TimeInterval = 8 * 86_400
    static let maxEntries = 2000
    /// A message that waited when the Mac quit is handed on after the start only if it is this young.
    static let resumeWithin: TimeInterval = 3600

    private let file: URL
    private var saved: Saved?

    init(file: URL) { self.file = file }

    /// Read on first use only, so creating the link touches no file.
    private func load(_ pairing: String) -> Saved {
        if saved == nil { saved = JSONFile.load(Saved.self, from: file) }
        if saved?.pairing != pairing { saved = Saved(pairing: pairing, entries: []) }
        return saved!
    }

    private func store(_ value: Saved, now: Date = Date()) {
        var value = value
        value.entries = Array(value.entries.filter { now.timeIntervalSince($0.time) < Self.keep }.suffix(Self.maxEntries))
        saved = value
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONFile.save(value, to: file)
    }

    func state(of id: UUID, pairing: String) -> State? { load(pairing).entries.first { $0.id == id }?.state }

    func receive(_ line: PhoneLine, pairing: String, now: Date = Date()) {
        var value = load(pairing)
        guard !value.entries.contains(where: { $0.id == line.id }) else { return }
        value.entries.append(Entry(id: line.id, state: .received, time: now, text: line.text, squad: line.squad))
        store(value, now: now)
    }

    /// False for an id the phone never sent (or one already in that state).
    @discardableResult
    func update(_ id: UUID, to state: State, pairing: String) -> Bool {
        var value = load(pairing)
        guard let index = value.entries.firstIndex(where: { $0.id == id }), value.entries[index].state != state else { return false }
        // A message that was taken up stays taken up: a later failure of something else does not undo it.
        if value.entries[index].state == .handed { return false }
        value.entries[index].state = state
        if state != .received { value.entries[index].text = nil }
        store(value)
        return true
    }

    /// What arrived but was never handed on; the caller decides whether it is still young enough to hand on.
    func unfinished(pairing: String) -> [Entry] {
        load(pairing).entries.filter { $0.state == .received }
    }
}
