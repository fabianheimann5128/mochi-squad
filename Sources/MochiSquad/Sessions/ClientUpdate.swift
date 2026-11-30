import Foundation

/// The installed versions of Claude Code and Codex, and their update on the user's click (launcher.py update).
/// The update runs as the user, in the app's own helper, outside every agent sandbox; never on its own.
@MainActor final class ClientUpdater: ObservableObject {
    static let shared = ClientUpdater()

    /// What launcher.py update reports.
    struct Report: Decodable, Equatable {
        let ok: Bool
        let before, version, output, how, instruction: String
        var manual: Bool? = nil
        /// The updater ended well but the program still reports the same version.
        var unchanged: Bool? = nil
        /// The program found now is not the one shown; nothing was updated.
        var changed: Bool? = nil
        /// The program that was updated.
        var path: String? = nil
    }

    enum Phase: Equatable {
        case idle
        case running
        /// Updated; the version now installed.
        case updated(String)
        /// The update did not work or has to be done by hand: the report says what happened and what to do.
        case failed(Report)
        /// Updated, but the new version is still older than the model needs.
        case stillOld(String)
    }

    @Published private(set) var versions = [Provider: ClientVersion]()
    @Published private(set) var routes = [Provider: ClientStatus.UpdateRoute]()
    /// The program the card shows and an update goes to (absolute path from launcher.py status).
    @Published private(set) var paths = [Provider: String]()
    @Published private(set) var phases = [Provider: Phase]()

    /// The real update, bound to the program shown (`path`); tests stand it in.
    var runner: (Provider, String?) async -> Report? = { provider, path in
        try? await PythonTool.run("launcher", ["update", provider.rawValue] + (path.map { [$0] } ?? []), as: Report.self)
    }

    func phase(_ provider: Provider) -> Phase { phases[provider] ?? .idle }

    func absorb(_ status: ClientStatus) {
        for provider in Provider.allCases {
            let entry = status.entry(provider)
            versions[provider] = entry.clientVersion
            routes[provider] = entry.update
            paths[provider] = entry.path.isEmpty ? nil : entry.path
        }
    }

    func refresh() async { _ = await ClientStatus.load() }

    /// Whether the agent's program is too old for its model, or said so itself in `errorText`.
    func outdated(_ provider: Provider, model: String, errorText: String?) -> OutdatedClient? {
        ClientCheck.decide(provider: provider, model: model, installed: versions[provider], errorText: errorText)
    }

    /// Runs the client's updater once, for the program shown; true when it ended well and the version is newer.
    /// A second click while it runs does nothing. `required`: the version the model needs; an update that stays
    /// below it ends in `stillOld`, with the card's other ways out.
    @discardableResult func update(_ provider: Provider, required: ClientVersion? = nil) async -> Bool {
        guard phase(provider) != .running else { return false }
        phases[provider] = .running
        guard let report = await runner(provider, paths[provider]) else {
            phases[provider] = .failed(Report(ok: false, before: "", version: "", output: "", how: "", instruction: ""))
            return false
        }
        if let version = ClientVersion(report.version) { versions[provider] = version }
        if report.ok, report.manual != true {
            if let required, let now = ClientVersion(report.version), now < required {
                phases[provider] = .stillOld(report.version)
                return false
            }
            phases[provider] = .updated(report.version)
            return true
        }
        phases[provider] = .failed(report)
        return false
    }

    /// Back to the start, for another try.
    func reset(_ provider: Provider) { phases[provider] = .idle }

    /// "Check again": reads the installed versions anew and starts over, so a program updated meanwhile (by hand, in
    /// Terminal) is seen.
    func checkAgain(_ provider: Provider) async {
        await refresh()
        reset(provider)
    }
}
