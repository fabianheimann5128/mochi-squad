import Foundation

/// A client's version as it reports it ("2.1.131 (Claude Code)", "codex-cli 0.98.0"), compared part by part.
struct ClientVersion: Comparable, Hashable, CustomStringConvertible {
    let parts: [Int]

    /// The first version number in the text ("1.2" or "1.2.3"); nil when there is none.
    init?(_ text: String) {
        guard let match = text.range(of: #"\d+\.\d+(\.\d+)?"#, options: .regularExpression) else { return nil }
        parts = text[match].split(separator: ".").compactMap { Int($0) }
    }

    static func < (left: ClientVersion, right: ClientVersion) -> Bool {
        for index in 0..<max(left.parts.count, right.parts.count) {
            let a = index < left.parts.count ? left.parts[index] : 0, b = index < right.parts.count ? right.parts[index] : 0
            if a != b { return a < b }
        }
        return false
    }

    static func == (left: ClientVersion, right: ClientVersion) -> Bool { !(left < right) && !(right < left) }
    func hash(into hasher: inout Hasher) { hasher.combine(description) }
    var description: String { (parts + Array(repeating: 0, count: max(0, 3 - parts.count))).map(String.init).joined(separator: ".") }
}

/// The lowest client version some models need, where it is known. This table is the one place for it; the client's
/// own error line (`ClientCheck.reported`) is the authoritative signal and covers models that arrive later.
enum ClientRequirements {
    /// (program, model id or id prefix, lowest version). A prefix ends in "-" ("claude-fable-5-" means every Fable 5.x).
    static let table: [(provider: Provider, model: String, minimum: String)] = [
        (.claude, "claude-opus-5-5", "2.1.280"),
        (.claude, "claude-fable-5-", "2.1.280"),
        // The short name stands for the newest Opus, which is Opus 5.5.
        (.claude, "opus", "2.1.280"),
    ]

    static func minimum(_ provider: Provider, model: String) -> ClientVersion? {
        let id = model.lowercased()
        return table.first { entry in
            entry.provider == provider && (entry.model.hasSuffix("-") ? id.hasPrefix(entry.model) : id == entry.model || id.hasPrefix(entry.model + "["))
        }.flatMap { ClientVersion($0.minimum) }
    }
}

/// A client too old for what an agent asks of it.
struct OutdatedClient: Equatable {
    let provider: Provider
    /// What is installed, when known.
    let installed: ClientVersion?
    /// What the model needs, when known (Codex's permission profiles say only "update").
    let required: ClientVersion?

    var title: String {
        if let installed { return t("\(provider.title) is out of date (\(installed))", "\(provider.title) ist veraltet (\(installed))") }
        return t("\(provider.title) is out of date", "\(provider.title) ist veraltet")
    }

    /// The sentence on the card: "Claude Code ist veraltet (2.1.131). Für dieses Modell braucht es mindestens 2.1.280."
    var text: String {
        let first = installed.map { t("\(provider.title) is out of date (\($0)).", "\(provider.title) ist veraltet (\($0)).") }
            ?? t("\(provider.title) is out of date.", "\(provider.title) ist veraltet.")
        guard let required else { return first + " " + t("A newer version is needed.", "Es braucht eine neuere Version.") }
        return first + " " + t("This model needs at least \(required).", "Für dieses Modell braucht es mindestens \(required).")
    }
}

enum ClientCheck {
    /// Claude Code says, as an API error: "Claude Code 2.1.131 does not support this model; version 2.1.280 or newer is
    /// required. Run 'claude update' …". Terminal lines may be wrapped anywhere, so the text is also read with its
    /// line breaks removed.
    static func reported(in text: String, provider: Provider) -> OutdatedClient? {
        let flat = text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        let glued = text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.joined()
        for candidate in [flat, glued] {
            if let found = requirement(in: candidate, provider: provider) { return found }
        }
        // The launcher's own words when Codex is too old for permission profiles (launcher.outdated_codex).
        let lower = flat.lowercased()
        if lower.contains("does not know permission profiles") || lower.contains("kennt keine rechteprofile") {
            return OutdatedClient(provider: .codex, installed: nil, required: nil)
        }
        return nil
    }

    private static func requirement(in text: String, provider: Provider) -> OutdatedClient? {
        let pattern = #"(?i)(claude code|codex)?[ -]?(?:cli )?v?(\d+\.\d+\.\d+)? ?does not support this model[;,.:]? ?(?:a )?(?:client )?version ?v?(\d+\.\d+\.\d+) or newer is required"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        func group(_ index: Int) -> String? { Range(match.range(at: index), in: text).map { String(text[$0]) } }
        let named = group(1)?.lowercased()
        let program: Provider = named == "codex" ? .codex : named == "claude code" ? .claude : provider
        return OutdatedClient(provider: program, installed: group(2).flatMap(ClientVersion.init), required: group(3).flatMap(ClientVersion.init))
    }

    /// Whether to show the update card. The client's error wins; without one the table decides, and only when the
    /// installed version is known. An error that the installed version has since outgrown (after an update) is old.
    static func decide(provider: Provider, model: String, installed: ClientVersion?, errorText: String?) -> OutdatedClient? {
        if let errorText, let found = reported(in: errorText, provider: provider) {
            // An error that names the other program is not about this agent's program: no card for that one.
            guard found.provider == provider else { return nil }
            if let installed {
                if let required = found.required { return installed < required ? OutdatedClient(provider: provider, installed: installed, required: required) : nil }
                // No number to compare: an error from before a version change no longer counts.
                if let before = found.installed, before < installed { return nil }
            }
            return found
        }
        guard let installed, let required = ClientRequirements.minimum(provider, model: model), installed < required else { return nil }
        return OutdatedClient(provider: provider, installed: installed, required: required)
    }

    /// For the setup and settings rows: whether the installed version is too old for any of `models` (the models of
    /// the user's agents, or the default for a first agent), with the highest version they need.
    static func needed(_ provider: Provider, models: [String], installed: ClientVersion?) -> OutdatedClient? {
        guard let installed, let required = models.compactMap({ ClientRequirements.minimum(provider, model: $0) }).max(),
              installed < required else { return nil }
        return OutdatedClient(provider: provider, installed: installed, required: required)
    }

    /// Models of the program that the installed version can run (every model when the version is unknown).
    static func supported(_ provider: Provider, installed: ClientVersion?, account: String? = nil) -> [String] {
        provider.models(account: account).filter { model in
            guard let installed, let required = ClientRequirements.minimum(provider, model: model) else { return true }
            return installed >= required
        }
    }

    /// Claude Code's official install command, shown to copy when the update does not work.
    static let claudeInstall = "curl -fsSL https://claude.ai/install.sh | bash"
}
