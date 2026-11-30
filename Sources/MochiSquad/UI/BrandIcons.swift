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
        guard let file = folder?.appendingPathComponent(icon.slug + ".svg"), let image = NSImage(contentsOf: file) else { return nil }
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
