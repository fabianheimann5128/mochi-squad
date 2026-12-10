import CryptoKit
import Combine
import Foundation
import MochiLink
import Security

/// Secrets of the messengers in the user's keychain. Nothing of this is written to the app's own files.
enum Keychain {
    private static var service: String { (Bundle.main.bundleIdentifier ?? "dev.mochisquad.app") + ".messengers" }

    private static func query(_ name: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: name]
    }

    static func read(_ name: String) -> String? {
        var item: CFTypeRef?
        let request = query(name).merging([kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    static func save(_ value: String, as name: String) -> Bool {
        SecItemDelete(query(name) as CFDictionary)
        let item = query(name).merging([kSecValueData as String: Data(value.utf8)]) { $1 }
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func delete(_ name: String) { SecItemDelete(query(name) as CFDictionary) }
}

/// A helper process that exchanges one JSON object per line with the app.
@MainActor final class LineProcess {
    /// Collects the helper's output and cuts it into lines. Fed from the pipe's own queue.
    private final class Splitter: @unchecked Sendable {
        private var rest = Data()
        func feed(_ data: Data) -> [Data] {
            rest.append(data)
            var lines = [Data]()
            while let cut = rest.firstIndex(of: 10) {
                lines.append(rest[rest.startIndex..<cut])
                rest = rest[rest.index(after: cut)...]
            }
            return lines
        }
    }

    private let process = Process()
    private let input = Pipe()
    private let output = Pipe()
    private var stopped = false
    var isRunning: Bool { process.isRunning }

    /// Starts the helper. `onEvent` gets every JSON line it prints, `onExit` is called once when its output ends.
    /// Both run on the main thread, in the order the helper wrote them.
    init(executable: URL, arguments: [String], environment: [String: String], directory: URL? = nil,
         onEvent: @escaping @MainActor ([String: Any]) -> Void, onExit: @escaping @MainActor () -> Void) throws {
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.currentDirectoryURL = directory
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let splitter = Splitter()
        output.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            let lines = splitter.feed(data)
            // The main queue keeps the order; a hop through unstructured tasks would not.
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self, !self.stopped else { return }
                    for line in lines {
                        if let event = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any] { onEvent(event) }
                    }
                    if data.isEmpty {
                        self.stopped = true
                        onExit()
                    }
                }
            }
            if data.isEmpty { handle.readabilityHandler = nil }
        }
    }

    func send(_ object: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return }
        try? input.fileHandleForWriting.write(contentsOf: data + Data("\n".utf8))
    }

    func sendLine(_ text: String) {
        try? input.fileHandleForWriting.write(contentsOf: Data((text + "\n").utf8))
    }

    /// Ends the helper on purpose; `onExit` is not called for that.
    func stop() {
        stopped = true
        output.fileHandleForReading.readabilityHandler = nil
        try? input.fileHandleForWriting.close()
        if process.isRunning { process.terminate() }
    }
}

/// Telegram through a bot the user created themselves. The bot token is kept in the keychain; after pairing,
/// only the one Telegram account the user confirmed may talk to the bot.
@MainActor final class TelegramLink: ObservableObject {
    enum State: Equatable { case off, connecting, ready, failed(String) }
    struct Pairing: Equatable { let code: String; let link: URL; let expires: Date }
    struct Candidate: Equatable { let user: Int64; let name: String; let username: String }

    @Published private(set) var state = State.off
    /// Open pairing: the link the user opens on their phone, valid for a quarter of an hour.
    @Published private(set) var pairing: Pairing?
    /// Someone pressed Start with the pairing code; the user confirms that it is their account.
    @Published private(set) var candidate: Candidate?

    var onMessage: ((String) -> Void)?
    /// A voice message, photo or file of the paired account, downloaded into the app's folder.
    var onFile: ((MessengerFile) -> Void)?
    /// A download failed: "large" or "network".
    var onFileError: ((String) -> Void)?
    /// The paired account pressed a button of a message (its data).
    var onButton: ((String) -> Void)?
    let settings: SettingsStore
    private var process: LineProcess?
    private static let tokenName = "telegram-bot-token"

    init(settings: SettingsStore) { self.settings = settings }

    var config: Messengers.Telegram? { settings.messengers.telegram }
    var paired: Bool { config?.userID != nil }

    /// A bot token as BotFather shows it, also when the whole reply was pasted.
    static func token(in text: String) -> String? {
        text.range(of: #"\d{5,15}:[A-Za-z0-9_-]{30,60}"#, options: .regularExpression).map { String(text[$0]) }
    }

    /// At launch: connect if a bot was set up before.
    func start() {
        guard config != nil, process == nil, let token = Keychain.read(Self.tokenName) else { return }
        run(token: token, fresh: false)
    }

    /// Checks a new token with Telegram and, if it works, keeps it in the keychain.
    func connect(token: String) { run(token: token, fresh: true) }

    private func run(token: String, fresh: Bool) {
        process?.stop()
        guard let script = AppPaths.script("telegram") else { state = .failed(t("Parts of the app are missing.", "Der App fehlen Bestandteile.")); return }
        state = .connecting
        do {
            process = try LineProcess(executable: AppPaths.python, arguments: ["-B", script.path], environment: AppPaths.helperEnvironment(),
                                      onEvent: { [weak self] event in self?.handle(event, token: token, fresh: fresh) },
                                      onExit: { [weak self] in
                                          guard let self else { return }
                                          self.process = nil
                                          if self.state == .ready || self.state == .connecting { self.state = .off }
                                          // The helper should never end by itself while a bot is set up: start it again shortly.
                                          guard self.config != nil, !fresh else { return }
                                          Task { [weak self] in
                                              try? await Task.sleep(for: .seconds(30))
                                              self?.start()
                                          }
                                      })
            process?.sendLine(token)
        } catch {
            state = .failed(t("The Telegram helper could not be started.", "Der Telegram-Helfer konnte nicht gestartet werden."))
        }
    }

    private func handle(_ event: [String: Any], token: String, fresh: Bool) {
        if event["ready"] as? Bool == true, let bot = event["bot"] as? String, !bot.isEmpty {
            if fresh {
                guard Keychain.save(token, as: Self.tokenName) else {
                    state = .failed(t("The token could not be stored in the keychain.", "Der Zugangsschlüssel konnte nicht im Schlüsselbund gespeichert werden."))
                    process?.stop()
                    return
                }
                // A new bot starts unpaired, also when another one was set up before.
                settings.messengers.telegram = .init(bot: bot, userID: nil, userName: nil)
            }
            state = .ready
            process?.send(["allow": config?.userID.map { NSNumber(value: $0) } ?? NSNull()])
            if let folder = MessengerFile.folder() { process?.send(["folder": folder.path]) }
        } else if let reason = event["error"] as? String {
            switch reason {
            case "token": state = .failed(t("Telegram does not accept this token. Copy it again from BotFather.", "Telegram akzeptiert diesen Zugangsschlüssel nicht. Kopiere ihn noch einmal aus BotFather."))
            // After a successful start these are passing troubles: the helper keeps trying, the link stays up.
            case "conflict": if state != .ready { state = .failed(t("Another program is already reading this bot. Use a bot of its own for Mochi Squad.", "Ein anderes Programm liest diesen Bot bereits. Nutze für Mochi Squad einen eigenen Bot.")) }
            default: if state == .connecting { state = .failed(t("Telegram cannot be reached right now. Mochi Squad keeps trying.", "Telegram ist gerade nicht erreichbar. Mochi Squad versucht es weiter.")) }
            }
        } else if let start = event["start"] as? [String: Any], let code = start["code"] as? String, let user = (start["user"] as? NSNumber)?.int64Value {
            // Only the code from the open, unexpired pairing counts; everything else is someone guessing.
            guard let pairing, pairing.expires > Date(), Self.same(code, pairing.code) else { return }
            candidate = Candidate(user: user, name: start["name"] as? String ?? "", username: start["username"] as? String ?? "")
        } else if let message = event["message"] as? [String: Any], let user = (message["user"] as? NSNumber)?.int64Value,
                  user == config?.userID, let text = message["text"] as? String {
            onMessage?(text)
        } else if let file = event["file"] as? [String: Any], let user = (file["user"] as? NSNumber)?.int64Value, user == config?.userID,
                  let item = MessengerFile(file) {
            onFile?(item)
        } else if let failed = event["fileError"] as? [String: Any], let user = (failed["user"] as? NSNumber)?.int64Value, user == config?.userID {
            onFileError?(failed["reason"] as? String ?? "network")
        } else if let button = event["button"] as? [String: Any], let user = (button["user"] as? NSNumber)?.int64Value, user == config?.userID,
                  let data = button["data"] as? String {
            onButton?(data)
        } else if event["unsupported"] != nil {
            send(MessengerFile.unsupported)
        }
    }

    /// Compares in constant time.
    private static func same(_ a: String, _ b: String) -> Bool {
        let left = Array(a.utf8), right = Array(b.utf8)
        guard left.count == right.count else { return false }
        return zip(left, right).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }

    func beginPairing() {
        guard let bot = config?.bot else { return }
        var bytes = [UInt8](repeating: 0, count: 24)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { return }
        let code = Data(bytes).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        guard let link = URL(string: "https://t.me/\(bot)?start=\(code)") else { return }
        candidate = nil
        pairing = Pairing(code: code, link: link, expires: Date().addingTimeInterval(900))
    }

    /// The user confirmed that the candidate is their own account: from now on only it may write.
    func confirmCandidate() {
        guard let candidate, var config else { return }
        config.userID = candidate.user
        config.userName = candidate.name.isEmpty ? "@" + candidate.username : candidate.name
        settings.messengers.telegram = config
        pairing = nil
        self.candidate = nil
        process?.send(["allow": NSNumber(value: candidate.user)])
        send(t("Connected. Write here to talk to your Mochi: it knows what is being worked on, does things for you and gets helpers when needed.",
               "Verbunden. Schreib hier mit deinem Mochi: Er weiß, woran gerade gearbeitet wird, erledigt Dinge für dich und holt sich bei Bedarf Helfer."))
    }

    func rejectCandidate() { candidate = nil; pairing = nil }

    func send(_ text: String) {
        guard state == .ready, let user = config?.userID else { return }
        process?.send(["send": text, "to": NSNumber(value: user)])
    }

    /// A message with buttons under it (at most six); a press comes back through `onButton`.
    func ask(_ text: String, buttons: [(title: String, data: String)]) {
        guard state == .ready, let user = config?.userID else { return }
        process?.send(["ask": text, "buttons": buttons.prefix(6).map { ["title": $0.title, "data": $0.data] }, "to": NSNumber(value: user)])
    }

    func sendFile(_ file: URL, caption: String = "") {
        guard state == .ready, let user = config?.userID else { return }
        process?.send(["sendFile": file.path, "caption": caption, "to": NSNumber(value: user)])
    }

    func stop() { process?.stop(); process = nil }

    /// Connects again with the stored token, for example after "not connected right now".
    func reconnect() { stop(); start() }

    /// Forgets the bot: the process ends, the token leaves the keychain.
    func disconnect() {
        stop()
        Keychain.delete(Self.tokenName)
        settings.messengers.telegram = nil
        pairing = nil; candidate = nil
        state = .off
    }
}

/// WhatsApp as a linked device of the user's own account, through the unofficial Baileys library (needs Node.js).
/// Only the "Message yourself" chat is read and written. The session is stored in the app data.
@MainActor final class WhatsAppLink: ObservableObject {
    enum State: Equatable { case off, needsNode, installing, connecting, code(String), open(String), failed(String) }

    @Published private(set) var state = State.off
    var onMessage: ((String) -> Void)?
    /// A voice message, photo or file from the own chat, saved into the app's folder.
    var onFile: ((MessengerFile) -> Void)?
    /// A download failed: "large" or "network".
    var onFileError: ((String) -> Void)?
    let settings: SettingsStore
    private var process: LineProcess?
    private var installer: Process?
    /// Ids of the messages already taken in, per account, kept on disk: WhatsApp may deliver one again (after a
    /// reconnect, or after the app restarted) and it must not start the same task twice (B36).
    private lazy var seen = SeenMessages(file: seenFile ?? AppPaths.file("messengers/whatsapp-seen.json"))
    private let seenFile: URL?

    init(settings: SettingsStore, seen file: URL? = nil) { self.settings = settings; seenFile = file }

    private var home: URL { AppPaths.folder("messengers/whatsapp") }
    private var auth: URL { home.appendingPathComponent("auth", isDirectory: true) }
    var linked: Bool { settings.messengers.whatsapp != nil }

    /// Folders in which Node.js is usually found; graphical apps do not inherit the shell's PATH.
    private static var searchPaths: [String] {
        let home = NSHomeDirectory(), fm = FileManager.default
        func versions(_ folder: String, _ prefix: String) -> [String] {
            ((try? fm.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasPrefix(prefix) }.sorted(by: >).map { folder + "/" + $0 + "/bin" }
        }
        return (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init)
            + [home + "/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", home + "/.volta/bin"]
            + versions(home + "/.nvm/versions/node", "v") + versions(home + "/.local/opt", "node-")
    }

    static func find(_ tool: String) -> URL? {
        searchPaths.map { URL(fileURLWithPath: $0).appendingPathComponent(tool) }.first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    private var environment: [String: String] {
        AppPaths.helperEnvironment().merging(["PATH": Self.searchPaths.joined(separator: ":")]) { $1 }
    }

    /// At launch: reconnect if an account was linked before.
    func start() { if linked, process == nil { connect() } }

    /// Installs the helper if needed and connects. A new account shows a code to scan first.
    func connect() {
        guard process == nil, installer == nil else { return }
        guard let node = Self.find("node"), let npm = Self.find("npm") else { state = .needsNode; return }
        guard let source = Bundle.main.resourceURL?.appendingPathComponent("whatsapp"),
              let package = try? Data(contentsOf: source.appendingPathComponent("package.json")),
              let lock = try? Data(contentsOf: source.appendingPathComponent("package-lock.json")),
              let bridge = try? Data(contentsOf: source.appendingPathComponent("bridge.mjs")) else {
            state = .failed(t("Parts of the app are missing.", "Der App fehlen Bestandteile.")); return
        }
        let fm = FileManager.default
        try? fm.createDirectory(at: auth, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // Installed means: exactly the shipped manifest and lockfile (every package, also the indirect ones, pinned
        // with its checksum), installed from them.
        let installed = (try? Data(contentsOf: home.appendingPathComponent("package.json"))) == package
            && (try? Data(contentsOf: home.appendingPathComponent("package-lock.json"))) == lock
            && fm.fileExists(atPath: home.appendingPathComponent("node_modules/@whiskeysockets/baileys").path)
        do {
            try bridge.write(to: home.appendingPathComponent("bridge.mjs"), options: .atomic)
            if installed { return run(node) }
            try package.write(to: home.appendingPathComponent("package.json"), options: .atomic)
            try lock.write(to: home.appendingPathComponent("package-lock.json"), options: .atomic)
        } catch {
            state = .failed(t("The WhatsApp helper could not be set up.", "Der WhatsApp-Helfer konnte nicht eingerichtet werden.")); return
        }
        // The library is fetched once from the npm registry, without running install scripts of its packages. "npm ci"
        // installs exactly the tree of the shipped lockfile and checks each package's checksum; it fails rather than
        // resolve a version anew (B50).
        state = .installing
        let install = Process()
        install.executableURL = npm
        install.arguments = Self.installArguments
        install.currentDirectoryURL = home
        install.environment = environment
        install.standardOutput = FileHandle.nullDevice
        install.standardError = FileHandle.nullDevice
        install.terminationHandler = { [weak self] done in
            Task { @MainActor in
                guard let self else { return }
                self.installer = nil
                if done.terminationStatus == 0 { self.run(node) } else {
                    try? FileManager.default.removeItem(at: self.home.appendingPathComponent("package.json"))
                    try? FileManager.default.removeItem(at: self.home.appendingPathComponent("package-lock.json"))
                    self.state = .failed(t("The WhatsApp library could not be downloaded. Check your internet connection and try again.",
                                           "Die WhatsApp-Bibliothek konnte nicht geladen werden. Prüfe deine Internetverbindung und versuch es erneut."))
                }
            }
        }
        do { try install.run(); installer = install } catch {
            state = .failed(t("The WhatsApp connection could not be set up on this Mac. Restart Mochi Squad and try again.",
                              "Die WhatsApp-Verbindung ließ sich auf diesem Mac nicht einrichten. Starte Mochi Squad neu und versuch es erneut."))
        }
    }

    static let installArguments = ["ci", "--omit=dev", "--ignore-scripts", "--no-audit", "--no-fund", "--loglevel=error"]

    private func run(_ node: URL) {
        state = .connecting
        do {
            process = try LineProcess(executable: node, arguments: [home.appendingPathComponent("bridge.mjs").path, auth.path],
                                      environment: environment, directory: home,
                                      onEvent: { [weak self] event in self?.handle(event) },
                                      onExit: { [weak self] in
                                          guard let self else { return }
                                          self.process = nil
                                          if case .failed = self.state { return }
                                          self.state = .off
                                      })
        } catch {
            state = .failed(t("The WhatsApp helper could not be started.", "Der WhatsApp-Helfer konnte nicht gestartet werden."))
        }
    }

    func handle(_ event: [String: Any]) {
        if let code = event["qr"] as? String {
            state = .code(code)
        } else if let phase = event["state"] as? String {
            switch phase {
            case "open":
                let number = event["number"] as? String ?? ""
                settings.messengers.whatsapp = .init(number: number)
                state = .open(number)
                if let folder = MessengerFile.folder() { process?.send(["folder": folder.path]) }
            case "logged_out":
                forget()
            default:
                // While a code is on screen, "connecting" only means the code is being renewed.
                if case .code = state { return }
                state = .connecting
            }
        } else if let message = event["message"] as? [String: Any], let text = message["text"] as? String {
            guard firstTime(message["id"]) else { return }
            onMessage?(text)
        } else if let file = event["file"] as? [String: Any], let item = MessengerFile(file) {
            guard firstTime(file["id"]) else { try? FileManager.default.removeItem(at: item.url); return }
            onFile?(item)
        } else if let failed = event["fileError"] as? [String: Any] {
            onFileError?(failed["reason"] as? String ?? "network")
        } else if event["unsupported"] != nil {
            send(MessengerFile.unsupported)
        } else if event["error"] as? String == "outdated" {
            // WhatsApp turned the helper away as too old, also with the newest version it could find.
            state = .failed(t("WhatsApp does not accept the connection right now (version too old). Update Mochi Squad and try again.",
                              "WhatsApp nimmt die Verbindung gerade nicht an (Version zu alt). Aktualisiere Mochi Squad und versuch es erneut."))
        }
    }

    /// True the first time a message id comes in for the linked account (noted before it is passed on); also for
    /// an older helper that sends no id.
    private func firstTime(_ id: Any?) -> Bool {
        guard let id = id as? String, !id.isEmpty else { return true }
        return seen.first(id, account: settings.messengers.whatsapp?.number ?? "")
    }

    func send(_ text: String) {
        guard case .open = state else { return }
        process?.send(["send": text])
    }

    func sendFile(_ file: URL, caption: String = "") {
        guard case .open = state else { return }
        process?.send(["sendFile": file.path, "caption": caption])
    }

    /// Closes the setup without linking: the helper stops, nothing stays behind.
    func cancel() {
        guard !linked else { return }
        stop()
        try? FileManager.default.removeItem(at: auth)
        state = .off
    }

    func stop() {
        installer?.terminate(); installer = nil
        process?.stop(); process = nil
    }

    /// Unlinks the device at WhatsApp and removes the stored session.
    func disconnect() {
        if let process, process.isRunning { process.send(["logout": true]) } else { forget() }
        // If WhatsApp does not answer, the local session is removed anyway.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            self?.forget()
        }
    }

    private func forget() {
        stop()
        try? FileManager.default.removeItem(at: auth)
        settings.messengers.whatsapp = nil
        state = .off
    }
}

/// Connects the messengers with the team chat of one project: what the user writes on the phone becomes a
/// message to the team, and the team's answers go back to the messenger the user wrote from.
@MainActor final class MessengerHub: ObservableObject {
    let telegram: TelegramLink
    let whatsapp: WhatsAppLink
    let manager: SessionManager
    let settings: SettingsStore
    /// Routines that a keyword from the phone can start.
    weak var routines: RoutineStore?
    let team: TeamLog
    /// When the user last wrote through a messenger. Answers follow for a while, then the phone stays quiet again.
    var lastHeard = [String: Date]()
    nonisolated static let follow: TimeInterval = 1800
    /// Buttons and numbered answers on the messengers: what a press or a "1" stands for (MessengerExtras).
    var actions = MessengerActions()
    /// Turns a voice message into text (MessengerExtras); replaceable in tests.
    var transcriber: Transcriber = { await VoiceNote.transcribe($0, locale: $1, serverAllowed: $2) }

    /// The Mochi app on the user's iPhone.
    let phone: PhoneLink
    private var lastSnapshot: TeamSnapshot?
    /// File names of answers already checked for the phone, by line: a history sent again does not ask the disk again.
    private var phoneFiles = [UUID: [String]]()
    private var snapshotTimer: Timer?
    /// The questions the phone was told about last, and when each was first seen.
    private var lastApprovals = [String]()
    private var approvalSeen = [String: Date]()
    /// Since when each agent has been working without a pause, for the pulse.
    private var busySince = [UUID: Date]()
    /// The coordinator session whose sign-in the phone was already told about.
    private var loginNoticeFor: UUID?

    init(manager: SessionManager, settings: SettingsStore, team: TeamLog, phoneInbox: URL = AppPaths.file("phone-inbox.json")) {
        self.manager = manager
        self.settings = settings
        self.team = team
        telegram = TelegramLink(settings: settings)
        whatsapp = WhatsAppLink(settings: settings)
        phone = PhoneLink(settings: settings, inbox: phoneInbox)
        telegram.onMessage = { [weak self] text in self?.receive(text, from: "Telegram") }
        whatsapp.onMessage = { [weak self] text in self?.receiveText(text, from: "WhatsApp") }
        telegram.onFile = { [weak self] file in self?.receiveFile(file, from: "Telegram") }
        whatsapp.onFile = { [weak self] file in self?.receiveFile(file, from: "WhatsApp") }
        telegram.onFileError = { [weak self] reason in self?.fileFailed(reason, from: "Telegram") }
        whatsapp.onFileError = { [weak self] reason in self?.fileFailed(reason, from: "WhatsApp") }
        telegram.onButton = { [weak self] data in self?.pressed(data, from: "Telegram") }
        // The phone link has noted the message and sent "delivered"; "read" follows once the coordinator takes it up.
        phone.onMessage = { [weak self] line in self?.receiveFromPhone(line) }
        phone.findFile = { [weak self] line, name in self?.fileForPhone(line: line, name: name) }
        // Only messages the phone sent get a receipt (PhoneLink.mark ignores every other squad chat line).
        manager.onTaken = { [weak self] id in self?.phone.mark(id, .handed) }
        manager.onLost = { [weak self] id in self?.phone.mark(id, .failed) }
        // In the session (or a routine starts): never handed on by itself again, also not after a restart (I08).
        manager.onPassed = { [weak self] id in self?.phone.mark(id, .passed) }
        phone.onStartRoutine = { [weak self] id, op in self?.startFromPhone(id, op: op) }
        phone.history = { [weak self] in await self?.phoneHistory() ?? [] }
        phone.snapshot = { [weak self] in self?.teamSnapshot() }
        phone.squad = { [weak self] in self?.settings.messengerProject.map { SquadID.of(path: $0.path) } }
        phone.approvals = { [weak self] in self?.waitingApprovals() ?? [] }
        phone.onAnswer = { [weak self] id, option in self?.answerFromPhone(id, option: option) }
        phone.onSaveRoutine = { [weak self] task, hour, minute, days, squad, op in
            self?.saveRoutineFromPhone(task, hour: hour, minute: minute, days: days, squad: squad, op: op)
        }
        team.onAppend = { [weak self] line, project in self?.forward(line, project: project) }
        watchers = [telegram.$state.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.flush("Telegram") },
                    whatsapp.$state.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.flush("WhatsApp") }]
    }

    func start() {
        // What waited when the Mac quit, noted before the link opens: a message that arrives in the next seconds is
        // on its way already and is not taken up a second time (finding I01).
        let backlog = Set(phone.unfinished().map(\.id))
        telegram.start(); whatsapp.start(); phone.start()
        // What the phone sent while the Mac was about to quit is handed on now, unless it has become too old for that.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            self?.resumePhoneMessages(only: backlog)
        }
        // The phone shows who is working and what waits for an answer: changes go out within a few seconds.
        snapshotTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pulseTick()
                self?.tellPhoneAboutSignIn()
                self?.sendApprovalsIfChanged()
                self?.sendSnapshotIfChanged()
            }
        }
    }

    func stop() { telegram.stop(); whatsapp.stop(); phone.stop(); snapshotTimer?.invalidate() }

    // MARK: iPhone

    /// A message from the phone; photos or files that came with it are copied into the squad's attachments first.
    private func receiveFromPhone(_ line: PhoneLine) {
        let text = stagePhoneFiles(phone.takeUploads(for: line.id), of: line)
        receive(text, from: "iPhone", id: line.id, squad: line.squad, resume: resumingWithFiles.remove(line.id) != nil)
    }

    /// Messages noted before a restart that announced files: they go on through the phone link once their files are
    /// there, and arrive here marked as resumed.
    private var resumingWithFiles: Set<UUID> = []

    /// The message's text with its files copied into the squad's attachments, and the received copies removed. Only
    /// when the message will go on in this squad (the checks of `receive`): a message written to another squad, or one
    /// that arrives before the app is set up, is refused there, and none of its files reach the current squad (B03).
    func stagePhoneFiles(_ files: [URL], of line: PhoneLine) -> String {
        defer { files.forEach { try? FileManager.default.removeItem(at: $0) } }
        guard !files.isEmpty, settings.value.onboarded, let project = settings.messengerProject,
              line.squad.map({ $0 == SquadID.of(path: project.path) }) ?? true else { return line.text }
        do {
            return Attachments.message(line.text, files: try Attachments.stage(files, in: project))
        } catch {
            phone.send(notice: .notSaved)
            return line.text
        }
    }

    /// A file a coordinator answer in this squad named, found the way the app finds it (only in the squad's folder,
    /// never in locked places), so the phone may fetch it. Nil for anything else.
    private func fileForPhone(line id: UUID, name: String) -> URL? {
        guard let project = settings.messengerProject,
              let line = team.recent(project: project.path).first(where: { $0.id == id }),
              line.kind == .agent, manager.isCoordinator(line.agent) else { return nil }
        return FileMentions.files(in: line.text, bases: [project]).first { $0.lastPathComponent == name }
    }

    /// The conversation as the phone shows it: the user's lines, the coordinator's answers and notices. The file
    /// names of the answers are looked up off the main thread (FileMentions checks the disk for every name).
    static let phoneHistoryLines = TeamLog.page

    private func phoneHistory() async -> [PhoneLine] {
        guard let project = settings.messengerProject else { return [] }
        // The team log holds every agent's lines; only the coordinator's and the user's are shown. 60 lines used to
        // leave the phone with about 30 messages; the frame budget (LinkChannel.historyBudget) still caps the size.
        let lines = team.recent(project: project.path, count: Self.phoneHistoryLines)
        await lookUpFiles(lines.filter { $0.kind == .agent && manager.isCoordinator($0.agent) }, project: project)
        return lines.compactMap(chatLine)
    }

    /// Resolves the file names of coordinator answers not seen yet, in the background, into `phoneFiles`.
    private func lookUpFiles(_ lines: [TeamLine], project: URL) async {
        let open = lines.filter { phoneFiles[$0.id] == nil }.map { ($0.id, $0.text) }
        guard !open.isEmpty else { return }
        let found = await Task.detached(priority: .utility) { () -> [UUID: [String]] in
            var names = [UUID: [String]]()
            for (id, text) in open { names[id] = FileMentions.files(in: text, bases: [project]).map(\.lastPathComponent) }
            return names
        }.value
        if phoneFiles.count + found.count > 2_000 { phoneFiles.removeAll() }
        phoneFiles.merge(found) { $1 }
    }

    /// Lines for the phone go out one after the other, each once its file names are known.
    private var phoneQueue: Task<Void, Never>?

    /// Each line is bound to the pairing and the squad it was written in: if the user switches squads or pairs
    /// another phone while its file names are looked up, it is dropped, not sent with the new state or to the new phone.
    private func sendToPhone(_ line: TeamLine) {
        let previous = phoneQueue
        let bound = phone.binding
        let project = settings.messengerProject
        phoneQueue = Task { @MainActor [weak self] in
            await previous?.value
            guard let self, self.phone.binding == bound else { return }
            if line.kind == .agent, self.manager.isCoordinator(line.agent), let project {
                await self.lookUpFiles([line], project: project)
            }
            if let chat = self.chatLine(line) { self.phone.send(chat, boundTo: bound) }
        }
    }

    private func chatLine(_ line: TeamLine) -> PhoneLine? {
        switch line.kind {
        case .user: return PhoneLine(id: line.id, kind: .user, from: settings.value.owner, text: line.text, time: line.date)
        case .agent:
            guard manager.isCoordinator(line.agent) else { return nil }
            // Files the answer shows in the app reach the phone as names only ("File on the Mac: reel.mp4"); looked
            // up beforehand (lookUpFiles), never here on the main thread.
            let files = settings.messengerProject == nil ? nil : (phoneFiles[line.id] ?? [])
            return PhoneLine(id: line.id, kind: .coordinator, from: line.from, text: line.text, time: line.date, files: files)
        case .notice: return PhoneLine(id: line.id, kind: .notice, from: "", text: line.text, time: line.date, word: line.word)
        }
    }

    private func teamSnapshot() -> TeamSnapshot? {
        guard let project = settings.messengerProject else { return nil }
        let coordinator = manager.agents.coordinator(in: project)
        let members = phoneAgents().map { agent in
            TeamSnapshot.Member(id: agent.id, name: agent.name, job: agent.jobTitle, avatar: agent.avatar,
                                working: manager.liveSession(for: agent.id)?.working == true, coordinator: agent.isCoordinator,
                                helper: agent.helper)
        }
        let routines = phoneRoutines(in: project).map { routine in
            TeamSnapshot.Routine(id: routine.id, agent: routine.agent.name, summary: routine.summary,
                                 task: String(routine.task.prefix(200)), running: self.routines?.testing.contains(routine.id) == true)
        }
        return TeamSnapshot(project: project.lastPathComponent, coordinator: coordinator?.name ?? "Mochi", members: members, routines: routines,
                            squad: SquadID.of(path: project.path))
    }

    /// The routines the phone may start: active, not asleep, and of an agent that is still in the squad (not archived).
    func phoneRoutines(in project: URL) -> [Routine] {
        let present = Set(manager.agents.agents(in: project).map(\.id))
        return (routines?.routines ?? []).filter { $0.project == project.path && $0.awake && present.contains($0.agentID) }
    }

    private func sendSnapshotIfChanged() {
        guard phone.paired, let fresh = teamSnapshot() else { return }
        func same(_ a: TeamSnapshot?, _ b: TeamSnapshot) -> Bool {
            a.map { $0.project == b.project && $0.squad == b.squad && $0.members == b.members && $0.routines == b.routines } ?? false
        }
        guard !same(lastSnapshot, fresh) else { return }
        lastSnapshot = fresh
        phone.sendState()
    }

    /// The agents the phone shows: the coordinator first, then the project's team.
    func phoneAgents() -> [Agent] {
        guard let project = settings.messengerProject else { return [] }
        let coordinator = manager.agents.coordinator(in: project)
        // The coordinator, then its helpers while they have a session (a helper that rests is nobody's business), then
        // the agents the user set up.
        let others = manager.agents.agents(in: project).filter { !$0.isCoordinator }
        let helpers = others.filter { $0.helper == true && manager.liveSession(for: $0.id) != nil }
        return [coordinator].compactMap { $0 } + helpers + others.filter { $0.helper != true }
    }

    /// Everything that waits for the user: the questions of the agents' programs, then the coordinator's suggestions.
    private func waitingApprovals() -> [Approval] {
        programApprovals() + openIdeas().map { Pulse.approval($0, coordinator: coordinatorName, avatar: coordinatorAvatar) }
            + watcherProposals().map { $0.approval(coordinator: coordinatorName, avatar: coordinatorAvatar) }
            + settingProposals().map { $0.approval(coordinator: coordinatorName, avatar: coordinatorAvatar) }
    }

    /// Watchers the coordinator of the messenger squad proposed, waiting for "Start".
    func watcherProposals() -> [WatcherProposal] {
        guard let project = settings.messengerProject?.path else { return [] }
        return manager.watcherProposals.filter { $0.project == project }
    }

    func settingProposals() -> [SettingProposal] {
        guard let project = settings.messengerProject?.path else { return [] }
        return manager.settingProposals.filter { $0.project == project }
    }

    /// "Apply" or "No" to a suggested change, from the phone or a messenger. False if it is no longer open.
    func answerSetting(_ id: String, option: String) -> Bool {
        guard let proposal = settingProposals().first(where: { $0.approvalID == id }) else { return false }
        if option == "apply" { return manager.applySetting(proposal.id) }
        manager.declineSetting(proposal.id)
        return true
    }

    /// "Start" or "No" to a proposed watcher, from the phone or a messenger. False if it is no longer open.
    func answerWatcher(_ id: String, option: String) -> Bool {
        guard let proposal = watcherProposals().first(where: { $0.approvalID == id }) else { return false }
        if option == "start" { return manager.startWatcher(proposal.id) }
        manager.declineWatcher(proposal.id)
        return true
    }

    /// The coordinator of the messenger project (every project has its own).
    private var messengerCoordinator: Agent? { settings.messengerProject.flatMap { manager.agents.coordinator(in: $0) } }
    private var coordinatorName: String { messengerCoordinator?.name ?? "Mochi" }
    private var coordinatorAvatar: String { messengerCoordinator?.avatar ?? MochiLook.coordinator.key }

    /// The pulse's suggestions for the messenger project, without those whose agent has left the squad (archived,
    /// deleted): "Do it" could not start them, so they are not offered.
    func openIdeas() -> [Idea] {
        guard let project = settings.messengerProject else { return [] }
        let present = Set(manager.agents.agents(in: project).map(\.id.uuidString))
        return Pulse.shared.ideas.filter { $0.project == project.path && present.contains($0.agent) }
    }

    /// Every question of these agents' programs that waits for the user right now.
    private func programApprovals() -> [Approval] {
        phoneAgents().compactMap { agent in
            guard let session = manager.liveSession(for: agent.id), session.isRunning, let ask = session.prompt else { return nil }
            let approval = Self.approval(ask, agent: agent, session: session.id, serial: session.promptSerial, since: nil)
            return Self.approval(ask, agent: agent, session: session.id, serial: session.promptSerial, since: approvalSeen[approval.id])
        }
    }

    /// The question as the phone shows it. Approvals get the same short wording as the card in the app.
    /// `serial` tells apart the same question asked twice: each time it is a question of its own.
    static func approval(_ ask: ClientPrompt, agent: Agent, session: UUID, serial: Int = 0, since: Date?) -> Approval {
        let guide = PromptGuide.explain(ask, name: agent.name)
        let fingerprint = ([session.uuidString, String(serial)] + ask.context + ask.options.map { $0.key + "\u{1}" + $0.label }).joined(separator: "\u{0}")
        let id = SHA256.hash(data: Data(fingerprint.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined()
        // Known questions travel in plain words; the program's text goes along only where it is what to decide on.
        let context = guide.showOriginal ? ask.context.joined(separator: "\n") : ""
        // The kind and the answers' meaning let the phone word the question in its own language; the Mac's title and
        // text go along for older phones. "May it work in this folder?" carries the whole path, since two squads'
        // folders can have the same name.
        let folder = guide.kind == .folder ? guide.folder : nil
        // Allow/deny marks are what the phone (also an older one) turns into quick actions on the lock screen. They
        // travel only for an everyday approval whose notification shows all there is to decide on: not for a decision
        // with real consequences, and not when the text is longer than a notification shows.
        // Not for a folder question either: the notification names only the folder's last part, and "Yes" on the lock
        // screen would be the same for two folders of that name (finding I05); it is decided in the app, on the path.
        // And not for a question whose start the Mac could not see (finding I04).
        let body = context.isEmpty ? guide.text : context
        let quick = guide.permission && guide.tone != .caution && guide.kind != .folder && (ask.complete || !guide.showOriginal)
            && Self.fitsNotification(body) && Self.fitsNotification(guide.title) && context.count <= Approval.maxContext
        let options = guide.choices.map {
            Approval.Option(key: $0.key, title: $0.title, detail: $0.detail, allow: quick ? $0.allow : nil, role: $0.role?.rawValue)
        }
        // A question whose own words are what is decided on, but whose beginning is not on the console, is answered on
        // the Mac only (finding I04); so is a folder question that names no folder (finding I05).
        let partial = (guide.showOriginal && !ask.complete) || (guide.kind == .folder && folder == nil)
        return Approval(id: id, agent: agent.name, avatar: agent.avatar, permission: guide.permission,
                        context: context, options: options, time: since ?? Date(),
                        title: guide.title, explanation: guide.text, caution: guide.tone == .caution, folder: folder, kind: guide.kind.rawValue,
                        shortened: partial)
    }

    /// Whether a notification shows this text whole: older phones cut after 300 characters, and the lock screen shows
    /// only a few lines.
    nonisolated static func fitsNotification(_ text: String) -> Bool {
        text.count <= Approval.notificationLimit && text.split(separator: "\n", omittingEmptySubsequences: false).count <= 4
    }

    private func sendApprovalsIfChanged() {
        let list = waitingApprovals()
        let ids = list.map(\.id)
        // Also without a phone: the pulse asks how long a question has been waiting.
        for approval in list where approvalSeen[approval.id] == nil { approvalSeen[approval.id] = approval.time }
        approvalSeen = approvalSeen.filter { ids.contains($0.key) }
        askOnMessengers(list)
        guard phone.paired, ids != lastApprovals || !refusedAnswers.isEmpty else { return }
        lastApprovals = ids
        phone.send(approvals: list, refused: Array(refusedAnswers))
        refusedAnswers = []
    }

    /// Questions whose answer from the phone was not passed on: the phone makes their card answerable again (I15).
    private var refusedAnswers = Set<String>()

    /// An answer from the phone counts only for the question that is open right now; the session checks the console
    /// once more before it types anything.
    private func answerFromPhone(_ id: String, option key: String) {
        guard let project = settings.messengerProject?.path else { return }
        if id.hasPrefix("watch-") || id.hasPrefix("setting-") {
            // "Start" or "Apply" only for a card the phone could show whole; "No" always counts.
            if key == "start" || key == "apply", waitingApprovals().first(where: { $0.id == id })?.complete == false {
                phone.send(notice: .questionTooLong)
                refusedAnswers.insert(id)
                lastApprovals = []
                return sendApprovalsIfChanged()
            }
            if !(id.hasPrefix("watch-") ? answerWatcher(id, option: key) : answerSetting(id, option: key)) {
                phone.send(notice: .suggestionNotOpen)
                refusedAnswers.insert(id)
            }
            lastApprovals = []
            return sendApprovalsIfChanged()
        }
        if id.hasPrefix("idea-") {
            // "Do it" counts only for a suggestion the phone could show whole (an older phone may offer it anyway).
            if let answer = Pulse.Answer(rawValue: key), let idea = openIdeas().first(where: { $0.id == id }),
               Pulse.approval(idea, coordinator: coordinatorName, avatar: coordinatorAvatar).options.contains(where: { $0.key == key }),
               self.answer(idea: id, answer, from: "iPhone") { return }
            phone.send(notice: .suggestionNotOpen)
            refusedAnswers.insert(id)
            lastApprovals = []
            sendApprovalsIfChanged()
            return
        }
        for agent in phoneAgents() {
            guard let session = manager.liveSession(for: agent.id), session.isRunning, let ask = session.prompt else { continue }
            let shown = Self.approval(ask, agent: agent, session: session.id, serial: session.promptSerial, since: nil)
            guard shown.id == id, let option = ask.options.first(where: { $0.key == key }) else { continue }
            // Too long for the phone to show whole: decided on the Mac only (an older phone still offers the buttons).
            guard shown.complete else {
                phone.send(notice: .questionTooLong)
                refusedAnswers.insert(id)
                return sendApprovalsIfChanged()
            }
            let chosen = shown.options.first { $0.key == key }
            let title = chosen?.title ?? option.label
            // Logged only once the key really went in; a question that changed meanwhile gets the "no longer open" note.
            session.answer(option, to: ask, serial: session.promptSerial) { [weak self] went in
                guard let self else { return }
                if went {
                    self.team.notice(NoticeWord(.answeredFromPhone, [agent.name, title, chosen?.role ?? ""]), project: project)
                } else {
                    self.phone.send(notice: .questionChanged)
                    self.refusedAnswers.insert(id)
                    self.lastApprovals = []
                }
                self.sendApprovalsIfChanged()
            }
            return
        }
        // The question was answered on the Mac or has changed: the phone gets the current list again.
        phone.send(notice: .questionNotOpen)
        refusedAnswers.insert(id)
        lastApprovals = []
        sendApprovalsIfChanged()
    }

    /// Without this the phone only sees silence: the coordinator waits for a sign-in on the Mac.
    private func tellPhoneAboutSignIn() {
        guard phone.paired, let coordinator = messengerCoordinator, let session = manager.liveSession(for: coordinator.id),
              session.needsLogin else { return }
        guard loginNoticeFor != session.id else { return }
        loginNoticeFor = session.id
        phone.send(notice: .signInFirst, [coordinator.name])
    }

    // MARK: Pulse

    /// What the pulse job needs from the app, written every few seconds (only when it changed).
    private func pulseTick() {
        let now = Date()
        let project = settings.messengerProject
        let coordinator = messengerCoordinator
        let on = Pulse.shared.enabled && project != nil && coordinator != nil
        var signals = [Pulse.Signal]()
        for agent in phoneAgents() {
            if manager.liveSession(for: agent.id)?.working == true {
                if busySince[agent.id] == nil { busySince[agent.id] = now }
            } else {
                busySince[agent.id] = nil
            }
            if on, let project, let since = busySince[agent.id], now.timeIntervalSince(since) > Pulse.busyLong {
                let minutes = Int(now.timeIntervalSince(since) / 60)
                signals.append(.init(id: "busy:\(agent.id.uuidString):\(Int(since.timeIntervalSince1970))", kind: "busy",
                                     text: "\(agent.name) has been working for \(minutes) minutes without a pause and may be stuck.",
                                     project: project.path))
            }
        }
        for approval in on ? programApprovals() : [] {
            guard let project, let seen = approvalSeen[approval.id], now.timeIntervalSince(seen) > Pulse.waitingLong else { continue }
            signals.append(.init(id: "wait:" + approval.id, kind: "waiting",
                                 text: "\(approval.agent) has been waiting for \(Int(now.timeIntervalSince(seen) / 60)) minutes for an answer to: "
                                     + String(approval.context.prefix(200)), project: project.path))
        }
        let config = Pulse.Config(
            enabled: on, project: project?.path ?? "",
            provider: coordinator?.provider.rawValue ?? "claude", owner: settings.value.owner, language: L10n.language.rawValue,
            agent: coordinator.map(Routine.AgentSnapshot.init),
            team: phoneAgents().filter { !$0.isCoordinator }.map { .init(id: $0.id.uuidString, name: $0.name, job: $0.jobTitle) })
        for idea in Pulse.shared.refresh(config: config, signals: signals) where idea.project == project?.path {
            Notifier.post(title: t("\(coordinatorName) has an idea", "\(coordinatorName) hat eine Idee"), body: idea.text)
        }
    }

    /// The user's answer to a suggestion, from the Mac or the phone. "Do it" hands the task to the agent it is meant
    /// for, as if the user had written it in the team chat. False if the suggestion no longer waits.
    @discardableResult
    func answer(idea id: String, _ answer: Pulse.Answer, from channel: String? = nil) -> Bool {
        // Before anything is noted: the suggestion must still wait, belong to a project, and for "Do it"
        // its agent must still be part of that project.
        guard let waiting = Pulse.shared.ideas.first(where: { $0.id == id }), let path = waiting.project else { return false }
        let project = URL(fileURLWithPath: path)
        let agent = UUID(uuidString: waiting.agent).flatMap { uuid in manager.agents.agents(in: project).first { $0.id == uuid } }
        if answer == .yes, agent == nil {
            team.notice(t("💡 \(waiting.agentName.isEmpty ? "The agent" : waiting.agentName) is no longer in this squad, so the suggestion was not started.",
                          "💡 \(waiting.agentName.isEmpty ? "Der Agent" : waiting.agentName) ist nicht mehr in diesem Squad, darum wurde der Vorschlag nicht gestartet."),
                        project: path)
            return false
        }
        // Noted first, started second: if the answer cannot be saved, nothing starts.
        guard let idea = Pulse.shared.answer(id, answer) else { return false }
        // Worded on each side in its own language (finding I18).
        let phoneNote = channel == "iPhone" ? "phone" : ""
        let coordinator = manager.agents.coordinator(in: project)?.name ?? "Mochi"
        switch answer {
        case .yes:
            team.notice(NoticeWord(.ideaAccepted, [idea.text, phoneNote]), project: path)
            if let agent { manager.sendTask(idea.task, to: agent.id, project: project) }
        case .later:
            team.notice(NoticeWord(.ideaLater, ["", phoneNote]), project: path)
        case .no:
            team.notice(NoticeWord(.ideaDeclined, [coordinator, phoneNote]), project: path)
        }
        sendApprovalsIfChanged()
        return true
    }

    /// A task from the phone becomes a routine of the coordinator at the chosen time.
    /// `op`: the phone's request id (newer phones). The routine gets an id made from it, so the same request read
    /// again (a copy, a restart before its receipt) finds its routine instead of making a second one.
    private func saveRoutineFromPhone(_ task: String, hour: Int, minute: Int, days: [Int], squad: PhoneLink.SquadTag, op: UUID? = nil) {
        guard let project = settings.messengerProject?.path, let routines, let coordinator = messengerCoordinator else {
            if let op { phone.mark(op, .failed) }
            return
        }
        let name = URL(fileURLWithPath: project).lastPathComponent
        // Made for the squad the phone showed: if the Mac has switched squads since, nothing lands in the wrong one.
        // The id tells apart two squads with the same folder name; a phone without it names the folder.
        // A phone that binds its messages also names the squad's id: a routine from it without one is refused too.
        if squad.id.map({ $0 != SquadID.of(path: project) }) ?? squad.name.map({ $0 != name || phone.phoneBinds }) ?? phone.phoneBinds {
            if let op { phone.mark(op, .refused) }
            phone.send(notice: .routineNotSavedOtherSquad)
            return
        }
        // The whole task or nothing: a part of it would be confirmed as if it were the task.
        guard task.count <= TeamSnapshot.maxRoutineTask else {
            if let op { phone.mark(op, .failed) }
            phone.send(notice: .routineTooLong, [String(TeamSnapshot.maxRoutineTask)])
            return
        }
        var routine = Routine(agent: coordinator)
        if let op {
            routine.id = Self.routineID(for: op)
            // Saved before (its receipt got lost): confirmed again, not saved a second time.
            if routines.routines.contains(where: { $0.id == routine.id }) { phone.mark(op, .handed); return }
            // Noted before it is saved: a restart in between does not save it again (the request is "passed").
            guard phone.markDurably(op, .passed) else { phone.send(notice: .notSaved); return }
        }
        routine.task = task; routine.hour = hour; routine.minute = minute; routine.days = days.count == 7 ? [] : days.sorted()
        routine.active = true
        let saved = routines.save(routine, agent: coordinator)
        if let op { phone.mark(op, saved ? .handed : .failed) }
        guard saved else { return }
        // The squad is named: an older phone cannot say which one it meant.
        team.notice(t("🗓 New routine in “\(name)”: \(coordinator.name) · \(routine.summary). You can change it on the Mac.",
                      "🗓 Neue Routine in „\(name)“: \(coordinator.name) · \(routine.summary). Ändern kannst du sie auf dem Mac."), project: project)
        sendSnapshotIfChanged()
    }

    /// A routine id made from the phone's request id: the same request always names the same routine.
    nonisolated static func routineID(for op: UUID) -> String { "p" + String(op.uuidString.lowercased().prefix(7)) }

    /// `op`: the phone's request id (newer phones), noted in the inbox. It is marked passed on disk before the start
    /// (if that fails, nothing starts), and handed or failed after it: the same request never starts a second run.
    private func startFromPhone(_ id: String, op: UUID? = nil) {
        guard let project = settings.messengerProject, let routines else {
            if let op { phone.mark(op, .failed) }
            return
        }
        // Only what the phone was offered: an archived agent's routine is not started from an old list.
        guard let routine = phoneRoutines(in: project).first(where: { $0.id == id }) else {
            if let op { phone.mark(op, .failed) }
            phone.send(notice: .routineNotStartable)
            return sendSnapshotIfChanged()
        }
        if let op, !phone.markDurably(op, .passed) {
            phone.send(notice: .notSaved)
            return
        }
        let what = routine.agent.name + " · " + routine.summary
        let text: String
        let result = routines.start(routine)
        if let op { phone.mark(op, result == .started ? .handed : .failed) }
        switch result {
        case .started: text = t("▶︎ Started: \(what). The result follows here.", "▶︎ Gestartet: \(what). Das Ergebnis kommt hierher.")
        case .alreadyRunning: text = t("\(what) is still running from before.", "\(what) läuft noch vom letzten Mal.")
        case .failed: text = t("The routine could not be started.", "Die Routine ließ sich nicht starten.")
        }
        team.notice(text, project: project.path)
        sendSnapshotIfChanged()
    }

    /// A message of the app itself (for example a usage warning) to every connected messenger, whether the user
    /// wrote from there recently or not. With `project`, only while that project is still the messenger's one.
    func announce(_ text: String, project: String? = nil) {
        deliver("ℹ️ " + text, to: "Telegram", project: project)
        deliver("Mochi Squad: " + text, to: "WhatsApp", project: project)
        if phone.paired, project == nil || project == settings.messengerProject?.path {
            phone.send(PhoneLine(kind: .notice, from: "", text: text))
        }
    }

    /// A message of the app waiting while a set-up messenger is still connecting. It is bound to the account it was
    /// meant for and, if it came from a project, to that project: it goes out only if both are still the same.
    struct Waiting: Equatable {
        let text: String
        let recipient: String
        let project: String?
    }
    private(set) var pending = [String: [Waiting]]()
    private var watchers = [AnyCancellable]()

    /// The account a messenger talks to now: the paired Telegram user or the linked WhatsApp number.
    func recipient(_ channel: String) -> String? {
        if channel == "Telegram" { return settings.messengers.telegram?.userID.map { "telegram:\($0)" } }
        return settings.messengers.whatsapp.map { "whatsapp:" + $0.number }
    }

    private func allowed(_ waiting: Waiting, on channel: String) -> Bool {
        guard recipient(channel) == waiting.recipient else { return false }
        return waiting.project == nil || waiting.project == settings.messengerProject?.path
    }

    func deliver(_ text: String, to channel: String, project: String? = nil) {
        guard let recipient = recipient(channel) else { return }
        if project != nil, project != settings.messengerProject?.path { return }
        if ready(channel) { return send(text, to: channel) }
        pending[channel, default: []] = Array((pending[channel, default: []] + [Waiting(text: text, recipient: recipient, project: project)]).suffix(10))
    }

    private func ready(_ channel: String) -> Bool {
        if channel == "Telegram" { return telegram.state == .ready }
        if case .open = whatsapp.state { return true }
        return false
    }

    /// Sends what waits once the messenger is ready; what no longer belongs to its account or project is dropped,
    /// and so is everything once the messenger is unlinked.
    func flush(_ channel: String) {
        guard var waiting = pending[channel] else { return }
        waiting.removeAll { !allowed($0, on: channel) }
        pending[channel] = waiting.isEmpty ? nil : waiting
        guard ready(channel), !waiting.isEmpty else { return }
        pending[channel] = nil
        waiting.forEach { send($0.text, to: channel) }
    }

    /// A notice of the app to a messenger: the iPhone words it itself, the others get the Mac's sentence.
    private func tell(_ key: NoticeKey, _ values: [String] = [], to channel: String) {
        if channel == "iPhone" { return phone.send(notice: key, values) }
        send(NoticeWording.text(NoticeWord(key, values), t) ?? "", to: channel)
    }

    func send(_ text: String, to channel: String) {
        switch channel {
        case "Telegram": telegram.send(text)
        case "WhatsApp": whatsapp.send(text)
        case "iPhone": phone.send(PhoneLine(kind: .notice, from: "", text: text))
        default: break
        }
    }

    /// `id` and `squad` come with a message of the iPhone: its line id and the squad it was written to.
    /// `resume`: it arrived before the Mac quit and was not handed on then.
    func receive(_ text: String, from channel: String, id: UUID? = nil, squad: String? = nil, resume: Bool = false) {
        guard settings.value.onboarded, let project = settings.messengerProject else {
            if let id { phone.mark(id, .failed) }
            return tell(.notSetUp, to: channel)
        }
        // Written to another squad than the one the Mac talks with now (it switched meanwhile): not passed on, so the
        // task does not reach a team it was not meant for. Older phones send no squad; theirs goes to the current one.
        if let id, let squad, squad != SquadID.of(path: project.path) {
            phone.mark(id, .refused)
            return tell(.otherSquad, [project.lastPathComponent], to: channel)
        }
        // The iPhone app always gets the conversation (see forward); the messengers only for a while after writing.
        if channel != "iPhone" { lastHeard[channel] = Date() }
        // "#keyword …" starts the routine with that keyword instead of going to the coordinator.
        if let routines, let (routine, input) = routines.match(message: text, project: project.path) {
            let what = routine.agent.name + " · " + routine.summary
            // Noted on disk before the routine starts: neither a copy nor a restart in between starts it a second
            // time (finding I08); if the Mac stops right now, the phone keeps "delivered" and is not run again.
            // If "passed" cannot be written, the routine does not start and nothing is confirmed (a restart would
            // otherwise find the message still waiting and start it again).
            if let id, !phone.markDurably(id, .passed) {
                return tell(.notSaved, to: channel)
            }
            let result = routines.start(routine, input: input.isEmpty ? nil : input)
            if let id { phone.mark(id, result == .started ? .handed : .failed) }
            switch result {
            case .started:
                send(routine.quiet == true
                     ? t("▶︎ Started: \(what). You hear back only if there is something new.", "▶︎ Gestartet: \(what). Du hörst nur etwas, wenn es Neues gibt.")
                     : t("▶︎ Started: \(what). The result follows here.", "▶︎ Gestartet: \(what). Das Ergebnis kommt hierher."), to: channel)
            case .alreadyRunning:
                send(t("\(what) is still running from before; try again when it is done.", "\(what) läuft noch vom letzten Mal; versuch es, wenn es fertig ist."), to: channel)
            case .failed:
                send(t("The routine could not be started.", "Die Routine ließ sich nicht starten."), to: channel)
            }
            return
        }
        manager.sendToTeam(text, project: project, via: channel, id: id ?? UUID(), resume: resume)
    }

    /// After a start: messages of the phone that had arrived but were not handed on yet. Young ones go to the
    /// coordinator now (once: the inbox notes them as handed); older ones are not started this late, the phone says so.
    /// `only`: the messages that waited before the link opened (see start); what arrived since is on its way already.
    func resumePhoneMessages(now: Date = Date(), only backlog: Set<UUID>? = nil) {
        for entry in phone.unfinished() where backlog.map({ $0.contains(entry.id) }) ?? true && !phone.arrived.contains(entry.id) {
            // A routine request noted but never started (the Mac quit right then): not started this late; its
            // receipt says so, and the phone offers "Run now" again.
            if entry.operation == true { phone.mark(entry.id, .failed); continue }
            guard let text = entry.text, now.timeIntervalSince(entry.time) < PhoneInbox.resumeWithin else {
                phone.mark(entry.id, .failed)
                tell(.tooOldAfterRestart, [SessionManager.oneLine(entry.text ?? "", 80)], to: "iPhone")
                continue
            }
            // With files: they are attached as on the first try, waiting for the ones the phone still sends (B06).
            if entry.files?.isEmpty == false, let line = phone.resumable(entry) {
                resumingWithFiles.insert(entry.id)
                phone.handOnAgain(line)
                continue
            }
            receive(text, from: "iPhone", id: entry.id, squad: entry.squad, resume: true)
        }
    }

    /// Answers and notices of the messenger project go to every messenger the user wrote from recently.
    private func forward(_ line: TeamLine, project: String) {
        guard project == settings.messengerProject?.path else { return }
        // The phone app shows the whole conversation, also what was written in the app or another messenger;
        // only its own lines it has already.
        if phone.paired, line.via != "iPhone" { sendToPhone(line) }
        guard line.kind != .user else { return }
        // The phone is a conversation with the coordinator: what other agents say in the team chat stays in the app.
        if line.kind == .agent, !manager.isCoordinator(line.agent) { return }
        let files = line.kind == .agent ? FileMentions.files(in: line.text, bases: [URL(fileURLWithPath: project)]) : []
        for (channel, heard) in lastHeard where Date().timeIntervalSince(heard) < Self.follow {
            // In WhatsApp the answer lands in the user's own chat, so it carries the coordinator's name; a Telegram bot speaks for itself.
            let named = channel == "WhatsApp" ? line.from + ": " + line.text : line.text
            send(line.kind == .agent ? named : "ℹ️ " + line.text, to: channel)
            if !files.isEmpty { offerFiles(files, on: channel, project: project) }
        }
    }
}
