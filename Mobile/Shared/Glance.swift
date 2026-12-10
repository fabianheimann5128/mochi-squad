import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

/// What the widget shows: the team at a glance. The app writes it into the shared app group whenever the Mac reports
/// a change; the widget only reads it. Nothing in here leaves the phone.
struct GlanceData: Codable, Equatable {
    struct Member: Codable, Equatable, Hashable {
        let name: String
        let job: String
        let avatar: String
        let working: Bool
        let coordinator: Bool
    }
    var paired: Bool
    var project: String
    var coordinator: String
    var coordinatorAvatar: String
    var members: [Member]
    /// Questions waiting for the user, and whose the first one is.
    var waiting: Int
    var waitingAgent: String?
    var time: Date
    /// When the Mac was last heard from (optional, so an older stored state still reads).
    var heard: Date?
    /// The app's demo with its made-up team: there is no Mac whose contact could be lost.
    var demo: Bool?

    var working: [Member] { members.filter(\.working) }
    /// Paired, but the Mac has not reported its team yet (right after pairing).
    var waitingForMac: Bool { paired && members.isEmpty && demo != true }

    /// After this long without the Mac, the widget no longer claims who is working.
    static let staleAfter: TimeInterval = 30 * 60
    /// Without a known contact (also a state saved by an older version) nothing is claimed either.
    func stale(at now: Date) -> Bool {
        demo != true && paired && (heard.map { now.timeIntervalSince($0) > Self.staleAfter } ?? true)
    }

    static let group = "group.dev.mochisquad.phone"

    private static var file: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appendingPathComponent("glance.json")
    }

    static func load() -> GlanceData? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(GlanceData.self, from: data)
    }

    func save() {
        guard let file = Self.file, let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// For the widget gallery: the same made-up team as the app's demo, heard from just now (a gallery preview is no
    /// Mac out of reach).
    static var placeholder: GlanceData { GlanceData(
        paired: true, project: "Shop", coordinator: "Mochi", coordinatorAvatar: MochiLook.coordinator.key,
        members: [.init(name: "Mochi", job: t("Your assistant", "Dein Assistent"), avatar: MochiLook.coordinator.key, working: false, coordinator: true),
                  .init(name: "Mira", job: t("Research", "Recherche"), avatar: MochiLook(build: .classic, top: .bunny, eyes: .happy, extra: .glasses, hex: "FFC43D").key, working: true, coordinator: false),
                  .init(name: "Otto", job: t("Developer", "Entwickler"), avatar: MochiLook(build: .chubby, top: .propeller, eyes: .wink, extra: .none, hex: "9B7BFF").key, working: false, coordinator: false)],
        waiting: 0, waitingAgent: nil, time: Date(), heard: Date()) }
}

#if canImport(ActivityKit) && os(iOS)
/// The Live Activity on the lock screen and in the Dynamic Island while agents work or a question waits.
struct TeamActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Names and avatars of the agents working right now.
        var working: [String]
        var avatars: [String]
        var waiting: Int
        var waitingAgent: String?
        var since: Date
    }
    var project: String
    var coordinator: String
    var coordinatorAvatar: String
}
#endif
