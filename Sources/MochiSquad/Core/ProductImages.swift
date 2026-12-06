import AppKit
import CryptoKit
import Foundation

/// Product pictures for the app "Shopping". The picture comes from the product's own page: the image an agent named,
/// or else the one the merchant declares for sharing (og:image, twitter:image) or in its product data (schema.org).
/// Each picture is fetched once and kept on this Mac (apps/shopping/images), so lists open fast and offline.
@MainActor final class ProductImages {
    static let shared = ProductImages()

    private let folder: URL
    private var memory: [String: NSImage] = [:]
    private var running: [String: Task<NSImage?, Never>] = [:]
    /// Pages that had no picture, so they are not fetched again and again in one run of the app.
    private var missing: Set<String> = []

    init(folder: URL = AppPaths.folder("apps").appendingPathComponent("shopping/images", isDirectory: true)) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    /// The key a product's picture is kept under: its page, or the picture's own address when there is no page.
    nonisolated static func key(link: String?, image: String?) -> String? {
        let base = link.flatMap { $0.hasPrefix("http") ? ShoppingStore.canonical($0) : nil } ?? image
        guard let base, !base.isEmpty else { return nil }
        return SHA256.hash(data: Data(base.utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
    }

    /// The picture if it is already here (in memory or on disk), without fetching.
    func cached(link: String?, image: String?) -> NSImage? {
        // A picture on this Mac (test data, a picture Mochi saved) is shown as it is.
        if let image, image.hasPrefix("file://"), let url = URL(string: image) { return NSImage(contentsOf: url) }
        guard let key = Self.key(link: link, image: image) else { return nil }
        if let hit = memory[key] { return hit }
        if let picture = NSImage(contentsOf: folder.appendingPathComponent(key)) { memory[key] = picture; return picture }
        return nil
    }

    /// The picture, fetched if needed. nil when the page has none (or cannot be reached).
    func picture(link: String?, image: String?) async -> NSImage? {
        if let hit = cached(link: link, image: image) { return hit }
        guard let key = Self.key(link: link, image: image), !missing.contains(key) else { return nil }
        if let task = running[key] { return await task.value }
        let target = folder.appendingPathComponent(key)
        let task = Task<NSImage?, Never> {
            let data = await Task.detached { await Self.fetch(link: link, image: image) }.value
            guard let data, let picture = NSImage(data: data) else { return nil }
            try? data.write(to: target, options: .atomic)
            return picture
        }
        running[key] = task
        let picture = await task.value
        running[key] = nil
        if let picture { memory[key] = picture } else { missing.insert(key) }
        return picture
    }

    // MARK: Fetching

    private nonisolated static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        config.httpCookieStorage = nil
        config.httpAdditionalHeaders = [
            // Many shops answer only browsers; a plain browser line, nothing about the user.
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15",
            "Accept-Language": "de-DE,de;q=0.9,en;q=0.8",
        ]
        return URLSession(configuration: config)
    }()

    nonisolated static func fetch(link: String?, image: String?) async -> Data? {
        if let image, let url = URL(string: image), allowed(url), let data = await download(url, page: false) { return data }
        guard let link, let page = URL(string: link), allowed(page),
              let html = await download(page, page: true).flatMap({ String(data: $0, encoding: .utf8) ?? String(data: $0, encoding: .isoLatin1) }) else { return nil }
        for candidate in pictures(in: html, page: page).prefix(3) where allowed(candidate) {
            if let data = await download(candidate, page: false) { return data }
        }
        return nil
    }

    /// Only public web addresses: never this Mac or the local network, whatever a page or an agent names.
    nonisolated static func allowed(_ url: URL) -> Bool {
        guard ["http", "https"].contains(url.scheme?.lowercased() ?? ""), let host = url.host?.lowercased(), !host.isEmpty else { return false }
        if host == "localhost" || host.hasSuffix(".localhost") || host.hasSuffix(".local") || host.hasSuffix(".internal") || !host.contains(".") { return false }
        let parts = host.split(separator: ".").compactMap { Int($0) }
        if parts.count == 4 {
            let (a, b) = (parts[0], parts[1])
            if a == 10 || a == 127 || a == 0 || (a == 169 && b == 254) || (a == 172 && (16...31).contains(b)) || (a == 192 && b == 168) || (a == 100 && (64...127).contains(b)) { return false }
        }
        if host.contains(":") || host.hasPrefix("[") { return false }
        return true
    }

    private nonisolated static func download(_ url: URL, page: Bool) async -> Data? {
        var request = URLRequest(url: url)
        request.setValue(page ? "text/html,application/xhtml+xml" : "image/avif,image/webp,image/png,image/jpeg,image/*", forHTTPHeaderField: "Accept")
        guard let (bytes, response) = try? await session.bytes(for: request), let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode), let final = http.url, allowed(final) else { return nil }
        let type = (http.value(forHTTPHeaderField: "Content-Type") ?? "").lowercased()
        if !page, !type.hasPrefix("image/") { return nil }
        if page, !type.isEmpty, !type.contains("html") { return nil }
        let limit = page ? 3_000_000 : 8_000_000
        var data = Data()
        do {
            for try await byte in bytes {
                data.append(byte)
                if data.count > limit { return page ? data : nil }
            }
        } catch { return nil }
        return data
    }

    /// Pictures a product page declares, the most reliable first: og:image, twitter:image, schema.org image, image_src.
    nonisolated static func pictures(in html: String, page: URL) -> [URL] {
        var found = [String]()
        let head = String(html.prefix(1_500_000))
        for name in ["og:image:secure_url", "og:image", "twitter:image", "twitter:image:src"] {
            found += metaContent(head, name: name)
        }
        found += jsonLDImages(head)
        found += match(head, #"<link[^>]+rel=["']image_src["'][^>]*href=["']([^"']+)["']"#)
        var seen = Set<String>()
        return found.compactMap { raw -> URL? in
            let text = raw.replacingOccurrences(of: "&amp;", with: "&").trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty, !text.hasPrefix("data:"), let url = URL(string: text, relativeTo: page)?.absoluteURL, seen.insert(url.absoluteString).inserted else { return nil }
            return url
        }
    }

    private nonisolated static func metaContent(_ html: String, name: String) -> [String] {
        let escaped = NSRegularExpression.escapedPattern(for: name)
        return match(html, #"<meta[^>]+(?:property|name)=["']"# + escaped + #"["'][^>]*content=["']([^"']+)["']"#)
            + match(html, #"<meta[^>]+content=["']([^"']+)["'][^>]*(?:property|name)=["']"# + escaped + #"["']"#)
    }

    private nonisolated static func jsonLDImages(_ html: String) -> [String] {
        var images = [String]()
        for block in match(html, #"<script[^>]+application/ld\+json[^>]*>([\s\S]*?)</script>"#) {
            guard let data = block.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data) else { continue }
            collect(object, into: &images)
        }
        return images
    }

    /// The `image` of a Product anywhere in the data (also inside @graph): a string, a list, or an ImageObject.
    private nonisolated static func collect(_ object: Any, into images: inout [String]) {
        if let list = object as? [Any] { list.forEach { collect($0, into: &images) }; return }
        guard let dict = object as? [String: Any] else { return }
        let type = "\(dict["@type"] ?? "")"
        if type.contains("Product"), let image = dict["image"] {
            if let text = image as? String { images.append(text) }
            else if let list = image as? [Any] { images += list.compactMap { $0 as? String ?? ($0 as? [String: Any])?["url"] as? String } }
            else if let url = (image as? [String: Any])?["url"] as? String { images.append(url) }
        }
        for value in dict.values where value is [Any] || value is [String: Any] { collect(value, into: &images) }
    }

    private nonisolated static func match(_ text: String, _ pattern: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { result in
            Range(result.range(at: 1), in: text).map { String(text[$0]) }
        }
    }
}
