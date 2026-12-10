import AppKit
import SwiftUI

/// Real logos for skills and connected services, from Simple Icons (bundled in Resources/BrandIcons, CC0 or MIT;
/// see NOTICE). A skill or service gets one when its name, or failing that the start of its description, names the
/// brand. These bundled logos need no internet; a brand without one may be fetched once from jsDelivr by
/// BrandIconFetcher below (see SECURITY.md, "Logos").
enum BrandIcons {
    struct Icon: Decodable, Equatable {
        let slug: String
        let title: String
        let hex: String
        let aka: [String]
    }
    private struct Index: Decodable { let icons: [Icon] }

    /// Where the logos lie: the app's resources, or a folder set by tests. Behind a lock: tests running in parallel
    /// set and read it at the same time, and an unguarded write of a URL beside a read once crashed the run.
    static var folder: URL? {
        get { folderLock.withLock { folderValue } }
        set { folderLock.withLock { folderValue = newValue } }
    }
    private static let folderLock = NSLock()
    nonisolated(unsafe) private static var folderValue: URL? = Bundle.main.resourceURL?.appendingPathComponent("BrandIcons", isDirectory: true)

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
        // Every file is read with a size limit and checked like a new download before the image decoder sees it; a
        // fetched file that fails the check is removed, so it is fetched again.
        let bundled = folder?.appendingPathComponent(icon.slug + ".svg")
        let fetched = BrandIconFetcher.folder.appendingPathComponent(icon.slug + ".svg")
        var image: NSImage?
        for file in [bundled, fetched].compactMap({ $0 }) where FileManager.default.fileExists(atPath: file.path) {
            guard let data = AppPaths.readSmallFile(file, limit: BrandIconFetcher.maxBytes), BrandIconFetcher.plain(data) else {
                if file == fetched { try? FileManager.default.removeItem(at: file) }
                continue
            }
            image = NSImage(data: data)
            if image != nil { break }
        }
        guard let image else { return nil }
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
    /// This fetcher's cache folder (the app's one; tests give each fetcher its own).
    let cache: URL
    init(cache: URL = BrandIconFetcher.folder) { self.cache = cache }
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
    /// Logos that came but were refused: never asked again in this run.
    private var refused = Set<String>()
    /// Logos that could not be fetched (no connection): asked again after `retryPause`.
    private var failed = [String: Date]()
    private var inFlight = Set<String>()
    var retryPause: TimeInterval = 60
    /// Largest logo file that is read or kept.
    nonisolated static let maxBytes = 64 * 1024
    /// The network; tests put a stand-in here.
    var get: @Sendable (URL, Int) async -> Data? = { url, limit in await BrandIconFetcher.download(url, limit: limit) }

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
        let file = cache.appendingPathComponent(entry.slug + ".svg")
        if FileManager.default.fileExists(atPath: file.path) {
            if let data = AppPaths.readSmallFile(file, limit: Self.maxBytes), Self.plain(data) { return icon }
            try? FileManager.default.removeItem(at: file)
        }
        let slug = entry.slug
        guard !refused.contains(slug), !inFlight.contains(slug),
              failed[slug].map({ Date().timeIntervalSince($0) >= retryPause }) ?? true,
              let url = URL(string: Self.base + "icons/" + slug + ".svg") else { return nil }
        inFlight.insert(slug)
        let data = await get(url, Self.maxBytes)
        inFlight.remove(slug)
        // A failed connection is tried again later; only a logo that came and was refused is never asked again.
        guard let data else { failed[slug] = Date(); return nil }
        failed[slug] = nil
        guard Self.plain(data) else { refused.insert(slug); return nil }
        try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        guard (try? data.write(to: file, options: .atomic)) != nil else { return nil }
        return icon
    }

    /// Only an SVG made of paths, checked as XML against a short list: the elements svg, title, path (and g, desc),
    /// a few drawing attributes, no doctype (so no entities of its own), at most `maxBytes`. Scripts, links, styles, embedded images
    /// or anything else make it fail.
    nonisolated static func plain(_ data: Data) -> Bool {
        guard data.count <= maxBytes, let text = String(data: data, encoding: .utf8), text.hasPrefix("<svg"),
              !text.contains("<!") else { return false }
        let check = SVGCheck()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = check
        return parser.parse() && check.ok && check.paths > 0
    }

    private final class SVGCheck: NSObject, XMLParserDelegate {
        static let elements: Set<String> = ["svg", "title", "desc", "path", "g"]
        static let attributes: Set<String> = ["role", "viewBox", "xmlns", "d", "fill", "fill-rule", "clip-rule", "width", "height"]
        var ok = true, paths = 0, depth = 0

        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                    attributes: [String: String] = [:]) {
            if depth == 0, name != "svg" { ok = false }
            depth += 1
            if name == "path" { paths += 1 }
            guard Self.elements.contains(name), attributes.keys.allSatisfy(Self.attributes.contains) else { ok = false; parser.abortParsing(); return }
            if attributes["xmlns"].map({ $0 != "http://www.w3.org/2000/svg" }) == true { ok = false; parser.abortParsing() }
            // Drawing values only: numbers, path commands and colours, never a url(...) or script.
            for (key, value) in attributes where key != "xmlns" {
                if value.contains(where: { !($0.isLetter || $0.isNumber || " .,-#%".contains($0)) }) { ok = false; parser.abortParsing(); return }
            }
        }
        func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) { depth -= 1 }
        func parser(_ parser: XMLParser, foundProcessingInstructionWithTarget target: String, data: String?) { ok = false }
        func parser(_ parser: XMLParser, foundCDATA block: Data) { ok = false }
    }

    private func entries() async -> [Entry] {
        if let catalog { return catalog }
        if let loading { return await loading.value }
        let task = Task { () -> [Entry] in
            let file = self.cache.appendingPathComponent("simple-icons.json")
            let fresh = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate).map { Date().timeIntervalSince($0) < 30 * 86_400 } ?? false
            let kept = AppPaths.readSmallFile(file, limit: 4 * 1024 * 1024).flatMap { try? JSONDecoder().decode([Entry].self, from: $0) }
            if fresh, let kept { return kept }
            // An older list is refreshed; without a connection it is still used, so logos kept here stay offline.
            guard let url = URL(string: Self.base + "data/simple-icons.json"), let data = await get(url, 4 * 1024 * 1024),
                  let list = try? JSONDecoder().decode([Entry].self, from: data) else { return kept ?? [] }
            try? FileManager.default.createDirectory(at: self.cache, withIntermediateDirectories: true)
            try? data.write(to: file, options: .atomic)
            return list
        }
        loading = task
        let list = await task.value
        catalog = list.isEmpty ? nil : list
        loading = nil
        return list
    }

    nonisolated static func download(_ url: URL, limit: Int) async -> Data? {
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
