import Foundation

/// A ready-made squad from the Mochi Squad marketplace: a team of agents with jobs and instructions that someone
/// installs with one click. For now only the Mochi Squad project publishes squads (checked by us); there is no
/// upload for others. The catalog lives in the repository (marketplace/catalog.json): the app ships a copy and
/// looks for a newer one on GitHub, from that one address only.
struct SquadListing: Codable, Identifiable, Equatable {
    struct Words: Codable, Equatable {
        let en: String
        let de: String
        var text: String { L10n.language == .de ? de : en }
    }

    struct Member: Codable, Equatable {
        let name: String
        let job: Words
        let instructions: Words
        /// "claude" or "codex"; Claude when left out.
        var provider: String?
        /// A model id, or nil for the provider's standard model.
        var model: String?
        /// "read" or "edit". Full access is never part of a listing: that stays the user's own decision.
        var access: String?
        var group: String?
    }

    let id: String
    let version: Int
    let symbol: String
    /// The folder's name a new squad gets by default (inside the Mochi Squad folder).
    let folder: String
    let name: Words
    let tagline: Words
    let description: Words
    let members: [Member]
}

struct SquadCatalog: Codable, Equatable {
    /// A squad brings at most this many agents; the coordinator joins on its own.
    static let maxMembers = 12
    let version: Int
    let squads: [SquadListing]

    /// What the app takes from a catalog: well-formed squads only, the rest is left out rather than half used.
    static func checked(_ catalog: SquadCatalog) -> [SquadListing] {
        guard catalog.version == 1 else { return [] }
        var seen = Set<String>()
        return catalog.squads.filter { squad in
            let names = squad.members.map { $0.name.lowercased() }
            return seen.insert(squad.id).inserted
                && squad.id.range(of: #"^[a-z0-9-]{2,40}$"#, options: .regularExpression) != nil
                && (1...maxMembers).contains(squad.members.count)
                && Set(names).count == names.count
                && !squad.folder.isEmpty && !squad.folder.contains("/") && !squad.folder.hasPrefix(".") && squad.folder.count <= 60
                && squad.members.allSatisfy { member in
                    !AgentStore.unusable(member.name) && member.name.count <= 30
                        && (member.access ?? "edit") != "full" && ["read", "edit"].contains(member.access ?? "edit")
                        && ["claude", "codex"].contains(member.provider ?? "claude")
                        && member.instructions.en.count <= 4000 && member.instructions.de.count <= 4000
                }
        }
    }
}

@MainActor final class Marketplace: ObservableObject {
    @Published private(set) var squads: [SquadListing]
    @Published private(set) var refreshing = false

    /// The one place a newer catalog comes from: the project's own repository.
    static let remote = URL(string: "https://raw.githubusercontent.com/fabianheimann5128/mochi-squad/main/marketplace/catalog.json")!
    static let maxBytes = 512 * 1024
    private let cache: URL

    init(cache: URL = AppPaths.file("marketplace.json"), bundled: URL? = Bundle.main.url(forResource: "catalog", withExtension: "json")) {
        self.cache = cache
        let shipped = bundled.flatMap(Self.load) ?? []
        let cached = Self.load(cache) ?? []
        squads = cached.isEmpty ? shipped : Self.merge(shipped, cached)
    }

    static func load(_ file: URL) -> [SquadListing]? {
        guard let data = try? Data(contentsOf: file), data.count <= maxBytes,
              let catalog = try? JSONDecoder().decode(SquadCatalog.self, from: data) else { return nil }
        return SquadCatalog.checked(catalog)
    }

    /// The newer version of each squad wins; squads only one side knows are kept.
    static func merge(_ a: [SquadListing], _ b: [SquadListing]) -> [SquadListing] {
        var byID = [String: SquadListing]()
        var order = [String]()
        for squad in a + b {
            if byID[squad.id] == nil { order.append(squad.id) }
            if (byID[squad.id]?.version ?? -1) <= squad.version { byID[squad.id] = squad }
        }
        return order.compactMap { byID[$0] }
    }

    /// Looks for a newer catalog. Without a connection the known one simply stays.
    func refresh() async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        var request = URLRequest(url: Self.remote, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.setValue("MochiSquad", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200, data.count <= Self.maxBytes,
              let catalog = try? JSONDecoder().decode(SquadCatalog.self, from: data) else { return }
        let fresh = SquadCatalog.checked(catalog)
        guard !fresh.isEmpty else { return }
        try? FileManager.default.createDirectory(at: cache.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cache, options: .atomic)
        squads = Self.merge(squads, fresh)
    }

    // MARK: Installing

    struct Installed: Equatable {
        let folder: URL
        let added: [String]
        /// Members left out because an agent of that name is already in the folder's squad.
        let skipped: [String]
    }

    enum InstallError: Error, Equatable {
        case folderNotAllowed, folderNotCreated, full

        @MainActor var message: String {
            switch self {
            case .folderNotAllowed: return SettingsStore.refusedProject
            case .folderNotCreated: return t("The folder could not be created. Choose another place.", "Der Ordner ließ sich nicht anlegen. Wähle einen anderen Ort.")
            case .full: return t("This squad already has \(SessionManager.teamSizeLimit) agents. Choose a new folder for the marketplace squad.",
                                 "Dieser Squad hat schon \(SessionManager.teamSizeLimit) Agenten. Wähle für den Marketplace-Squad einen neuen Ordner.")
            }
        }
    }

    /// Where a new squad goes unless the user picks another place: ~/Mochi Squad/<folder>, numbered if taken.
    static func suggestedFolder(for squad: SquadListing, home: URL = URL(fileURLWithPath: NSHomeDirectory())) -> URL {
        let base = home.appendingPathComponent("Mochi Squad", isDirectory: true)
        var candidate = base.appendingPathComponent(squad.folder, isDirectory: true)
        var number = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = base.appendingPathComponent("\(squad.folder) \(number)", isDirectory: true)
            number += 1
        }
        return candidate
    }

    /// Adds the squad's agents to the folder's squad (made a squad if it is not one yet). Agents start with read or
    /// edit rights only; full access and computer use stay the user's decision in each agent's settings.
    static func install(_ squad: SquadListing, into folder: URL, settings: SettingsStore, agents: AgentStore) -> Result<Installed, InstallError> {
        guard SettingsStore.projectAllowed(folder) else { return .failure(.folderNotAllowed) }
        do { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) } catch { return .failure(.folderNotCreated) }
        let place = folder.standardizedFileURL.resolvingSymlinksInPath()
        guard settings.addProject(place) else { return .failure(.folderNotAllowed) }
        var added = [String](), skipped = [String]()
        for member in squad.members {
            guard agents.agents(in: place).count < SessionManager.teamSizeLimit - 1 else {
                if added.isEmpty { return .failure(.full) }
                skipped.append(member.name); continue
            }
            var agent = Agent(name: member.name, job: member.job.text, project: place.path)
            guard !agents.nameTaken(member.name, by: agent) else { skipped.append(member.name); continue }
            agent.instructions = member.instructions.text
            let provider = Provider(rawValue: member.provider ?? "claude") ?? .claude
            agent.provider = provider
            let wanted = member.model ?? ""
            agent.model = provider.models().contains(wanted) ? wanted : provider.defaultModel()
            agent.access = member.access == "read" ? .read : .edit
            agent.group = member.group
            agents.save(agent)
            added.append(member.name)
        }
        return .success(Installed(folder: place, added: added, skipped: skipped))
    }
}
