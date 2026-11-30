import AppKit
import SwiftUI

/// Real logos for skills and connected services, from Simple Icons (bundled in Resources/BrandIcons, CC0 or MIT;
/// see NOTICE). A skill or service gets one when its name, or failing that the start of its description, names the
/// brand. Nothing is loaded from the internet.
enum BrandIcons {
    struct Icon: Decodable, Equatable {
        let slug: String
        let title: String
        let hex: String
        let aka: [String]
    }
    private struct Index: Decodable { let icons: [Icon] }

    /// Where the logos lie: the app's resources, or a folder set by tests.
    nonisolated(unsafe) static var folder: URL? = Bundle.main.resourceURL?.appendingPathComponent("BrandIcons", isDirectory: true)

    static let all: [Icon] = {
        guard let file = folder?.appendingPathComponent("index.json"), let data = try? Data(contentsOf: file),
              let index = try? JSONDecoder().decode(Index.self, from: data) else { return [] }
        return index.icons
    }()

    /// Longest names first, so "Google Calendar" wins over "Google".
    private static let ordered: [(word: String, icon: Icon)] = all.flatMap { icon in
        ([icon.title, icon.slug] + icon.aka).map { (normalized($0), icon) }
    }.filter { $0.word.count >= 3 }.sorted { $0.word.count > $1.word.count }

    static func normalized(_ text: String) -> String {
        // Punctuation becomes a space: "Cloudflare's", "(Notion)" and "google-drive" all count.
        text.lowercased().replacingOccurrences(of: #"[^\p{L}\p{N} ]+"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    /// The logo for a skill or service: its name first, then the first sentence of its description.
    static func match(_ name: String, description: String = "") -> Icon? {
        if let found = find(in: normalized(name), squeezed: true) { return found }
        let start = String(description.prefix(160))
        guard !start.isEmpty, let found = find(in: normalized(start), squeezed: false) else { return nil }
        // In running text these are ordinary words ("make a video", "a linear list"), not brands.
        return Self.common.contains(found.slug) ? nil : found
    }

    static let common: Set<String> = ["make", "linear", "medium", "ghost", "bun", "css", "html5", "markdown", "swift", "react",
                                      "python", "apple", "proton", "framer", "brave", "safari", "deno", "astro", "uber", "loom",
                                      "pandas", "jupyter", "latex", "replit", "cursor", "make", "miro", "zoom", "envato"]

    private static func find(in text: String, squeezed: Bool) -> Icon? {
        let padded = " " + text + " "
        let joined = text.replacingOccurrences(of: " ", with: "")
        for (word, icon) in ordered {
            if padded.contains(" " + word + " ") || padded.contains(" " + word.replacingOccurrences(of: " ", with: "") + " ") { return icon }
            // In a name, "cloudflare-email-service" or "googlecalendar" also counts.
            if squeezed, joined.hasPrefix(word.replacingOccurrences(of: " ", with: "")) { return icon }
        }
        return nil
    }

    private static var cache = [String: NSImage]()

    static func image(_ icon: Icon) -> NSImage? {
        if let known = cache[icon.slug] { return known }
        // Bundled first, then one fetched before (BrandIconFetcher).
        let bundled = folder?.appendingPathComponent(icon.slug + ".svg")
        let fetched = BrandIconFetcher.folder.appendingPathComponent(icon.slug + ".svg")
        guard let file = [bundled, fetched].compactMap({ $0 }).first(where: { FileManager.default.fileExists(atPath: $0.path) }),
              let image = NSImage(contentsOf: file) else { return nil }
        image.isTemplate = true
        cache[icon.slug] = image
        return image
    }

    /// The brand's colour, made light enough to read on the dark surface.
    static func color(_ icon: Icon) -> Color {
        let value = UInt32(icon.hex, radix: 16) ?? 0xFFFFFF
        let r = Double(value >> 16 & 0xFF) / 255, g = Double(value >> 8 & 0xFF) / 255, b = Double(value & 0xFF) / 255
        // Only near-black logos (GitHub, Notion, X) turn light; strong colours such as YouTube red stay.
        return max(r, g, b) < 0.3 ? Color(white: 0.92) : Color(.sRGB, red: r, green: g, blue: b)
    }
}

/// A logo on a soft tile in the brand's colour.
struct BrandBadge: View {
    let icon: BrandIcons.Icon
    var size: CGFloat = 32

    var body: some View {
        let color = BrandIcons.color(icon)
        Group {
            if let image = BrandIcons.image(icon) {
                Image(nsImage: image).resizable().scaledToFit().foregroundStyle(color).padding(size * 0.22)
            } else {
                Text(String(icon.title.prefix(1))).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(color)
            }
        }
        .frame(width: size, height: size)
        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        .help(icon.title)
        .accessibilityLabel(icon.title)
    }
}

// MARK: - Logos that are not bundled

/// Fetches a logo that is not bundled: the Simple Icons list once (kept 30 days), then the one SVG of a brand whose
/// name the skill or service carries exactly. Only CC0 logos, only plain SVG paths; kept in the app's cache. Without
/// a connection nothing changes.
@MainActor final class BrandIconFetcher {
    static let shared = BrandIconFetcher()
    init() {}
    static let base = "https://cdn.jsdelivr.net/npm/simple-icons@16/"

    private struct Entry: Decodable {
        let title: String
        let slug: String
        let hex: String
        struct License: Decodable { let type: String? }
        let license: License?
    }

    private var catalog: [Entry]?
    private var loading: Task<[Entry], Never>?
    private var asked = Set<String>()

    /// Where fetched logos and the list are kept.
    nonisolated(unsafe) static var folder: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Caches/dev.mochisquad.app/brand-icons", isDirectory: true)

    /// The logo for a name that has no bundled one: a brand whose slug or title is the whole name or its first word.
    func icon(for name: String) async -> BrandIcons.Icon? {
        let words = BrandIcons.normalized(name).split(separator: " ").map(String.init)
        guard let first = words.first, first.count >= 3 else { return nil }
        let whole = words.joined()
        let list = await entries()
        guard let entry = list.first(where: { $0.slug == whole || BrandIcons.normalized($0.title).replacingOccurrences(of: " ", with: "") == whole })
                ?? list.first(where: { $0.slug == first }),
              entry.license?.type == nil || entry.license?.type == "CC0-1.0" else { return nil }
        let icon = BrandIcons.Icon(slug: entry.slug, title: entry.title, hex: entry.hex, aka: [])
        let file = Self.folder.appendingPathComponent(entry.slug + ".svg")
        if FileManager.default.fileExists(atPath: file.path) { return icon }
        guard asked.insert(entry.slug).inserted, let url = URL(string: Self.base + "icons/" + entry.slug + ".svg"),
              let data = await Self.get(url, limit: 64 * 1024), Self.plain(data) else { return nil }
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        guard (try? data.write(to: file, options: .atomic)) != nil else { return nil }
        return icon
    }

    /// Only an SVG made of paths: no scripts, no links, no embedded images.
    nonisolated static func plain(_ data: Data) -> Bool {
        guard let text = String(data: data, encoding: .utf8), text.hasPrefix("<svg"), text.contains("<path") else { return false }
        let lower = text.lowercased()
        return !["<script", "href", "<image", "<foreignobject", "javascript:", "@import", "url("].contains { lower.contains($0) }
    }

    private func entries() async -> [Entry] {
        if let catalog { return catalog }
        if let loading { return await loading.value }
        let task = Task { () -> [Entry] in
            let file = Self.folder.appendingPathComponent("simple-icons.json")
            let fresh = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate).map { Date().timeIntervalSince($0) < 30 * 86_400 } ?? false
            if fresh, let data = try? Data(contentsOf: file), let list = try? JSONDecoder().decode([Entry].self, from: data) { return list }
            guard let url = URL(string: Self.base + "data/simple-icons.json"), let data = await Self.get(url, limit: 4 * 1024 * 1024),
                  let list = try? JSONDecoder().decode([Entry].self, from: data) else { return [] }
            try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try? data.write(to: file, options: .atomic)
            return list
        }
        loading = task
        let list = await task.value
        catalog = list.isEmpty ? nil : list
        loading = nil
        return list
    }

    private nonisolated static func get(_ url: URL, limit: Int) async -> Data? {
        var request = URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 15)
        request.setValue("MochiSquad", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200, data.count <= limit else { return nil }
        return data
    }
}

/// A logo for a skill or service: the bundled one at once, otherwise one fetched in the background; the fallback
/// meanwhile and when there is none.
struct BrandLogo<Fallback: View>: View {
    let name: String
    var description = ""
    @ViewBuilder let fallback: () -> Fallback
    @State private var fetched: BrandIcons.Icon?

    var body: some View {
        if let icon = BrandIcons.match(name, description: description) ?? fetched {
            BrandBadge(icon: icon)
        } else {
            fallback().task(id: name) { fetched = await BrandIconFetcher.shared.icon(for: name) }
        }
    }
}
