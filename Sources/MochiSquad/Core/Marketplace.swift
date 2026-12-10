import Foundation

/// A skill from the Mochi Squad marketplace: how one kind of work is done (a website, a video, a dossier), written
/// down as the steps of a small team. One click and Mochi has learned it: the listing becomes a skill in the library
/// (SKILL.md), Mochi reads it when a task fits and starts a helper per step. Nothing is installed into a folder and no
/// agents are created. For now only the Mochi Squad project publishes skills (checked by us); there is no upload for
/// others. The catalog lives in the repository (marketplace/catalog.json): the app ships a copy and looks for a newer
/// one on GitHub, from that one address only.
struct SkillListing: Codable, Identifiable, Equatable {
    struct Words: Codable, Equatable {
        let en: String
        let de: String
        var text: String { L10n.language == .de ? de : en }
    }

    /// One step of the skill: the role of the helper Mochi starts for it, and what that helper is told.
    struct Member: Codable, Equatable {
        /// A first name for the role's mochi on the skill's page. The helper Mochi starts gets its own name.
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
    /// A folder name from the time listings were squads; kept so older catalogs still read. Not used.
    var folder: String?
    let name: Words
    let tagline: Words
    let description: Words
    let members: [Member]
    var category: String?
    /// Two colours ("RRGGBB") for the squad's artwork; a calm blue when left out.
    var colors: [String]?
    /// Shown big at the top of the marketplace.
    var featured: Bool?
    /// What someone needs for the skill to do its job.
    var needs: [Words]?
    /// What Mochi asks before the first run, at most three questions, each only if it cannot find the answer itself.
    var setup: [Words]?
    /// The squad's result in one sentence ("You name the topic. Your team delivers the finished video.").
    var promise: Words?
    var outcomes: [Outcome]?
    /// Skill folders this skill brings along: shipped inside the app (Resources/Marketplace/<pack>/skills/<name>),
    /// never downloaded. Learning the skill adds each of them to the library too.
    var bundle: Bundled?

    struct Bundled: Codable, Equatable {
        let pack: String
        let skills: [String]
    }

    var kind: Category? { category.flatMap(Category.init(rawValue:)) }

    /// SHA-256 of the whole listing (its JSON with sorted keys): everything that ends up in the skill file Mochi follows.
    var contentHash: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return SkillStore.hash(String(decoding: (try? encoder.encode(self)) ?? Data(), as: UTF8.self))
    }
    var palette: (String, String) {
        let c = colors ?? []
        return (c.first ?? "2A6BFF", c.count > 1 ? c[1] : "7A5CFF")
    }
    func avatar(of member: Member) -> String {
        member.avatar ?? MochiLook(key: id + "/" + member.name).key
    }
}

struct SkillCatalog: Codable, Equatable {
    /// A skill has at most this many steps; Mochi leads them.
    static let maxMembers = 12
    let version: Int
    let skills: [SkillListing]

    init(version: Int, skills: [SkillListing]) {
        self.version = version
        self.skills = skills
    }

    private enum Keys: String, CodingKey { case version, skills, squads }

    /// Catalogs from before 0.4 list their entries as "squads"; they read the same.
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        version = try box.decode(Int.self, forKey: .version)
        skills = try box.decodeIfPresent([SkillListing].self, forKey: .skills) ?? box.decode([SkillListing].self, forKey: .squads)
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: Keys.self)
        try box.encode(version, forKey: .version)
        try box.encode(skills, forKey: .skills)
    }

    /// What the app takes from a catalog: well-formed skills only, the rest is left out rather than half used.
    /// Where the skill folders of listings lie: in the app bundle (install.sh copies Resources/Marketplace there).
    nonisolated static var packs: URL? { Bundle.main.resourceURL?.appendingPathComponent("Marketplace", isDirectory: true) }

    /// True when every skill folder a listing names is shipped with this copy of the app. A newer catalog may name a
    /// pack an older app does not have; such a listing is left out rather than learned without its skills.
    nonisolated static func shipped(_ bundle: SkillListing.Bundled?, packs: URL?) -> Bool {
        guard let bundle else { return true }
        let plain = #"^[a-z0-9-]{2,40}$"#
        guard let packs, bundle.pack.range(of: plain, options: .regularExpression) != nil, (1...12).contains(bundle.skills.count),
              Set(bundle.skills).count == bundle.skills.count else { return false }
        return bundle.skills.allSatisfy { name in
            name.range(of: plain, options: .regularExpression) != nil
                && FileManager.default.fileExists(atPath: packs.appendingPathComponent(bundle.pack).appendingPathComponent("skills").appendingPathComponent(name).appendingPathComponent("SKILL.md").path)
        }
    }

    static func checked(_ catalog: SkillCatalog, packs: URL? = SkillCatalog.packs) -> [SkillListing] {
        guard catalog.version == 1 else { return [] }
        var seen = Set<String>()
        return catalog.skills.filter { squad in
            let names = squad.members.map { $0.name.lowercased() }
            return seen.insert(squad.id).inserted
                && squad.id.range(of: #"^[a-z0-9-]{2,40}$"#, options: .regularExpression) != nil
                && (1...maxMembers).contains(squad.members.count)
                && Set(names).count == names.count
                && squad.folder.map { !$0.contains("/") && !$0.hasPrefix(".") && $0.count <= 60 } ?? true
                && !squad.name.en.trimmingCharacters(in: .whitespaces).isEmpty && squad.name.en.count <= 60 && squad.name.de.count <= 60
                && (squad.setup?.count ?? 0) <= 3
                && squad.members.allSatisfy { member in
                    !AgentStore.unusable(member.name) && member.name.count <= 30
                        && (member.access ?? "edit") != "full" && ["read", "edit"].contains(member.access ?? "edit")
                        && ["claude", "codex"].contains(member.provider ?? "claude")
                        && member.instructions.en.count <= 4000 && member.instructions.de.count <= 4000
                        && (member.avatar.map(validAvatar) ?? true)
                }
                && (squad.colors ?? []).allSatisfy(validHex) && (squad.colors?.count ?? 2) <= 2
                && (squad.outcomes?.count ?? 0) <= 4 && (squad.needs?.count ?? 0) <= 6
                && shipped(squad.bundle, packs: packs)
        }
    }
}

extension SkillCatalog {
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

/// Pinning the downloaded catalog. The catalog on GitHub is not signed, so a single bad push could change what Mochi is
/// told to do. What the app enforces, and its limits:
/// - The copy shipped inside the app (signed with the app) is the reference: for each of its listings the app knows
///   the content hash. Only listings that match it are shown as "Checked".
/// - A download is taken only from `remote` (exact URL, HTTPS, no redirect elsewhere) and only when every listing in
///   it passes `SkillCatalog.checked`; otherwise the whole download is dropped.
/// - A downloaded listing that differs from the shipped one must carry a higher version; the same or a lower version
///   with other content is refused. A newer one is shown without the "Checked" seal.
/// - Nothing downloaded reaches a learned skill by itself: the user sees "Update available" and clicks to learn it.
/// What this does not do: prove that a newer listing really comes from the Mochi Squad team. A compromised repository
/// can still offer a new listing or a new version; the user then sees it without the seal. A signed catalog
/// (Ed25519 key in the app) would close that gap.
@MainActor final class Marketplace: ObservableObject {
    @Published private(set) var skills: [SkillListing]
    @Published private(set) var refreshing = false
    /// The listings shipped inside the app: id to content hash and version.
    private let pinned: [String: (hash: String, version: Int)]

    /// The one place a newer catalog comes from: the project's own repository.
    static let remote = URL(string: "https://raw.githubusercontent.com/fabianheimann5128/mochi-squad/main/marketplace/catalog.json")!
    static let maxBytes = 512 * 1024
    private let cache: URL

    init(cache: URL = AppPaths.file("marketplace.json"), bundled: URL? = Bundle.main.url(forResource: "catalog", withExtension: "json")) {
        self.cache = cache
        let shipped = bundled.flatMap { Self.load($0) } ?? []
        pinned = Self.pins(shipped)
        let cached = Self.accepted(Self.load(cache) ?? [], pins: pinned)
        skills = cached.isEmpty ? shipped : Self.merge(shipped, cached)
    }

    static func pins(_ shipped: [SkillListing]) -> [String: (hash: String, version: Int)] {
        Dictionary(shipped.map { ($0.id, ($0.contentHash, $0.version)) }, uniquingKeysWith: { first, _ in first })
    }

    /// True when the listing is exactly the one shipped inside the app: only these carry the "Checked" seal.
    func isChecked(_ listing: SkillListing) -> Bool { pinned[listing.id]?.hash == listing.contentHash }

    /// Downloaded listings the app takes: the same as shipped, new ones, or a higher version than shipped. A listing that
    /// changed without a higher version is left out.
    static func accepted(_ downloaded: [SkillListing], pins: [String: (hash: String, version: Int)]) -> [SkillListing] {
        downloaded.filter { listing in
            guard let pin = pins[listing.id] else { return true }
            return pin.hash == listing.contentHash || listing.version > pin.version
        }
    }

    /// A download is used only when it came from `remote` itself over HTTPS with status 200 and every listing in it
    /// is well-formed; anything else drops the whole download. Only a listing that needs skill folders this copy of the
    /// app does not ship is left out alone (a newer catalog may name a newer pack).
    static func strictlyChecked(_ data: Data, response: URLResponse?, packs: URL? = SkillCatalog.packs) -> [SkillListing]? {
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, http.url == remote, http.url?.scheme == "https",
              data.count <= maxBytes, let catalog = try? JSONDecoder().decode(SkillCatalog.self, from: data) else { return nil }
        let unpacked = catalog.skills.map { listing -> SkillListing in var plain = listing; plain.bundle = nil; return plain }
        guard SkillCatalog.checked(SkillCatalog(version: catalog.version, skills: unpacked), packs: packs).count == catalog.skills.count else { return nil }
        let fresh = SkillCatalog.checked(catalog, packs: packs)
        return fresh.isEmpty ? nil : fresh
    }

    static func load(_ file: URL, packs: URL? = SkillCatalog.packs) -> [SkillListing]? {
        guard let data = try? Data(contentsOf: file), data.count <= maxBytes,
              let catalog = try? JSONDecoder().decode(SkillCatalog.self, from: data) else { return nil }
        return SkillCatalog.checked(catalog, packs: packs)
    }

    /// The newer version of each skill wins; skills only one side knows are kept.
    static func merge(_ a: [SkillListing], _ b: [SkillListing]) -> [SkillListing] {
        var byID = [String: SkillListing]()
        var order = [String]()
        for skill in a + b {
            if byID[skill.id] == nil { order.append(skill.id) }
            if (byID[skill.id]?.version ?? -1) <= skill.version { byID[skill.id] = skill }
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
              let fresh = Self.strictlyChecked(data, response: response).map({ Self.accepted($0, pins: pinned) }), !fresh.isEmpty else { return }
        try? FileManager.default.createDirectory(at: cache.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cache, options: .atomic)
        skills = Self.merge(skills, fresh)
    }

    // MARK: Learning

    /// The skill file a listing becomes. It is written for the coordinator, which leads the steps, and read by its
    /// helpers too. Always in English, like every text agents are briefed with; they answer in the user's language.
    nonisolated static func skillFile(_ listing: SkillListing, bundled: [String] = []) -> String {
        func line(_ text: String) -> String { text.split(whereSeparator: \.isNewline).joined(separator: " ").trimmingCharacters(in: .whitespaces) }
        let tagline = line(listing.tagline.en)
        var text = "---\nname: \(line(listing.name.en))\ndescription: \(tagline) Use it whenever a task is about this kind of work.\n---\n\n"
        text += "# \(line(listing.name.en))\n\n\(listing.description.en.trimmingCharacters(in: .whitespacesAndNewlines))\n"
        if let promise = listing.promise { text += "\nThe result the user was promised: \(line(promise.en))\n" }
        if let outcomes = listing.outcomes, !outcomes.isEmpty {
            text += "\n## What the user ends up with\n\n" + outcomes.map { "- **\(line($0.title.en)):** \(line($0.text.en))" }.joined(separator: "\n") + "\n"
        }
        text += "\n## Before the first run\n\n"
            + "Look first at what is already there: Mochi Memory, the project folder, connected services. Ask the user only what you "
            + "cannot find out, in one message, at most three questions"
        if let setup = listing.setup, !setup.isEmpty {
            text += ":\n\n" + setup.map { "- " + line($0.en) }.joined(separator: "\n") + "\n"
        } else {
            text += ".\n"
        }
        if let needs = listing.needs, !needs.isEmpty {
            text += "\nWhat this work needs; say plainly what is missing instead of working around it:\n\n"
                + needs.map { "- " + line($0.en) }.joined(separator: "\n") + "\n"
        }
        text += "\nKeep what you learn about the user and the project in Mochi Memory, so the next run needs no questions.\n"
        if !bundled.isEmpty {
            text += "\n## The skills this work is done with\n\n"
                + "These skills came with this one and are in your skill library; read the first one before you start, and give each helper "
                + "the names of the ones its step needs (every helper can read them):\n\n"
                + bundled.map { "- `\($0)`" }.joined(separator: "\n") + "\n"
        }
        text += "\n## How the work is done\n\n"
            + "The coordinator leads and talks to the user. It starts one helper per step with `start_helper`, role as named below, "
            + "and gives each helper: the user's facts, the result of the steps before (file paths), and the step's brief, word for word. "
            + "Steps run in this order unless a step needs nothing from the one before; those may run side by side. The coordinator "
            + "checks every report against the brief before the next step starts and sends a helper back when something is missing. "
            + "A helper that reads this file does only the step it was given.\n"
        for (index, member) in listing.members.enumerated() {
            text += "\n### Step \(index + 1) · \(line(member.job.en))\n\n"
            if let handoff = member.handoff { text += "Hands on: \(line(handoff.en)).\n\n" }
            text += member.instructions.en.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
            if member.access == "read" { text += "\nThis step only reads and reports; it changes no files.\n" }
        }
        text += "\n## Rules\n\n- Never invent facts, prices, quotes, numbers or testimonials; use what the user gave or what a named source says.\n"
            + "- Nothing is published, uploaded, sent or bought without the user's explicit yes in the chat.\n"
            + "- Everything that is made lies in the project folder; the final report names the files.\n"
        return text
    }

    enum LearnError: Error, Equatable {
        case notWritten

        @MainActor var message: String {
            t("The skill could not be saved. Check that there is room on your Mac and try again.",
              "Der Skill ließ sich nicht speichern. Prüf, ob auf deinem Mac noch Platz ist, und versuch es noch einmal.")
        }
    }

    /// Mochi learns the skill: its file goes into the skill library for every agent (the coordinator and its helpers).
    /// Learning it again brings the newest version; the skill keeps its id, so a running session's path stays valid.
    /// True when the listing brings skill folders and one of them is not in the library under its marketplace id.
    static func missingFolders(_ listing: SkillListing, in store: SkillStore) -> Bool {
        guard let bundle = listing.bundle else { return false }
        return bundle.skills.contains { store.learned(listing.id + "/" + $0) == nil }
    }

    /// The skill folders a listing brings are learned first, each under its own marketplace id ("<listing>/<folder>"), so
    /// an update replaces them in place and never touches a skill of the user's own with the same name.
    @discardableResult
    static func learn(_ listing: SkillListing, store: SkillStore, packs: URL? = SkillCatalog.packs) -> Result<Skill, LearnError> {
        let fm = FileManager.default
        let scratch = fm.temporaryDirectory.appendingPathComponent("mochi-skill-" + UUID().uuidString, isDirectory: true)
        defer { try? fm.removeItem(at: scratch) }
        do {
            var names = [String]()
            if let bundle = listing.bundle {
                guard SkillCatalog.shipped(bundle, packs: packs), let packs else { return .failure(.notWritten) }
                for folder in bundle.skills {
                    let source = packs.appendingPathComponent(bundle.pack).appendingPathComponent("skills").appendingPathComponent(folder)
                    names.append(try store.learn(from: source, market: listing.id + "/" + folder, version: listing.version).name)
                }
            }
            try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
            try Data(skillFile(listing, bundled: names).utf8).write(to: scratch.appendingPathComponent("SKILL.md"), options: .atomic)
            return .success(try store.learn(from: scratch, market: listing.id, version: listing.version))
        } catch {
            return .failure(.notWritten)
        }
    }
}
