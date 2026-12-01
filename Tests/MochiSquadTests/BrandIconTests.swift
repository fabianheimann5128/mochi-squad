import Foundation
import Testing
@testable import MochiSquad

/// Logos for skills and services (0.3.4): the brand a name or description names, never an ordinary word, and only
/// plain SVG paths from the bundled set.
@Suite struct BrandIconTests {
    /// The repository's logos, set once for the whole run (a static `let` runs its initializer exactly once, also
    /// when the suite's tests start in parallel): each test instance used to write the shared folder again.
    private static let bundled: Void = {
        BrandIcons.folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/BrandIcons", isDirectory: true)
    }()

    init() { Self.bundled }

    @Test func namesAndDescriptionsFindTheirBrand() {
        #expect(BrandIcons.match("cloudflare-email-service")?.slug == "cloudflare")
        #expect(BrandIcons.match("cf-cli", description: "Cloudflare's official cf CLI (beta) for the public API")?.slug == "cloudflare")
        #expect(BrandIcons.match("agents-sdk", description: "Build, debug, or review Cloudflare Agents SDK applications")?.slug == "cloudflare")
        #expect(BrandIcons.match("hostinger-api")?.slug == "hostinger")
        #expect(BrandIcons.match("Google Calendar")?.slug == "googlecalendar")
        #expect(BrandIcons.match("google-drive")?.slug == "googledrive")
        #expect(BrandIcons.match("gmail")?.slug == "gmail")
        #expect(BrandIcons.match("github")?.slug == "github")
        #expect(BrandIcons.match("notion")?.slug == "notion")
    }

    @Test func ordinaryWordsAndUnknownNamesGetNoLogo() {
        #expect(BrandIcons.match("hyperframes", description: "Make a video with HTML") == nil)
        #expect(BrandIcons.match("report", description: "Make a linear summary for the medium term") == nil)
        #expect(BrandIcons.match("x") == nil)
    }

    @Test func everyBundledLogoIsAPlainPathAndLoads() throws {
        #expect(BrandIcons.all.count >= 100)
        for icon in BrandIcons.all {
            let svg = try String(contentsOf: try #require(BrandIcons.folder).appendingPathComponent(icon.slug + ".svg"), encoding: .utf8)
            #expect(!svg.contains("<script") && !svg.contains("href"))
            #expect(icon.hex.count == 6)
        }
        #expect(BrandIcons.image(try #require(BrandIcons.match("cloudflare"))) != nil)
    }
}

/// Logos that are not bundled (0.3.4): taken from a cached Simple Icons list and file, only plain CC0 paths. No network.
@MainActor @Suite struct BrandIconFetchTests {
    @Test func onlyPlainSvgPathsAreKept() {
        #expect(BrandIconFetcher.plain(Data(#"<svg viewBox="0 0 24 24"><path d="M0 0h24v24H0z"/></svg>"#.utf8)))
        #expect(!BrandIconFetcher.plain(Data(#"<svg><script>alert(1)</script><path d="M0 0"/></svg>"#.utf8)))
        #expect(!BrandIconFetcher.plain(Data(#"<svg><image href="https://x/y.png"/><path d="M0"/></svg>"#.utf8)))
        #expect(!BrandIconFetcher.plain(Data("<html>not an svg</html>".utf8)))
    }

    @Test func aNameThatIsABrandGetsItsLogoFromTheCache() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("brand-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let list = #"[{"title":"Linear","slug":"linear","hex":"5E6AD2"},{"title":"Restricted","slug":"restricted","hex":"000000","license":{"type":"CC-BY-NC-4.0"}}]"#
        try Data(list.utf8).write(to: folder.appendingPathComponent("simple-icons.json"))
        try Data(#"<svg viewBox="0 0 24 24"><path d="M0 0h24v24H0z"/></svg>"#.utf8).write(to: folder.appendingPathComponent("linear.svg"))
        let fetcher = BrandIconFetcher(cache: folder)
        #expect(await fetcher.icon(for: "linear")?.slug == "linear")
        #expect(await fetcher.icon(for: "Linear Issues")?.slug == "linear")
        // A logo with a restrictive licence, or a name that is no brand, gets nothing.
        #expect(await fetcher.icon(for: "restricted") == nil)
        #expect(await fetcher.icon(for: "my-skill") == nil)
    }
}
