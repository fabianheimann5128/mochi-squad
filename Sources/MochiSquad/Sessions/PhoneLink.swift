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
    /// The phone starts a routine. `op`: the request's own id (newer phones), already noted in the inbox; the hub
    /// marks it passed before the start and handed or failed after it, so it runs once whatever arrives again.
    var onStartRoutine: ((_ routine: String, _ op: UUID?) -> Void)?
    /// The phone answers a waiting question of an agent's program.
    var onAnswer: ((_ approval: String, _ option: String) -> Void)?
    /// The phone makes a routine out of a task.
    var onSaveRoutine: ((_ task: String, _ hour: Int, _ minute: Int, _ days: [Int], _ squad: SquadTag, _ op: UUID?) -> Void)?
    /// The squad a request of the phone was made for: its folder name (newer phones) and its id (newest phones).
    struct SquadTag: Equatable { var name: String?; var id: String? }
    /// Questions that wait for the user, filled in by the hub.
    var approvals: () -> [Approval] = { [] }
    /// History and team for the phone, filled in by the hub.
    /// The conversation for the phone; async so the hub can check file names off the main thread.
    var history: () async -> [PhoneLine] = { [] }
    var snapshot: () -> TeamSnapshot? = { nil }
    /// The squad the phone talks with now (its `SquadID`), filled in by the hub. What was put together for one squad
    /// is not sent once the Mac has switched to another.
    var squad: () -> String? = { nil }
    /// The phone asks for a file an answer named: the hub finds it (only in the squad's folders) or answers nil.
    var findFile: ((_ line: UUID, _ name: String) -> URL?)?

    /// Photos and files from the phone, put together from their pieces, in a folder of the app's own (agents cannot
    /// read there; the hub copies them into the squad's attachments when the message goes on).
    private lazy var assembler = FileAssembler(folder: filesFolder)
    /// Beside the inbox file: in the app's data, or in a test's own folder.
    private let filesFolder: URL
    /// Finished files by the chat line they go with. On disk beside the files (finding B06): after a restart of the
    /// Mac a message noted before it still finds the files that had arrived for it.
    private var uploads: [UUID: [URL]] {
        get { savedUploads ?? loadUploads() }
        set { savedUploads = newValue; storeUploads(newValue) }
    }
    private var savedUploads: [UUID: [URL]]?
    private var uploadsFile: URL { filesFolder.appendingPathComponent("uploads.json") }

    private func loadUploads() -> [UUID: [URL]] {
        let names = JSONFile.load([UUID: [String]].self, from: uploadsFile) ?? [:]
        // Only files that are still there, inside the folder.
        let found = names.mapValues { paths in
            paths.map { filesFolder.appendingPathComponent($0) }.filter { url in
                url.standardizedFileURL.path.hasPrefix(filesFolder.standardizedFileURL.path + "/")
                    && FileManager.default.fileExists(atPath: url.path)
            }
        }.filter { !$0.value.isEmpty }
        savedUploads = found
        return found
    }

    private func storeUploads(_ value: [UUID: [URL]]) {
        let root = filesFolder.standardizedFileURL.path + "/"
        let names = value.mapValues { $0.map(\.standardizedFileURL.path).filter { $0.hasPrefix(root) }.map { String($0.dropFirst(root.count)) } }
        if names.isEmpty { try? FileManager.default.removeItem(at: uploadsFile) } else { try? JSONFile.save(names, to: uploadsFile) }
    }
    /// Messages that announced files still on their way: they go on once all are there, or after `fileWait` with what came.
    private var waiting = [UUID: PhoneLine]()
    var fileWait: TimeInterval = 120

    /// Counts the links opened: work that waited (a history while file names were looked up) belongs to the link it
    /// was made for, and is dropped if another pairing or a new code has taken its place meanwhile.
    private(set) var generation = 0
    /// Where something for the phone belongs: the link (pairing) and the squad at the time it was made.
    struct Binding: Equatable { let generation: Int; let squad: String? }
    var binding: Binding { Binding(generation: generation, squad: squad()) }

    private let settings: SettingsStore
    /// Every message of the paired phone and what became of it, on disk: a copy sent again (its receipt got lost,
    /// the Mac restarted) is confirmed with that state instead of being a second task.
    let inbox: PhoneInbox
    private let secrets: Secrets
    private var link: LinkChannel?
    /// The link on the secret the phone and the Mac agreed on after the code (finding B23), while the phone has not
    /// used it yet. The first genuine frame on it makes it the link, and the code's secret is dropped.
    private var nextLink: LinkChannel?
    /// The link on the code's secret right after the switch: it reads what the phone sent just before, then goes.
    private var retired: LinkChannel?
    private var poll: Task<Void, Never>?
    private static let secretName = "phone-link-secret"
    /// The agreed secret and both public halves, until the phone has used it.
    private static let nextName = "phone-link-secret-next"
    private static let tokenKey = "phoneLinkChangeToken"
    private static let nextTokenKey = "phoneLinkNextChangeToken"

    /// Which link a frame came on.
    enum Via { case main, next, retired }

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
        filesFolder = inbox.deletingLastPathComponent().appendingPathComponent("Phone files", isDirectory: true)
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
        guard link == nil, let pairing = storedPairing else { return }
        open(pairing)
        // A secret agreed on before a restart that the phone has not used yet: listened for as well.
        if let pending { openNext(pairing.rekeyed(secret: pending.secret)) }
    }

    /// The pairing in the keychain: the code's secret, or the agreed one that replaced it.
    private var storedPairing: Pairing? {
        guard let config, let secret = secrets.read(Self.secretName).flatMap({ Data(base64Encoded: $0) }), secret.count == 32 else { return nil }
        return Pairing(mac: config.mac, name: Self.macName, secret: secret, origin: config.origin)
    }

    /// The replacement of the code's secret the phone has not used yet (finding B23).
    private var pending: Rekey.Pending? {
        secrets.read(Self.nextName).flatMap { Data(base64Encoded: $0) }.flatMap { try? JSONDecoder().decode(Rekey.Pending.self, from: $0) }
    }

    /// The phone sent its half of a new secret: the Mac's half for it, and the new secret listened for from now on.
    /// Nil (the code's secret stays, as with older apps) if it could not be kept in the keychain.
    private func answerRekey(_ phoneKey: Data) -> RekeyAnswer? {
        guard let current = link?.pairing ?? storedPairing,
              let answer = Rekey.Pending.answer(for: phoneKey, pairing: current, keeping: pending) else { return nil }
        if answer != pending {
            guard let data = try? JSONEncoder().encode(answer), secrets.save(data.base64EncodedString(), Self.nextName) else { return nil }
            UserDefaults.standard.removeObject(forKey: Self.nextTokenKey)
            openNext(current.rekeyed(secret: answer.secret))
        } else if nextLink == nil {
            openNext(current.rekeyed(secret: answer.secret))
        }
        return RekeyAnswer(phone: answer.phone, mac: answer.mac)
    }

    private func openNext(_ pairing: Pairing) {
        nextLink?.stop()
        let channel = channel(for: pairing, tokenKey: Self.nextTokenKey)
        nextLink = channel
        channel.start()
    }

    /// The phone has used the agreed secret: it becomes the pairing's secret, and the code's secret is gone, from the
    /// keychain and from the links. False if the keychain did not take it (both stay then, and this is tried again).
    private func promote() -> Bool {
        guard let next = nextLink, pending != nil else { return true }
        guard secrets.save(next.pairing.secret.base64EncodedString(), Self.secretName) else { return false }
        settings.messengers.phone?.origin = next.pairing.origin
        secrets.delete(Self.nextName)
        let old = link
        link = next
        nextLink = nil
        UserDefaults.standard.set(UserDefaults.standard.data(forKey: Self.nextTokenKey), forKey: Self.tokenKey)
        UserDefaults.standard.removeObject(forKey: Self.nextTokenKey)
        // What the phone sent on the code's secret just before is still read once; then that way is closed and its
        // messages leave iCloud.
        retired?.stop()
        retired = old
        Task { [weak self] in
            await old?.fetch()
            old?.stop()
            await old?.clear()
            if let self, self.retired === old { self.retired = nil }
        }
        return true
    }

    /// Shows a fresh code. A phone paired before is replaced once the new one scans it.
    func beginPairing() {
        stop()
        let pairing = Pairing(name: Self.macName)
        guard secrets.save(pairing.secret.base64EncodedString(), Self.secretName) else { return }
        secrets.delete(Self.nextName)
        settings.messengers.phone = .init(mac: pairing.mac, device: nil)
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        UserDefaults.standard.removeObject(forKey: Self.nextTokenKey)
        open(pairing)
    }

    /// A link of this pairing with its callbacks; frames count only from the links the Mac uses now.
    private func channel(for pairing: Pairing, tokenKey: String) -> LinkChannel {
        let link = LinkChannel(pairing: pairing, side: .mac, useCloud: useCloud, changeToken: UserDefaults.standard.data(forKey: tokenKey))
        link.onTokenChange = { [weak self, weak link] token in
            DispatchQueue.main.async {
                guard let self, let link else { return }
                if self.link === link { UserDefaults.standard.set(token, forKey: Self.tokenKey) }
                else if self.nextLink === link { UserDefaults.standard.set(token, forKey: Self.nextTokenKey) }
            }
        }
        // A frame counts as taken (and leaves iCloud) only once the Mac has noted it on disk where that matters.
        link.accept = { [weak self, weak link] frame in
            guard let self, let link, let via = self.via(link) else { return false }
            return self.handle(frame, via: via)
        }
        link.onDirect = { [weak self, weak link] direct in
            guard let self, let link, self.via(link) != nil else { return }
            self.refreshState(direct: (self.link?.direct ?? false) || (self.nextLink?.direct ?? false))
        }
        return link
    }

    private func via(_ link: LinkChannel) -> Via? {
        if self.link === link { return .main }
        if nextLink === link { return .next }
        if retired === link { return .retired }
        return nil
    }

    private func open(_ pairing: Pairing) {
        generation += 1
        let link = channel(for: pairing, tokenKey: Self.tokenKey)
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
                await self?.nextLink?.fetch()
            }
        }
    }

    private func refreshState(direct: Bool) {
        guard let device = config?.device else { return }
        state = .paired(device: device, direct: direct)
    }

    /// One frame of the phone (called by the link; internal for tests). False if it could not be noted on disk
    /// (a message or a request that must run once): then it stays in iCloud and is read again later.
    @discardableResult
    func handle(_ frame: Frame, via: Via = .main) -> Bool {
        // The first genuine frame on the agreed secret: the phone has it, the code's secret goes (finding B23).
        if via == .next, !promote() { return false }
        switch frame.message {
        case .hello(let device, _, let binds, let key):
            let name = String(device.prefix(60))
            if config?.device != name { settings.messengers.phone?.device = name }
            refreshState(direct: link?.direct ?? false)
            // A phone that binds its messages to a squad says so; from then on one without a squad is not passed on.
            if binds == true { phoneBinds = true }
            // A phone still on the code's secret sends its half of a new one; the Mac answers with its own half. Not
            // for a hello on the code's way after the switch (that way only reads what was sent before it).
            let rekey = via == .retired ? nil : key.flatMap(answerRekey)
            send(.welcome(mac: Self.macName, owner: settings.value.owner, inbox: true, cloud: useCloud, rekey: rekey))
            sendState()
            // Receipts that may have got lost on the way (finding I09): the latest state of the phone's recent messages.
            for entry in inbox.recent(pairing: pairingID) { acknowledge(entry.id, entry.state) }
        case .chat(let line) where line.kind == .user:
            // The phone sends a message again while no receipt reached it: it gets the state it has, not a second run.
            if let known = inbox.state(of: line.id, pairing: pairingID) {
                // Its files are still on their way: the receipt follows once they are here (finding B06).
                if known == .received, waiting[line.id] != nil { return true }
                // Noted before a restart of the Mac and never handed on; the phone sends it again with its files,
                // since it got no receipt: handed on now, the same way as a new one.
                if known == .received, !arrived.contains(line.id), !(line.files ?? []).isEmpty {
                    arrived.insert(line.id)
                    pass(line)
                    return true
                }
                acknowledge(line.id, known)
                return true
            }
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            // A photo alone is a message too.
            guard !text.isEmpty || !(line.files ?? []).isEmpty else { return true }
            // Noted on disk before anything happens: after a restart the Mac still knows it, and what it did with it.
            // If that fails, nothing happens and nothing is confirmed: the phone sends it again later (finding I02).
            guard inbox.receive(line, pairing: pairingID) else {
                send(Self.notice(.notSaved))
                return false
            }
            arrived.insert(line.id)
            // A newer phone always names the squad; one without it was written before the phone knew where it goes
            // (finding I11): not passed on, rather than to whichever squad the Mac is in now.
            if line.squad == nil, phoneBinds {
                mark(line.id, .refused)
                send(Self.notice(.unbound))
                return true
            }
            pass(line)
        case .refresh:
            sendState()
        case .startRoutine(let id, let op):
            guard let op else { onStartRoutine?(id, nil); return true }
            guard let noted = note(op) else { return false }
            if noted { onStartRoutine?(id, op) }
        case .answer(let approval, let option):
            onAnswer?(approval, option)
        case .saveRoutine(let task, let hour, let minute, let days, let squad, let squadID, let op):
            let text = task.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, (0..<24).contains(hour), (0..<60).contains(minute) else { return true }
            if let op {
                guard let noted = note(op) else { return false }
                guard noted else { return true }
            }
            // The whole task or none: the hub refuses one that is too long instead of saving a part of it.
            onSaveRoutine?(text, hour, minute, days.filter { (1...7).contains($0) }, .init(name: squad, id: squadID), op)
        case .file(let part):
            take(part)
        case .fetchFile(let line, let name, let op):
            guard let noted = note(op) else { return false }
            if noted { sendFile(named: name, of: line, op: op) }
        case .unpair:
            forget(tellPhone: false)
        default:
            break
        }
        return true
    }

    // MARK: Files

    /// A message goes on once the files it announced are there; otherwise it waits for them a while. Its receipt
    /// goes out when it goes on: the phone keeps the files until then and sends them again if needed (finding B06).
    private func pass(_ line: PhoneLine) {
        guard let announced = line.files, !announced.isEmpty, (uploads[line.id]?.count ?? 0) < announced.count else {
            sendReceipt(line.id, read: false)
            onMessage?(line)
            return
        }
        waiting[line.id] = line
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(self?.fileWait ?? 120))
            guard let self, let line = self.waiting.removeValue(forKey: line.id) else { return }
            self.send(Self.notice(.filesMissing, ["\(self.uploads[line.id]?.count ?? 0)", "\(announced.count)"]))
            self.sendReceipt(line.id, read: false)
            self.onMessage?(line)
        }
    }

    /// A message noted before a restart, as the phone sent it, with the names of the files it announced: for the
    /// resume after the start, which hands it on with the files that had arrived (finding B06).
    func resumable(_ entry: PhoneInbox.Entry) -> PhoneLine? {
        guard entry.operation != true, let text = entry.text else { return nil }
        return PhoneLine(id: entry.id, kind: .user, from: "", text: text, time: entry.time, squad: entry.squad, files: entry.files)
    }

    /// A noted message handed on again after a restart: like a fresh one, it waits for the files it announced that
    /// have not arrived yet (the phone sends them again), then goes on with its receipt.
    func handOnAgain(_ line: PhoneLine) { pass(line) }

    /// A piece of a photo or file from the phone. Only pieces for the squad the Mac is in now, never "results".
    private func take(_ part: FilePart) {
        guard part.kind != .result, let chat = part.chat else { return }
        if phoneBinds, part.squad != squad() { return }
        guard case .finished(let done) = assembler.add(part) else { return }
        uploads[chat, default: []].append(done.file)
        if let line = waiting[chat], (uploads[chat]?.count ?? 0) >= (line.files?.count ?? 0) {
            waiting[chat] = nil
            sendReceipt(chat, read: false)
            onMessage?(line)
        }
    }

    /// The photos and files that came with a message, handed over once (the hub copies them into the squad).
    /// The folders of files taken before are emptied by then; they go now.
    func takeUploads(for id: UUID) -> [URL] {
        FileAssembler.removeEmptyBoxes(in: filesFolder)
        guard let files = uploads[id] else { return [] }
        uploads[id] = nil
        return files
    }

    /// Sends a file an answer named, in pieces, if the hub finds it in the squad's folders and it is small enough.
    private func sendFile(named name: String, of line: UUID, op: UUID) {
        guard let file = findFile?(line, name) else {
            send(Self.notice(.fileNotSent, [name]))
            mark(op, .failed)
            return
        }
        guard let parts = FilePart.pieces(of: file, kind: .result, chat: line, squad: squad()) else {
            let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            send(Self.notice(.fileNotSent, [name] + (size > FilePart.maxSize ? ["large"] : [])))
            mark(op, .failed)
            return
        }
        parts.forEach { send(.file($0)) }
        mark(op, .handed)
    }

    /// A request that must run once (a routine started or saved from the phone), by its own id. True: new, noted on
    /// disk, to be done now. False: known already (a copy, or read again after a restart): the phone gets its state
    /// again, nothing runs a second time. Nil: it could not be noted, so nothing happens and nothing is confirmed.
    private func note(_ op: UUID) -> Bool? {
        if let known = inbox.state(of: op, pairing: pairingID) { acknowledge(op, known); return false }
        guard inbox.receive(operation: op, pairing: pairingID) else {
            send(Self.notice(.notSaved))
            return nil
        }
        arrived.insert(op)
        sendReceipt(op, read: false)
        return true
    }

    /// The conversation and the team, as the phone shows them. Bound to the pairing and the squad of the moment it
    /// was asked for: if either changed while the history was put together (file names are looked up meanwhile),
    /// nothing of it goes out; the new pairing or squad gets its own state.
    func sendState() {
        let previous = stateTask
        let bound = binding
        stateTask = Task { @MainActor [weak self] in
            await previous?.value
            guard let self, self.binding == bound else { return }
            let lines = await self.history()
            guard self.binding == bound else { return }
            self.send(.history(lines))
            if let team = self.snapshot() { self.send(.snapshot(team)) }
            self.send(.approvals(self.approvals()))
        }
    }
    /// The last state sent, so two in a row keep their order.
    private var stateTask: Task<Void, Never>?

    /// The waiting questions, sent whenever they change.
    func send(approvals list: [Approval]) { send(.approvals(list)) }

    func send(_ line: PhoneLine) { send(.chat(line)) }

    /// Sends a line only if the pairing and the squad are still the ones it was made for (`binding` then).
    @discardableResult
    func send(_ line: PhoneLine, boundTo bound: Binding) -> Bool {
        guard binding == bound else { return false }
        send(.chat(line))
        return true
    }

    /// A notice of the app, worded on the phone in its own language (NoticeWording).
    func send(notice key: NoticeKey, _ values: [String] = []) { send(Self.notice(key, values)) }

    /// Tells the phone that its message arrived (read false) or that the coordinator took it up (read true).
    func sendReceipt(_ id: UUID, read: Bool) { send(.receipt(chat: id, read: read)) }

    /// The pairing the inbox entries belong to: a new phone starts with an empty one.
    private var pairingID: String { config?.mac.uuidString ?? "" }

    private func acknowledge(_ id: UUID, _ state: PhoneInbox.State) {
        switch state {
        case .received, .passed: sendReceipt(id, read: false)
        // Older phones read this as "received", as before; newer ones show that it was not passed on (finding I09).
        case .failed: send(.receipt(chat: id, read: false, failed: true))
        case .handed: sendReceipt(id, read: true)
        case .refused: send(.receipt(chat: id, read: false, refused: true))
        }
    }

    /// A notice of the app to the phone, in the Mac's words and as a key the phone words itself.
    static func notice(_ key: NoticeKey, _ values: [String] = []) -> LinkMessage {
        let word = NoticeWord(key, values)
        return .chat(PhoneLine(kind: .notice, from: "", text: NoticeWording.text(word, t) ?? "", word: word))
    }

    /// Messages of the phone that arrived in this run of the app: they are on their way already, a resume after the
    /// start does not take them up a second time (finding I01).
    private(set) var arrived = Set<UUID>()
    /// The paired phone binds its messages to a squad (it said so in its hello, finding I11).
    private(set) var phoneBinds = false

    /// What became of a message of the phone. Only the phone's own messages of this pairing get a receipt; the
    /// squad chat's other lines (also those of another squad) tell the phone nothing.
    func mark(_ id: UUID, _ state: PhoneInbox.State) {
        guard inbox.update(id, to: state, pairing: pairingID) else { return }
        acknowledge(id, state)
    }

    /// Like `mark`, but true only if the new state is on disk. Before something runs that must not run twice (a
    /// routine): if it cannot be noted, it does not start and nothing is confirmed.
    func markDurably(_ id: UUID, _ state: PhoneInbox.State) -> Bool {
        switch inbox.set(id, to: state, pairing: pairingID) {
        case .saved: acknowledge(id, state); return true
        case .unchanged: return true
        case .notSaved: return false
        }
    }

    /// Messages that arrived but were never handed on (the Mac quit while they waited), oldest first.
    func unfinished() -> [PhoneInbox.Entry] { inbox.unfinished(pairing: pairingID) }

    /// The answers the phone gave that the Mac did not pass on, with the current list of questions.
    func send(approvals list: [Approval], refused: [String]) { send(.approvals(list, refused: refused.isEmpty ? nil : refused)) }

    /// Sees every message on its way to the phone, also while no link is open (for tests).
    var onSend: ((LinkMessage) -> Void)?

    /// Messages on their way to the phone (an app woken in the background waits for them before it quits again).
    private(set) var sending = 0

    private func send(_ message: LinkMessage) {
        onSend?(message)
        guard let link else { return }
        sending += 1
        Task {
            _ = try? await link.send(message)
            sending -= 1
        }
    }

    func stop() {
        poll?.cancel(); poll = nil
        link?.stop(); link = nil
        nextLink?.stop(); nextLink = nil
        retired?.stop(); retired = nil
        generation += 1
    }

    /// Ends the pairing on both sides and removes its traces from the keychain and from iCloud.
    func forget(tellPhone: Bool = true) {
        let old = link
        poll?.cancel(); poll = nil
        link = nil
        nextLink?.stop(); nextLink = nil
        retired?.stop(); retired = nil
        generation += 1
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
        secrets.delete(Self.nextName)
        UserDefaults.standard.removeObject(forKey: Self.tokenKey)
        UserDefaults.standard.removeObject(forKey: Self.nextTokenKey)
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
        /// Put into a session (pasted, or started with it) or a routine is being started: whether it was taken up is
        /// not known yet. Never handed on again by itself, also not after a restart (finding I08).
        case passed
        /// Taken up: the coordinator's history holds it, or a routine was started.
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
        /// The names of the files the message announced, kept like its text until it is handed on (finding B06).
        var files: [String]?
        /// True for a request that must run once (a routine started or saved), noted by its own id; nil for a message.
        var operation: Bool?
    }
    struct Saved: Codable { var pairing: String; var entries: [Entry] }

    /// How long ids are remembered: the phone sends nothing again after that (Outbox.resendWindow, Sealer.maxAge).
    static let keep: TimeInterval = 8 * 86_400
    /// Above this many, the oldest settled entries go first; a message that still waits is never dropped (I17).
    static let maxEntries = 5000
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

    /// Writes the inbox; false if the file could not be written (then only memory knows the change).
    @discardableResult
    private func store(_ value: Saved, now: Date = Date()) -> Bool {
        saved = Self.pruned(value, now: now)
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONFile.save(saved, to: file)
            return true
        } catch { return false }
    }

    /// Old entries leave after `keep`; above `maxEntries` the oldest settled ones go, never one that still waits.
    static func pruned(_ value: Saved, now: Date) -> Saved {
        var value = value
        value.entries.removeAll { now.timeIntervalSince($0.time) >= keep && $0.state != .received }
        var excess = value.entries.count - maxEntries
        if excess > 0 {
            value.entries.removeAll { entry in
                guard excess > 0, entry.state != .received else { return false }
                excess -= 1
                return true
            }
        }
        return value
    }

    func state(of id: UUID, pairing: String) -> State? { load(pairing).entries.first { $0.id == id }?.state }

    /// Notes a new message on disk. False if it could not be saved: then it is not noted at all, so a copy the
    /// phone sends later is a new attempt (finding I02).
    func receive(_ line: PhoneLine, pairing: String, now: Date = Date()) -> Bool {
        let before = load(pairing)
        guard !before.entries.contains(where: { $0.id == line.id }) else { return true }
        var value = before
        value.entries.append(Entry(id: line.id, state: .received, time: now, text: line.text, squad: line.squad, files: line.files))
        guard store(value, now: now) else {
            saved = before
            return false
        }
        return true
    }

    /// Notes a request that must run once (a routine started or saved), by its own id. False if it could not be saved.
    func receive(operation id: UUID, pairing: String, now: Date = Date()) -> Bool {
        let before = load(pairing)
        guard !before.entries.contains(where: { $0.id == id }) else { return true }
        var value = before
        value.entries.append(Entry(id: id, state: .received, time: now, text: nil, squad: nil, files: nil, operation: true))
        guard store(value, now: now) else {
            saved = before
            return false
        }
        return true
    }

    enum Change { case saved, unchanged, notSaved }

    /// Sets the state and says whether it is on disk. On a failed write the change is not kept in memory either, so
    /// what runs next cannot rely on a state a restart would not find.
    func set(_ id: UUID, to state: State, pairing: String) -> Change {
        let before = load(pairing)
        guard let index = before.entries.firstIndex(where: { $0.id == id }), before.entries[index].state != state else { return .unchanged }
        let old = before.entries[index].state
        if old == .handed || (old == .passed && state == .received) { return .unchanged }
        var value = before
        value.entries[index].state = state
        if state != .received { value.entries[index].text = nil; value.entries[index].files = nil }
        guard store(value) else {
            saved = before
            return .notSaved
        }
        return .saved
    }

    /// The phone's latest messages, for receipts that may have got lost: those of the last day, at most 50.
    func recent(pairing: String, now: Date = Date()) -> [Entry] {
        Array(load(pairing).entries.filter { now.timeIntervalSince($0.time) < 86_400 }.suffix(50))
    }

    /// False for an id the phone never sent (or one already in that state).
    @discardableResult
    func update(_ id: UUID, to state: State, pairing: String) -> Bool {
        var value = load(pairing)
        guard let index = value.entries.firstIndex(where: { $0.id == id }), value.entries[index].state != state else { return false }
        // A message that was taken up stays taken up: a later failure of something else does not undo it. One that
        // went into a session does not become "waiting" again.
        let old = value.entries[index].state
        if old == .handed || (old == .passed && state == .received) { return false }
        value.entries[index].state = state
        if state != .received { value.entries[index].text = nil; value.entries[index].files = nil }
        // Memory has the new state for this run in any case; the receipt follows what really happened.
        store(value)
        return true
    }

    /// What arrived but was never handed on; the caller decides whether it is still young enough to hand on.
    func unfinished(pairing: String) -> [Entry] {
        load(pairing).entries.filter { $0.state == .received }
    }
}
