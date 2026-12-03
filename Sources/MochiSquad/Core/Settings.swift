import Foundation

/// An extra subscription (a further ChatGPT or Claude plan) with its own sign-in. The id names its folder in the app data.
struct Account: Codable, Equatable, Identifiable, Hashable {
    let id: String
    var name: String
    /// The program it belongs to; nil for plans added before Claude plans existed, which are ChatGPT plans.
    var provider: Provider?

    var program: Provider { provider ?? .codex }
    /// "ChatGPT plan" or "Claude plan", as the interface names it.
    static func kind(_ provider: Provider) -> String {
        provider == .claude ? t("Claude plan", "Claude-Abo") : t("ChatGPT plan", "ChatGPT-Abo")
    }

    /// Id from the name: lowercase letters, digits and hyphens, with a random part against duplicates.
    static func makeID(from name: String) -> String {
        let slug = name.lowercased().unicodeScalars.map { CharacterSet.alphanumerics.contains($0) && $0.isASCII ? Character($0) : "-" }
        let base = String(String(slug).split(separator: "-").joined(separator: "-").prefix(24))
        return (base.isEmpty ? "plan" : base) + "-" + String(UUID().uuidString.prefix(4)).lowercased()
    }
}

/// Messengers through which the user reaches the team chat from the phone. Secrets are not stored here:
/// the Telegram bot token lives in the keychain, the WhatsApp session in the app data.
struct Messengers: Codable, Equatable {
    struct Telegram: Codable, Equatable {
        /// Bot user name without "@".
        var bot: String
        /// The only Telegram account that may talk to the bot; nil until pairing is confirmed.
        var userID: Int64?
        var userName: String?
    }
    struct WhatsApp: Codable, Equatable {
        /// Phone number of the linked account; messages are exchanged in its "Message yourself" chat only.
        var number: String
    }
    /// The Mochi app on the user's iPhone, paired through a QR code. The shared secret lives in the keychain.
    struct Phone: Codable, Equatable {
        /// This Mac's link id.
        var mac: UUID
        /// The phone's name once it said hello; nil while the code waits to be scanned.
        var device: String?
        /// The tag of the code the pairing began with, once the phone and the Mac have replaced its secret (finding
        /// B23); nil while the code's secret is in use.
        var origin: String? = nil
    }
    var telegram: Telegram?
    var whatsapp: WhatsApp?
    var phone: Phone?
    /// Project whose team chat the messengers talk to; nil means the first project.
    var project: String?
}

/// The user's settings. They live in settings.json; the Python helpers read the name and language from it.
struct AppSettings: Codable, Equatable {
    var ownerName = ""
    var coordinatorName = "Mochi"
    var projects: [String] = []
    var onboarded = false
    /// Extra ChatGPT subscriptions; nil until one is added.
    var accounts: [Account]?
    /// Interface language the user picked; nil means: follow the Mac's language.
    var language: Language?
    /// The language the user dictates in: "de" or "en"; nil means: like the interface.
    var dictation: String?
    /// Dictation may use Apple's speech recognition servers when the Mac cannot recognise the language on its own.
    /// Off (nil) by default: then dictation runs on the Mac only, or says why it cannot.
    var serverDictation: Bool?
    /// For power users: the switch between chat and the client's console in the chat header (View menu). Off by default.
    /// From the time the client's terminal could be shown beside the chat (View › Show console, until 0.3.4). Kept so
    /// old settings files read; nothing uses it.
    var showConsole: Bool?
    var messengers: Messengers?
    /// Keeps the Mac from going to sleep on its own while the app is open (for a Mac that serves as the agents' computer).
    var alwaysAwake: Bool?
    /// Folder of Mochi Memory; nil means ~/Mochi Memory. The Python helpers read it too.
    var memoryFolder: String?
    /// The Obsidian vault whose other notes agents may read (never change); nil = not allowed, and then agents
    /// cannot read the vault Mochi Memory lies in at all. The launcher checks it again: only the usable vault
    /// (canonical path) that holds the memory folder counts.
    var obsidianNotes: String?
    /// What happens when an agent's plan reaches its limit: "ask" (nil), "auto" or "off". See SessionManager+StandIn.
    var fallback: String?
    var fallbackMode: Fallback { fallback.flatMap(Fallback.init(rawValue:)) ?? .ask }

    /// Display name of the user in briefings; a neutral fallback while setup is missing.
    var owner: String { ownerName.trimmingCharacters(in: .whitespaces).isEmpty ? t("the user", "dem Nutzer") : ownerName }
}

@MainActor final class SettingsStore: ObservableObject {
    @Published var value: AppSettings {
        didSet {
            guard value != oldValue else { return }
            L10n.language = value.language ?? system
            save()
        }
    }
    private let file: URL
    /// The Mac's own language, used until the user picks one (fixed in tests).
    private let system: Language

    init(file: URL = AppPaths.file("settings.json"), system: Language = .system()) {
        self.file = file
        self.system = system
        value = JSONFile.load(AppSettings.self, from: file) ?? AppSettings()
        L10n.language = value.language ?? system
    }

    var language: Language { value.language ?? system }

    /// Registered project folders that still exist.
    var projects: [URL] {
        value.projects.map { URL(fileURLWithPath: $0, isDirectory: true) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    static var refusedProject: String {
        t("This folder cannot be a squad's folder: agents could otherwise reach credentials and system files. Choose a folder inside your home folder.",
          "Dieser Ordner geht für einen Squad nicht: Agenten könnten sonst an Zugangsdaten und Systemdateien. Wähle einen Ordner unterhalb deines Benutzerordners.")
    }

    /// Like common.project_allowed: never the home folder itself, nothing above it and nothing in ~/Library.
    static func projectAllowed(_ folder: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> Bool {
        let path = folder.standardizedFileURL.resolvingSymlinksInPath().path
        let home = home.standardizedFileURL.resolvingSymlinksInPath().path
        if path == home || (home + "/").hasPrefix(path == "/" ? "/" : path + "/") { return false }
        // Inside the home folder, ~/Library, ~/Applications and hidden folders such as ~/.ssh, ~/.claude or ~/.codex are off limits.
        guard path.hasPrefix(home + "/"), let first = path.dropFirst(home.count + 1).split(separator: "/").first else { return true }
        return first != "Library" && first != "Applications" && !first.hasPrefix(".")
    }

    /// Adds the folder as a project. `false` if it is not allowed as one.
    @discardableResult
    func addProject(_ folder: URL) -> Bool {
        guard Self.projectAllowed(folder) else { return false }
        let path = folder.standardizedFileURL.resolvingSymlinksInPath().path
        if !value.projects.contains(path) { value.projects.append(path) }
        return true
    }

    var accounts: [Account] { value.accounts ?? [] }

    func accounts(for provider: Provider) -> [Account] { accounts.filter { $0.program == provider } }

    func addAccount(named name: String, provider: Provider = .codex) -> Account {
        // A random part keeps ids apart; one that is taken anyway is drawn again.
        var id = Account.makeID(from: name)
        while accounts.contains(where: { $0.id == id }) { id = Account.makeID(from: name) }
        let account = Account(id: id, name: name, provider: provider)
        value.accounts = accounts + [account]
        return account
    }

    /// Removes the subscription together with its sign-in on this Mac.
    func removeAccount(_ account: Account) {
        value.accounts = accounts.filter { !($0.id == account.id && $0.program == account.program) }
        // Only a valid id leads to a folder or file: a damaged entry removes nothing on disk.
        guard let home = AppPaths.accountHome(account.id, provider: account.program) else { return }
        try? FileManager.default.removeItem(at: home)
        // Its limits file goes too, so the usage display does not keep showing a plan that is gone.
        if account.program == .claude { try? FileManager.default.removeItem(at: AppPaths.file("limits-claude-\(account.id).json")) }
    }

    func removeProject(_ folder: URL) {
        value.projects.removeAll { $0 == folder.path }
    }

    var messengers: Messengers {
        get { value.messengers ?? Messengers() }
        set { value.messengers = newValue == Messengers() ? nil : newValue }
    }

    /// The project the messengers talk to: the chosen one if it still exists, otherwise the first.
    var messengerProject: URL? {
        projects.first { $0.path == messengers.project } ?? projects.first
    }

    private func save() {
        SaveGuard.save(t("settings", "Einstellungen")) { [value, file] in try JSONFile.save(value, to: file) }
    }
}

/// Whether an agent at its plan's limit goes on with another plan of the user's.
enum Fallback: String, CaseIterable, Identifiable {
    case ask, auto, off
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ask: return t("Ask me", "Fragen")
        case .auto: return t("Switch on its own", "Selbst wechseln")
        case .off: return t("Wait", "Warten")
        }
    }
}
