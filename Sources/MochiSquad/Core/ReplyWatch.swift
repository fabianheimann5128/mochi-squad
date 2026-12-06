import Foundation

/// Replies to job applications the moment they arrive: Mochi keeps one IMAP IDLE connection to the user's mailbox
/// (scripts/mailwatch.py) while it runs, matches each new message to an open application and records it, with a
/// notification on the Mac. No model run is needed for that. The password is an app password the user makes and types
/// in; it lies in the keychain only and goes to the helper through its stdin.
@MainActor final class ReplyWatch: ObservableObject {
    static let shared = ReplyWatch()

    enum State: Equatable {
        case off, connecting, listening, loginFailed
        case problem(String)
    }

    @Published private(set) var state = State.off
    @Published private(set) var address: String?
    /// The last reply it recognised, for the status line.
    @Published private(set) var lastMatch: String?

    private var process: Process?
    private var runner: Task<Void, Never>?
    private static let keychainName = "applications.imap"
    private static let addressKey = "applicationsMailAddress"

    init() {
        address = UserDefaults.standard.string(forKey: Self.addressKey)
    }

    var configured: Bool { address != nil && Keychain.read(Self.keychainName) != nil }

    /// Saves the account and starts listening.
    func connect(address: String, password: String) {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let password = password.replacingOccurrences(of: " ", with: "")
        guard !address.isEmpty, !password.isEmpty, Keychain.save(password, as: Self.keychainName) else { return }
        UserDefaults.standard.set(address, forKey: Self.addressKey)
        self.address = address
        restart()
    }

    func disconnect() {
        stop()
        Keychain.delete(Self.keychainName)
        UserDefaults.standard.removeObject(forKey: Self.addressKey)
        address = nil
        state = .off
    }

    /// Starts when the app is installed and an account is set up; otherwise stays off.
    func restart() {
        stop()
        guard MochiApps.shared.isInstalled(JobApplicationStore.appID), let address,
              let password = Keychain.read(Self.keychainName), let script = AppPaths.script("mailwatch") else { state = .off; return }
        state = .connecting
        runner = Task { [weak self] in
            var pause = 5.0
            while !Task.isCancelled, let self {
                let ended = await self.runOnce(script: script, address: address, password: password)
                if Task.isCancelled || ended == .loginFailed { break }
                try? await Task.sleep(for: .seconds(pause))
                pause = min(pause * 2, 300)
            }
        }
    }

    func stop() {
        runner?.cancel()
        runner = nil
        if process?.isRunning == true { process?.terminate() }
        process = nil
    }

    private enum Ending { case loginFailed, other }

    private func runOnce(script: URL, address: String, password: String) async -> Ending {
        let process = Process(), input = Pipe(), output = Pipe()
        process.executableURL = AppPaths.python
        process.arguments = ["-I", "-B", script.path]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { state = .problem(error.localizedDescription); return .other }
        self.process = process
        let account = ["host": "imap.gmail.com", "user": address, "password": password]
        if let data = try? JSONSerialization.data(withJSONObject: account) {
            try? input.fileHandleForWriting.write(contentsOf: data + Data("\n".utf8))
        }
        try? input.fileHandleForWriting.close()
        defer { if process.isRunning { process.terminate() } }
        do {
            for try await line in output.fileHandleForReading.bytes.lines {
                guard let event = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any] else { continue }
                if event["ready"] as? Bool == true {
                    state = .listening
                } else if let mail = event["mail"] as? [String: String] {
                    handle(mail)
                } else if let error = event["error"] as? String {
                    if error == "login" { state = .loginFailed; return .loginFailed }
                    state = .problem(error)
                }
            }
        } catch {}
        return .other
    }

    private func handle(_ mail: [String: String]) {
        let store = JobApplicationStore.shared
        guard let (item, stage, summary) = store.match(mail) else { return }
        var fields = ["id": item.id.uuidString, "key": item.key ?? "", "company": item.company, "role": item.role, "stage": stage.rawValue,
                      "reply": summary, "via": "Mochi"]
        if let date = mail["date"], !date.isEmpty { fields["replied"] = date }
        if let id = mail["id"], !id.isEmpty {
            let search = "rfc822msgid:" + id.trimmingCharacters(in: CharacterSet(charactersIn: "<>"))
            fields["reply_proof"] = "https://mail.google.com/mail/u/0/#search/" + (search.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? search)
        }
        if item.key == nil { fields.removeValue(forKey: "key") }
        store.record(fields)
        lastMatch = item.company + " · " + stage.title
        Notifier.post(title: item.company + " · " + stage.title, body: summary)
    }
}

extension JobApplicationStore {
    /// Mail providers anyone can use: their domain says nothing about the company.
    nonisolated static let commonDomains: Set<String> = [
        "gmail.com", "googlemail.com", "outlook.com", "hotmail.com", "live.com", "icloud.com", "me.com", "yahoo.com",
        "gmx.de", "gmx.net", "web.de", "t-online.de", "freenet.de", "posteo.de", "proton.me", "protonmail.com",
    ]

    /// The open application a new message belongs to, the stage it moves to and one line about it; nil when it is
    /// about something else. Bounces name the address they failed for; replies come from the company's domain or
    /// name the company.
    func match(_ mail: [String: String]) -> (JobApplication, JobApplication.Stage, String)? {
        let from = (mail["from"] ?? "").lowercased(), subject = mail["subject"] ?? "", text = mail["text"] ?? ""
        let haystack = (subject + " " + text).lowercased()
        let open = sorted.filter { [.sent, .received, .talking, .offer].contains($0.stage) }
        func domain(_ address: String?) -> String? {
            guard let address, let at = address.lastIndex(of: "@") else { return nil }
            let host = address[address.index(after: at)...].lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "> "))
            return host.isEmpty || Self.commonDomains.contains(host) ? nil : host
        }
        func site(_ url: String?) -> String? {
            guard let url, let host = URL(string: url)?.host?.lowercased() else { return nil }
            return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        }
        let bounce = from.contains("mailer-daemon") || from.contains("postmaster")
            || ["undeliver", "delivery status", "nicht zugestellt", "unzustellbar", "returned mail", "delivery failure"].contains { haystack.contains($0) }
        let senderDomain = domain(from)
        let item: JobApplication? = {
            if bounce { return open.first { item in item.email.map { haystack.contains($0.lowercased()) } ?? false } }
            if let senderDomain, let hit = open.first(where: { item in
                [domain(item.email), site(item.website)].compactMap { $0 }.contains { $0 == senderDomain || senderDomain.hasSuffix("." + $0) }
            }) { return hit }
            // Portals (Personio, join, …) send for the company: then its name must be in the subject or the text.
            return open.first { item in
                let name = item.company.lowercased().replacingOccurrences(of: " gmbh", with: "").replacingOccurrences(of: " ag", with: "")
                    .trimmingCharacters(in: .whitespaces)
                return name.count >= 4 && haystack.contains(name)
                    && ["bewerbung", "application", "candidate", "kandidat", "stelle", "position"].contains { haystack.contains($0) }
            }
        }()
        guard let item else { return nil }
        let stage: JobApplication.Stage
        let summary: String
        if bounce {
            stage = .bounced; summary = t("Not delivered: the address bounced.", "Nicht zugestellt: die Adresse kam zurück.")
        } else if ["leider", "absage", "nicht weiter", "anderen kandidat", "andere kandidat", "nicht berücksichtigen", "unfortunately",
                    "not to move forward", "other candidates", "keine offene stelle"].contains(where: { haystack.contains($0) }) {
            stage = .rejected; summary = subject.isEmpty ? t("Rejection", "Absage") : subject
        } else if ["vertragsangebot", "unser angebot", "job offer", "offer letter", "zusage"].contains(where: { haystack.contains($0) }) {
            stage = .offer; summary = subject.isEmpty ? t("Offer", "Angebot") : subject
        } else if ["kennenlernen", "gespräch", "interview", "termin", "einladen", "einladung", "calendly"].contains(where: { haystack.contains($0) }) {
            stage = .talking; summary = subject.isEmpty ? t("Invitation", "Einladung") : subject
        } else {
            stage = item.stage == .sent ? .received : item.stage
            summary = subject.isEmpty ? t("Reply received", "Antwort erhalten") : subject
        }
        return (item, stage, String(summary.prefix(200)))
    }
}
