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
    }

    enum Phase: Equatable {
        case idle
        case running
        /// Updated; the version now installed.
        case updated(String)
        /// The update did not work or has to be done by hand: the report says what happened and what to do.
        case failed(Report)
    }

    @Published private(set) var versions = [Provider: ClientVersion]()
    @Published private(set) var routes = [Provider: ClientStatus.UpdateRoute]()
    @Published private(set) var phases = [Provider: Phase]()

    /// The real update; tests stand it in.
    var runner: (Provider) async -> Report? = { provider in
        try? await PythonTool.run("launcher", ["update", provider.rawValue], as: Report.self)
    }

    func phase(_ provider: Provider) -> Phase { phases[provider] ?? .idle }

    func absorb(_ status: ClientStatus) {
        for provider in Provider.allCases {
            let entry = status.entry(provider)
            versions[provider] = entry.clientVersion
            routes[provider] = entry.update
        }
    }

    func refresh() async { _ = await ClientStatus.load() }

    /// Whether the agent's program is too old for its model, or said so itself in `errorText`.
    func outdated(_ provider: Provider, model: String, errorText: String?) -> OutdatedClient? {
        ClientCheck.decide(provider: provider, model: model, installed: versions[provider], errorText: errorText)
    }

    /// Runs the client's updater once; true when it ended well. A second click while it runs does nothing.
    @discardableResult func update(_ provider: Provider) async -> Bool {
        guard phase(provider) != .running else { return false }
        phases[provider] = .running
        guard let report = await runner(provider) else {
            phases[provider] = .failed(Report(ok: false, before: "", version: "", output: "", how: "", instruction: ""))
            return false
        }
        if let version = ClientVersion(report.version) { versions[provider] = version }
        if report.ok, report.manual != true {
            phases[provider] = .updated(report.version)
            return true
        }
        phases[provider] = .failed(report)
        return false
    }

    /// Back to the start, for another try.
    func reset(_ provider: Provider) { phases[provider] = .idle }
}
