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
        /// One short sentence on what this member does for the user, shown on its card.
        var pitch: Words? = nil
        let instructions: Words
        /// "claude" or "codex"; Claude when left out.
        var provider: String?
        /// A model id, or nil for the provider's standard model.
        var model: String?
        /// "read" or "edit". Full access is never part of a listing: that stays the user's own decision.
        var access: String?
        var group: String?
        /// The member's mochi ("mochi:…" key). Without one, a fixed look derived from squad and name.
        var avatar: String?
        /// What this member hands on in the team's flow, in a few words ("3 topics with sources").
        var handoff: Words?
    }

    /// What the user ends up with: one result of the squad's work, in a few words.
    struct Outcome: Codable, Equatable {
        let symbol: String
        let title: Words
        let text: Words
    }

    enum Category: String, CaseIterable {
        case content, research, code, office
        var title: String {
            switch self {
            case .content: return t("Content & Social", "Content & Social")
            case .research: return t("Research", "Recherche")
            case .code: return t("Building & Code", "Bauen & Code")
            case .office: return t("Office & Mail", "Büro & E-Mail")
            }
        }
        var symbol: String {
            switch self {
            case .content: return "sparkles.tv"
            case .research: return "magnifyingglass"
            case .code: return "chevron.left.forwardslash.chevron.right"
            case .office: return "tray.full"
            }
        }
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
    var category: String?
    /// Two colours ("RRGGBB") for the squad's artwork; a calm blue when left out.
    var colors: [String]?
    /// Shown big at the top of the marketplace.
    var featured: Bool?
    /// What someone needs for the squad to do its job.
    var needs: [Words]?
    /// The squad's result in one sentence ("You name the topic. Your team delivers the finished video.").
    var promise: Words?
    var outcomes: [Outcome]?

    var kind: Category? { category.flatMap(Category.init(rawValue:)) }
    var palette: (String, String) {
        let c = colors ?? []
        return (c.first ?? "2A6BFF", c.count > 1 ? c[1] : "7A5CFF")
    }
    func avatar(of member: Member) -> String {
        member.avatar ?? MochiLook(key: id + "/" + member.name).key
    }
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
                        && (member.avatar.map(validAvatar) ?? true)
                }
                && (squad.colors ?? []).allSatisfy(validHex) && (squad.colors?.count ?? 2) <= 2
                && (squad.outcomes?.count ?? 0) <= 4 && (squad.needs?.count ?? 0) <= 6
        }
    }
}

extension SquadCatalog {
    static func validHex(_ hex: String) -> Bool { hex.count == 6 && UInt32(hex, radix: 16) != nil }
    /// Only well-formed mochi keys; anything else would quietly become a random look.
    static func validAvatar(_ key: String) -> Bool { MochiLook(key: key).key == key.uppercasedHex }
}

private extension String {
    /// "mochi:0.1.2.3:ff6b5e" with its colour in capitals, as MochiLook writes it.
    var uppercasedHex: String {
        guard let cut = lastIndex(of: ":") else { return self }
        return String(self[...cut]) + self[index(after: cut)...].uppercased()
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
            agent.avatar = squad.avatar(of: member)
            agents.save(agent)
            added.append(member.name)
        }
        return .success(Installed(folder: place, added: added, skipped: skipped))
    }
}
