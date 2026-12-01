import Foundation
import MochiLink
import Security

/// A voice message, photo or file that came in through Telegram or WhatsApp, saved by the helper into the app's own
/// folder (agents cannot read there; it is copied into the squad's attachments when the message goes on).
struct MessengerFile: Equatable {
    enum Kind: String { case voice, photo, document }
    let kind: Kind
    let url: URL
    let name: String
    let caption: String

    /// From a helper's event; nil unless the file lies in the app's messenger folder.
    init?(_ event: [String: Any]) {
        guard let kind = (event["kind"] as? String).flatMap(Kind.init(rawValue:)), let path = event["path"] as? String,
              let folder = Self.folder(), URL(fileURLWithPath: path).deletingLastPathComponent().standardizedFileURL == folder.standardizedFileURL
        else { return nil }
        self.init(kind: kind, url: URL(fileURLWithPath: path), name: event["name"] as? String ?? "", caption: event["caption"] as? String ?? "")
    }

    init(kind: Kind, url: URL, name: String, caption: String) {
        self.kind = kind; self.url = url; self.name = FilePart.safeName(name); self.caption = caption
    }

    /// Where the helpers save downloads: private to the user.
    static func folder(base: URL = AppPaths.support) -> URL? {
        let folder = base.appendingPathComponent("Messenger files", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            return folder
        } catch { return nil }
    }

    static var unsupported: String {
        t("I can't read that here. Send text, a voice message, a photo or a file.",
          "Das kann ich hier nicht lesen. Schick Text, eine Sprachnachricht, ein Foto oder eine Datei.")
    }
}

/// Ids of incoming messenger messages already taken in, per account, on disk (private to the user): a message the
/// service delivers again is passed on once only, also after a restart. The latest `limit` are kept.
struct SeenMessages {
    let file: URL
    var limit = 2000
    private var keys: [String]?

    init(file: URL) { self.file = file }

    /// True if the id is new for this account; it is noted at once. If the note cannot be written, this run still
    /// remembers it.
    mutating func first(_ id: String, account: String) -> Bool {
        var list = keys ?? Self.load(file)
        let key = account + "|" + id
        guard !list.contains(key) else { keys = list; return false }
        list.append(key)
        if list.count > limit { list.removeFirst(list.count - limit) }
        keys = list
        if let data = try? JSONEncoder().encode(list) {
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                     attributes: [.posixPermissions: 0o700])
            if (try? data.write(to: file, options: .atomic)) != nil {
                try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            }
        }
        return true
    }

    private static func load(_ file: URL) -> [String] {
        AppPaths.readSmallFile(file, limit: 512_000).flatMap { try? JSONDecoder().decode([String].self, from: $0) } ?? []
    }
}

/// A file an answer offered on a messenger, bound to what it was when offered: the squad, the account the offer went
/// to and the file itself (its inode, size and modification time). A file replaced or changed since, an offer from
/// another squad or to another account, and an old offer send nothing.
struct OfferedFile: Equatable {
    struct Identity: Equatable { let inode: UInt64; let size: UInt64; let modified: Date }

    let url: URL
    let project: String
    let recipient: String
    let identity: Identity
    let expires: Date

    static let lifetime: TimeInterval = 12 * 3600

    init?(_ url: URL, project: String, recipient: String, now: Date = Date()) {
        guard let identity = Self.identity(of: url) else { return nil }
        self.url = url; self.project = project; self.recipient = recipient; self.identity = identity
        expires = now.addingTimeInterval(Self.lifetime)
    }

    /// A regular file's identity; nil for a link, a folder or a missing file.
    static func identity(of url: URL) -> Identity? {
        guard let info = try? FileManager.default.attributesOfItem(atPath: url.path), info[.type] as? FileAttributeType == .typeRegular,
              let inode = (info[.systemFileNumber] as? NSNumber)?.uint64Value, let size = (info[.size] as? NSNumber)?.uint64Value,
              let modified = info[.modificationDate] as? Date else { return nil }
        return Identity(inode: inode, size: size, modified: modified)
    }
}

/// What a button on Telegram or a "1"/"2" or "file" on WhatsApp stands for. Tokens are random (Telegram allows 64
/// bytes per button), so a button from before a restart never names a new question or file; each counts once and
/// for `OfferedFile.lifetime` at most, and only the latest ones are kept.
struct MessengerActions {
    enum Action: Equatable {
        case answer(approval: String, option: String)
        case file(OfferedFile)
    }

    /// A WhatsApp question waiting for "1" or "2": its two options, its text and when it went out.
    struct Numbered: Equatable {
        let approval: String
        let allow: String
        let deny: String
        var text = ""
        var since = Date()
    }

    private var known = [String: (action: Action, made: Date)]()
    private var order = [String]()
    /// Questions already put to the messengers, so each is asked once.
    var asked = Set<String>()
    /// WhatsApp has no buttons: the one question "1" or "2" answers now. Only one at a time, so a digit can never
    /// decide another question than the one the user saw last; the others wait in `queued`.
    var numbered: Numbered?
    var queued = [Numbered]()
    /// WhatsApp: the files of the latest answer, sent on "file".
    var files = [OfferedFile]()

    mutating func token(for action: Action, prefix: String, now: Date = Date()) -> String {
        var bytes = [UInt8](repeating: 0, count: 12)
        if SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) != errSecSuccess {
            var generator = SystemRandomNumberGenerator()
            bytes = bytes.map { _ in UInt8.random(in: 0...255, using: &generator) }
        }
        let token = prefix + ":" + Data(bytes).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
        known[token] = (action, now)
        order.append(token)
        if order.count > 200 { known[order.removeFirst()] = nil }
        return token
    }

    func action(for token: String, now: Date = Date()) -> Action? {
        guard let entry = known[token], now.timeIntervalSince(entry.made) < OfferedFile.lifetime else { return nil }
        return entry.action
    }

    /// The action of a pressed button, used up: the same button (and for a question, its other answer) counts no more.
    mutating func use(_ token: String, now: Date = Date()) -> Action? {
        let action = action(for: token, now: now)
        known[token] = nil
        if case .answer(let approval, _) = action {
            known = known.filter { if case .answer(approval, _) = $0.value.action { return false } else { return true } }
        }
        order.removeAll { known[$0] == nil }
        return action
    }
}

extension MessengerHub {
    // MARK: Text, voice, photos and files in

    /// WhatsApp text: "1"/"2" answers the waiting question, "file" sends the latest answer's files; anything else goes on.
    func receiveText(_ text: String, from channel: String) {
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        defer { askNextNumbered() }
        if let pending = actions.numbered, Date().timeIntervalSince(pending.since) < Self.follow, word == "1" || word == "2" {
            actions.numbered = nil
            answerFromMessenger(pending.approval, option: word == "1" ? pending.allow : pending.deny, channel: channel)
            return
        }
        if ["datei", "dateien", "file", "files"].contains(word), !actions.files.isEmpty {
            let offers = actions.files
            actions.files = []
            let valid = offers.filter { stillOffered($0, on: channel) }
            valid.forEach { whatsapp.sendFile($0.url) }
            if valid.count < offers.count {
                send(t("A file changed or is no longer there since I offered it; I did not send it. Ask again for the current one.",
                       "Eine Datei hat sich seit dem Angebot geändert oder ist nicht mehr da; ich habe sie nicht geschickt. Frag noch einmal nach der aktuellen."), to: channel)
            }
            return
        }
        receive(text, from: channel)
    }

    /// The transcription of a voice message; replaceable in tests.
    typealias Transcriber = (URL, Locale, Bool) async -> Result<String, VoiceNote.Failure>

    /// A voice message becomes text on this Mac; a photo or file is copied into the squad's attachments.
    func receiveFile(_ file: MessengerFile, from channel: String) {
        lastHeard[channel] = Date()
        switch file.kind {
        case .voice:
            let locale = L10n.language.locale
            let server = settings.value.serverDictation == true
            // Bound to the squad and the account it came in for: a switch while it is transcribed does not carry it
            // into the new squad, and nothing goes to an account linked meanwhile.
            let project = settings.messengerProject?.path, account = recipient(channel)
            let transcribe = transcriber
            Task { @MainActor [weak self] in
                let result = await transcribe(file.url, locale, server)
                try? FileManager.default.removeItem(at: file.url)
                guard let self, self.recipient(channel) == account else { return }
                guard self.settings.messengerProject?.path == project else {
                    return self.send(t("Your voice message was not passed on: the Mac switched to another squad meanwhile. Send it again if it is meant for that one.",
                                       "Deine Sprachnachricht wurde nicht weitergegeben: Der Mac ist inzwischen in einen anderen Squad gewechselt. Schick sie noch einmal, wenn sie für diesen gedacht ist."), to: channel)
                }
                switch result {
                case .success(let text): self.receive(VoiceNote.message(text), from: channel)
                case .failure(let failure): self.send(failure.reply, to: channel)
                }
            }
        case .photo, .document:
            defer { try? FileManager.default.removeItem(at: file.url) }
            guard let project = settings.messengerProject else {
                return send(t("Mochi Squad is not set up yet. Open the app on your Mac first.", "Mochi Squad ist noch nicht eingerichtet. Öffne zuerst die App auf deinem Mac."), to: channel)
            }
            // The helper saved it under a random name; the squad gets it under the name the user sent.
            let named = FileManager.default.temporaryDirectory.appendingPathComponent("mochi-" + UUID().uuidString, isDirectory: true)
            defer { try? FileManager.default.removeItem(at: named) }
            do {
                try FileManager.default.createDirectory(at: named, withIntermediateDirectories: true)
                let copy = named.appendingPathComponent(file.name.isEmpty ? file.url.lastPathComponent : file.name)
                try FileManager.default.copyItem(at: file.url, to: copy)
                let staged = try Attachments.stage([copy], in: project)
                receive(Attachments.message(file.caption, files: staged), from: channel)
            } catch {
                send((error as? LocalizedError)?.errorDescription ?? t("That file could not be saved in the squad.", "Die Datei ließ sich nicht im Squad ablegen."), to: channel)
            }
        }
    }

    /// The largest file each messenger's helper takes in, in MB (MiB): Telegram's Bot API hands out at most 20
    /// (scripts/telegram.py MAX_DOWNLOAD), the WhatsApp helper takes 25 (scripts/whatsapp/bridge.mjs MAX_FILE).
    static func incomingLimit(_ channel: String) -> Int { channel == "WhatsApp" ? 25 : 20 }

    func fileFailed(_ reason: String, from channel: String) {
        let limit = Self.incomingLimit(channel)
        send(reason == "large"
             ? t("That is too large for me (more than \(limit) MB). Put it into the squad folder on the Mac instead.",
                 "Das ist mir zu groß (über \(limit) MB). Leg es stattdessen am Mac in den Squad-Ordner.")
             : t("I could not load that. Please send it again.", "Das konnte ich nicht laden. Schick es bitte noch einmal."), to: channel)
    }

    // MARK: Buttons

    func pressed(_ token: String, from channel: String) {
        switch actions.use(token) {
        case .answer(let approval, let option): answerFromMessenger(approval, option: option, channel: channel)
        case .file(let offer):
            guard stillOffered(offer, on: channel) else {
                return send(t("That file changed or is no longer there since I offered it. Ask again for the current one.",
                              "Diese Datei hat sich seit dem Angebot geändert oder ist nicht mehr da. Frag noch einmal nach der aktuellen."), to: channel)
            }
            telegram.sendFile(offer.url)
        case nil:
            send(t("That button is no longer valid.", "Dieser Knopf gilt nicht mehr."), to: channel)
        }
    }

    /// An offer still stands for exactly what was offered: not expired, the same squad, the same account, the same file.
    func stillOffered(_ offer: OfferedFile, on channel: String, now: Date = Date()) -> Bool {
        now < offer.expires && settings.messengerProject?.path == offer.project && recipient(channel) == offer.recipient
            && OfferedFile.identity(of: offer.url) == offer.identity
    }

    // MARK: Approvals

    /// Everyday questions (those with a clear "allow" and "no" the phone may answer from its lock screen) also go to
    /// the messengers the user wrote from recently: Telegram with buttons, WhatsApp with "1" or "2". Each once; on
    /// WhatsApp one at a time.
    func askOnMessengers(_ list: [Approval]) {
        let open = Set(list.map(\.id))
        actions.asked = actions.asked.filter { open.contains($0) }
        if let pending = actions.numbered, !open.contains(pending.approval) { actions.numbered = nil }
        actions.queued.removeAll { !open.contains($0.approval) }
        defer { askNextNumbered() }
        let channels = lastHeard.filter { Date().timeIntervalSince($0.value) < Self.follow }.map(\.key)
        guard !channels.isEmpty else { return }
        for approval in list where !actions.asked.contains(approval.id) {
            guard !approval.id.hasPrefix("idea-"), let allow = approval.allowOption, let deny = approval.denyOption else { continue }
            actions.asked.insert(approval.id)
            let text = "✋ " + (approval.title ?? approval.agent) + "\n" + (approval.context.isEmpty ? (approval.explanation ?? "") : approval.context)
            if channels.contains("Telegram") {
                let yes = actions.token(for: .answer(approval: approval.id, option: allow.key), prefix: "a")
                let no = actions.token(for: .answer(approval: approval.id, option: deny.key), prefix: "a")
                telegram.ask(text, buttons: [(t("Allow", "Erlauben"), yes), (t("No", "Nein"), no)])
            }
            if channels.contains("WhatsApp") {
                actions.queued.append(.init(approval: approval.id, allow: allow.key, deny: deny.key, text: text))
            }
        }
    }

    /// WhatsApp has one "1"/"2" at a time: the next waiting question goes out once the one before is answered,
    /// closed or too old to count.
    func askNextNumbered(now: Date = Date()) {
        if let pending = actions.numbered, now.timeIntervalSince(pending.since) < Self.follow { return }
        actions.numbered = nil
        guard !actions.queued.isEmpty, let heard = lastHeard["WhatsApp"], now.timeIntervalSince(heard) < Self.follow else { return }
        var next = actions.queued.removeFirst()
        next.since = now
        actions.numbered = next
        let more = actions.queued.isEmpty ? "" : "\n" + t("(\(actions.queued.count) more question(s) follow after this one.)",
                                                           "(Danach folgen noch \(actions.queued.count) Frage(n).)")
        whatsapp.send(next.text + "\n\n" + t("Reply 1 to allow, 2 for no.", "Antworte 1 zum Erlauben, 2 für Nein.") + more)
    }
    /// The answer from a messenger, for the question that is open right now only; the session checks the console again.
    func answerFromMessenger(_ id: String, option key: String, channel: String) {
        guard let project = settings.messengerProject?.path else { return }
        if id.hasPrefix("watch-") || id.hasPrefix("setting-") {
            if !(id.hasPrefix("watch-") ? answerWatcher(id, option: key) : answerSetting(id, option: key)) { send(t("That suggestion is no longer open.", "Dieser Vorschlag ist nicht mehr offen."), to: channel) }
            return
        }
        for agent in phoneAgents() {
            guard let session = manager.liveSession(for: agent.id), session.isRunning, let ask = session.prompt else { continue }
            let shown = Self.approval(ask, agent: agent, session: session.id, serial: session.promptSerial, since: nil)
            guard shown.id == id, shown.complete, let option = ask.options.first(where: { $0.key == key }) else { continue }
            let title = shown.options.first { $0.key == key }?.title ?? option.label
            session.answer(option, to: ask, serial: session.promptSerial) { [weak self] went in
                guard let self else { return }
                if went {
                    self.team.notice("✋ " + agent.name + ": „" + title + "“ (" + channel + ")", project: project)
                } else {
                    self.send(t("That question changed meanwhile; have a look on your Mac.", "Die Frage hat sich inzwischen geändert; schau sie dir am Mac an."), to: channel)
                }
            }
            return
        }
        send(t("That question is no longer open.", "Diese Frage ist nicht mehr offen."), to: channel)
    }

    // MARK: Files out

    /// The files an answer named, offered on the messenger: buttons on Telegram, "file" on WhatsApp. Only what lies in
    /// the squad's folder (FileMentions) and is small enough to travel.
    func offerFiles(_ files: [URL], on channel: String, project: String) {
        guard let account = recipient(channel) else { return }
        let small = files.filter { ((try? $0.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? .max) <= FilePart.maxSize }
            .compactMap { OfferedFile($0, project: project, recipient: account) }.prefix(6)
        guard !small.isEmpty else { return }
        switch channel {
        case "Telegram":
            let buttons = small.map { ("📎 " + $0.url.lastPathComponent, actions.token(for: .file($0), prefix: "f")) }
            telegram.ask(t("Want the file on your phone?", "Willst du die Datei aufs Handy?"), buttons: buttons)
        case "WhatsApp":
            actions.files = Array(small)
            whatsapp.send("📎 " + small.map(\.url.lastPathComponent).joined(separator: ", ") + "\n"
                          + t("Reply “file” and I'll send it.", "Antworte „Datei“, dann schicke ich sie dir."))
        default: break
        }
    }
}
