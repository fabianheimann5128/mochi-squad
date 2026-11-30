import Foundation
import MochiLink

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

/// What a button on Telegram or a "1"/"2" or "file" on WhatsApp stands for. Short tokens, since Telegram allows 64
/// bytes per button; only the latest ones are kept.
struct MessengerActions {
    enum Action: Equatable {
        case answer(approval: String, option: String)
        case file(URL)
    }

    private var next = 1
    private var known = [String: Action]()
    private var order = [String]()
    /// Questions already put to the messengers, so each is asked once.
    var asked = Set<String>()
    /// WhatsApp has no buttons: the question waiting for "1" or "2", with its two options, and when it was asked.
    var numbered: (approval: String, allow: String, deny: String, since: Date)?
    /// WhatsApp: the files of the latest answer, sent on "file".
    var files = [URL]()

    mutating func token(for action: Action, prefix: String) -> String {
        let token = prefix + ":" + String(next)
        next += 1
        known[token] = action
        order.append(token)
        if order.count > 200 { known[order.removeFirst()] = nil }
        return token
    }

    func action(for token: String) -> Action? { known[token] }
}

extension MessengerHub {
    // MARK: Text, voice, photos and files in

    /// WhatsApp text: "1"/"2" answers the waiting question, "file" sends the latest answer's files; anything else goes on.
    func receiveText(_ text: String, from channel: String) {
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let pending = actions.numbered, Date().timeIntervalSince(pending.since) < Self.follow, word == "1" || word == "2" {
            actions.numbered = nil
            answerFromMessenger(pending.approval, option: word == "1" ? pending.allow : pending.deny, channel: channel)
            return
        }
        if ["datei", "dateien", "file", "files"].contains(word), !actions.files.isEmpty {
            actions.files.forEach { whatsapp.sendFile($0) }
            actions.files = []
            return
        }
        receive(text, from: channel)
    }

    /// A voice message becomes text on this Mac; a photo or file is copied into the squad's attachments.
    func receiveFile(_ file: MessengerFile, from channel: String) {
        lastHeard[channel] = Date()
        switch file.kind {
        case .voice:
            let locale = L10n.language.locale
            let server = settings.value.serverDictation == true
            Task { @MainActor [weak self] in
                let result = await VoiceNote.transcribe(file.url, locale: locale, serverAllowed: server)
                try? FileManager.default.removeItem(at: file.url)
                guard let self else { return }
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

    func fileFailed(_ reason: String, from channel: String) {
        send(reason == "large"
             ? t("That is too large for me (more than 20 MB). Put it into the squad folder on the Mac instead.",
                 "Das ist mir zu groß (über 20 MB). Leg es stattdessen am Mac in den Squad-Ordner.")
             : t("I could not load that. Please send it again.", "Das konnte ich nicht laden. Schick es bitte noch einmal."), to: channel)
    }

    // MARK: Buttons

    func pressed(_ token: String, from channel: String) {
        switch actions.action(for: token) {
        case .answer(let approval, let option): answerFromMessenger(approval, option: option, channel: channel)
        case .file(let url):
            guard FileManager.default.fileExists(atPath: url.path) else {
                return send(t("That file is no longer there.", "Diese Datei ist nicht mehr da."), to: channel)
            }
            telegram.sendFile(url)
        case nil:
            send(t("That button is no longer valid.", "Dieser Knopf gilt nicht mehr."), to: channel)
        }
    }

    // MARK: Approvals

    /// Everyday questions (those with a clear "allow" and "no" the phone may answer from its lock screen) also go to
    /// the messengers the user wrote from recently: Telegram with buttons, WhatsApp with "1" or "2". Each once.
    func askOnMessengers(_ list: [Approval]) {
        let open = Set(list.map(\.id))
        actions.asked = actions.asked.filter { open.contains($0) }
        if let pending = actions.numbered, !open.contains(pending.approval) { actions.numbered = nil }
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
                actions.numbered = (approval.id, allow.key, deny.key, Date())
                whatsapp.send(text + "\n\n" + t("Reply 1 to allow, 2 for no.", "Antworte 1 zum Erlauben, 2 für Nein."))
            }
        }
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
    func offerFiles(_ files: [URL], on channel: String) {
        let small = files.filter { ((try? $0.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? .max) <= FilePart.maxSize }.prefix(6)
        guard !small.isEmpty else { return }
        switch channel {
        case "Telegram":
            let buttons = small.map { ("📎 " + $0.lastPathComponent, actions.token(for: .file($0), prefix: "f")) }
            telegram.ask(t("Want the file on your phone?", "Willst du die Datei aufs Handy?"), buttons: buttons)
        case "WhatsApp":
            actions.files = Array(small)
            whatsapp.send("📎 " + small.map(\.lastPathComponent).joined(separator: ", ") + "\n"
                          + t("Reply “file” and I'll send it.", "Antworte „Datei“, dann schicke ich sie dir."))
        default: break
        }
    }
}
