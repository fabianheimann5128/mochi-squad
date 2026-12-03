import Foundation
import Testing
@testable import MochiSquad

/// The website preview: what the loopback server hands out, which folders an agent may name, and (with
/// MOCHI_WEB_PREVIEW set) a real render of a small site.
@Suite struct SitePreviewTests {
    private func site() throws -> (project: URL, site: URL) {
        let project = FileManager.default.temporaryDirectory.appendingPathComponent("preview-" + UUID().uuidString).resolvingSymlinksInPath()
        let site = project.appendingPathComponent("site")
        try FileManager.default.createDirectory(at: site.appendingPathComponent("css"), withIntermediateDirectories: true)
        try "<html><body>Hi</body></html>".write(to: site.appendingPathComponent("index.html"), atomically: true, encoding: .utf8)
        try "body{}".write(to: site.appendingPathComponent("css/a.css"), atomically: true, encoding: .utf8)
        try "secret".write(to: project.appendingPathComponent("outside.txt"), atomically: true, encoding: .utf8)
        try "hidden".write(to: site.appendingPathComponent(".env"), atomically: true, encoding: .utf8)
        try FileManager.default.createSymbolicLink(at: site.appendingPathComponent("leak.txt"), withDestinationURL: project.appendingPathComponent("outside.txt"))
        return (project, site)
    }

    @Test func servesOnlyFilesInsideTheFolder() throws {
        let (_, site) = try site()
        let root = site.resolvingSymlinksInPath()
        #expect(PreviewServer.file(for: "/", root: root)?.lastPathComponent == "index.html")
        #expect(PreviewServer.file(for: "/css/a.css?v=2#x", root: root)?.lastPathComponent == "a.css")
        #expect(PreviewServer.file(for: "/../outside.txt", root: root) == nil)
        #expect(PreviewServer.file(for: "/%2e%2e/outside.txt", root: root) == nil)
        #expect(PreviewServer.file(for: "/leak.txt", root: root) == nil)
        #expect(PreviewServer.file(for: "/.env", root: root) == nil)
        #expect(PreviewServer.file(for: "/css", root: root) == nil)
        #expect(PreviewServer.file(for: "relative.html", root: root) == nil)
        #expect(PreviewServer.file(for: "/nothing.html", root: root) == nil)
    }

    @Test func readingFollowsNoLinkAnywhere() throws {
        let (project, site) = try site()
        let root = site.resolvingSymlinksInPath()
        #expect(Confined.read([], root: root, limit: 1000)?.name == "index.html")
        #expect(Confined.read(["css", "a.css"], root: root, limit: 1000)?.data == Data("body{}".utf8))
        #expect(Confined.read(["leak.txt"], root: root, limit: 1000) == nil)
        #expect(Confined.read([".env"], root: root, limit: 1000) == nil)
        #expect(Confined.read([".."], root: root, limit: 1000) == nil)
        #expect(Confined.read(["css", "a.css"], root: root, limit: 3) == nil)
        // A folder replaced by a link to somewhere else is refused, not followed.
        try FileManager.default.createSymbolicLink(at: site.appendingPathComponent("linked"), withDestinationURL: project)
        #expect(Confined.read(["linked", "outside.txt"], root: root, limit: 1000) == nil)
        let page = String(decoding: PreviewServer.respond(to: "GET /linked/outside.txt HTTP/1.1\r\nHost: 127.0.0.1:5", root: root, port: 5), as: UTF8.self)
        #expect(page.hasPrefix("HTTP/1.1 404"))
        let index = String(decoding: PreviewServer.respond(to: "GET / HTTP/1.1\r\nHost: 127.0.0.1:5", root: root, port: 5), as: UTF8.self)
        #expect(index.contains("Content-Security-Policy: default-src 'self'"))
    }

    @Test func thePreviewFolderIsMadeWithoutFollowingLinks() throws {
        let (project, _) = try site()
        let elsewhere = FileManager.default.temporaryDirectory.appendingPathComponent("elsewhere-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        let first = try #require(Confined.makeFolder([".mochi-squad", "previews", "run"], in: project))
        #expect(first.write("a.png", Data([1])))
        #expect(!first.write("a.png", Data([2])), "never overwrites")
        let second = try #require(Confined.makeFolder([".mochi-squad", "previews", "run"], in: project))
        #expect(second.names.last == "run-2")
        // .mochi-squad/previews swapped for a link elsewhere: refused.
        try FileManager.default.removeItem(at: project.appendingPathComponent(".mochi-squad/previews"))
        try FileManager.default.createSymbolicLink(at: project.appendingPathComponent(".mochi-squad/previews"), withDestinationURL: elsewhere)
        #expect(Confined.makeFolder([".mochi-squad", "previews", "run"], in: project) == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: elsewhere.path).isEmpty)
    }

    @Test func answersOnlyGetFromThisAddress() throws {
        let (_, site) = try site()
        let root = site.resolvingSymlinksInPath()
        func head(_ text: String) -> String { String(decoding: PreviewServer.respond(to: text, root: root, port: 5555).prefix(40), as: UTF8.self) }
        #expect(head("GET / HTTP/1.1\r\nHost: 127.0.0.1:5555").hasPrefix("HTTP/1.1 200"))
        #expect(head("GET / HTTP/1.1\r\nHost: localhost:5555").hasPrefix("HTTP/1.1 200"))
        #expect(head("GET / HTTP/1.1\r\nHost: evil.example:5555").hasPrefix("HTTP/1.1 421"))
        #expect(head("GET / HTTP/1.1").hasPrefix("HTTP/1.1 421"))
        #expect(head("POST / HTTP/1.1\r\nHost: 127.0.0.1:5555").hasPrefix("HTTP/1.1 405"))
        #expect(head("GET /../outside.txt HTTP/1.1\r\nHost: 127.0.0.1:5555").hasPrefix("HTTP/1.1 404"))
        #expect(head("garbage").hasPrefix("HTTP/1.1 400"))
        let headOnly = PreviewServer.respond(to: "HEAD / HTTP/1.1\r\nHost: 127.0.0.1:5555", root: root, port: 5555)
        #expect(String(decoding: headOnly, as: UTF8.self).hasSuffix("\r\n\r\n"))
    }

    @Test func anAgentNamesOnlySiteFoldersInItsSquad() throws {
        let (project, site) = try site()
        #expect(SitePreview.siteFolder("site", project: project)?.path == site.resolvingSymlinksInPath().path)
        #expect(SitePreview.siteFolder(site.path, project: project) != nil)
        #expect(SitePreview.siteFolder("site/css", project: project) == nil)
        #expect(SitePreview.siteFolder("../", project: project) == nil)
        #expect(SitePreview.siteFolder("/tmp", project: project) == nil)
        #expect(SitePreview.siteFolder("", project: project) == nil)
    }

    @MainActor @Test func rendersThreeWidthsWithAReport() async throws {
        guard ProcessInfo.processInfo.environment["MOCHI_WEB_PREVIEW"] != nil else { return }
        let (project, site) = try site()
        let page = """
        <!doctype html><html><head><meta name=viewport content="width=device-width"><title>T</title></head>
        <body style="margin:0;font:18px sans-serif"><h1>One</h1><div style="height:2400px;background:linear-gradient(#fd0,#08f)"></div>
        <p style="position:absolute;top:20px;left:0">Overlapping words here</p><div style="width:1600px">wide</div>
        <img src="missing.png" alt=""><iframe src="http://127.0.0.1:631/"></iframe><img src="http://example.com/x.png" alt="">
        <script>throw new Error('boom')</script></body></html>
        """
        try page.write(to: site.appendingPathComponent("index.html"), atomically: true, encoding: .utf8)
        let answer = await SitePreview.shared.run("site", project: project)
        #expect(answer.contains("Preview ready."), "\(answer)")
        let previews = project.appendingPathComponent(".mochi-squad/previews")
        #expect(!answer.contains("127.0.0.1:631") || answer.contains("Preview ready."))
        let run = try #require(try FileManager.default.contentsOfDirectory(atPath: previews.path).first)
        let files = try FileManager.default.contentsOfDirectory(atPath: previews.appendingPathComponent(run).path)
        #expect(files.contains("phone-overview.png") && files.contains("desktop-01.png") && files.contains("report.md"), "\(answer) \(files)")
        let report = try String(contentsOf: previews.appendingPathComponent(run).appendingPathComponent("report.md"), encoding: .utf8)
        #expect(report.contains("Horizontal scroll"))
        #expect(report.contains("boom"))
        #expect(report.contains("Text overlaps text"))
        #expect(report.contains("missing.png"))
        // The page in motion: the seconds after loading and a slow scroll, as contact sheets for the critic.
        #expect(files.contains("motion-01.png") && report.contains("## Motion"), "\(files)")
        // Requests to anything but the preview itself are blocked, so they show up as failed, never as content.
        #expect(report.contains("example.com/x.png"))
        if let keep = ProcessInfo.processInfo.environment["MOCHI_WEB_PREVIEW_KEEP"] {
            try? FileManager.default.copyItem(at: previews.appendingPathComponent(run), to: URL(fileURLWithPath: keep).appendingPathComponent(run))
        }
    }
}
