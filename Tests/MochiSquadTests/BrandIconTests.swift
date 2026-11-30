import Foundation
import Testing
@testable import MochiSquad

/// Logos for skills and services (0.3.4): the brand a name or description names, never an ordinary word, and only
/// plain SVG paths from the bundled set.
@Suite struct BrandIconTests {
    init() {
        BrandIcons.folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/BrandIcons", isDirectory: true)
    }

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
